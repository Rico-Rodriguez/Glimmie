import XCTest
@testable import Glimmie

final class FeltBoardFeedbackTests: XCTestCase {
    func testPressAndSweepAreEachOncePerLiveContact() {
        var events: [FeltBoardFeedback.Phase] = []
        let feedback = FeltBoardFeedback(play: { events.append($0) })
        let id = UUID()
        let wrong = UUID()
        feedback.begin(id: id)
        feedback.rub(id: wrong)
        feedback.rub(id: id)
        feedback.begin(id: id)
        feedback.rub(id: id)
        feedback.press(id: id)
        feedback.press(id: id)
        feedback.rub(id: id)
        feedback.end(id: id)
        feedback.press(id: id)
        XCTAssertEqual(events, [.rub, .press])
        XCTAssertTrue(FeltBoardFeedback.Phase.press.hasImpact)
        XCTAssertFalse(FeltBoardFeedback.Phase.rub.hasImpact)
        XCTAssertFalse(FeltBoardFeedback.Phase.rub.interruptsPlayback)
    }

    func testProceduralClipsAreDistinctQuietAndBounded() {
        let clips = FeltBoardFeedback.Phase.allCases.map(FeltBoardSound.samples)
        XCTAssertEqual(clips.map { $0.count }, [3360, 2280])
        XCTAssertEqual(Set(clips).count, 2)
        for samples in clips {
            XCTAssertEqual(samples.first, 0)
            XCTAssertEqual(samples.last, 0)
            let peak = samples.map { abs(Int($0)) }.max() ?? 0
            XCTAssertGreaterThan(peak, 50)
            XCTAssertLessThan(peak, 6500)
        }
        let wav = FeltBoardSound.wave(.press)
        XCTAssertEqual(wav.prefix(4), Data("RIFF".utf8))
        XCTAssertEqual(wav.count, 44 + 2 * clips[1].count)
    }
}
