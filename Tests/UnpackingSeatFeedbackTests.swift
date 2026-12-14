import XCTest
@testable import Glimmie

final class UnpackingSeatFeedbackTests: XCTestCase {
    func testSeatContactVariesByMaterialWithoutLoudEscalation() {
        let cloth = UnpackingSeatFeedback.contact(.cloth, combo: 0)
        let hard = UnpackingSeatFeedback.contact(.hard, combo: .max)
        XCTAssertTrue(cloth.soft)
        XCTAssertFalse(hard.soft)
        XCTAssertLessThan(cloth.impulse, hard.impulse)
        XCTAssertLessThan(hard.volume, 0.55)
        XCTAssertLessThanOrEqual(hard.glints, 4)
        XCTAssertEqual(hard.rate, UnpackingSeatFeedback.contact(.hard, combo: 4).rate)
    }

    func testContactSquashesWithoutLiftingFoot() {
        let pose = UnpackingSeatFeedback.pose(squash: -0.18, lift: 0, footY: 36, reduceMotion: false)
        XCTAssertGreaterThan(pose.scale.width, 1)
        XCTAssertLessThan(pose.scale.height, 1)
        XCTAssertEqual(36 * pose.scale.height + pose.offsetY, 36, accuracy: 0.0001)
    }

    func testReduceMotionAndCancelledOrInvalidFramesDrawAtRest() {
        let reduced = UnpackingSeatFeedback.pose(squash: -0.32, lift: 1, footY: 40, reduceMotion: true)
        XCTAssertEqual(reduced.scale.width, 1)
        XCTAssertEqual(reduced.scale.height, 1)
        XCTAssertEqual(reduced.offsetY, 0)
        let invalid = UnpackingSeatFeedback.pose(squash: .nan, lift: .infinity, footY: .nan, reduceMotion: false)
        XCTAssertEqual(invalid.scale.width, 1)
        XCTAssertEqual(invalid.scale.height, 1)
        XCTAssertEqual(invalid.offsetY, 0)
    }
}
