import XCTest
@testable import Glimmie

final class PuffyStickerFeedbackTests: XCTestCase {
    func testSeparatedVisibleReleaseMayHaveOneLightImpactWithoutRepeating() {
        var releaseImpacts = 0
        let feedback = PuffyStickerFeedback(stickyImpact: { releaseImpacts += 1 }, play: { _ in })
        let direct = UUID()
        feedback.begin(id: direct)
        XCTAssertTrue(feedback.emit(.lift, for: direct))
        XCTAssertTrue(feedback.emit(.stickyRelease, for: direct))
        XCTAssertTrue(feedback.emit(.press, for: direct))
        XCTAssertEqual(releaseImpacts, 0)

        let visiblySeparated = UUID()
        feedback.begin(id: visiblySeparated)
        XCTAssertTrue(feedback.emit(.lift, for: visiblySeparated))
        XCTAssertTrue(feedback.emit(.stickyRelease, for: visiblySeparated, separateImpact: true))
        XCTAssertFalse(feedback.emit(.stickyRelease, for: visiblySeparated, separateImpact: true))
        XCTAssertTrue(feedback.emit(.press, for: visiblySeparated))
        XCTAssertEqual(releaseImpacts, 1)
    }

    func testOnlySeatingProducesAHapticInAThreeCueGesture() {
        XCTAssertEqual(PuffyStickerFeedback.Phase.allCases.filter { $0.hasImpact }, [.press])
    }

    func testContactPhasesAreOrderedAndNeverReplayPerGesture() {
        var heard: [PuffyStickerFeedback.Phase] = []
        let feedback = PuffyStickerFeedback { heard.append($0) }
        let id = UUID()
        feedback.begin(id: id)
        XCTAssertTrue(heard.isEmpty)
        XCTAssertFalse(feedback.emit(.stickyRelease, for: id))
        XCTAssertTrue(feedback.emit(.lift, for: id))
        feedback.begin(id: id)
        XCTAssertFalse(feedback.emit(.lift, for: id))
        XCTAssertTrue(feedback.emit(.stickyRelease, for: id))
        XCTAssertTrue(feedback.emit(.press, for: id))
        XCTAssertFalse(feedback.emit(.return, for: id))
        XCTAssertEqual(heard, [.lift, .stickyRelease, .press])
    }

    func testReturnButtonCanPlayOnceWithoutADrag() {
        var heard: [PuffyStickerFeedback.Phase] = []
        let feedback = PuffyStickerFeedback { heard.append($0) }
        let id = UUID()
        feedback.begin(id: id)
        XCTAssertTrue(feedback.emit(.return, for: id))
        XCTAssertFalse(feedback.emit(.return, for: id))
        XCTAssertEqual(heard, [.return])
    }

    func testCancelledAndStaleCallbacksStayQuiet() {
        var heard: [PuffyStickerFeedback.Phase] = []
        let feedback = PuffyStickerFeedback { heard.append($0) }
        let cancelled = UUID()
        feedback.begin(id: cancelled)
        feedback.end(id: cancelled)
        XCTAssertFalse(feedback.emit(.lift, for: cancelled))
        let current = UUID()
        feedback.begin(id: current)
        feedback.end(id: cancelled)
        XCTAssertTrue(feedback.emit(.lift, for: current))
        XCTAssertTrue(feedback.emit(.return, for: current))
        XCTAssertFalse(feedback.emit(.return, for: current))
        XCTAssertEqual(heard, [.lift, .return])
    }
}
