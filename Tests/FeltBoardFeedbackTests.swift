import XCTest
@testable import Glimmie

final class FeltBoardFeedbackTests: XCTestCase {
    func testFabricPhasesObeyPerContactOwnershipAndDistinctRules() {
        var events: [FeltBoardFeedback.Phase] = []
        let feedback = FeltBoardFeedback(play: { events.append($0) })
        let id = UUID()
        let wrong = UUID()

        feedback.begin(id: id)
        feedback.pick(id: wrong)
        feedback.pick(id: id)
        feedback.pick(id: id)
        feedback.rub(id: wrong)
        feedback.rub(id: id)
        feedback.rub(id: id)
        feedback.lift(id: id)
        feedback.lift(id: id)
        feedback.seat(id: id)
        feedback.seat(id: id)
        feedback.press(id: id)
        feedback.press(id: id)
        feedback.tuck(id: id)
        feedback.tuck(id: id)
        feedback.end(id: id)
        feedback.press(id: id)

        XCTAssertEqual(events, [.pick, .rub, .rub, .lift, .seat, .press, .tuck])
        XCTAssertTrue(FeltBoardFeedback.Phase.pick.hasImpact)
        XCTAssertTrue(FeltBoardFeedback.Phase.press.hasImpact)
        XCTAssertTrue(FeltBoardFeedback.Phase.seat.hasImpact)
        XCTAssertTrue(FeltBoardFeedback.Phase.tuck.hasImpact)
        XCTAssertFalse(FeltBoardFeedback.Phase.lift.hasImpact)
        XCTAssertFalse(FeltBoardFeedback.Phase.rub.hasImpact)
        XCTAssertFalse(FeltBoardFeedback.Phase.pick.interruptsPlayback)
        XCTAssertFalse(FeltBoardFeedback.Phase.lift.interruptsPlayback)
        XCTAssertFalse(FeltBoardFeedback.Phase.rub.interruptsPlayback)
        XCTAssertTrue(FeltBoardFeedback.Phase.press.interruptsPlayback)
        XCTAssertTrue(FeltBoardFeedback.Phase.seat.interruptsPlayback)
        XCTAssertTrue(FeltBoardFeedback.Phase.tuck.interruptsPlayback)
    }

    func testProceduralClipsAreDistinctQuietAndBounded() {
        let clips = FeltBoardFeedback.Phase.allCases.map(FeltBoardSound.samples)
        XCTAssertEqual(clips.count, 6)
        XCTAssertEqual(Set(clips).count, 6)
        for samples in clips {
            XCTAssertGreaterThan(samples.count, 2000)
            XCTAssertEqual(samples.first, 0)
            XCTAssertEqual(samples.last, 0)
            let peak = samples.map { abs(Int($0)) }.max() ?? 0
            XCTAssertGreaterThan(peak, 50)
            XCTAssertLessThan(peak, 6500)
        }
        let wav = FeltBoardSound.wave(.press)
        XCTAssertEqual(wav.prefix(4), Data("RIFF".utf8))
        let pressCount = FeltBoardSound.samples(.press).count
        XCTAssertEqual(wav.count, 44 + 2 * pressCount)
    }

    func testBundledWoolFoleyURLsExistForAllSixPhases() {
        for sfx in FeltBoardSFX.allCases {
            XCTAssertNotNil(FeltBoardSFX.url(for: sfx), sfx.rawValue)
        }
    }
}
