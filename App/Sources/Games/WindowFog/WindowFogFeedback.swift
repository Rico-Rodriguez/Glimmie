import Foundation

/// Call on the UI thread. Only actual clearing or a real bead release can
/// generate feedback; simply touching, hovering or redrawing stays quiet.
final class WindowFogFeedback {
    enum Cue: Equatable { case firstClear, dab, wipe, drip }
    static let wipeInterval: TimeInterval = 0.55
    static let dripInterval: TimeInterval = 0.65

    private var active: UUID?
    private var cleared = false
    private var dropped = false
    private var lastWipe: TimeInterval?
    private var lastDrip: TimeInterval?
    private let now: () -> TimeInterval
    private let play: (Cue) -> Void

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         play: @escaping (Cue) -> Void = WindowFogFeedback.playCue) {
        self.now = now
        self.play = play
    }

    func begin(id: UUID) {
        guard active != id else { return }
        active = id
        cleared = false
        dropped = false
    }

    func contact(id: UUID) {
        guard active == id, !dropped else { return }
        let first = !cleared
        if first {
            cleared = true
            play(.firstClear)
        }
        let time = now()
        // Keep the longer swish throttled, but let a separate quick tap
        // make one quieter droplet sound, including on devices without haptics.
        if let lastWipe, time - lastWipe < Self.wipeInterval {
            if first {
                lastDrip = time
                play(.dab)
            }
            return
        }
        lastWipe = time
        play(.wipe)
    }

    func drip(id: UUID) {
        guard active == id, cleared, !dropped else { return }
        dropped = true
        let time = now()
        guard lastDrip.map({ time - $0 >= Self.dripInterval }) ?? true,
              lastWipe.map({ time - $0 >= 0.28 }) ?? true else { return }
        lastDrip = time
        play(.drip)
    }

    func end(id: UUID) {
        guard active == id else { return }
        active = nil
    }

    private static func playCue(_ cue: Cue) {
        switch cue {
        case .firstClear:
            WindowFogSound.shared.playTouch()
        case .dab:
            WindowFogSound.shared.playDab()
        case .wipe:
            WindowFogSound.shared.playSqueak(speed: 0.65, resistance: 0.75)
        case .drip:
            WindowFogSound.shared.playDropletPlink(mass: 0.65)
        }
    }
}

extension WindowFogFeedback {
    /// One cue for a warm breath puff onto cold glass.
    static func refog() {
        WindowFogSound.shared.playBreathHuff()
    }
}
