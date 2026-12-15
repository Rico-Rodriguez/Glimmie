import XCTest
@testable import Glimmie

final class BubbleGardenFeedbackTests: XCTestCase {
    func testMovingUsesOneCuePerDragAndNeverConsumesThePop() {
        var cues: [BubbleGardenFeedback.Kind] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let contact = UUID()
        feedback.move(contact: contact)
        time = 1
        feedback.move(contact: contact)
        feedback.move(contact: UUID())
        feedback.pop(id: contact)
        XCTAssertEqual(cues, [.move, .move, .pop])
    }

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

    func testOverhaulCuesEmitDistinctlyWithoutCrossSuppressing() {
        var cues: [BubbleGardenFeedback.Kind] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let shared = UUID()
        feedback.dip(id: shared)
        feedback.dipRelease(id: shared)
        feedback.merge(id: shared)
        feedback.split(id: shared)
        feedback.breeze(id: shared)
        feedback.popSmall(id: shared)
        feedback.popBig(id: shared)
        XCTAssertEqual(cues, [.dip, .dipRelease, .merge, .split, .breeze, .popSmall, .popBig])
    }
}
