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

    /// Entry seeding is covered by its own test; physics tests start empty.
    private func clearSeeded(_ sim: BubbleGardenSim, metrics m: BubbleGardenMetrics) {
        for bubble in sim.bubbles {
            _ = sim.popBubble(id: bubble.id, metrics: m, reduceMotion: true)
        }
        XCTAssertTrue(sim.bubbles.isEmpty)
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
        XCTAssertGreaterThan(sim.bubbles.map { abs($0.wobbleAmp) }.max() ?? 0, 0.05) // wobble is a signed spring displacement

        // Dip bottle directly -> restores film to 1.0
        let dipEvs = sim.dipWandInBottle(metrics: m, reduceMotion: false)
        XCTAssertEqual(sim.wand.film, 1.0, accuracy: 0.001)
        XCTAssertTrue(dipEvs.contains(where: { if case .dip = $0 { return true }; return false }))
    }

    func testCoalescenceMergeSwipeSplitAndPopDropletSpray() {
        let m = makeMetrics()
        let sim = BubbleGardenSim()
        sim.reset(metrics: m)
        clearSeeded(sim, metrics: m)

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
        // Touching a bubble pops it now, so coalescence happens when bubbles
        // drift (or are nudged) into each other, not by drag-carrying.
        let targetPos = sim.bubbles.first(where: { $0.id == b2.id })!.position
        let grabPos = sim.bubbles.first(where: { $0.id == b1.id })!.position
        _ = sim.nudgeBubble(
            id: b1.id,
            dx: (targetPos.x - grabPos.x) / m.stageSize.width,
            dy: (targetPos.y - grabPos.y) / m.stageSize.height,
            metrics: m
        )
        var mergeEvs: [BubbleSimEvent] = []
        for _ in 0..<6 where sim.bubbles.count > 1 {
            mergeEvs.append(contentsOf: sim.step(dt: 1.0 / 60.0, metrics: m, scene: .meadow, reduceMotion: false))
        }
        XCTAssertTrue(mergeEvs.contains(where: { if case .merge = $0 { return true }; return false }))
        XCTAssertEqual(sim.bubbles.count, 1)
        XCTAssertEqual(sim.bubbles[0].mergeGeneration, 1)
        XCTAssertGreaterThan(sim.bubbles[0].targetRadius, m.baseRadius * 1.15)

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

    func testEntryAndSceneResetSeedFourLargeBubblesIncludingBunny() {
        let m = makeMetrics()
        let sim = BubbleGardenSim()
        sim.reset(metrics: m)
        XCTAssertEqual(sim.bubbles.count, 4)
        XCTAssertEqual(sim.bubbles.first?.kind, .bunny)
        XCTAssertTrue(sim.bubbles.allSatisfy { $0.radius >= m.baseRadius * 1.05 })
        XCTAssertTrue(sim.bubbles.allSatisfy {
            $0.position.x >= $0.radius && $0.position.x <= m.stageSize.width - $0.radius
                && $0.position.y >= $0.radius && $0.position.y <= m.stageSize.height - $0.radius
        })
        // Seeded bubbles are separated enough not to instantly merge.
        for i in sim.bubbles.indices {
            for j in sim.bubbles.indices where j > i {
                let a = sim.bubbles[i]
                let b = sim.bubbles[j]
                XCTAssertGreaterThan(
                    hypot(a.position.x - b.position.x, a.position.y - b.position.y),
                    (a.radius + b.radius) * 0.9
                )
            }
        }
        // Scene change reseeds the same welcoming four.
        clearSeeded(sim, metrics: m)
        sim.reset(metrics: m)
        XCTAssertEqual(sim.bubbles.count, 4)
        // Re-entry with an empty garden reseeds; with bubbles present it does not stack.
        clearSeeded(sim, metrics: m)
        sim.seedEntryBubblesIfNeeded(metrics: m)
        XCTAssertEqual(sim.bubbles.count, 4)
        sim.seedEntryBubblesIfNeeded(metrics: m)
        XCTAssertEqual(sim.bubbles.count, 4)
    }

    func testBubblePopsOnTouchDownNotReleaseAndDragContinuesAsSwipe() {
        let m = makeMetrics()
        let sim = BubbleGardenSim()
        sim.reset(metrics: m)
        let bunny = sim.bubbles.first(where: { $0.kind == .bunny })!
        let downEvs = sim.touchDown(at: bunny.position, metrics: m, reduceMotion: false)
        XCTAssertTrue(downEvs.contains(where: {
            if case .pop(let id, let kind, _, _, _, _, _) = $0 { return id == bunny.id && kind == .bunny }
            return false
        }))
        XCTAssertFalse(sim.bubbles.contains(where: { $0.id == bunny.id }))
        XCTAssertEqual(sim.bubbles.count, 3)
        // Dragging on from the pop is an air swipe; release blows nothing.
        _ = sim.touchMove(to: CGPoint(x: bunny.position.x + 90, y: bunny.position.y), dt: 1.0 / 60.0, metrics: m, reduceMotion: false)
        let upEvs = sim.touchUp(at: CGPoint(x: bunny.position.x + 90, y: bunny.position.y), metrics: m, reduceMotion: false)
        XCTAssertFalse(upEvs.contains(where: { if case .bubbleReleased = $0 { return true }; return false }))
        XCTAssertEqual(sim.bubbles.count, 3)
    }

    func testQuickTapOnEmptySkyAndBottleBlowsFromWandButDragDoesNot() {
        let m = makeMetrics()

        // Empty sky quick tap (under drag threshold) blows.
        let sky = BubbleGardenSim()
        sky.reset(metrics: m)
        clearSeeded(sky, metrics: m)
        let skyPoint = CGPoint(x: m.stageSize.width * 0.55, y: m.stageSize.height * 0.16)
        XCTAssertTrue(sky.touchDown(at: skyPoint, metrics: m, reduceMotion: false).isEmpty)
        _ = sky.touchMove(to: CGPoint(x: skyPoint.x + 6, y: skyPoint.y + 4), dt: 1.0 / 60.0, metrics: m, reduceMotion: false)
        let skyUp = sky.touchUp(at: CGPoint(x: skyPoint.x + 6, y: skyPoint.y + 4), metrics: m, reduceMotion: false)
        XCTAssertTrue(skyUp.contains(where: { if case .bubbleReleased = $0 { return true }; return false }))
        XCTAssertEqual(sky.bubbles.count, 1)
        // Blown bubble appears at the wand, not at the tap point.
        XCTAssertLessThan(hypot(sky.bubbles[0].position.x - m.wandRest.x,
                                sky.bubbles[0].position.y - m.wandRest.y), m.baseRadius * 3.2)

        // Empty sky drag past the threshold is a breeze swipe, no blow.
        let drag = BubbleGardenSim()
        drag.reset(metrics: m)
        clearSeeded(drag, metrics: m)
        _ = drag.touchDown(at: skyPoint, metrics: m, reduceMotion: false)
        _ = drag.touchMove(to: CGPoint(x: skyPoint.x + 120, y: skyPoint.y), dt: 1.0 / 60.0, metrics: m, reduceMotion: false)
        let dragUp = drag.touchUp(at: CGPoint(x: skyPoint.x + 120, y: skyPoint.y), metrics: m, reduceMotion: false)
        XCTAssertFalse(dragUp.contains(where: { if case .bubbleReleased = $0 { return true }; return false }))
        XCTAssertTrue(drag.bubbles.isEmpty)

        // Bottle tap dips on contact and blows on quick-tap release.
        let bottle = BubbleGardenSim()
        bottle.reset(metrics: m)
        clearSeeded(bottle, metrics: m)
        let bottlePoint = CGPoint(x: m.bottleFrame.midX, y: m.bottleFrame.maxY - 12)
        let downEvs = bottle.touchDown(at: bottlePoint, metrics: m, reduceMotion: false)
        XCTAssertTrue(downEvs.contains(where: { if case .dip = $0 { return true }; return false }))
        let bottleUp = bottle.touchUp(at: bottlePoint, metrics: m, reduceMotion: false)
        XCTAssertTrue(bottleUp.contains(where: { if case .bubbleReleased = $0 { return true }; return false }))
        XCTAssertEqual(bottle.bubbles.count, 1)

        // Dragging off the bottle cancels the blow.
        let bottleDrag = BubbleGardenSim()
        bottleDrag.reset(metrics: m)
        clearSeeded(bottleDrag, metrics: m)
        _ = bottleDrag.touchDown(at: bottlePoint, metrics: m, reduceMotion: false)
        _ = bottleDrag.touchMove(to: CGPoint(x: bottlePoint.x + 80, y: bottlePoint.y - 40), dt: 1.0 / 60.0, metrics: m, reduceMotion: false)
        let bottleDragUp = bottleDrag.touchUp(at: CGPoint(x: bottlePoint.x + 80, y: bottlePoint.y - 40), metrics: m, reduceMotion: false)
        XCTAssertFalse(bottleDragUp.contains(where: { if case .bubbleReleased = $0 { return true }; return false }))
        XCTAssertTrue(bottleDrag.bubbles.isEmpty)
    }

    func testRevealBurstsBigAtPopPointThenGlidesToSeat() {
        let start = BubbleGardenMotion.revealPose(elapsed: 0, reduceMotion: false)
        XCTAssertEqual(start.glide, 0)
        XCTAssertLessThan(start.scale, 1)
        // Burst peak overshoots past 1.3x, then holds ~1.3x at the pop point.
        let peak = BubbleGardenMotion.revealPose(elapsed: 0.11, reduceMotion: false)
        XCTAssertGreaterThan(peak.scale, 1.3)
        XCTAssertEqual(peak.glide, 0)
        let held = BubbleGardenMotion.revealPose(elapsed: BubbleGardenMotion.revealBurstDuration, reduceMotion: false)
        XCTAssertEqual(held.scale, 1.3, accuracy: 0.01)
        XCTAssertEqual(held.glide, 0, accuracy: 0.01)
        // Mid-glide is between pop point and seat, lifted, shrinking to normal.
        let mid = BubbleGardenMotion.revealPose(elapsed: 0.47, reduceMotion: false)
        XCTAssertGreaterThan(mid.glide, 0.3)
        XCTAssertLessThan(mid.glide, 0.7)
        XCTAssertGreaterThan(mid.lift, 0)
        XCTAssertGreaterThan(mid.scale, 1)
        XCTAssertLessThan(mid.scale, 1.3)
        let done = BubbleGardenMotion.revealPose(elapsed: BubbleGardenMotion.revealDuration, reduceMotion: false)
        XCTAssertEqual(done, BubbleGardenMotion.RevealPose(glide: 1, scale: 1, lift: 0))
        // Reduce Motion is instant at any elapsed time.
        XCTAssertEqual(
            BubbleGardenMotion.revealPose(elapsed: 0, reduceMotion: true),
            BubbleGardenMotion.RevealPose(glide: 1, scale: 1, lift: 0)
        )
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
