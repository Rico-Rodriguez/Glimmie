import AVFoundation
import Combine
import UIKit

/// Short sound effects from App/Resources/Sounds. There is no spoken voice in the app on purpose:
/// never add system text-to-speech. If a game needs a voice, ship recorded audio files.
enum SFX: String, CaseIterable {
    case pop, ding, sparkle, crack, fanfare, whoosh, tap, boing
    case note1, note2, note3, note4, bubble, flip, cheer
    case coin, till
}

final class Sound: ObservableObject {
    static let shared = Sound()
    static let pauseLoopsNotification = Notification.Name("glimmie.pauseLoops")
    static var isMuted: Bool { shared.muted }
    private static let muteDefaultsKey = "glimmie.muted"
    private static let maxPoolSize = 3

    @Published private(set) var muted: Bool

    private let queue = DispatchQueue(label: "glimmie.sound", qos: .userInitiated)
    private var players: [SFX: [AVAudioPlayer]] = [:]
    private var missing: Set<SFX> = []
    private var haptics: UIImpactFeedbackGenerator?
    private var lightHaptics: UIImpactFeedbackGenerator?
    private var rigidHaptics: UIImpactFeedbackGenerator?
    private var notifyHaptics: UINotificationFeedbackGenerator?
    private var interruptionObserver: NSObjectProtocol?

    static func url(for s: SFX) -> URL? {
        Bundle.main.url(forResource: s.rawValue, withExtension: "caf")
            ?? Bundle.main.url(forResource: s.rawValue, withExtension: "wav")
    }

    private init() {
        muted = UserDefaults.standard.bool(forKey: Self.muteDefaultsKey)
        queue.async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let info = note.userInfo,
                  let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            switch type {
            case .began:
                NotificationCenter.default.post(name: Self.pauseLoopsNotification, object: nil)
            case .ended:
                self?.queue.async {
                    try? AVAudioSession.sharedInstance().setActive(true)
                }
            @unknown default:
                break
            }
        }
    }

    func toggleMuted() {
        let next = !muted
        muted = next
        UserDefaults.standard.set(next, forKey: Self.muteDefaultsKey)
        if next {
            NotificationCenter.default.post(name: Self.pauseLoopsNotification, object: nil)
        } else {
            play(.pop, volume: 0.65)
            tap()
        }
    }

    func play(_ s: SFX, volume: Float = 1) {
        guard !muted else { return }
        queue.async {
            guard !self.muted else { return }
            guard let p = self.player(for: s) else { return }
            p.volume = volume
            p.currentTime = 0
            p.play()
        }
    }

    private func player(for s: SFX) -> AVAudioPlayer? {
        guard !missing.contains(s) else { return nil }
        let pool = players[s] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) { return idle }
        if pool.count < Self.maxPoolSize {
            if let created = makePlayer(for: s) {
                players[s] = pool + [created]
                return created
            }
            if pool.isEmpty { missing.insert(s) }
        }
        return pool.max(by: { $0.currentTime < $1.currentTime }) ?? pool.first
    }

    private func makePlayer(for s: SFX) -> AVAudioPlayer? {
        guard let url = Self.url(for: s),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        return player
    }

    func tap() {
        onMain { self.triggerImpact(.soft) }
    }

    func pop() {
        onMain { self.triggerImpact(.light) }
    }

    func snap() {
        onMain { self.triggerImpact(.rigid) }
    }

    func celebrate() {
        onMain {
            let gen = self.notifyHaptics ?? UINotificationFeedbackGenerator()
            if self.notifyHaptics == nil { self.notifyHaptics = gen }
            gen.notificationOccurred(.success)
            gen.prepare()
        }
    }

    private func onMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }

    private func triggerImpact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let gen: UIImpactFeedbackGenerator
        switch style {
        case .light:
            let g = lightHaptics ?? UIImpactFeedbackGenerator(style: .light)
            if lightHaptics == nil { lightHaptics = g }
            gen = g
        case .rigid:
            let g = rigidHaptics ?? UIImpactFeedbackGenerator(style: .rigid)
            if rigidHaptics == nil { rigidHaptics = g }
            gen = g
        default:
            let g = haptics ?? UIImpactFeedbackGenerator(style: .soft)
            if haptics == nil { haptics = g }
            gen = g
        }
        gen.impactOccurred()
        gen.prepare()
    }
}
