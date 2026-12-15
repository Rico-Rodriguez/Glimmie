import XCTest
@testable import Glimmie

final class BubbleGardenFeedbackTests: XCTestCase {
    func testMovingUsesOneCuePerDragAndNeverConsumesThePop() {
        var cues: [BubbleGardenFeedback.Cue] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let contact = UUID()
        feedback.move(contact: contact)
        time = 1
        feedback.move(contact: contact)
        feedback.move(contact: UUID())
        feedback.pop(id: contact)
        XCTAssertEqual(cues.map(\.kind), [.move, .move, .pop])
    }

    func testRealIDsDoNotReplayAndSeparateEventKindsStayDistinct() {
        var cues: [BubbleGardenFeedback.Cue] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let id = UUID()
        XCTAssertTrue(cues.isEmpty)
        feedback.blow(id: id)
        feedback.pop(id: id)
        time = 2
        feedback.blow(id: id)
        feedback.pop(id: id)
        XCTAssertEqual(cues.map(\.kind), [.blow, .pop])
    }

    func testRateLimitSuppressesRapidContactsWithoutReplayingSuppressedIDs() {
        var cues: [BubbleGardenFeedback.Cue] = []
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
        XCTAssertEqual(cues.map(\.kind), [.blow, .pop, .pop, .blow])
    }

    func testOverhaulCuesEmitDistinctlyWithoutCrossSuppressing() {
        var cues: [BubbleGardenFeedback.Cue] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })
        let shared = UUID()
        feedback.dip(id: shared)
        feedback.dipRelease(id: shared)
        feedback.merge(id: shared)
        feedback.split(id: shared)
        feedback.breeze(id: shared)
        feedback.popSmall(id: shared)
        // Pops of every size share the 0.08s gate.
        time = 0.09
        feedback.popBig(id: shared)
        time = 0.18
        feedback.pondPop(id: shared)
        XCTAssertEqual(
            cues.map(\.kind),
            [.dip, .dipRelease, .merge, .split, .breeze, .popSmall, .popBig, .pondPop]
        )
    }

    func testConsecutivePopsClimbPentatonicLadderWithSharedGateAndRadiusHaptics() {
        var cues: [BubbleGardenFeedback.Cue] = []
        var time: TimeInterval = 0
        let feedback = BubbleGardenFeedback(now: { time }, play: { cues.append($0) })

        feedback.pop(id: UUID(), radiusRatio: 0.7)
        // Inside the shared 0.08s gate: suppressed, and does not advance the ladder.
        time = 0.04
        feedback.popBig(id: UUID(), radiusRatio: 1.4)
        time = 0.09
        feedback.popBig(id: UUID(), radiusRatio: 1.4)
        time = 0.18
        feedback.pondPop(id: UUID(), radiusRatio: 1.0)
        XCTAssertEqual(cues.map(\.pitchStep), [0, 1, 2])
        // Bigger bubble, stronger thump; intensity stays within 0...1.
        XCTAssertLessThan(cues[0].hapticIntensity, cues[1].hapticIntensity)
        XCTAssertTrue(cues.allSatisfy { $0.hapticIntensity > 0 && $0.hapticIntensity <= 1 })

        // Ladder wraps after the top step instead of running away.
        for step in 3...8 {
            time += 0.09
            feedback.pop(id: UUID())
            XCTAssertEqual(cues.last?.pitchStep, step % BubbleGardenFeedback.popLadderSteps)
        }

        // A long pause resets the ladder to the bottom.
        time += BubbleGardenFeedback.popLadderWindow + 0.1
        feedback.pop(id: UUID())
        XCTAssertEqual(cues.last?.pitchStep, 0)
    }
}
