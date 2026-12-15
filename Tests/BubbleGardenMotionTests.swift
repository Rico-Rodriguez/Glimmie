import Foundation
import XCTest
@testable import Glimmie

final class BubbleGardenMotionTests: XCTestCase {
    private func makeMetrics(width: CGFloat = 1024, height: CGFloat = 709) -> BubbleGardenMetrics {
        let size = CGSize(width: width, height: height)
        let baseR = min(54, max(25, min(width, height) * 0.083))
        let bottleSide = min(124, max(76, min(width * 0.16, height * 0.22)))
        let bottle = CGRect(
            x: max(14, width * 0.025),
            y: max(4, height - bottleSide - max(8, height * 0.016)),
            width: bottleSide,
            height: bottleSide
        )
        let mouth = CGPoint(x: bottle.midX, y: bottle.minY + bottle.height * 0.24)
        let hoopR = min(24, max(15, min(width, height) * 0.036))
        let rest = CGPoint(x: mouth.x + hoopR * 0.55, y: mouth.y - hoopR * 1.42)
        return BubbleGardenMetrics(
            stageSize: size,
            baseRadius: baseR,
            bottleFrame: bottle,
            bottleMouth: mouth,
            wandRest: rest,
            wandHoopRadius: hoopR,
            pondCenter: CGPoint(x: width * 0.82, y: height * (526.5 / 600.0)),
            pondRadii: CGSize(width: width * 0.27, height: height * (132.5 / 600.0))
        )
    }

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

    func testStickyWandDipPullOutAndBlowTeardropPinchOff() {
        let m = makeMetrics()
        let sim = BubbleGardenSim()
        sim.reset(metrics: m)
        XCTAssertEqual(sim.wand.film, 1.0, accuracy: 0.001)

        // Grab wand at its bottle perch and pull outward
        _ = sim.touchDown(at: m.wandRest, metrics: m, reduceMotion: false)
        XCTAssertTrue(sim.wand.isHeld)
        XCTAssertEqual(sim.wand.stickyTether, 1.0, accuracy: 0.001)

        // Pull partway out -> sticky tether stretches & shrinks smoothly
        let midOut = CGPoint(x: m.bottleMouth.x + m.tetherSnapDistance * 0.55, y: m.bottleMouth.y - 35)
        _ = sim.touchMove(to: midOut, dt: 1.0 / 30.0, metrics: m, reduceMotion: false)
        XCTAssertGreaterThan(sim.wand.stickyTether, 0)
        XCTAssertLessThan(sim.wand.stickyTether, 1.0)

        // Pull smoothly past snap distance (< 225 pt/s flick threshold) -> tether snaps & teardrop bubble grows
        let farOut = CGPoint(x: m.bottleMouth.x + m.tetherSnapDistance * 1.18, y: m.bottleMouth.y - 78)
        var sawDipRelease = false
        var lastPt = midOut
        let steps = 16
        for stepIdx in 1...steps {
            let t = CGFloat(stepIdx) / CGFloat(steps)
            lastPt = CGPoint(
                x: midOut.x + (farOut.x - midOut.x) * t,
                y: midOut.y + (farOut.y - midOut.y) * t
            )
            let evs = sim.touchMove(to: lastPt, dt: 1.0 / 30.0, metrics: m, reduceMotion: false)
            if evs.contains(where: { if case .dipRelease = $0 { return true }; return false }) {
                sawDipRelease = true
            }
        }
        for _ in 0..<8 {
            if let g = sim.growing, g.radius >= m.baseRadius * 0.68 { break }
            _ = sim.step(dt: 1.0 / 60.0, metrics: m, scene: .meadow, reduceMotion: false)
        }
        XCTAssertEqual(sim.wand.stickyTether, 0)
        XCTAssertTrue(sawDipRelease)
        XCTAssertNotNil(sim.growing)

        // Growing contour shows teardrop elongation toward wand hoop
        if let g = sim.growing {
            let pts = g.contour(reduceMotion: false)
            XCTAssertEqual(pts.count, 40)
            XCTAssertTrue(pts.allSatisfy { $0.x.isFinite && $0.y.isFinite })
        }

        // Release finger -> bubble pinches off with wobble & film drains
        let upEvs = sim.touchUp(at: lastPt, metrics: m, reduceMotion: false)
        XCTAssertTrue(upEvs.contains(where: { if case .bubbleReleased = $0 { return true }; return false }))
        XCTAssertGreaterThanOrEqual(sim.bubbles.count, 1) // continuous blow auto-pinches full bubbles during the pull
        XCTAssertLessThan(sim.wand.film, 1.0)
        XCTAssertGreaterThan(abs(sim.bubbles[0].wobbleAmp), 0.05) // wobble is a signed spring displacement

        // Dip bottle directly -> restores film to 1.0
        let dipEvs = sim.dipWandInBottle(metrics: m, reduceMotion: false)
        XCTAssertEqual(sim.wand.film, 1.0, accuracy: 0.001)
        XCTAssertTrue(dipEvs.contains(where: { if case .dip = $0 { return true }; return false }))
    }

