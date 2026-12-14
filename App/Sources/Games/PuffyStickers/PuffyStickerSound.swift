import AVFoundation
import Foundation

/// Short mono PCM contacts. Adhesive unzips in uneven grains, then a tiny
/// resonant snap gives way to a softer, lower-pitched cushion on compression.
enum PuffyStickerSound {
    static let rate = 24_000

    static func samples(_ phase: PuffyStickerFeedback.Phase) -> [Int16] {
        let duration: Double
        switch phase {
        case .lift: duration = 0.130
        case .stickyRelease: duration = 0.075
        case .press: duration = 0.106
        case .return: duration = 0.145
        }
        let count = Int(duration * Double(rate))
        var seed: UInt32 = 0xFA417
        var low = 0.0
        var high = 0.0
        var angle = 0.0
        var grain = 0.0
        var next = 0
        var result: [Int16] = []
        result.reserveCapacity(count)
        for i in 0..<count {
            seed = seed &* 1664525 &+ 1013904223
            let noise = Double(seed) / Double(UInt32.max) * 2 - 1
            low += (noise - low) * 0.085
            high += (noise - high) * 0.39
            let band = high - low
            let t = Double(i) / Double(rate)
            let u = Double(i) / Double(count - 1)
            let window = min(1, t * 480) * min(1, (1 - u) * 9)
            let sample: Double
            switch phase {
            case .lift:
                if i == next {
                    grain = 0.55 + 0.45 * abs(noise)
                    next += Int(65 + 220 * (1 - u) * abs(noise))
                }
                grain *= 0.971
                sample = (0.15 + grain) * band * (0.55 + 0.45 * u)
            case .stickyRelease:
                angle += 2 * Double.pi * (310 + 570 * exp(-t * 65)) / Double(rate)
                sample = (0.56 * sin(angle) + 0.28 * band) * exp(-t * 46)
            case .press:
                angle += 2 * Double.pi * (133 + 186 * exp(-t * 70)) / Double(rate)
                sample = 0.60 * sin(angle) * exp(-t * 36) + 0.48 * low * exp(-t * 56)
            case .return:
                angle += 2 * Double.pi * (245 + 125 * u) / Double(rate)
                let seat = max(0, t - 0.045)
                sample = 0.55 * low * sin(.pi * u) + 0.39 * sin(angle) * min(1, seat * 330) * exp(-seat * 40)
            }
            result.append(Int16(max(-1, min(1, sample * window)) * 7800))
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
            if phase != .lift { self.players[.lift]?.pause() }
            guard let player = self.players[phase] else { return }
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
