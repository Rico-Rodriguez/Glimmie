import AVFoundation
import Foundation

/// Bespoke cool-glass foley for Window Fog: finger squeak on glass, crystalline droplet plinks,
/// damp glass tap, and warm breath huff. Zero brush sounds.
enum WindowFogSFX: String, CaseIterable {
    case glassTouch = "glass_touch"
    case fogWipe = "fog_wipe"
    case glassDab = "glass_dab"
    case beadDrip = "bead_drip"
    case breathFog = "breath_fog"
}

final class WindowFogSound {
    static let shared = WindowFogSound()

    private let queue = DispatchQueue(label: "glimmie.windowfog.sound", qos: .userInitiated)
    private var players: [WindowFogSFX: [AVAudioPlayer]] = [:]
    private var lastSqueakTime: TimeInterval = 0
    private var lastDripTime: TimeInterval = 0
    private var lastBreathTime: TimeInterval = 0
    private var lastTickTime: TimeInterval = 0

    private init() {
        _ = Sound.shared
    }

    static func url(for sfx: WindowFogSFX) -> URL? {
        GameFiles.url(sfx.rawValue, "caf", game: "WindowFog")
            ?? GameFiles.url(sfx.rawValue, "wav", game: "WindowFog")
    }

    func playTouch() {
        Sound.shared.snap()
        play(.glassTouch, volume: 0.28, rate: 1.0)
    }

    /// Squeaky glass friction + crisp rigid haptic ticks scaled by finger speed and fog resistance.
    func playSqueak(speed: Float, resistance: Float) {
        let now = ProcessInfo.processInfo.systemUptime
        let clampedSpeed = max(0.08, min(1.8, speed))
        let clampedRes = max(0.1, min(1.0, resistance))

        // Crisp stick-slip haptic ticks scaled by speed
        let tickGap: TimeInterval = max(0.065, 0.17 - Double(clampedSpeed) * 0.06)
        if now - lastTickTime >= tickGap {
            lastTickTime = now
            Sound.shared.snap()
        }

        let audioGap: TimeInterval = max(0.24, 0.42 - Double(clampedSpeed) * 0.10)
        guard now - lastSqueakTime >= audioGap else { return }
        lastSqueakTime = now

        let volume = Float(0.11 + 0.19 * clampedRes * min(1.0, clampedSpeed * 0.9))
        let rate = Float(0.84 + 0.42 * min(1.3, clampedSpeed))
        play(.fogWipe, volume: volume, rate: rate)
    }

    func playDab() {
        Sound.shared.snap()
        play(.glassDab, volume: 0.24, rate: 1.0)
    }

    func playDropletPlink(mass: Float = 0.6) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastDripTime >= 0.34 else { return }
        lastDripTime = now
        Sound.shared.pop()
        // Larger drops have a slightly deeper crystalline plink
        let rate = Float(max(0.78, min(1.25, 1.18 - mass * 0.22)))
        play(.beadDrip, volume: 0.26, rate: rate)
    }

    func playBreathHuff() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastBreathTime >= 0.42 else { return }
        lastBreathTime = now
        Sound.shared.tap()
        play(.breathFog, volume: 0.34, rate: 0.98)
    }

    func play(_ sfx: WindowFogSFX, volume: Float = 0.28, rate: Float = 1.0) {
        queue.async {
            guard !Sound.isMuted else { return }
            let pool: [AVAudioPlayer]
            if let existing = self.players[sfx] {
                pool = existing
            } else if let url = Self.url(for: sfx) {
                let created: [AVAudioPlayer] = (0..<3).compactMap { _ in
                    let p = try? AVAudioPlayer(contentsOf: url)
                    p?.enableRate = true
                    p?.prepareToPlay()
                    return p
                }
                self.players[sfx] = created
                pool = created
            } else {
                self.players[sfx] = []
                return
            }
            guard !pool.isEmpty else { return }
            let player = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            player.volume = max(0.02, min(1.0, volume))
            player.rate = max(0.65, min(1.5, rate))
            player.currentTime = 0
            player.play()
        }
    }
}
