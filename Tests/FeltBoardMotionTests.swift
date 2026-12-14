import Foundation
import XCTest
@testable import Glimmie

final class FeltBoardMotionTests: XCTestCase {
    func testGripTracksCurrentTouchAndReturningDragDoesNotBecomeTap() {
        let board = CGRect(x: 0, y: 0, width: 160, height: 100)
        let initial = CGPoint(x: 40, y: 40)
        var grip = FeltBoardMotion(contact: initial, center: CGPoint(x: 50, y: 45))
        XCTAssertEqual(grip.follow(CGPoint(x: 45, y: 40), in: board, radius: 20), CGPoint(x: 55, y: 45))
        XCTAssertFalse(grip.didDrag)
        XCTAssertEqual(grip.follow(CGPoint(x: 159, y: 92), in: board, radius: 20), CGPoint(x: 140, y: 80))
        XCTAssertEqual(grip.liftProgress, 1)
        XCTAssertEqual(grip.follow(initial, in: board, radius: 20), CGPoint(x: 50, y: 45))
        XCTAssertTrue(grip.didDrag)
        XCTAssertNil(grip.follow(CGPoint(x: CGFloat.nan, y: 0), in: board, radius: 20))
    }

    func testFlexAndSeatingAreBoundedAndReduceMotionIsStill() {
        let flex = FeltBoardMotion.flex(progress: 0.5, reduceMotion: false)
        XCTAssertEqual(flex.crease, 1)
        XCTAssertEqual(flex.angleDegrees, -5)
        XCTAssertEqual(FeltBoardMotion.flex(progress: 0.5, reduceMotion: true).crease, 0)
        XCTAssertLessThan(FeltBoardMotion.settle(elapsed: 0, reduceMotion: false).height, 1)
        XCTAssertEqual(FeltBoardMotion.settle(elapsed: 0, reduceMotion: true), CGSize(width: 1, height: 1))
        XCTAssertEqual(FeltBoardMotion.settle(elapsed: 0.24, reduceMotion: false), CGSize(width: 1, height: 1))
    }
}
