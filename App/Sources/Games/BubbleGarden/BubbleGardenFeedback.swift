import Foundation

/// Room-owned feedback. Invoke on the UI thread only after the simulation has
/// emitted, merged, split, dipped, moved or popped a real bubble; never from an animation frame.
final class BubbleGardenFeedback {
    enum Kind: Hashable {
        case blow, pop, move, dip, dipRelease, breeze, merge, split, popSmall, popBig, pondPop

        var isPop: Bool {
            switch self {
            case .pop, .popSmall, .popBig, .pondPop: return true
            default: return false
            }
        }

        var interval: TimeInterval {
            switch self {
            case .blow: return 0.36
            // All pops share one short gate so rapid popping stays musical
            // and felt, without stacking into noise.
            case .pop, .popSmall, .popBig, .pondPop: return 0.08
            case .move: return 0.18
            case .dip: return 0.22
            case .dipRelease: return 0.18
            case .breeze: return 0.32
            case .merge: return 0.18
            case .split: return 0.16
            }
        }
    }

    /// One emitted cue. Pops carry their pentatonic ladder step and a
    /// radius-scaled haptic intensity; other cues carry zeroes.
    struct Cue: Equatable {
        let kind: Kind
        let pitchStep: Int
        let hapticIntensity: Double
    }

    /// Pops within this window keep climbing the pentatonic ladder; a longer
    /// pause starts again at the bottom.
    static let popLadderWindow: TimeInterval = 1.6
    static let popLadderSteps = 8

    private struct Contact: Equatable {
        let id: UUID
        let kind: Kind
    }

    private var recent: [Contact] = []
    private var last: [Kind: TimeInterval] = [:]
    private var lastPopAt: TimeInterval?
    private var popLadderStep = 0
    private let now: () -> TimeInterval
    private let play: (Cue) -> Void

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         play: @escaping (Cue) -> Void = BubbleGardenFeedback.playContact) {
        self.now = now
        self.play = play
    }

    func blow(id: UUID) { emit(.blow, id: id) }
    func move(contact: UUID) { emit(.move, id: contact) }
    func dip(id: UUID) { emit(.dip, id: id) }
    func dipRelease(id: UUID) { emit(.dipRelease, id: id) }
    func breeze(id: UUID) { emit(.breeze, id: id) }
    func merge(id: UUID) { emit(.merge, id: id) }
    func split(id: UUID) { emit(.split, id: id) }

    /// `radiusRatio` is the popped bubble's radius over the stage base radius:
    /// bigger bubbles land with a stronger thump.
    func pop(id: UUID, radiusRatio: CGFloat = 1) { emitPop(.pop, id: id, radiusRatio: radiusRatio) }
    func popSmall(id: UUID, radiusRatio: CGFloat = 0.7) { emitPop(.popSmall, id: id, radiusRatio: radiusRatio) }
    func popBig(id: UUID, radiusRatio: CGFloat = 1.4) { emitPop(.popBig, id: id, radiusRatio: radiusRatio) }
    func pondPop(id: UUID, radiusRatio: CGFloat = 1) { emitPop(.pondPop, id: id, radiusRatio: radiusRatio) }

    /// A pop revealed a creature and the discovery was saved: soft sparkle
    /// on top of the pop, so finds feel distinct from empty pops.
    func sparkle() { BubbleGardenAudio.shared.playSparkle() }

    static func hapticIntensity(radiusRatio: CGFloat) -> Double {
        guard radiusRatio.isFinite else { return 0.7 }
        return min(1.0, max(0.35, 0.30 + 0.50 * Double(radiusRatio)))
    }

    private func emit(_ kind: Kind, id: UUID) {
        let contact = Contact(id: id, kind: kind)
        guard !recent.contains(contact) else { return }
        recent.append(contact)
        if recent.count > 64 { recent.removeFirst() }
        let time = now()
        guard last[kind].map({ time - $0 >= kind.interval }) ?? true else { return }
        last[kind] = time
        play(Cue(kind: kind, pitchStep: 0, hapticIntensity: 0))
    }

    private func emitPop(_ kind: Kind, id: UUID, radiusRatio: CGFloat) {
        let contact = Contact(id: id, kind: kind)
        guard !recent.contains(contact) else { return }
        recent.append(contact)
        if recent.count > 64 { recent.removeFirst() }
        let time = now()
        // One shared gate across every pop size and the pond: a suppressed
        // pop neither sounds nor advances the ladder.
        if let lastPopAt, time - lastPopAt < kind.interval { return }
        if let lastPopAt, time - lastPopAt <= Self.popLadderWindow {
            popLadderStep = (popLadderStep + 1) % Self.popLadderSteps
        } else {
            popLadderStep = 0
        }
        lastPopAt = time
        play(Cue(
            kind: kind,
            pitchStep: popLadderStep,
            hapticIntensity: Self.hapticIntensity(radiusRatio: radiusRatio)
        ))
    }

    // Native cue bridge; existing players handle app mute and lifecycle.
    private static func playContact(_ cue: Cue) {
        switch cue.kind {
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
            BubbleGardenAudio.shared.play(.popSmall, pitchStep: cue.pitchStep)
            BubbleGardenHaptics.pop(intensity: cue.hapticIntensity)
        case .pop:
            BubbleGardenAudio.shared.play(.pop, pitchStep: cue.pitchStep)
            BubbleGardenHaptics.pop(intensity: cue.hapticIntensity)
        case .popBig:
            BubbleGardenAudio.shared.play(.popBig, pitchStep: cue.pitchStep)
            BubbleGardenHaptics.pop(intensity: cue.hapticIntensity)
        case .pondPop:
            BubbleGardenAudio.shared.play(.pondPop, pitchStep: cue.pitchStep)
            BubbleGardenHaptics.pop(intensity: cue.hapticIntensity)
        }
    }
}
