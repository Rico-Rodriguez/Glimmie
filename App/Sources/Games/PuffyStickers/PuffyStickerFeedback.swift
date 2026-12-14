import Foundation

/// One feedback instance per board. The gesture owner dispatches only physical
/// contact transitions, never draw updates. All calls occur on the UI thread.
final class PuffyStickerFeedback {
    enum Phase: CaseIterable, Hashable {
        case lift, stickyRelease, press, `return`

        // Lift and adhesive release are audible but must not pre-empt
        // the one tactile confirmation at physical seating.
        var hasImpact: Bool { self == .press }
    }

    private var active: UUID?
    private var last: Phase?
    private let play: (Phase) -> Void
    private let stickyImpact: () -> Void

    init(stickyImpact: @escaping () -> Void = {}, play: @escaping (Phase) -> Void) {
        self.play = play
        self.stickyImpact = stickyImpact
    }

    func begin(id: UUID) {
        guard active != id else { return }
        active = id
        last = nil
    }

    @discardableResult
    func emit(_ phase: Phase, for id: UUID, separateImpact: Bool = false) -> Bool {
        guard active == id else { return false }
        switch (last, phase) {
        case (nil, .lift), (nil, .press), (nil, .return), (.lift?, .stickyRelease),
             (.lift?, .return), (.stickyRelease?, .press), (.stickyRelease?, .return):
            last = phase
            play(phase)
            // Only opt in when arrival is visibly distinct from detachment.
            if phase == .stickyRelease && separateImpact { stickyImpact() }
            return true
        default:
            return false
        }
    }

    func end(id: UUID) {
        guard active == id else { return }
        active = nil
        last = nil
    }

    // Sound owns haptic throttling, foreground policy and interruptions.
    private static func playContact(_ phase: Phase) {
        PuffyStickerPlayer.shared.play(phase)
        if phase.hasImpact { Sound.shared.tap() }
    }
}

extension PuffyStickerFeedback {
    convenience init() {
        self.init(stickyImpact: { Sound.shared.pop() }, play: PuffyStickerFeedback.playContact)
    }
}
