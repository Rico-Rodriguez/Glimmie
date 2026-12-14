import Foundation

/// One feedback instance per board. The gesture owner dispatches only physical
/// contact transitions, never draw updates. All calls occur on the UI thread.
final class PuffyStickerFeedback {
    enum Phase: CaseIterable, Hashable {
        case lift, stickyRelease, press, `return`

        var hasImpact: Bool { self != .return }
    }

    private var active: UUID?
    private var last: Phase?
    private let play: (Phase) -> Void

    init(play: @escaping (Phase) -> Void = PuffyStickerFeedback.playContact) {
        self.play = play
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
        guard phase.hasImpact else { return }
        if phase == .stickyRelease { Sound.shared.pop() }
        else { Sound.shared.tap() }
    }
}
