import XCTest
@testable import Glimmie

final class BubbleGardenSoundTests: XCTestCase {
    func testPopLadderIsRisingPentatonic() {
        let ladder = BubbleGardenSound.pentatonicLadder
        XCTAssertEqual(ladder.count, BubbleGardenFeedback.popLadderSteps)
        for i in 1..<ladder.count {
            XCTAssertGreaterThan(ladder[i], ladder[i - 1])
        }
        XCTAssertEqual(BubbleGardenSound.popFrequency(pitchStep: 0), ladder.first)
        XCTAssertEqual(BubbleGardenSound.popFrequency(pitchStep: 99), ladder.last)
        XCTAssertEqual(BubbleGardenSound.popFrequency(pitchStep: -3), ladder.first)
    }

    func testPopsAreLoudWithStrongTransientAndNoClipping() {
        for cue in [BubbleGardenSound.Cue.popSmall, .pop, .popBig, .pondPop] {
            for step in 0..<BubbleGardenSound.pentatonicLadder.count {
                let samples = BubbleGardenSound.samples(cue, pitchStep: step)
                let peak = samples.map { abs(Double($0)) / Double(Int16.max) }.max() ?? 0
                XCTAssertGreaterThan(peak, 0.30, "\(cue) step \(step) too quiet")
                XCTAssertLessThan(peak, 0.95, "\(cue) step \(step) clips")
                // The felt transient lands in the first 10ms, not after a fade.
                let headCount = BubbleGardenSound.rate / 100
                let headPeak = samples.prefix(headCount)
                    .map { abs(Double($0)) / Double(Int16.max) }.max() ?? 0
                XCTAssertGreaterThan(headPeak, 0.20, "\(cue) step \(step) transient too soft")
            }
        }
    }

    func testBundledPopClipsCycleVariantsAcrossTheLadder() {
        let names = (0..<8).map { BubbleGardenSound.popClipName(pitchStep: $0) }
        XCTAssertEqual(names, [
            "bubble_pop_0", "bubble_pop_1", "bubble_pop_2", "bubble_pop_3",
            "bubble_pop_4", "bubble_pop_0", "bubble_pop_1", "bubble_pop_2",
        ])
        XCTAssertEqual(BubbleGardenSound.popClipVariant(pitchStep: -1), 1)
    }

    func testOnlyAirPopsUseBundledClipsPondKeepsSynthPlop() {
        XCTAssertTrue(BubbleGardenSound.usesBundledPopClip(.popSmall))
        XCTAssertTrue(BubbleGardenSound.usesBundledPopClip(.pop))
        XCTAssertTrue(BubbleGardenSound.usesBundledPopClip(.popBig))
        XCTAssertFalse(BubbleGardenSound.usesBundledPopClip(.pondPop))
        XCTAssertFalse(BubbleGardenSound.usesBundledPopClip(.blow))
    }

    func testPopClipRatesAreSizeOrderedAndLadderLifted() {
        XCTAssertGreaterThan(
            BubbleGardenSound.popClipRate(.popSmall, pitchStep: 0),
            BubbleGardenSound.popClipRate(.pop, pitchStep: 0))
        XCTAssertGreaterThan(
            BubbleGardenSound.popClipRate(.pop, pitchStep: 0),
            BubbleGardenSound.popClipRate(.popBig, pitchStep: 0))
        XCTAssertGreaterThan(
            BubbleGardenSound.popClipRate(.pop, pitchStep: 6),
            BubbleGardenSound.popClipRate(.pop, pitchStep: 1))
    }

    func testPitchStepChangesPopSamplesButNotOtherCues() {
        XCTAssertNotEqual(
            BubbleGardenSound.samples(.pop, pitchStep: 0),
            BubbleGardenSound.samples(.pop, pitchStep: 3)
        )
        XCTAssertEqual(
            BubbleGardenSound.samples(.blow, pitchStep: 0),
            BubbleGardenSound.samples(.blow, pitchStep: 3)
        )
    }
}
