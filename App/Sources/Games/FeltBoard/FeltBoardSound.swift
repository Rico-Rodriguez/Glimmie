import Foundation
import AVFoundation
import UIKit

/// Procedural soft wool-fabric fallback synthesizer + wave builder.
/// Strictly low-passed / warm band-limited wool acoustics; zero glass squeak, bubble pop, or plastic snap.
enum FeltBoardSound {
    static let rate = 22_050

    static func samples(_ phase: FeltBoardFeedback.Phase) -> [Int16] {
        let duration: Double
        let level: Double
        let cutoff: Double
        let seed: UInt32
        switch phase {
        case .pick:  (duration, level, cutoff, seed) = (0.14, 0.11, 520, 0x6153_1001)
        case .lift:  (duration, level, cutoff, seed) = (0.18, 0.10, 620, 0x6153_2002)
        case .rub:   (duration, level, cutoff, seed) = (0.24, 0.09, 540, 0x6153_3003)
        case .press: (duration, level, cutoff, seed) = (0.15, 0.16, 275, 0x6153_4004)
        case .seat:  (duration, level, cutoff, seed) = (0.22, 0.15, 340, 0x6153_5005)
        case .tuck:  (duration, level, cutoff, seed) = (0.16, 0.11, 380, 0x6153_6006)
        }
        let count = Int(duration * Double(rate))
        let alpha = 1 - exp(-2 * Double.pi * cutoff / Double(rate))
        var random = seed
        var smooth1 = 0.0
        var smooth2 = 0.0
        var out = (0..<count).map { i -> Int16 in
            random = random &* 1_664_525 &+ 1_013_904_223
            let noise = Double(random >> 9) / 4_194_304.0 - 1.0
            smooth1 += alpha * (noise - smooth1)
            smooth2 += alpha * (smooth1 - smooth2)
            let t = Double(i) / Double(rate)
            let u = t / duration
            let fade = min(1.0, t / 0.012) * min(1.0, Double(count - 1 - i) / 260.0)
            let envelope: Double
            let tone: Double
            switch phase {
            case .pick:
                envelope = sin(Double.pi * u)
                tone = sin(2 * Double.pi * 155 * t) * exp(-30 * t) * 0.18
            case .lift:
                envelope = pow(u, 0.75) * pow(max(0, 1 - u), 1.25) * 2.7
                tone = 0
            case .rub:
                envelope = sin(Double.pi * u) * (0.82 + 0.18 * sin(2 * Double.pi * 24 * t))
                tone = 0
            case .press:
                envelope = exp(-24 * t)
                tone = sin(2 * Double.pi * (135 + 75 * exp(-25 * t)) * t) * exp(-28 * t) * 0.28
            case .seat:
                envelope = exp(-15 * t)
                tone = sin(2 * Double.pi * 392 * t) * min(1.0, t / 0.02) * exp(-13 * t) * 0.12
            case .tuck:
                envelope = sin(Double.pi * u)
                tone = sin(2 * Double.pi * (190 - 65 * u) * t) * exp(-18 * t) * 0.20
            }
            let amplitude = (smooth2 * envelope + tone) * level
            let sample = max(-1.0, min(1.0, amplitude * fade)) * Double(Int16.max)
            return Int16(sample.rounded())
        }
        if !out.isEmpty {
            out[0] = 0
            out[out.count - 1] = 0
        }
        return out
    }

    static func wave(_ phase: FeltBoardFeedback.Phase) -> Data {
        let samples = samples(phase)
        let bytes = UInt32(samples.count * 2)
        var wave = Data("RIFF".utf8)
        func append<T: FixedWidthInteger>(_ n: T) {
            withUnsafeBytes(of: n.littleEndian) { wave.append(contentsOf: $0) }
        }
        append(bytes + 36)
        wave.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(rate)); append(UInt32(rate * 2)); append(UInt16(2)); append(UInt16(16))
        wave.append(contentsOf: "data".utf8)
        append(bytes)
        for sample in samples { append(sample) }
        return wave
    }
}

enum FeltBoardSFX: String, CaseIterable {
    case pick = "felt_pick"
    case lift = "felt_lift"
    case smooth = "felt_smooth"
    case press = "felt_press"
    case seat = "felt_seat"
    case tuck = "felt_tuck"

    var phase: FeltBoardFeedback.Phase {
        switch self {
        case .pick: return .pick
        case .lift: return .lift
        case .smooth: return .rub
        case .press: return .press
        case .seat: return .seat
        case .tuck: return .tuck
        }
    }

    static func from(_ phase: FeltBoardFeedback.Phase) -> FeltBoardSFX {
        switch phase {
        case .pick: return .pick
        case .lift: return .lift
        case .rub: return .smooth
        case .press: return .press
        case .seat: return .seat
        case .tuck: return .tuck
        }
    }

