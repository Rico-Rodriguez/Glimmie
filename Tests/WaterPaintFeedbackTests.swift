import XCTest
@testable import Glimmie

final class WaterPaintFeedbackTests: XCTestCase {
    func testOnlyActualContactAndCompletionProduceFeedback() {
        var cues: [WaterPaintFeedback.Cue] = []
        var now: TimeInterval = 0
        let feedback = WaterPaintFeedback(now: { now }, play: { cues.append($0) })
        let stroke = UUID()
        feedback.begin(id: stroke)
        feedback.complete(id: stroke)
        XCTAssertTrue(cues.isEmpty)
        feedback.contact(id: stroke)
        feedback.begin(id: stroke)
        now = 0.1
        feedback.contact(id: stroke)
        now = 0.6
        feedback.contact(id: stroke)
        feedback.complete(id: stroke)
        feedback.complete(id: stroke)
        feedback.contact(id: stroke)
        XCTAssertEqual(cues, [.wetContact, .waterSwish, .waterSwish, .revealComplete])
    }

    func testThrottleSurvivesAQuickNewStrokeAndRejectsAbandonedInput() {
        var cues: [WaterPaintFeedback.Cue] = []
        let feedback = WaterPaintFeedback(now: { 1 }, play: { cues.append($0) })
        let first = UUID()
        let next = UUID()
        feedback.begin(id: first)
        feedback.contact(id: first)
        feedback.end(id: first)
        feedback.begin(id: next)
        feedback.complete(id: first)
        feedback.contact(id: first)
        feedback.end(id: first)
        feedback.contact(id: next)
        XCTAssertEqual(cues, [.wetContact, .waterSwish, .wetContact, .dab])
    }
}