    func testCoalescenceMergeSwipeSplitAndPopDropletSpray() {
        let m = makeMetrics()
        let sim = BubbleGardenSim()
        sim.reset(metrics: m)

        // Spawn two bubbles and separate them so they don't collide before cooldown expires
        let b1 = sim.spawnAccessibilityBubble(metrics: m)!
        let b2 = sim.spawnAccessibilityBubble(metrics: m)!
        _ = sim.nudgeBubble(id: b2.id, dx: 0.30, dy: -0.05, metrics: m)
        XCTAssertEqual(sim.bubbles.count, 2)

        // Advance past initial mergeCooldown (0.35s)
        for _ in 0..<24 {
            _ = sim.step(dt: 1.0 / 60.0, metrics: m, scene: .meadow, reduceMotion: false)
        }
        XCTAssertEqual(sim.bubbles.count, 2)
        let targetPos = sim.bubbles.first(where: { $0.id == b2.id })!.position
        let grabPos = sim.bubbles.first(where: { $0.id == b1.id })!.position
        _ = sim.touchDown(at: grabPos, metrics: m, reduceMotion: false)
        let moveEvs = sim.touchMove(to: targetPos, dt: 1.0 / 30.0, metrics: m, reduceMotion: false)
        XCTAssertTrue(moveEvs.contains(where: { if case .merge = $0 { return true }; return false }))
        XCTAssertGreaterThanOrEqual(sim.bubbles.count, 1) // continuous blow auto-pinches full bubbles during the pull
        XCTAssertEqual(sim.bubbles[0].mergeGeneration, 1)
        XCTAssertGreaterThan(sim.bubbles[0].targetRadius, m.baseRadius * 1.15)
        _ = sim.touchUp(at: targetPos, metrics: m, reduceMotion: false)

        // Center merged mega-bubble & clear splitCooldown, then swipe cleanly from outside hit margin -> splits into twins
        let mergedID = sim.bubbles[0].id
        _ = sim.nudgeBubble(
            id: mergedID,
            dx: (m.stageSize.width * 0.50 - sim.bubbles[0].position.x) / m.stageSize.width,
            dy: (m.stageSize.height * 0.45 - sim.bubbles[0].position.y) / m.stageSize.height,
            metrics: m
        )
        for _ in 0..<20 {
            _ = sim.step(dt: 1.0 / 60.0, metrics: m, scene: .meadow, reduceMotion: false)
        }
        let center = sim.bubbles[0].position
        let r = sim.bubbles[0].radius
        let startPt = CGPoint(x: max(8, center.x - (r * 1.55 + 24)), y: center.y)
        let endPt = CGPoint(x: min(m.stageSize.width - 8, center.x + (r * 1.55 + 24)), y: center.y)
        _ = sim.touchDown(at: startPt, metrics: m, reduceMotion: false)
        let splitEvs = sim.touchMove(to: endPt, dt: 1.0 / 60.0, metrics: m, reduceMotion: false)
        _ = sim.touchUp(at: endPt, metrics: m, reduceMotion: false)
        XCTAssertTrue(splitEvs.contains(where: { if case .split = $0 { return true }; return false }))
        XCTAssertEqual(sim.bubbles.count, 2)
        // Twins have positive mergeCooldown preventing instant re-merge
        XCTAssertGreaterThan(sim.bubbles[0].mergeCooldown, 0.2)

        // Pop one twin over pond -> emits pond pop + spawns radial droplets, snap arcs, pond ripple
        let twinID = sim.bubbles[0].id
        let pondPt = m.pondCenter
        _ = sim.nudgeBubble(
            id: twinID,
            dx: (pondPt.x - sim.bubbles[0].position.x) / m.stageSize.width,
            dy: (pondPt.y - sim.bubbles[0].position.y) / m.stageSize.height,
            metrics: m
        )
        let popEv = sim.popBubble(id: twinID, metrics: m, reduceMotion: false)
        if case .pop(_, _, _, _, _, let overPond, _) = popEv {
            XCTAssertTrue(overPond)
        } else {
            XCTFail("Expected pop event")
        }
        XCTAssertFalse(sim.droplets.isEmpty)
        XCTAssertFalse(sim.snapArcs.isEmpty)
        XCTAssertEqual(sim.pondRipples.count, 1)
    }

    func testWindFieldAndNonFiniteTouchSafety() {
        let m = makeMetrics()
        let sim = BubbleGardenSim()
        sim.reset(metrics: m)
        for scene in BubbleGardenScene.allCases {
            let v = BubbleWindField.velocity(at: CGPoint(x: 400, y: 300), time: 1.5, scene: scene, in: m.stageSize)
            XCTAssertTrue(v.x.isFinite && v.y.isFinite)
        }
        XCTAssertTrue(sim.touchDown(at: CGPoint(x: CGFloat.nan, y: 100), metrics: m, reduceMotion: false).isEmpty)
        XCTAssertTrue(sim.touchMove(to: CGPoint(x: CGFloat.infinity, y: 100), dt: .nan, metrics: m, reduceMotion: false).isEmpty)
        XCTAssertTrue(sim.step(dt: .nan, metrics: m, scene: .twilight, reduceMotion: false).isEmpty)
    }
}
