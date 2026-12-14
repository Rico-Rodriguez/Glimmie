import Foundation

/// One feedback instance per board. The gesture owner dispatches only physical
/// contact transitions, never draw updates. All calls occur on the UI thread.
final class PuffyStickerFeedback {
    enum Phase: Equatable {
        case lift, stickyRelease, press, `return`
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

    // A quiet mix of existing warm sounds. Sound owns both mute and haptic
    // preferences. Feedback is independent of whether animation is reduced.
    private static func playContact(_ phase: Phase) {
        let sound = Sound.shared
        switch phase {
        case .lift: sound.play(.tap, volume: 0.14); sound.tap()
        case .stickyRelease: sound.play(.pop, volume: 0.18); sound.pop()
        case .press: sound.play(.tap, volume: 0.23); sound.tap()
        case .return: sound.play(.whoosh, volume: 0.11); sound.tap()
        }
    }
}
