import AVFoundation
import Foundation

/// Offline foley. Irregular pairs of adhesive grains sit over a soft paper
/// rub. The release is hollow and short. Landing has a separate, lower body
/// and two quiet upper partials after the impact, like a tiny wooden bell.
enum PuffyStickerSound {
    static let rate = 44_100

    static func samples(_ phase: PuffyStickerFeedback.Phase) -> [Int16] {
        let duration: Double
        switch phase {
        case .lift: duration = 0.235
        case .stickyRelease: duration = 0.108
        case .press: duration = 0.265
        case .return: duration = 0.195
        }
        let count = Int(duration * Double(rate))
        var seed: UInt32 = 0xAB22F
        func random() -> Double {
            seed = seed &* 1664525 &+ 1013904223
            return Double(seed) / Double(UInt32.max)
        }
        var low = 0.0
        var high = 0.0
        var next = 0
        var age = 0.0
        var pitch = 0.0
        var gain = 0.0
        var result: [Int16] = []
        result.reserveCapacity(count)
        let tau = 2 * Double.pi
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let u = Double(i) / Double(count - 1)
            let noise = 2 * random() - 1
            low += 0.048 * (noise - low)
            high += 0.24 * (noise - high)
            let rub = high - low
            func resonance(_ start: Double, _ hz: Double, _ fall: Double, _ decay: Double) -> Double {
                let x = max(0, t - start)
                let cycles = hz * x + fall * (1 - exp(-x * 90)) / 90
                return sin(tau * cycles) * min(1, x * 600) * exp(-x * decay)
            }
            let sample: Double
            switch phase {
            case .lift:
                if i == next {
                    age = 0
                    gain = 0.34 + 0.52 * random()
                    pitch = 530 + 710 * random() + 335 * u
                    next += Int((0.003 + 0.012 * random() * (1 - u * 0.72)) * Double(rate))
                }
                let grain = gain * min(1, age * 4200) * exp(-age * 730)
                let tack = sin(tau * pitch * age) * 0.54 + rub * 0.88
                let bed = rub * 0.29 + low * 0.54
                sample = (tack * grain + bed) * (0.55 + 0.45 * sin(.pi * u))
                age += 1 / Double(rate)
            case .stickyRelease:
                let lip = resonance(0, 354, 475, 48)
                let hollow = resonance(0.009, 526, -230, 62)
                sample = 0.58 * lip + 0.33 * hollow + rub * 0.56 * exp(-t * 95)
            case .press:
                let body = resonance(0, 152, 176, 30)
                let pad = resonance(0.006, 283, 101, 44)
                let air = low * 0.84 * exp(-t * 45) + rub * 0.35 * exp(-t * 116)
                let chime = resonance(0.035, 784, 14, 19) + 0.71 * resonance(0.066, 1175, 18, 24)
                sample = body * 0.72 + pad * 0.31 + air + chime * 0.112
            case .return:
                let paper = (low * 0.64 + rub * 0.22) * sin(.pi * u)
                sample = paper + 0.42 * resonance(0.026, 285, 205, 36) + 0.18 * resonance(0.067, 427, 18, 31)
            }
            let fade = min(1, t * 550) * min(1, (1 - u) * 8)
            let bounded: Double = max(-1, min(1, sample * fade))
            result.append(Int16(bounded * 7800))
        }
        return result
    }

    static func wave(_ phase: PuffyStickerFeedback.Phase) -> Data {
        let pcm = samples(phase)
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let bytes = UInt32(pcm.count * 2)
        data.append(contentsOf: "RIFF".utf8)
        append(bytes + 36)
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16))
        append(UInt16(1))
        append(UInt16(1))
        append(UInt32(rate))
        append(UInt32(rate * 2))
        append(UInt16(2))
        append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(bytes)
        for sample in pcm { append(sample) }
        return data
    }
}

// Playback stays off the gesture thread. One prepared player per contact
// prevents multiple copies of the same sound stacking during rapid taps.
final class PuffyStickerPlayer {
    static let shared = PuffyStickerPlayer()
    private let queue = DispatchQueue(label: "glimmie.puffy.contacts", qos: .userInitiated)
    private var players: [PuffyStickerFeedback.Phase: AVAudioPlayer] = [:]
    private var observer: NSObjectProtocol?

    private init() {
        observer = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification, object: nil, queue: nil
        ) { [weak self] _ in self?.stop() }
    }

    func prepare() {
        queue.async {
            for phase in PuffyStickerFeedback.Phase.allCases where self.players[phase] == nil {
                guard let player = try? AVAudioPlayer(data: PuffyStickerSound.wave(phase)) else { continue }
                player.volume = 0.78
                player.prepareToPlay()
                self.players[phase] = player
            }
        }
    }

    func play(_ phase: PuffyStickerFeedback.Phase) {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10 else { return }
            if phase == .stickyRelease {
                self.players[.lift]?.setVolume(0, fadeDuration: 0.052)
            }
            guard let player = self.players[phase] else { return }
            player.volume = phase == .lift ? 0.88 : 0.78
            player.currentTime = 0
            player.play()
        }
    }

    func stop() {
        queue.async {
            for player in self.players.values { player.pause() }
        }
    }
}
