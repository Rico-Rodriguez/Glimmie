import AVFoundation
import Foundation
import UIKit

/// Distinct procedural soap-bubble and pond-ripple foley for Bubble Garden.
/// Sticky soap dip, viscous wand release, airy breath inflation, breezy air-current
/// swish, elastic coalescence merge, twin split zip, sized droplet pops, and resonant
/// watery pond-plop chimes.
enum BubbleGardenSound {
    enum Cue: CaseIterable, Hashable {
        case dip, dipRelease, blow, move, breeze, merge, split, popSmall, pop, popBig, pondPop
    }

    static let rate = 24_000

    /// Rising pentatonic ladder for consecutive pops (E5 G5 A5 C6 D6 E6 G6 A6).
    /// Every pop size climbs the same ladder, so a run of pops always rises.
    static let pentatonicLadder: [Double] = [
        659.25, 783.99, 880.00, 1_046.50, 1_174.66, 1_318.51, 1_567.98, 1_760.00,
    ]

    static func isPop(_ cue: Cue) -> Bool {
        switch cue {
        case .popSmall, .pop, .popBig, .pondPop: return true
        default: return false
        }
    }

    /// Bundled layered pop clips (bubble_pop_0..4) wired in Dec 15: the
    /// ladder step picks the variant, so a run of pops cycles real recorded
    /// timbres instead of one synthesized blip. pondPop keeps its watery
    /// synthesized plop - it has no bundled clip and its character differs.
    static let popClipVariantCount = 5
    static let sparkleClipName = "bubble_sparkle"

    static func popClipVariant(pitchStep: Int) -> Int {
        abs(pitchStep) % popClipVariantCount
    }

    static func popClipName(pitchStep: Int) -> String {
        "bubble_pop_\(popClipVariant(pitchStep: pitchStep))"
    }

    /// Playback rate per pop size: small bubbles pop brighter, big ones
    /// land lower. The ladder adds a small lift on its second cycle.
    static func popClipRate(_ cue: Cue, pitchStep: Int) -> Float {
        let base: Float
        switch cue {
        case .popSmall: base = 1.14
        case .popBig: base = 0.86
        default: base = 1.0
        }
        let lift: Float = pitchStep >= popClipVariantCount ? 1.05 : 1.0
        return base * lift
    }

    static func usesBundledPopClip(_ cue: Cue) -> Bool {
        switch cue {
        case .popSmall, .pop, .popBig: return true
        default: return false
        }
    }

    static func popFrequency(pitchStep: Int) -> Double {
        let step = min(max(0, pitchStep), pentatonicLadder.count - 1)
        return pentatonicLadder[step]
    }

