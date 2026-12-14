import XCTest
@testable import Glimmie

final class BubbleGardenFeedbackTests: XCTestCase {
    func testRealIDsDoNotReplayAndSeparateEventKindsStayDistinct() {
        var cues: [BubbleGardenFeedback.Kind] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let id = UUID()
        XCTAssertTrue(cues.isEmpty)
        feedback.blow(id: id)
        feedback.pop(id: id)
        time = 2
        feedback.blow(id: id)
        feedback.pop(id: id)
        XCTAssertEqual(cues, [.blow, .pop])
    }

    func testRateLimitSuppressesRapidContactsWithoutReplayingSuppressedIDs() {
        var cues: [BubbleGardenFeedback.Kind] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let suppressed = UUID()
        feedback.blow(id: UUID())
        feedback.pop(id: UUID())
        time = 0.01
        feedback.pop(id: suppressed)
        feedback.blow(id: UUID())
        time = 0.2
        feedback.pop(id: suppressed)
        feedback.pop(id: UUID())
        time = 0.4
        feedback.blow(id: UUID())
        XCTAssertEqual(cues, [.blow, .pop, .pop, .blow])
    }
}
