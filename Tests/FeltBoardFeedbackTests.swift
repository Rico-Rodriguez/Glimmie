import XCTest
@testable import Glimmie

final class FeltBoardFeedbackTests: XCTestCase {
    func testQuickPeelCanReplacePressAndRubDoesNotInterrupt() {
        for phase in [FeltBoardFeedback.Phase.peel, .press] {
            XCTAssertTrue(phase.interruptsPlayback)
            XCTAssertTrue(phase.hasImpact)
        }
        XCTAssertFalse(FeltBoardFeedback.Phase.rub.interruptsPlayback)
        XCTAssertFalse(FeltBoardFeedback.Phase.rub.hasImpact)
    }

    func testPhasesNeedLiveContactAndPressTerminates() {
        var events: [FeltBoardFeedback.Phase] = []
        var now: TimeInterval = 0
        let feedback = FeltBoardFeedback(now: { now }, play: { events.append($0) })
        let id = UUID()
        feedback.begin(id: id)
        feedback.rub(id: id)
        XCTAssertTrue(events.isEmpty)
        feedback.peel(id: id)
        feedback.peel(id: id)
        feedback.rub(id: id)
        feedback.rub(id: id)
        now = 0.5
        feedback.rub(id: id)
        feedback.press(id: id)
        feedback.press(id: id)
        feedback.rub(id: id)
        feedback.end(id: id)
        feedback.peel(id: id)
        XCTAssertEqual(events, [.peel, .rub, .rub, .press])
    }

    func testProceduralClipsAreDistinctQuietAndBounded() {
        let clips = FeltBoardFeedback.Phase.allCases.map(FeltBoardSound.samples)
        XCTAssertEqual(clips.map { $0.count }, [4560, 2880, 2520])
        XCTAssertEqual(Set(clips).count, 3)
        for samples in clips {
            XCTAssertEqual(samples.first, 0)
            XCTAssertEqual(samples.last, 0)
            let peak = samples.map { abs(Int($0)) }.max() ?? 0
            XCTAssertGreaterThan(peak, 50)
            XCTAssertLessThan(peak, 6500)
        }
        let wav = FeltBoardSound.wave(.press)
        XCTAssertEqual(wav.prefix(4), Data("RIFF".utf8))
        XCTAssertEqual(wav.count, 44 + 2 * clips[2].count)
    }
}
