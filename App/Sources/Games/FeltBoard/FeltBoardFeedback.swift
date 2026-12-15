import Foundation

final class FeltBoardFeedback {
    enum Phase: CaseIterable, Hashable {
        case pick, lift, rub, press, seat, tuck

        var interruptsPlayback: Bool {
            switch self {
            case .press, .seat, .tuck: return true
            case .pick, .lift, .rub: return false
            }
        }

        var hasImpact: Bool {
            switch self {
            case .pick, .press, .seat, .tuck: return true
            case .lift, .rub: return false
            }
        }
    }

    private var active: UUID?
    private var picked = false
    private var lifted = false
    private var swept = false
    private var pressed = false
    private var seated = false
    private var tucked = false
    private let play: (Phase, Float) -> Void

    convenience init(play: @escaping (Phase) -> Void) {
        self.init(playWithSpeed: { phase, _ in play(phase) })
    }

    init(playWithSpeed: @escaping (Phase, Float) -> Void = FeltBoardFeedback.playCue) {
        self.play = playWithSpeed
    }

    func begin(id: UUID) {
        guard active != id else { return }
        active = id
        picked = false
        lifted = false
        swept = false
        pressed = false
        seated = false
        tucked = false
    }

    func pick(id: UUID) {
        guard active == id, !picked, !pressed, !tucked else { return }
        picked = true
        play(.pick, 1.0)
    }

    func lift(id: UUID) {
        guard active == id, !lifted, !pressed, !tucked else { return }
        lifted = true
        play(.lift, 1.0)
    }

    func rub(id: UUID, speed: Float = 0.65) {
        guard active == id, !pressed, !tucked else { return }
        if !swept {
            swept = true
            play(.rub, speed)
            return
        }
        // Ongoing continuous fabric rustle during sustained press-and-smooth strokes
        if speed > 0.08 {
            play(.rub, speed)
        }
    }

    func press(id: UUID) {
        guard active == id, !pressed, !tucked else { return }
        pressed = true
        play(.press, 1.0)
    }

    func seat(id: UUID) {
        guard active == id, !seated, !tucked else { return }
        seated = true
        play(.seat, 1.0)
    }

    func tuck(id: UUID) {
        guard active == id, !tucked else { return }
        tucked = true
        play(.tuck, 1.0)
    }

    func end(id: UUID) {
        guard active == id else { return }
        active = nil
    }

    // Native cue bridge.
    private static func playCue(_ phase: Phase, speed: Float) {
        switch phase {
        case .rub:
            FeltBoardAudio.shared.playSmooth(speed: speed)
        case .pick:
            FeltBoardAudio.shared.play(.pick, volume: 0.30, hapticIntensity: 0.32)
        case .lift:
            FeltBoardAudio.shared.play(.lift, volume: 0.28, hapticIntensity: nil)
        case .press:
            FeltBoardAudio.shared.play(.press, volume: 0.36, hapticIntensity: 0.54)
        case .seat:
            FeltBoardAudio.shared.play(.seat, volume: 0.34, hapticIntensity: 0.48)
        case .tuck:
            FeltBoardAudio.shared.play(.tuck, volume: 0.30, hapticIntensity: 0.34)
        }
    }
}
