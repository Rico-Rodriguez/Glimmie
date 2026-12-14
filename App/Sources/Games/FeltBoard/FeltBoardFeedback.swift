import Foundation

final class FeltBoardFeedback {
    enum Phase: CaseIterable, Hashable {
        case peel, rub, press

        // A new contact can replace the tail of the previous one. A sustained
        // rub must never cut short the initial peel or the final press.
        var interruptsPlayback: Bool { self != .rub }
        var hasImpact: Bool { self != .rub }
    }

    private var active: UUID?
    private var peeled = false
    private var pressed = false
    private var lastRub: TimeInterval?
    private let now: () -> TimeInterval
    private let play: (Phase) -> Void

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         play: @escaping (Phase) -> Void = FeltBoardFeedback.playCue) {
        self.now = now
        self.play = play
    }

    func begin(id: UUID) {
        guard active != id else { return }
        active = id
        peeled = false
        pressed = false
    }

    func peel(id: UUID) {
        guard active == id, !peeled, !pressed else { return }
        peeled = true
        play(.peel)
    }

    func rub(id: UUID) {
        guard active == id, peeled, !pressed else { return }
        let time = now()
        guard lastRub.map({ time - $0 >= 0.45 }) ?? true else { return }
        lastRub = time
        play(.rub)
    }

    func press(id: UUID) {
        guard active == id, !pressed else { return }
        pressed = true
        play(.press)
    }

    func end(id: UUID) {
        guard active == id else { return }
        active = nil
    }

    // Native cue bridge.
    private static func playCue(_ phase: Phase) {
        FeltBoardAudio.shared.play(phase)
        if phase.hasImpact { Sound.shared.tap() }
    }
}