    static func samples(_ cue: Cue, pitchStep: Int = 0) -> [Int16] {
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

        var output: [Int16] = []
        output.reserveCapacity(count)
        for i in 0..<count {
            let t = Double(i) / Double(rate)
            let fadeIn = min(1, t / (Self.isPop(cue) ? 0.0015 : 0.006))
            let fadeOut = min(1, Double(count - 1 - i) / 220)
            let fade = fadeIn * fadeOut

            rng = rng &* 1_664_525 &+ 1_013_904_223
            let white = Double(rng >> 9) / 4_194_304 - 1
            lowNoise += highAlpha * (white - lowNoise)
            softNoise += softAlpha * (white - softNoise)

            let signal: Double
            switch cue {
            case .dip:
                let glugEnv = sin(Double.pi * min(1, t / duration)) * exp(-7.5 * t)
                let glugPhase = 2 * Double.pi * (165 * t + 360 * t * t)
                let glug = sin(glugPhase) * 0.66 + sin(glugPhase * 1.5) * 0.20
                let foam = lowNoise * 0.28 * exp(-10 * max(0, t - 0.04))
                signal = (glug * glugEnv + foam) * 0.22

            case .dipRelease:
                let env = sin(Double.pi * min(1, t / duration))
                let phase = 2 * Double.pi * (220 * t + 1_220 * t * t)
                let snap = sin(phase) * 0.72 + sin(phase * 1.8) * 0.22
                signal = snap * env * 0.19

            case .blow:
                let env = sin(Double.pi * min(1, t / duration))
                let phase = 2 * Double.pi * (340 * t + 740 * t * t)
                let shimmer = sin(phase) * 0.44 + sin(phase * 1.5) * 0.18
                let breath = lowNoise * 0.34
                signal = (shimmer + breath) * env * 0.17

            case .move:
                let env = sin(Double.pi * min(1, t / duration))
                let phase = 2 * Double.pi * (295 * t + 580 * t * t)
                signal = (sin(phase) * 0.78 + sin(phase * 2.0) * 0.16) * env * 0.13

            case .breeze:
                let env = sin(Double.pi * min(1, t / duration))
                let windTone = sin(2 * Double.pi * (380 * t - 260 * t * t)) * 0.14
                signal = (softNoise * 0.56 + windTone) * env * 0.18

            case .merge:
                let env = sin(Double.pi * min(1, t / duration))
                let a = sin(2 * Double.pi * (310 * t + 480 * t * t)) * 0.40
                let b = sin(2 * Double.pi * (465 * t + 130 * t * t)) * 0.34
                let bellEnv = exp(-11 * max(0, t - 0.05)) * (t >= 0.05 ? 1 : 0)
                let bell = (sin(2 * Double.pi * 523.25 * t) * 0.44 + sin(2 * Double.pi * 783.99 * t) * 0.20) * bellEnv
                signal = ((a + b) * env + bell) * 0.20

            case .split:
                let p1Env = exp(-34 * t)
                let p1 = sin(2 * Double.pi * (420 * t + 1_650 * t * t)) * p1Env
                let p2Start = 0.055
                let p2T = max(0, t - p2Start)
                let p2Env = (t >= p2Start ? exp(-26 * p2T) : 0)
                let p2 = (sin(2 * Double.pi * 783.99 * t) * 0.52 + sin(2 * Double.pi * 1_174.66 * t) * 0.22) * p2Env
                let zip = lowNoise * 0.20 * exp(-36 * t)
                signal = (p1 * 0.65 + p2 + zip) * 0.20

            case .popSmall:
                let freq = Self.popFrequency(pitchStep: pitchStep)
                let snapEnv = exp(-54 * t)
                let snap = (sin(2 * Double.pi * (460 * t + 4_100 * t * t)) * 0.72 + lowNoise * 0.30) * snapEnv
                let click = sin(2 * Double.pi * 2_400 * t) * 0.38 * exp(-230 * t)
                let pingEnv = exp(-24 * max(0, t - 0.008)) * (t >= 0.008 ? 1 : 0)
                let ping = (sin(2 * Double.pi * freq * t) * 0.42
                    + sin(2 * Double.pi * freq * 2 * t) * 0.14) * pingEnv
                signal = (snap + click + ping) * 0.34

            case .pop:
                let freq = Self.popFrequency(pitchStep: pitchStep)
                let snapEnv = exp(-48 * t)
                let snapPhase = 2 * Double.pi * (280 * t + 3_200 * t * t)
                let snap = (sin(snapPhase) * 0.72 + lowNoise * 0.34) * snapEnv
                let click = sin(2 * Double.pi * 2_100 * t) * 0.42 * exp(-210 * t)
                let chimeEnv = exp(-19 * max(0, t - 0.012)) * (t >= 0.012 ? 1 : 0)
                let chime = (sin(2 * Double.pi * freq * t) * 0.40
                    + sin(2 * Double.pi * freq * 1.5 * t) * 0.18) * chimeEnv
                signal = (snap + click + chime) * 0.38

            case .popBig:
                let freq = Self.popFrequency(pitchStep: pitchStep)
                let snapEnv = exp(-30 * t)
                let snapPhase = 2 * Double.pi * (165 * t + 2_100 * t * t)
                let snap = (sin(snapPhase) * 0.76 + lowNoise * 0.36) * snapEnv
                let click = sin(2 * Double.pi * 1_800 * t) * 0.44 * exp(-190 * t)
                let cEnv = exp(-13 * max(0, t - 0.014)) * (t >= 0.014 ? 1 : 0)
                let sparkle = (
                    sin(2 * Double.pi * freq * t) * 0.40
                    + sin(2 * Double.pi * freq * 1.5 * t) * 0.22
                    + sin(2 * Double.pi * freq * 2 * t) * 0.12
                ) * cEnv
                signal = (snap + click + sparkle) * 0.42

            case .pondPop:
                let freq = Self.popFrequency(pitchStep: pitchStep)
                let plopEnv = exp(-34 * t)
                let plopPhase = 2 * Double.pi * (220 * t + 2_150 * t * t)
                let plop = sin(plopPhase) * plopEnv * 0.76
                let click = sin(2 * Double.pi * 1_950 * t) * 0.36 * exp(-200 * t)
                let bellEnv = exp(-11.5 * max(0, t - 0.018)) * (t >= 0.018 ? 1 : 0)
                let bell = (
                    sin(2 * Double.pi * freq * t) * 0.38
                    + sin(2 * Double.pi * freq * 1.5 * t) * 0.20
                    + sin(2 * Double.pi * freq * 2 * t) * 0.10
                ) * bellEnv
                signal = (plop + click + bell) * 0.38
            }

            let clamped = max(-0.95, min(0.95, signal * fade))
            output.append(Int16((clamped * Double(Int16.max)).rounded()))
        }
        return output
    }

