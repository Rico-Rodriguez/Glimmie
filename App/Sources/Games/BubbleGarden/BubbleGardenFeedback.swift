import Foundation

/// Room-owned feedback. Invoke on the UI thread only after the simulation has
/// emitted, merged, split, dipped, moved or popped a real bubble; never from an animation frame.
final class BubbleGardenFeedback {
    enum Kind: Hashable {
        case blow, pop, move, dip, dipRelease, breeze, merge, split, popSmall, popBig

        var interval: TimeInterval {
            switch self {
            case .blow: return 0.36
            case .pop: return 0.16
            case .move: return 0.18
            case .dip: return 0.22
            case .dipRelease: return 0.18
            case .breeze: return 0.32
            case .merge: return 0.18
            case .split: return 0.16
            case .popSmall: return 0.11
            case .popBig: return 0.16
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
    func dip(id: UUID) { emit(.dip, id: id) }
    func dipRelease(id: UUID) { emit(.dipRelease, id: id) }
    func breeze(id: UUID) { emit(.breeze, id: id) }
    func merge(id: UUID) { emit(.merge, id: id) }
    func split(id: UUID) { emit(.split, id: id) }
    func popSmall(id: UUID) { emit(.popSmall, id: id) }
    func popBig(id: UUID) { emit(.popBig, id: id) }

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
        case .dip:
            BubbleGardenAudio.shared.play(.dip)
            Sound.shared.tap()
        case .dipRelease:
            BubbleGardenAudio.shared.play(.dipRelease)
            Sound.shared.pop()
        case .blow:
            BubbleGardenAudio.shared.play(.blow)
            Sound.shared.tap()
        case .move:
            BubbleGardenAudio.shared.play(.move)
            Sound.shared.tap()
        case .breeze:
            BubbleGardenAudio.shared.play(.breeze)
            Sound.shared.tap()
        case .merge:
            BubbleGardenAudio.shared.play(.merge)
            Sound.shared.pop()
        case .split:
            BubbleGardenAudio.shared.play(.split)
            Sound.shared.pop()
        case .popSmall:
            BubbleGardenAudio.shared.play(.popSmall)
            Sound.shared.pop()
        case .pop:
            BubbleGardenAudio.shared.play(.pop)
            Sound.shared.pop()
        case .popBig:
            BubbleGardenAudio.shared.play(.popBig)
            Sound.shared.snap()
        }
    }

    static func playPondRipple() {
        BubbleGardenAudio.shared.play(.pondPop)
        Sound.shared.pop()
    }
}
