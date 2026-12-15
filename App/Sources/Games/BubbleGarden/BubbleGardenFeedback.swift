import Foundation

/// Room-owned feedback. Invoke on the UI thread only after the simulation has
/// emitted, moved or retired a real bubble; never from an animation frame.
final class BubbleGardenFeedback {
    enum Kind: Hashable {
        case blow, pop, move

        var interval: TimeInterval {
            switch self {
            case .blow: return 0.36
            case .pop: return 0.16
            case .move: return 0.18
            }
        }
    }

    private struct Contact: Equatable {
        let id: UUID
        let kind: Kind
    }

    private var recent: [Contact] = []
    private var last: [Kind: TimeInterval] = [:]
    private let now: () -> TimeInterval
    private let play: (Kind) -> Void

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         play: @escaping (Kind) -> Void = BubbleGardenFeedback.playContact) {
        self.now = now
        self.play = play
    }

    func blow(id: UUID) { emit(.blow, id: id) }
    func move(contact: UUID) { emit(.move, id: contact) }
    func pop(id: UUID) { emit(.pop, id: id) }

    private func emit(_ kind: Kind, id: UUID) {
        let contact = Contact(id: id, kind: kind)
        guard !recent.contains(contact) else { return }
        recent.append(contact)
        if recent.count > 64 { recent.removeFirst() }
        let time = now()
        guard last[kind].map({ time - $0 >= kind.interval }) ?? true else { return }
        last[kind] = time
        play(kind)
    }

    // Native cue bridge; existing players handle app mute and lifecycle.
    private static func playContact(_ kind: Kind) {
        switch kind {
        case .blow:
            BubbleGardenAudio.shared.play(.blow)
            Sound.shared.tap()
        case .move:
            BubbleGardenAudio.shared.play(.move)
            Sound.shared.tap()
        case .pop:
            BubbleGardenAudio.shared.play(.pop)
            Sound.shared.pop()
        }
    }

    static func playPondRipple() {
        BubbleGardenAudio.shared.play(.pondPop)
        Sound.shared.pop()
    }
}
