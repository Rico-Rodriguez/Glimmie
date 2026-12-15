import AVFoundation
import Foundation

/// Distinct procedural soap-bubble and pond-ripple foley for Bubble Garden.
/// Airy wand breath, liquid wobble, crisp iridescent soap-film pop, and resonant
/// watery pond-plop ripple chime — audibly distinct from matte wool Felt Board foley.
enum BubbleGardenSound {
    enum Cue: CaseIterable, Hashable {
        case blow, move, pop, pondPop
    }

    static let rate = 24_000

    static func samples(_ cue: Cue) -> [Int16] {
        let duration: Double
        switch cue {
        case .blow: duration = 0.19
        case .move: duration = 0.105
        case .pop: duration = 0.165
        case .pondPop: duration = 0.25
        }
        let count = Int(duration * Double(rate))
        var rng: UInt32 = 0x51A7_93D3
        var filteredNoise = 0.0
        let noiseAlpha = 1 - exp(-2 * Double.pi * 1_650 / Double(rate))

        return (0..<count).map { i in
            let t = Double(i) / Double(rate)
            let fadeIn = min(1, t / 0.006)
            let fadeOut = min(1, Double(count - 1 - i) / 220)
            let fade = fadeIn * fadeOut

            rng = rng &* 1_664_525 &+ 1_013_904_223
            let white = Double(rng >> 9) / 4_194_304 - 1
            filteredNoise += noiseAlpha * (white - filteredNoise)

            let signal: Double
            switch cue {
            case .blow:
                // Soft airy breath + rising pearlescent shimmer glide (360 -> 640 Hz)
                let env = sin(Double.pi * t / duration)
                let phase = 2 * Double.pi * (360 * t + 740 * t * t)
                let shimmer = sin(phase) * 0.42 + sin(phase * 1.5) * 0.18
                let breath = filteredNoise * 0.36
                signal = (shimmer + breath) * env * 0.17

            case .move:
                // Buoyant liquid wobble bloop (295 -> 415 Hz)
                let env = sin(Double.pi * t / duration)
                let phase = 2 * Double.pi * (295 * t + 580 * t * t)
                signal = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.16) * env * 0.13

            case .pop:
                // Crisp elastic soap-film snap + joyful crystal droplet ping
                let snapEnv = exp(-48 * t)
                let snapPhase = 2 * Double.pi * (280 * t + 3_200 * t * t)
                let snap = (sin(snapPhase) * 0.72 + filteredNoise * 0.25) * snapEnv
                let chimeEnv = exp(-19 * max(0, t - 0.012)) * (t >= 0.012 ? 1 : 0)
                let chime = (sin(2 * Double.pi * 880 * t) * 0.34 + sin(2 * Double.pi * 1_318.5 * t) * 0.18) * chimeEnv
                signal = (snap + chime) * 0.21

            case .pondPop:
                // Classic upward water-droplet plop + gentle concentric pond-bell resonance
                let plopEnv = exp(-34 * t)
                let plopPhase = 2 * Double.pi * (220 * t + 2_150 * t * t)
                let plop = sin(plopPhase) * plopEnv * 0.76
                let bellEnv = exp(-11.5 * max(0, t - 0.018)) * (t >= 0.018 ? 1 : 0)
                let bell = (
                    sin(2 * Double.pi * 587.33 * t) * 0.34
                    + sin(2 * Double.pi * 880.0 * t) * 0.22
                    + sin(2 * Double.pi * 1_174.66 * t) * 0.11
                ) * bellEnv
                signal = (plop + bell) * 0.22
            }

            let clamped = max(-0.95, min(0.95, signal * fade))
            return Int16((clamped * Double(Int16.max)).rounded())
        }
    }

    static func wave(_ cue: Cue) -> Data {
        let pcm = samples(cue)
        let bytes = UInt32(pcm.count * 2)
        var data = Data("RIFF".utf8)
        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        append(bytes + 36)
        data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
        append(UInt32(rate)); append(UInt32(rate * 2)); append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: "data".utf8)
        append(bytes)
        for sample in pcm { append(sample) }
        return data
    }
}

final class BubbleGardenAudio {
    static let shared = BubbleGardenAudio()
    private let queue = DispatchQueue(label: "glimmie.bubble.garden.audio", qos: .userInitiated)
    private var pools: [BubbleGardenSound.Cue: [AVAudioPlayer]] = [:]
    private var observer: NSObjectProtocol?

    private init() {
        observer = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification, object: nil, queue: nil
        ) { [weak self] _ in self?.stopAll() }
        queue.async {
            for cue in BubbleGardenSound.Cue.allCases {
                let wav = BubbleGardenSound.wave(cue)
                var list: [AVAudioPlayer] = []
                for _ in 0..<3 {
                    if let player = try? AVAudioPlayer(data: wav) {
                        player.prepareToPlay()
                        list.append(player)
                    }
                }
                self.pools[cue] = list
            }
        }
    }

    func play(_ cue: BubbleGardenSound.Cue) {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.12,
                  let pool = self.pools[cue], !pool.isEmpty else { return }
            let player = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            player.currentTime = 0
            player.play()
        }
    }

    func stopAll() {
        queue.async {
            for pool in self.pools.values {
                for player in pool { player.stop() }
            }
        }
    }
}
