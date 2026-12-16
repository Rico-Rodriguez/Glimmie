import AVFoundation
import Foundation

/// Repeatable offline foley. Vary the material and timing independently for
/// each contact. Bundled clip peaks are 0.18-0.30 of full scale, so the
/// gains below keep even peel+pop+stick overlapping near 0.53 of full
/// scale: louder, with no clipping.
enum PuffyStickerSound {
    static let rate = 44_100
    static let variants = 3
    /// Peak bus gain for the combined-headroom test; quieter cue gains
    /// keep the seated thock distinct from the airy peel and release.
    static let volume: Float = 0.80
    /// Sheet flip sits under the peel so it never masks a detach pop.
    static let sheetFlipGain: Float = 0.56

    static func gain(_ phase: PuffyStickerFeedback.Phase) -> Float {
        switch phase {
        case .lift: return 0.68
        case .stickyRelease: return 0.60
        case .press: return volume
        case .return: return 0.44
        }
    }

    struct Sequence {
        private var last: [PuffyStickerFeedback.Phase: Int] = [:]

        mutating func next(_ phase: PuffyStickerFeedback.Phase) -> Int {
            let index = ((last[phase] ?? -1) + 1) % variants
            last[phase] = index
            return index
        }
    }

    static func samples(_ phase: PuffyStickerFeedback.Phase, variant: Int = 0) -> [Int16] {
        let duration: Double
        switch phase {
        case .lift: duration = 0.235
        case .stickyRelease: duration = 0.108
        case .press: duration = 0.265
        case .return: duration = 0.195
        }
        let count = Int(duration * Double(rate))
        let index = variant % variants
        let tuning = [1.0, 0.924, 1.067][abs(index)]
        var seed: UInt32 = 0xAB22F &+ UInt32(abs(index)) &* 0x92B5
        func random() -> Double {
            seed = seed &* 1664525 &+ 1013904223
            return Double(seed) / Double(UInt32.max)
        }
        var low = 0.0
        var high = 0.0
        var smooth = 0.0
        var filtered = 0.0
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
            high += 0.19 * (noise - high)
            smooth += 0.23 * (high - smooth)
            let rub = smooth - low
            func resonance(_ start: Double, _ hz: Double, _ fall: Double, _ decay: Double) -> Double {
                let x = max(0, t - start)
                let cycles = hz * x + fall * (1 - exp(-x * 90)) / 90
                return sin(tau * cycles * tuning) * min(1, x * 600) * exp(-x * decay)
            }
            let sample: Double
            switch phase {
            case .lift:
                if i == next {
                    age = 0
                    gain = 0.34 + 0.52 * random()
                    pitch = 340 + 460 * random() + 180 * u
                    next += Int((0.004 + 0.014 * random() * (1 - u * 0.72)) * Double(rate))
                }
                let grain = gain * min(1, age * 1400) * exp(-age * 520)
                let tack = sin(tau * pitch * age) * 0.47 + rub * 1.1
                let bed = rub * 0.53 + low * 0.61
                sample = (tack * grain + bed) * (0.48 + 0.52 * sin(.pi * u))
                age += 1 / Double(rate)
            case .stickyRelease:
                // A quick downward chirp with an offset suction transient.
                let lip = resonance(0, 224, 385, 69)
                let hollow = resonance(0.008 * tuning, 344, -176, 85)
                sample = 0.49 * lip + 0.32 * hollow + rub * 0.86 * exp(-t * 92)
            case .press:
                let body = resonance(0, 129, 156, 38)
                let pad = resonance(0.006 * tuning, 221, 125, 58)
                let air = low * 0.94 * exp(-t * 34) + rub * 0.61 * exp(-t * 96)
                let rebound = resonance(0.043 * tuning, 154, 94, 42)
                sample = body * 0.69 + pad * 0.26 + air + rebound * 0.16
            case .return:
                let paper = (low * 0.72 + rub * 0.38) * sin(.pi * sqrt(u))
                sample = paper + 0.36 * resonance(0, 188, 154, 51)
                    + 0.15 * resonance(0.035 * tuning, 238, -95, 58)
            }
            // Smooth grain boundaries, then soft-limit without a hard clamp.
            filtered += 0.27 * (sample - filtered)
            let fade = min(1, t * 440) * min(1, (1 - u) * 8)
            result.append(Int16(5200 * tanh(1.72 * filtered) * fade))
        }
        return result
    }

    static func wave(_ phase: PuffyStickerFeedback.Phase, variant: Int = 0) -> Data {
        let pcm = samples(phase, variant: variant)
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

// Playback and preparation share one serial queue. Yield between warmups so
// the first gesture never queues behind the entire bank.
final class PuffyStickerPlayer {
    static let shared = PuffyStickerPlayer()
    private let queue = DispatchQueue(label: "glimmie.puffy.contacts", qos: .userInitiated)
    private typealias Phase = PuffyStickerFeedback.Phase
    private var players: [Phase: [Int: AVAudioPlayer]] = [:]
    private var squishPlayer: AVAudioPlayer?
    private var flipPlayer: AVAudioPlayer?
    private var sequence = PuffyStickerSound.Sequence()
    private var observer: NSObjectProtocol?

    private init() {
        observer = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification, object: nil, queue: nil
        ) { [weak self] _ in self?.stop() }
    }

    func prepare() {
        queue.async {
            self.warm(0)
            _ = self.cachedSquishPlayer()
            _ = self.cachedFlipPlayer()
            _ = self.cachedPrincessSnapPlayer()
        }
    }

    private func warm(_ i: Int) {
        let phases = Phase.allCases
        guard i < phases.count * PuffyStickerSound.variants else { return }
        _ = player(phases[i % phases.count], variant: i / phases.count)
        queue.async { self.warm(i + 1) }
    }

    private static func bundledClipName(_ phase: Phase, variant: Int) -> String {
        let idx = abs(variant) % PuffyStickerSound.variants
        switch phase {
        case .lift: return "puffy_peel_\(idx)"
        case .stickyRelease: return "puffy_pop_\(idx)"
        case .press: return "puffy_stick_\(idx)"
        case .return: return "puffy_restock_\(idx)"
        }
    }

    private func makeClipPlayer(named name: String, fallback: (() -> Data)? = nil) -> AVAudioPlayer? {
        let player: AVAudioPlayer?
        if let url = GameFiles.sound(name, game: "PuffyStickers") {
            player = try? AVAudioPlayer(contentsOf: url)
        } else if let data = fallback?() {
            player = try? AVAudioPlayer(data: data)
        } else {
            player = nil
        }
        player?.enableRate = true
        player?.prepareToPlay()
        return player
    }

    private func player(_ phase: Phase, variant: Int) -> AVAudioPlayer? {
        if let cached = players[phase]?[variant] { return cached }
        let clipName = Self.bundledClipName(phase, variant: variant)
        guard let player = makeClipPlayer(named: clipName, fallback: {
            PuffyStickerSound.wave(phase, variant: variant)
        }) else { return nil }
        players[phase, default: [:]][variant] = player
        return player
    }

    private func cachedSquishPlayer() -> AVAudioPlayer? {
        if let squishPlayer { return squishPlayer }
        let created = makeClipPlayer(named: "puffy_squish", fallback: {
            PuffyStickerSound.wave(.press, variant: 1)
        })
        squishPlayer = created
        return created
    }

    private var princessSnapPlayer: AVAudioPlayer?

    private func cachedPrincessSnapPlayer() -> AVAudioPlayer? {
        if let princessSnapPlayer { return princessSnapPlayer }
        let created = makeClipPlayer(named: "puffy_princess_snap")
        princessSnapPlayer = created
        return created
    }

    private func cachedFlipPlayer() -> AVAudioPlayer? {
        if let flipPlayer { return flipPlayer }
        let created = makeClipPlayer(named: "puffy_sheet_flip", fallback: {
            PuffyStickerSound.wave(.return, variant: 0)
        })
        flipPlayer = created
        return created
    }

    func fadeLift() {
        queue.async { self.fade(.lift) }
    }

    private func fade(_ phase: Phase) {
        guard let bank = players[phase] else { return }
        for player in bank.values where player.isPlaying {
            player.setVolume(0, fadeDuration: 0.022)
        }
    }

    func play(_ phase: PuffyStickerFeedback.Phase) {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10 else { return }
            if phase != .lift { self.fade(.lift) }
            var next = self.sequence
            let variant = next.next(phase)
            guard let player = self.player(phase, variant: variant), !player.isPlaying,
                  !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10 else { return }
            self.fade(phase)
            player.volume = PuffyStickerSound.gain(phase)
            player.rate = Float(0.96 + Double(variant) * 0.04)
            player.currentTime = 0
            if player.play() { self.sequence = next }
        }
    }

    func playSquish() {
        Sound.shared.tap()
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10,
                  let player = self.cachedSquishPlayer() else { return }
            player.volume = 0.36
            player.rate = 1.02
            player.currentTime = 0
            player.play()
        }
    }

    /// Warm layered snap for a garment landing exactly on its mannequin
    /// anchor - the princess "clicks together" moment, distinct from a
    /// plain board press.
    func playPrincessSnap() {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10,
                  let player = self.cachedPrincessSnapPlayer() else { return }
            player.volume = 0.62
            player.rate = 1.0
            player.currentTime = 0
            player.play()
        }
    }

    func playSheetFlip() {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.10,
                  let player = self.cachedFlipPlayer() else { return }
            player.volume = PuffyStickerSound.sheetFlipGain
            player.rate = 1.0
            player.currentTime = 0
            player.play()
        }
    }

    func stop() {
        queue.async {
            for bank in self.players.values {
                for player in bank.values { player.pause() }
            }
            self.squishPlayer?.pause()
            self.flipPlayer?.pause()
            self.princessSnapPlayer?.pause()
        }
    }
}
