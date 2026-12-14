import Foundation
import XCTest
@testable import Glimmie

final class FeltBoardMotionTests: XCTestCase {
    func testNapFollowsRubDirectionAndKeepsSmallPressNeutral() {
        let start = CGPoint(x: 24, y: 24)
        XCTAssertEqual(FeltBoardMotion.napAngle(from: start, to: CGPoint(x: 25, y: 27)), 0)
        XCTAssertEqual(FeltBoardMotion.napAngle(from: start, to: CGPoint(x: 40, y: 40)), .pi / 4, accuracy: 0.0001)
        XCTAssertEqual(FeltBoardMotion.napAngle(from: start, to: CGPoint(x: 24, y: 14)), -.pi / 2, accuracy: 0.0001)
        XCTAssertEqual(FeltBoardMotion.napAngle(from: start, to: CGPoint(x: CGFloat.infinity, y: 24)), 0)
    }
    func testNapFeedbackFollowsOffCenterGripAndStaysOnThePiece() throws {
        let center = CGPoint(x: 212, y: 118)
        let point = try XCTUnwrap(FeltBoardMotion.napPoint(finger: CGPoint(x: 224, y: 110), center: center, side: 80))
        XCTAssertEqual(point.x, 0.65, accuracy: 0.001)
        XCTAssertEqual(point.y, 0.40, accuracy: 0.001)
        XCTAssertNil(FeltBoardMotion.napPoint(finger: CGPoint(x: 250, y: 118), center: center, side: 80))
        XCTAssertNil(FeltBoardMotion.napPoint(finger: CGPoint(x: CGFloat.nan, y: 118), center: center, side: 80))
        XCTAssertNil(FeltBoardMotion.napPoint(finger: center, center: center, side: 0))
    }
    func testGripTracksCurrentTouchAndReturningDragDoesNotBecomeTap() {
        let board = CGRect(x: 0, y: 0, width: 160, height: 100)
        let initial = CGPoint(x: 40, y: 40)
        var grip = FeltBoardMotion(contact: initial, center: CGPoint(x: 50, y: 45))
        XCTAssertEqual(grip.follow(CGPoint(x: 45, y: 40), in: board, radius: 20), CGPoint(x: 55, y: 45))
        XCTAssertFalse(grip.didDrag)
        XCTAssertEqual(grip.follow(CGPoint(x: 159, y: 92), in: board, radius: 20), CGPoint(x: 140, y: 80))
        XCTAssertEqual(grip.follow(initial, in: board, radius: 20), CGPoint(x: 50, y: 45))
        XCTAssertTrue(grip.didDrag)
        XCTAssertNil(grip.follow(CGPoint(x: CGFloat.nan, y: 0), in: board, radius: 20))
    }

    func testSeatingIsBoundedAndReduceMotionIsStill() {
        XCTAssertLessThan(FeltBoardMotion.settle(elapsed: 0, reduceMotion: false).height, 1)
        XCTAssertEqual(FeltBoardMotion.settle(elapsed: 0, reduceMotion: true), CGSize(width: 1, height: 1))
        XCTAssertEqual(FeltBoardMotion.settle(elapsed: 0.24, reduceMotion: false), CGSize(width: 1, height: 1))
    }
}
