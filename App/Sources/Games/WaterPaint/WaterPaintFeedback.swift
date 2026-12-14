import Foundation

/// Contact feedback is driven by revealed-area changes, not gesture samples,
/// animation frames or replay. The owner calls this on the UI thread.
final class WaterPaintFeedback {
    enum Cue: Equatable { case wetContact, dab, waterSwish, revealComplete }
    static let swishInterval: TimeInterval = 0.55

    private var active: UUID?
    private var hasContact = false
    private var completed = false
    private var lastSwish: TimeInterval?
    private let now: () -> TimeInterval
    private let play: (Cue) -> Void

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         play: @escaping (Cue) -> Void = WaterPaintFeedback.playCue) {
        self.now = now
        self.play = play
    }

    func begin(id: UUID) {
        guard active != id else { return }
        active = id
        hasContact = false
        completed = false
    }

    func contact(id: UUID) {
        guard active == id, !completed else { return }
        let first = !hasContact
        if first {
            hasContact = true
            play(.wetContact)
        }
        let time = now()
        // Keep the longer swish throttled, but let a separate quick tap
        // make one quieter droplet sound, including on devices without haptics.
        if let lastSwish, time - lastSwish < Self.swishInterval {
            if first { play(.dab) }
            return
        }
        lastSwish = time
        play(.waterSwish)
    }

    func complete(id: UUID) {
        guard active == id, hasContact, !completed else { return }
        completed = true
        play(.revealComplete)
    }

    func end(id: UUID) {
        guard active == id else { return }
        active = nil
    }

    // Reuse the short Aquarium swish rather than starting a water loop.
    // Both native players already respect Sound's lifecycle/mute guards.
    private static func playCue(_ cue: Cue) {
        switch cue {
        case .wetContact: Sound.shared.tap()
        case .dab: AquaSound.shared.play(.splish, volume: 0.11)
        case .waterSwish: AquaSound.shared.play(.swish, volume: 0.17)
        case .revealComplete: Sound.shared.play(.sparkle, volume: 0.24)
        }
    }
}
