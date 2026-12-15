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

    func testClothDrapeStaysFaceUpWithStrictlyPositiveStripScalesAndMatteShade() {
        var drape = FeltClothDrape()
        for _ in 0..<10 {
            drape.step(velocity: CGSize(width: 520, height: -40), lifted: true, dt: 0.02, reduceMotion: false)
        }
        XCTAssertGreaterThan(abs(drape.swingAngle), 1.0)
        XCTAssertGreaterThan(drape.bendY, 0.01)
        XCTAssertGreaterThan(abs(drape.bendX), 0.01)

        // Face-up fabric drape NEVER inverts or curls over (strictly positive scales, matte shade <= 0)
        let strips = drape.strips(count: 12)
        XCTAssertEqual(strips.count, 12)
        for strip in strips {
            XCTAssertGreaterThan(strip.scaleX, 0.80)
            XCTAssertEqual(strip.scaleY, 1.0)
            XCTAssertLessThanOrEqual(strip.shade, 0)
        }

        // Relaxes cleanly when released
        for _ in 0..<45 {
            drape.step(velocity: .zero, lifted: false, dt: 0.02, reduceMotion: false)
        }
        XCTAssertLessThan(abs(drape.bendX), 0.01)
        XCTAssertLessThan(drape.liftAmount, 0.05)

        // Reduce motion eliminates bend/swing
        drape.step(velocity: CGSize(width: 600, height: 0), lifted: true, dt: 0.02, reduceMotion: true)
        XCTAssertEqual(drape.swingAngle, 0)
        XCTAssertEqual(drape.bendX, 0)
        XCTAssertEqual(drape.bendY, 0)
    }

    func testPressSimulationAdvancesAdhesionEmitsDustAndSparklesOnce() {
        var sim = FeltPressSimulation()
        let center = CGPoint(x: 300, y: 240)
        var adhesion = 0.58
        var seatCount = 0

        for step in 0..<30 {
            let finger = CGPoint(x: center.x + CGFloat(step % 2 == 0 ? 10 : -10), y: center.y)
            let res = sim.applyPressSmooth(
                pieceID: 7,
                finger: finger,
                center: center,
                side: 152,
                velocity: CGSize(width: 240, height: 20),
                dt: 0.03,
                currentAdhesion: adhesion,
                tintHex: 0xE89CB0,
                reduceMotion: false
            )
            XCTAssertGreaterThanOrEqual(res.newAdhesion, adhesion)
            adhesion = res.newAdhesion
            if res.didReachFullSeat { seatCount += 1 }
        }

        XCTAssertEqual(adhesion, 1.0, accuracy: 0.001)
        XCTAssertEqual(seatCount, 1)
        XCTAssertNotNil(sim.naps[7])
        XCTAssertTrue(sim.motes.contains { $0.kind == .woolWisp })
        XCTAssertTrue(sim.motes.contains { $0.kind == .warmSparkle })

        // Expired motes clean up cleanly
        for _ in 0..<60 {
            sim.advance(dt: 0.05, reduceMotion: false)
        }
        XCTAssertTrue(sim.motes.isEmpty)
    }

    func testGestureClassifierSeparatesInPlaceSmoothFromDeliberateLift() {
        let center = CGPoint(x: 320, y: 260)
        let start = CGPoint(x: 324, y: 264)
        // Small circular rub on the piece stays in press-and-smooth mode
        XCTAssertFalse(FeltGestureClassifier.shouldTransitionToLift(
            start: start,
            current: CGPoint(x: 334, y: 256),
            pieceCenter: center,
            pieceSide: 152,
            travelDistance: 48,
            maxRadialFromStart: 14
        ))
        // Deliberate pull outward transitions to gentle lift & carry
        XCTAssertTrue(FeltGestureClassifier.shouldTransitionToLift(
            start: start,
            current: CGPoint(x: 390, y: 264),
            pieceCenter: center,
            pieceSide: 152,
            travelDistance: 72,
            maxRadialFromStart: 66
        ))
    }
}
