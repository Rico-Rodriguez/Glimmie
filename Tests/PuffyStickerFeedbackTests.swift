import XCTest
@testable import Glimmie

final class PuffyStickerFeedbackTests: XCTestCase {
    func testOnlyPhysicalPeelReleaseAndStickHaveImpacts() {
        XCTAssertEqual(PuffyStickerFeedback.Phase.allCases.filter { $0.hasImpact },
                       [.lift, .stickyRelease, .press])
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
