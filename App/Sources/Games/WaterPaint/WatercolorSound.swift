import AVFoundation
import Foundation

/// Bespoke wet-brush audio for Watercolor mode: soft bristle swish scaled by speed/load,
/// gentle water-cup/pan dip splash, soft dab, and celebration bloom. Zero squeaks.
enum WatercolorSFX: String, CaseIterable {
    case brushDip = "brush_dip"
    case waterStroke = "water_stroke"
    case waterDab = "water_dab"
    case revealBloom = "reveal_bloom"
}

final class WatercolorSound {
    static let shared = WatercolorSound()

    private let queue = DispatchQueue(label: "glimmie.watercolor.sound", qos: .userInitiated)
    private var players: [WatercolorSFX: [AVAudioPlayer]] = [:]
    private var lastSwishTime: TimeInterval = 0

    private init() {
        _ = Sound.shared
    }

    static func url(for sfx: WatercolorSFX) -> URL? {
        GameFiles.url(sfx.rawValue, "caf", game: "WaterPaint")
            ?? GameFiles.url(sfx.rawValue, "wav", game: "WaterPaint")
    }

    func playDip(isWaterCup: Bool = false) {
        Sound.shared.tap()
        play(.brushDip, volume: isWaterCup ? 0.42 : 0.34, rate: isWaterCup ? 0.92 : 1.06)
    }

    func playDab(load: Float) {
        Sound.shared.tap()
        let vol = 0.16 + 0.18 * max(0, min(1, load))
        play(.waterDab, volume: vol, rate: 0.94 + 0.14 * max(0, min(1, load)))
    }

    /// Soft wet brush swish scaled by movement speed and remaining brush load.
    func playSwish(speed: Float, load: Float) {
        let now = ProcessInfo.processInfo.systemUptime
        let minGap: TimeInterval = speed > 0.7 ? 0.28 : 0.42
        guard now - lastSwishTime >= minGap else { return }
        lastSwishTime = now
        let clampedLoad = max(0.12, min(1.0, load))
        let clampedSpeed = max(0.1, min(1.6, speed))
        let volume = Float(0.10 + 0.20 * clampedLoad * min(1.0, clampedSpeed))
        let rate = Float(0.82 + 0.30 * min(1.2, clampedSpeed))
        play(.waterStroke, volume: volume, rate: rate)
    }

    func playBloom() {
        Sound.shared.pop()
        play(.revealBloom, volume: 0.28, rate: 1.0)
    }

    func play(_ sfx: WatercolorSFX, volume: Float = 0.3, rate: Float = 1.0) {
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