    static func wave(_ cue: Cue, pitchStep: Int = 0) -> Data {
        let pcm = samples(cue, pitchStep: pitchStep)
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

    private struct PoolKey: Hashable {
        let cue: BubbleGardenSound.Cue
        let pitchStep: Int
    }

    private var pools: [PoolKey: [AVAudioPlayer]] = [:]
    /// Bundled layered pop clips by variant; empty when a clip is missing,
    /// in which case the synthesized pools above remain the fallback.
    private var popClipPools: [Int: [AVAudioPlayer]] = [:]
    private var sparklePlayers: [AVAudioPlayer] = []
    private var observer: NSObjectProtocol?

    private init() {
        observer = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification, object: nil, queue: nil
        ) { [weak self] _ in self?.stopAll() }
        queue.async {
            // Pops first: seeded bubbles can be popped within the first
            // second, before the rest of the pool would have been built.
            // Each ladder step gets its own player; a step repeats only
            // after the ladder wraps, by which time it has finished.
            let popCues = BubbleGardenSound.Cue.allCases.filter { BubbleGardenSound.isPop($0) }
            for cue in popCues {
                for step in 0..<BubbleGardenSound.pentatonicLadder.count {
                    self.pools[PoolKey(cue: cue, pitchStep: step)] =
                        self.makePlayers(cue: cue, pitchStep: step, count: 2)
                }
            }
            for cue in BubbleGardenSound.Cue.allCases where !BubbleGardenSound.isPop(cue) {
                self.pools[PoolKey(cue: cue, pitchStep: 0)] =
                    self.makePlayers(cue: cue, pitchStep: 0, count: 3)
            }
            for variant in 0..<BubbleGardenSound.popClipVariantCount {
                if let players = self.makeClipPlayers(
                    named: BubbleGardenSound.popClipName(pitchStep: variant), count: 2) {
                    self.popClipPools[variant] = players
                }
            }
            self.sparklePlayers = self.makeClipPlayers(
                named: BubbleGardenSound.sparkleClipName, count: 2) ?? []
        }
    }

    private func makeClipPlayers(named name: String, count: Int) -> [AVAudioPlayer]? {
        guard let url = GameFiles.sound(name, game: "BubbleGarden") else { return nil }
        var list: [AVAudioPlayer] = []
        for _ in 0..<count {
            if let player = try? AVAudioPlayer(contentsOf: url) {
                player.enableRate = true
                player.volume = 1
                player.prepareToPlay()
                list.append(player)
            }
        }
        return list.isEmpty ? nil : list
    }

    private func makePlayers(cue: BubbleGardenSound.Cue, pitchStep: Int, count: Int) -> [AVAudioPlayer] {
        let wav = BubbleGardenSound.wave(cue, pitchStep: pitchStep)
        var list: [AVAudioPlayer] = []
        for _ in 0..<count {
            if let player = try? AVAudioPlayer(data: wav) {
                player.volume = 1
                player.prepareToPlay()
                list.append(player)
            }
        }
        return list
    }

    func play(_ cue: BubbleGardenSound.Cue, pitchStep: Int = 0) {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        let step = BubbleGardenSound.isPop(cue)
            ? min(max(0, pitchStep), BubbleGardenSound.pentatonicLadder.count - 1)
            : 0
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.12 else { return }
            if BubbleGardenSound.usesBundledPopClip(cue),
               let clips = self.popClipPools[BubbleGardenSound.popClipVariant(pitchStep: step)],
               !clips.isEmpty {
                let clip = clips.first(where: { !$0.isPlaying }) ?? clips[0]
                clip.rate = BubbleGardenSound.popClipRate(cue, pitchStep: step)
                clip.currentTime = 0
                clip.play()
                return
            }
            guard let pool = self.pools[PoolKey(cue: cue, pitchStep: step)], !pool.isEmpty else { return }
            let player = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            player.currentTime = 0
            player.play()
        }
    }

    /// Soft sparkle chime for a pop that reveals (and saves) a creature.
    func playSparkle() {
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted, epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.12,
                  !self.sparklePlayers.isEmpty else { return }
            let player = self.sparklePlayers.first(where: { !$0.isPlaying }) ?? self.sparklePlayers[0]
            player.volume = 0.55
            player.rate = 1.0
            player.currentTime = 0
            player.play()
        }
    }

    func stopAll() {
        queue.async {
            for pool in self.pools.values {
                for player in pool { player.stop() }
            }
            for pool in self.popClipPools.values {
                for player in pool { player.stop() }
            }
            for player in self.sparklePlayers { player.stop() }
        }
    }
}

/// Radius-scaled pop thump owned by Bubble Garden, so the shared Sound
/// haptic defaults stay untouched. Fires regardless of mute, matching the
/// shared impact cues; only while the app is active.
enum BubbleGardenHaptics {
    private static var generator: UIImpactFeedbackGenerator?

    static func pop(intensity: Double) {
        let clamped = CGFloat(min(1.0, max(0.0, intensity.isFinite ? intensity : 0.7)))
        let fire = {
            guard UIApplication.shared.applicationState == .active else { return }
            let gen = Self.generator ?? UIImpactFeedbackGenerator(style: .medium)
            Self.generator = gen
            gen.impactOccurred(intensity: clamped)
            gen.prepare()
        }
        if Thread.isMainThread {
            fire()
        } else {
            DispatchQueue.main.async(execute: fire)
        }
    }
}
