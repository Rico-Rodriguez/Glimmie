import Foundation
import XCTest
@testable import Glimmie

final class BubbleGardenMotionTests: XCTestCase {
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
