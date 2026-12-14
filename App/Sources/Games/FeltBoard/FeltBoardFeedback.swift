import Foundation

final class FeltBoardFeedback {
    enum Phase: CaseIterable, Hashable {
        case rub, press
        var interruptsPlayback: Bool { self == .press }
        var hasImpact: Bool { self == .press }
    }

    private var active: UUID?
    private var swept = false
    private var pressed = false
    private let play: (Phase) -> Void

    init(play: @escaping (Phase) -> Void = FeltBoardFeedback.playCue) {
        self.play = play
    }

    func begin(id: UUID) {
        guard active != id else { return }
        active = id
        swept = false
        pressed = false
    }

    func rub(id: UUID) {
        guard active == id, !swept, !pressed else { return }
        swept = true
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
