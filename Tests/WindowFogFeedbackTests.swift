import XCTest
@testable import Glimmie

final class WindowFogFeedbackTests: XCTestCase {
    func testNoCueBeforeClearingOrFromStaleStroke() {
        var log: [WindowFogFeedback.Cue] = []
        let feedback = WindowFogFeedback(now: { 0 }, play: { log.append($0) })
        let past = UUID()
        feedback.begin(id: past)
        feedback.drip(id: past)
        feedback.end(id: past)
        let next = UUID()
        feedback.begin(id: next)
        feedback.contact(id: past)
        feedback.end(id: past)
        XCTAssertTrue(log.isEmpty)
        feedback.contact(id: next)
        XCTAssertEqual(log, [.firstClear, .wipe])
    }

    func testWipesAreRateLimitedAndBeadDoesNotLayerOrRepeat() {
        var log: [WindowFogFeedback.Cue] = []
        var time: TimeInterval = 0
        let feedback = WindowFogFeedback(now: { time }, play: { log.append($0) })
        let id = UUID()
        feedback.begin(id: id)
        feedback.contact(id: id)
        time = 0.1
        feedback.contact(id: id)
        time = 0.6
        feedback.contact(id: id)
        time = 1
        feedback.drip(id: id)
        feedback.drip(id: id)
        feedback.end(id: id)
        let quick = UUID()
        feedback.begin(id: quick)
        feedback.contact(id: quick)
        feedback.drip(id: quick)
        XCTAssertEqual(log, [.firstClear, .wipe, .wipe, .drip, .firstClear, .dab])
    }
}
