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

/// Device audio can be unavailable independently of the family's stored mute preference.
struct SoundPlaybackPolicy {
    var muted: Bool
    var foreground = true
    var interrupted = false

    var allowsSound: Bool { !muted && foreground && !interrupted }
}

/// One shared success cue per gesture. Musical notes and taps never share this gate.
struct SuccessCueGate {
    private var last: TimeInterval?
    mutating func admit(_ sound: SFX, at now: TimeInterval) -> Bool {
        guard sound == .cheer || sound == .fanfare else { return true }
        if let last, now >= last, now - last < 0.4 { return false }
        last = now
        return true
    }
}

final class Sound: ObservableObject {
    static let shared = Sound()
    static let pauseLoopsNotification = Notification.Name("glimmie.pauseLoops")
    // Custom room audio uses this effective gate, including on its own queues.
    static var isMuted: Bool { !shared.allowsSound }
    private static let muteDefaultsKey = "glimmie.muted"
    private static let maxPoolSize = 3

    @Published private(set) var muted: Bool
    private let policyLock = NSLock()
    private var policy: SoundPlaybackPolicy
    private var epoch: UInt64 = 0
    private var successGate = SuccessCueGate()
    private var lastImpact: TimeInterval?
    private var lastSuccess: TimeInterval?
    var feedbackEpoch: UInt64 {
        policyLock.lock()
        defer { policyLock.unlock() }
        return epoch
    }

    /// Invalidate queued feedback without touching game state or durable receipts.
    func endRoomFeedback() {
        policyLock.lock()
        epoch &+= 1
        policyLock.unlock()
        queue.async { self.successGate = SuccessCueGate() }
    }

    private var mayVibrate: Bool {
        policyLock.lock()
        defer { policyLock.unlock() }
        return policy.foreground && !policy.interrupted
    }

    private var allowsSound: Bool {
        policyLock.lock()
        defer { policyLock.unlock() }
        return policy.allowsSound
    }

    private let queue = DispatchQueue(label: "glimmie.sound", qos: .userInitiated)
    private var players: [SFX: [AVAudioPlayer]] = [:]
    private var missing: Set<SFX> = []
    // Access only on queue. SwiftUI appearance and active notifications can
    // both request preparation during the same launch.
    private var warming = false
    private var haptics: UIImpactFeedbackGenerator?
    private var lightHaptics: UIImpactFeedbackGenerator?
    private var rigidHaptics: UIImpactFeedbackGenerator?
    private var notifyHaptics: UINotificationFeedbackGenerator?
    private var interruptionObserver: NSObjectProtocol?
    private var applicationObservers: [NSObjectProtocol] = []

    static func url(for s: SFX) -> URL? {
        Bundle.main.url(forResource: s.rawValue, withExtension: "caf")
            ?? Bundle.main.url(forResource: s.rawValue, withExtension: "wav")
    }

    private init() {
        let savedMute = UserDefaults.standard.bool(forKey: Self.muteDefaultsKey)
        muted = savedMute
        policy = SoundPlaybackPolicy(muted: savedMute)
        queue.async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            if self.allowsSound { try? AVAudioSession.sharedInstance().setActive(true) }
        }
        let center = NotificationCenter.default
        applicationObservers = [
            center.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
                self?.setForeground(false)
            },
            center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
                self?.setForeground(true)
            }
        ]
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
                self?.updatePolicy { $0.interrupted = true }
                self?.silence()
            case .ended:
                // Do not restart former loops or effects. A new in-room action can play again.
                self?.updatePolicy { $0.interrupted = false }
                self?.activateIfAllowed()
            @unknown default:
                break
            }
        }
    }

    private func updatePolicy(_ update: (inout SoundPlaybackPolicy) -> Void) {
        policyLock.lock()
        defer { policyLock.unlock() }
        update(&policy)
    }

    private func setForeground(_ foreground: Bool) {
        updatePolicy { $0.foreground = foreground }
        if foreground { activateIfAllowed() }
        else { silence() }
    }

    private func activateIfAllowed() {
        queue.async {
            guard self.allowsSound else { return }
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    private func silence() {
        endRoomFeedback()
        NotificationCenter.default.post(name: Self.pauseLoopsNotification, object: nil)
        queue.async {
            for pool in self.players.values {
                for player in pool where player.isPlaying { player.stop() }
            }
        }
    }

    func toggleMuted() {
        let next = !muted
        updatePolicy { $0.muted = next }
        muted = next
        UserDefaults.standard.set(next, forKey: Self.muteDefaultsKey)
        if next {
            silence()
        } else {
            activateIfAllowed()
            play(.pop, volume: 0.65)
            tap()
        }
    }

    /// Prepare just the common initial contacts. Submit one item at a time
    /// so an actual tap does not wait behind a queue of speculative decodes.
    func prepareForPlay() {
        onMain {
            guard self.mayVibrate else { return }
            if self.haptics == nil { self.haptics = UIImpactFeedbackGenerator(style: .soft) }
            self.haptics?.prepare()
        }
        queue.async {
            guard self.allowsSound, !self.warming else { return }
            self.warming = true
            self.warmNext([.pop, .tap, .whoosh, .coin][...])
        }
    }

    private func warmNext(_ remaining: ArraySlice<SFX>) {
        guard let sound = remaining.first, allowsSound else {
            warming = false
            return
        }
        queue.async {
            guard self.allowsSound else {
                self.warming = false
                return
            }
            if self.players[sound] == nil, !self.missing.contains(sound),
               let player = self.makePlayer(for: sound) {
                self.players[sound] = [player]
            }
            self.warmNext(remaining.dropFirst())
        }
    }

    func play(_ s: SFX, volume: Float = 1) {
        guard allowsSound else { return }
        let requested = ProcessInfo.processInfo.systemUptime
        let token = feedbackEpoch
        queue.async {
            guard self.allowsSound, self.feedbackEpoch == token,
                  self.successGate.admit(s, at: requested),
                  let p = self.player(for: s),
                  self.allowsSound, self.feedbackEpoch == token else { return }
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
            let now = ProcessInfo.processInfo.systemUptime
            guard self.mayVibrate,
                  self.lastSuccess.map({ now - $0 >= 0.4 }) ?? true else { return }
            self.lastSuccess = now
            self.lastImpact = now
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
        let now = ProcessInfo.processInfo.systemUptime
        guard self.mayVibrate,
              lastImpact.map({ now - $0 >= 0.045 }) ?? true else { return }
        lastImpact = now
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
