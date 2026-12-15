import Foundation

/// One feedback instance per board. The gesture owner dispatches only physical
/// contact transitions, never draw updates. All calls occur on the UI thread.
final class PuffyStickerFeedback {
    enum Phase: CaseIterable, Hashable {
        case lift, stickyRelease, press, `return`

        // Seating gets the soft impact; detach gets its own light tick
        // via stickyImpact when stickyRelease is emitted.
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
    func emit(_ phase: Phase, for id: UUID) -> Bool {
        guard active == id else { return false }
        switch (last, phase) {
        case (nil, .lift), (nil, .press), (nil, .return), (.lift?, .stickyRelease),
             (.lift?, .return), (.stickyRelease?, .press), (.stickyRelease?, .return):
            last = phase
            play(phase)
            // One light haptic tick the moment the adhesive lets go.
            if phase == .stickyRelease { stickyImpact() }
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