    static func url(for sfx: FeltBoardSFX) -> URL? {
        let bundle = Bundle(for: FeltBoardAudio.self)
        return GameFiles.sound(sfx.rawValue, game: "FeltBoard")
            ?? bundle.url(forResource: sfx.rawValue, withExtension: "caf", subdirectory: "Games/FeltBoard")
            ?? bundle.url(forResource: sfx.rawValue, withExtension: "wav", subdirectory: "Games/FeltBoard")
    }
}

// Platform playback: bundled wool-fabric WAV/CAF pools with procedural fallback and gentle .soft wool haptics.
final class FeltBoardAudio {
    static let shared = FeltBoardAudio()
    private let queue = DispatchQueue(label: "glimmie.felt.contact", qos: .userInitiated)
    private var pools: [FeltBoardSFX: [AVAudioPlayer]] = [:]
    private var observer: NSObjectProtocol?
    private var softHaptic: UIImpactFeedbackGenerator?
    private var lastSmoothAudio: TimeInterval = 0
    private var lastSmoothHaptic: TimeInterval = 0
    private var lastSoftHaptic: TimeInterval = 0
    private var foreground = true
    private var foregroundObservers: [NSObjectProtocol] = []

    private init() {
        _ = Sound.shared
        let center = NotificationCenter.default
        observer = center.addObserver(forName: Sound.pauseLoopsNotification, object: nil, queue: nil) { [weak self] _ in
            self?.stop()
        }
        foregroundObservers = [
            center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
                self?.foreground = false
            },
            center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                self?.foreground = true
            }
        ]
        queue.async {
            for sfx in FeltBoardSFX.allCases {
                self.pools[sfx] = self.makePool(for: sfx)
            }
        }
    }

    func play(_ sfx: FeltBoardSFX, volume: Float = 0.32, rate: Float = 1.0, hapticIntensity: CGFloat? = nil) {
        if let intensity = hapticIntensity {
            triggerSoftHaptic(intensity: intensity, minGap: 0.045)
        }
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.12 else { return }
            let pool = self.pools[sfx] ?? self.makePool(for: sfx)
            if self.pools[sfx] == nil { self.pools[sfx] = pool }
            guard let player = pool.first(where: { !$0.isPlaying }) ?? pool.first else { return }
            player.volume = max(0.02, min(1.0, volume))
            player.rate = max(0.75, min(1.35, rate))
            player.currentTime = 0
            player.play()
        }
    }

    func playSmooth(speed: Float) {
        let now = ProcessInfo.processInfo.systemUptime
        let clamped = max(0.10, min(1.8, speed))
        if now - lastSmoothHaptic >= 0.11 {
            lastSmoothHaptic = now
            triggerSoftHaptic(intensity: CGFloat(0.20 + 0.12 * min(1.0, clamped)), minGap: 0.09)
        }
        let gap: TimeInterval = max(0.18, 0.28 - Double(clamped) * 0.06)
        guard now - lastSmoothAudio >= gap else { return }
        lastSmoothAudio = now
        let vol = Float(0.18 + 0.16 * min(1.0, clamped * 0.85))
        let rate = Float(0.86 + 0.34 * min(1.1, clamped))
        play(.smooth, volume: vol, rate: rate, hapticIntensity: nil)
    }

    func stop() {
        queue.async {
            for pool in self.pools.values {
                for player in pool where player.isPlaying { player.stop() }
            }
        }
    }

    private func makePool(for sfx: FeltBoardSFX) -> [AVAudioPlayer] {
        let url = FeltBoardSFX.url(for: sfx)
        let fallbackData: Data? = url == nil ? FeltBoardSound.wave(sfx.phase) : nil
        return (0..<3).compactMap { _ in
            let player: AVAudioPlayer?
            if let url {
                player = try? AVAudioPlayer(contentsOf: url)
            } else if let data = fallbackData {
                player = try? AVAudioPlayer(data: data)
            } else {
                player = nil
            }
            player?.enableRate = true
            player?.prepareToPlay()
            return player
        }
    }

    private func triggerSoftHaptic(intensity: CGFloat, minGap: TimeInterval) {
        let run = {
            let now = ProcessInfo.processInfo.systemUptime
            guard self.foreground, now - self.lastSoftHaptic >= minGap else { return }
            self.lastSoftHaptic = now
            let gen = self.softHaptic ?? UIImpactFeedbackGenerator(style: .soft)
            if self.softHaptic == nil { self.softHaptic = gen }
            gen.impactOccurred(intensity: max(0.15, min(0.8, intensity)))
            gen.prepare()
        }
        if Thread.isMainThread { run() }
        else { DispatchQueue.main.async(execute: run) }
    }
}
