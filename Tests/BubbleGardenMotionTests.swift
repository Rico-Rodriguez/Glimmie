import Foundation
import XCTest
@testable import Glimmie

final class BubbleGardenMotionTests: XCTestCase {
    func testMembraneRespondsToLatestPullWithoutChangingTheGestureTarget() {
        var drag = BubbleGardenMotion(start: CGPoint(x: 60, y: 60))
        let bounds = CGRect(x: 0, y: 0, width: 270, height: 180)
        XCTAssertEqual(drag.membrane(reduceMotion: false).axial, 0.94)
        XCTAssertEqual(drag.follow(CGPoint(x: 140, y: 60), in: bounds, radius: 25), CGPoint(x: 140, y: 60))
        let pull = drag.membrane(reduceMotion: false)
        XCTAssertEqual(pull.axial, 1.17, accuracy: 0.0001)
        XCTAssertEqual(pull.across, 0.90, accuracy: 0.0001)
        XCTAssertEqual(pull.angle, 0)
        _ = drag.follow(CGPoint(x: 60, y: 60), in: bounds, radius: 25)
        XCTAssertTrue(drag.didDrag)
        XCTAssertEqual(drag.membrane(reduceMotion: false).axial, 1)
        XCTAssertEqual(drag.membrane(reduceMotion: true).across, 1)
    }

    func testInflationReachesFullSizeWithoutOvershoot() {
        let start = BubbleGardenMotion.inflation(elapsed: 0, reduceMotion: false)
        let mid = BubbleGardenMotion.inflation(elapsed: 0.11, reduceMotion: false)
        XCTAssertEqual(start, 0.62, accuracy: 0.0001)
        XCTAssertGreaterThan(mid, start)
        XCTAssertLessThan(mid, 1)
        XCTAssertEqual(BubbleGardenMotion.inflation(elapsed: 0.22, reduceMotion: false), 1)
        XCTAssertEqual(BubbleGardenMotion.inflation(elapsed: .infinity, reduceMotion: false), 1)
        XCTAssertEqual(BubbleGardenMotion.inflation(elapsed: 0, reduceMotion: true), 1)
    }

    func testEdgeDragDoesNotSignalMovementUntilBubbleActuallyMoves() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 100)
        let start = CGPoint(x: 20, y: 50)
        var motion = BubbleGardenMotion(start: start, grabbedCenter: start)
        XCTAssertEqual(motion.follow(CGPoint(x: -15, y: 50), in: bounds, radius: 20), start)
        XCTAssertTrue(motion.didDrag)
        XCTAssertFalse(motion.didMove)
        _ = motion.follow(CGPoint(x: 50, y: 50), in: bounds, radius: 20)
        XCTAssertTrue(motion.didMove)
        _ = motion.follow(start, in: bounds, radius: 20)
        XCTAssertTrue(motion.didMove)
    }

    func testSmallTapAndReturningDragStayDistinct() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 120)
        let start = CGPoint(x: 80, y: 63)
        var touch = BubbleGardenMotion(start: start, grabbedCenter: CGPoint(x: 90, y: 63))
        XCTAssertEqual(touch.follow(CGPoint(x: 88, y: 63), in: bounds, radius: 24), CGPoint(x: 98, y: 63))
        XCTAssertFalse(touch.didDrag)
        XCTAssertEqual(touch.follow(CGPoint(x: 200, y: 63), in: bounds, radius: 24), CGPoint(x: 176, y: 63))
        XCTAssertEqual(touch.follow(start, in: bounds, radius: 24), CGPoint(x: 90, y: 63))
        XCTAssertTrue(touch.didDrag)
        XCTAssertNil(touch.follow(CGPoint(x: CGFloat.nan, y: 63), in: bounds, radius: 24))
    }

    func testWobbleSettlesAndMotionReductionIsStatic() {
        XCTAssertEqual(BubbleGardenMotion.pose(elapsed: 2, reduceMotion: false).angleDegrees, 0)
        XCTAssertEqual(BubbleGardenMotion.pose(elapsed: 0.2, reduceMotion: true).glossOffset, .zero)
        XCTAssertEqual(BubbleGardenMotion.popScale(elapsed: 0.2, reduceMotion: true), 1)
        XCTAssertEqual(BubbleGardenMotion.popScale(elapsed: 0.33, reduceMotion: true), 0)
        XCTAssertEqual(BubbleGardenMotion.popScale(elapsed: .nan, reduceMotion: false), 0)
    }
}
