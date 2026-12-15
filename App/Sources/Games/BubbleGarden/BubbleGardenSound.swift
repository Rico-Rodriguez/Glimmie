import AVFoundation
import Foundation

/// Distinct procedural soap-bubble and pond-ripple foley for Bubble Garden.
/// Sticky soap dip, viscous wand release, airy breath inflation, breezy air-current
/// swish, elastic coalescence merge, twin split zip, sized droplet pops, and resonant
/// watery pond-plop chimes.
enum BubbleGardenSound {
    enum Cue: CaseIterable, Hashable {
        case dip, dipRelease, blow, move, breeze, merge, split, popSmall, pop, popBig, pondPop
    }

    static let rate = 24_000

    static func samples(_ cue: Cue) -> [Int16] {
        let duration: Double
        switch cue {
        case .dip: duration = 0.21
        case .dipRelease: duration = 0.14
        case .blow: duration = 0.19
        case .move: duration = 0.105
        case .breeze: duration = 0.17
        case .merge: duration = 0.22
        case .split: duration = 0.16
        case .popSmall: duration = 0.115
        case .pop: duration = 0.165
        case .popBig: duration = 0.23
        case .pondPop: duration = 0.25
        }
        let count = Int(duration * Double(rate))
        var rng: UInt32 = 0x51A7_93D3
        var lowNoise = 0.0
        var softNoise = 0.0
        let highAlpha = 1 - exp(-2 * Double.pi * 1_650 / Double(rate))
        let softAlpha = 1 - exp(-2 * Double.pi * 620 / Double(rate))

        return (0..<count).map { i in
            let t = Double(i) / Double(rate)
            let fadeIn = min(1, t / 0.006)
            let fadeOut = min(1, Double(count - 1 - i) / 220)
            let fade = fadeIn * fadeOut

            rng = rng &* 1_664_525 &+ 1_013_904_223
            let white = Double(rng >> 9) / 4_194_304 - 1
            lowNoise += highAlpha * (white - lowNoise)
            softNoise += softAlpha * (white - softNoise)

            let signal: Double
            switch cue {
            case .dip:
                // Warm soapy bottle plunge glug (165 -> 310 Hz) + gentle foam fizz
                let glugEnv = sin(Double.pi * min(1, t / duration)) * exp(-7.5 * t)
                let glugPhase = 2 * Double.pi * (165 * t + 360 * t * t)
                let glug = sin(glugPhase) * 0.66 + sin(glugPhase * 1.5) * 0.20
                let foam = lowNoise * 0.28 * exp(-10 * max(0, t - 0.04))
                signal = (glug * glugEnv + foam) * 0.22

            case .dipRelease:
                // Sticky viscous soap-strand pull-out bloop (220 -> 560 Hz)
                let env = sin(Double.pi * min(1, t / duration))
                let phase = 2 * Double.pi * (220 * t + 1_220 * t * t)
                let snap = sin(phase) * 0.72 + sin(phase * 1.8) * 0.22
                signal = snap * env * 0.19

            case .blow:
                // Soft airy breath + rising pearlescent shimmer glide (340 -> 620 Hz)
                let env = sin(Double.pi * min(1, t / duration))
                let phase = 2 * Double.pi * (340 * t + 740 * t * t)
                let shimmer = sin(phase) * 0.44 + sin(phase * 1.5) * 0.18
                let breath = lowNoise * 0.34
                signal = (shimmer + breath) * env * 0.17

            case .move:
                // Buoyant liquid wobble bloop (295 -> 415 Hz)
                let env = sin(Double.pi * min(1, t / duration))
                let phase = 2 * Double.pi * (295 * t + 580 * t * t)
                signal = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.16) * env * 0.13

            case .breeze:
                // Feathery meadow air gust
                let env = sin(Double.pi * min(1, t / duration))
                let windTone = sin(2 * Double.pi * (380 * t - 260 * t * t)) * 0.14
                signal = (softNoise * 0.56 + windTone) * env * 0.18

            case .merge:
                // Dual liquid bubbles coalescing into one warm resonant wobbling C5 chime
                let env = sin(Double.pi * min(1, t / duration))
                let a = sin(2 * Double.pi * (310 * t + 480 * t * t)) * 0.40
                let b = sin(2 * Double.pi * (465 * t + 130 * t * t)) * 0.34
                let bellEnv = exp(-11 * max(0, t - 0.05)) * (t >= 0.05 ? 1 : 0)
                let bell = (sin(2 * Double.pi * 523.25 * t) * 0.44 + sin(2 * Double.pi * 783.99 * t) * 0.20) * bellEnv
                signal = ((a + b) * env + bell) * 0.20

            case .split:
                // Brisk soap filament zip + two staccato higher twin-bubble pips (587 -> 784 Hz)
                let p1Env = exp(-34 * t)
                let p1 = sin(2 * Double.pi * (420 * t + 1_650 * t * t)) * p1Env
                let p2Start = 0.055
                let p2T = max(0, t - p2Start)
                let p2Env = (t >= p2Start ? exp(-26 * p2T) : 0)
                let p2 = (sin(2 * Double.pi * 783.99 * t) * 0.52 + sin(2 * Double.pi * 1_174.66 * t) * 0.22) * p2Env
                let zip = lowNoise * 0.20 * exp(-36 * t)
                signal = (p1 * 0.65 + p2 + zip) * 0.20

            case .popSmall:
                // Bright petite bubble pip! (460 -> 1420 Hz)
                let snapEnv = exp(-54 * t)
                let snap = (sin(2 * Double.pi * (460 * t + 4_100 * t * t)) * 0.72 + lowNoise * 0.22) * snapEnv
                let pingEnv = exp(-24 * max(0, t - 0.008)) * (t >= 0.008 ? 1 : 0)
                let ping = sin(2 * Double.pi * 1_174.66 * t) * 0.36 * pingEnv
                signal = (snap + ping) * 0.19

            case .pop:
                // Crisp elastic soap-film snap + joyful crystal droplet ping
                let snapEnv = exp(-48 * t)
                let snapPhase = 2 * Double.pi * (280 * t + 3_200 * t * t)
                let snap = (sin(snapPhase) * 0.72 + lowNoise * 0.25) * snapEnv
                let chimeEnv = exp(-19 * max(0, t - 0.012)) * (t >= 0.012 ? 1 : 0)
                let chime = (sin(2 * Double.pi * 880 * t) * 0.34 + sin(2 * Double.pi * 1_318.5 * t) * 0.18) * chimeEnv
                signal = (snap + chime) * 0.21

            case .popBig:
                // Deep joyful mega-bubble bwoop-pop + sparkling three-note crystal chord
                let snapEnv = exp(-30 * t)
                let snapPhase = 2 * Double.pi * (165 * t + 2_100 * t * t)
                let snap = (sin(snapPhase) * 0.76 + lowNoise * 0.26) * snapEnv
                let cEnv = exp(-13 * max(0, t - 0.014)) * (t >= 0.014 ? 1 : 0)
                let sparkle = (
                    sin(2 * Double.pi * 783.99 * t) * 0.34
                    + sin(2 * Double.pi * 987.77 * t) * 0.24
                    + sin(2 * Double.pi * 1_318.51 * t) * 0.16
                ) * cEnv
                signal = (snap + sparkle) * 0.23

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
