import Foundation
import AVFoundation

/// Original fabric-like approximation: low-pass noise with short fibre pulses;
/// no bright chime, pitched sparkle, recorded material or sustained loop.
enum FeltBoardSound {
    static let rate = 24_000

    static func samples(_ phase: FeltBoardFeedback.Phase) -> [Int16] {
        let duration: Double
        let level: Double
        let cutoff: Double
        switch phase {
        case .peel: (duration, level, cutoff) = (0.19, 0.16, 820)
        case .rub: (duration, level, cutoff) = (0.12, 0.095, 550)
        case .press: (duration, level, cutoff) = (0.105, 0.19, 330)
        }
        let count = Int(duration * Double(rate))
        let alpha = 1 - exp(-2 * Double.pi * cutoff / Double(rate))
        var random: UInt32 = 0x6153_6b11
        var smooth = 0.0
        return (0..<count).map { i in
            random = random &* 1_664_525 &+ 1_013_904_223
            let noise = Double(random >> 9) / 4_194_304 - 1
            smooth += alpha * (noise - smooth)
            let t = Double(i) / Double(rate)
            let fade = min(1, t / 0.009) * min(1, Double(count - 1 - i) / 280)
            let envelope: Double
            switch phase {
            case .peel: envelope = (0.62 + 0.38 * sin(t * 211) * sin(t * 211)) * exp(-5 * t)
            case .rub: envelope = sin(Double.pi * t / duration)
            case .press: envelope = exp(-33 * t)
            }
            let amplitude: Double = smooth * level * envelope
            let sample: Double = amplitude * fade * Double(Int16.max)
            return Int16(sample.rounded())
        }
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

// Platform playback; one active voice for all three contact sounds.
final class FeltBoardAudio {
    static let shared = FeltBoardAudio()
    private let queue = DispatchQueue(label: "glimmie.felt.contact", qos: .userInitiated)
    private var players: [FeltBoardFeedback.Phase: AVAudioPlayer] = [:]
    private var current: FeltBoardFeedback.Phase?
    private var observer: NSObjectProtocol?

    private init() {
        observer = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification, object: nil, queue: nil
        ) { [weak self] _ in self?.stop() }
        queue.async {
            for phase in FeltBoardFeedback.Phase.allCases {
                guard let player = try? AVAudioPlayer(data: FeltBoardSound.wave(phase)) else { continue }
                player.prepareToPlay()
                self.players[phase] = player
            }
        }
    }

    func play(_ phase: FeltBoardFeedback.Phase) {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10,
                  let player = self.players[phase] else { return }
            if let old = self.current, self.players[old]?.isPlaying == true {
                guard phase.interruptsPlayback else { return }
                self.players[old]?.stop()
            }
            self.current = phase
            player.currentTime = 0
            player.play()
        }
    }

    func stop() {
        queue.async {
            if let phase = self.current { self.players[phase]?.stop() }
            self.current = nil
        }
    }
}
