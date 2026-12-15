import AVFoundation
import Foundation
import UIKit

enum HomeSFX: String, CaseIterable {
    case door = "home_door"
    case lane = "home_lane"
    case mascot = "home_mascot"
    case picker = "home_picker"

    var fallbackSFX: SFX {
        switch self {
        case .door: return .pop
        case .lane: return .flip
        case .mascot: return .boing
        case .picker: return .tap
        }
    }

    static func url(for sfx: HomeSFX) -> URL? {
        let bundle = Bundle(for: HomeAudio.self)
        return GameFiles.sound(sfx.rawValue, game: "Home")
            ?? bundle.url(forResource: sfx.rawValue, withExtension: "caf", subdirectory: "Games/Home")
            ?? bundle.url(forResource: sfx.rawValue, withExtension: "wav", subdirectory: "Games/Home")
    }
}

/// Home & Picker storybook foley playback respecting Sound.isMuted and foreground lifecycle.
final class HomeAudio {
    static let shared = HomeAudio()

    private let queue = DispatchQueue(label: "glimmie.home.audio", qos: .userInitiated)
    private var pools: [HomeSFX: [AVAudioPlayer]] = [:]
    private var observer: NSObjectProtocol?
    private var foreground = true
    private var foregroundObservers: [NSObjectProtocol] = []
    private var softHaptic: UIImpactFeedbackGenerator?
    private var lightHaptic: UIImpactFeedbackGenerator?

    private init() {
        _ = Sound.shared
        let center = NotificationCenter.default
        observer = center.addObserver(forName: Sound.pauseLoopsNotification, object: nil, queue: nil) { [weak self] _ in
            self?.stopAll()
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
            for sfx in HomeSFX.allCases {
                self.pools[sfx] = self.makePool(for: sfx)
            }
        }
    }

    func play(_ sfx: HomeSFX, volume: Float = 0.55) {
        triggerHaptic(for: sfx)
        guard !Sound.isMuted else { return }
        let epoch = Sound.shared.feedbackEpoch
        let requested = ProcessInfo.processInfo.systemUptime
        queue.async {
            guard !Sound.isMuted,
                  epoch == Sound.shared.feedbackEpoch,
                  ProcessInfo.processInfo.systemUptime - requested < 0.14 else { return }
            let pool = self.pools[sfx] ?? self.makePool(for: sfx)
            if self.pools[sfx] == nil { self.pools[sfx] = pool }
            guard let player = pool.first(where: { !$0.isPlaying }) ?? pool.first else {
                DispatchQueue.main.async {
                    Sound.shared.play(sfx.fallbackSFX, volume: volume)
                }
                return
            }
            if player.isPlaying { player.stop() }
            player.currentTime = 0
            player.volume = volume
            player.play()
        }
    }

    private func triggerHaptic(for sfx: HomeSFX) {
        let active = Thread.isMainThread ? foreground : true
        guard active else { return }
        DispatchQueue.main.async {
            guard self.foreground else { return }
            switch sfx {
            case .door, .mascot:
                let gen = self.lightHaptic ?? UIImpactFeedbackGenerator(style: .light)
                self.lightHaptic = gen
                gen.impactOccurred(intensity: 0.72)
            case .lane, .picker:
                let gen = self.softHaptic ?? UIImpactFeedbackGenerator(style: .soft)
                self.softHaptic = gen
                gen.impactOccurred(intensity: 0.55)
            }
        }
    }

    private func makePool(for sfx: HomeSFX) -> [AVAudioPlayer] {
        guard let url = HomeSFX.url(for: sfx) else { return [] }
        return (0..<2).compactMap { _ in
            guard let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
            p.prepareToPlay()
            return p
        }
    }

    private func stopAll() {
        queue.async {
            for pool in self.pools.values {
                for player in pool where player.isPlaying { player.stop() }
            }
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        for obs in foregroundObservers { NotificationCenter.default.removeObserver(obs) }
    }
}
