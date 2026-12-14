import SwiftUI
import XCTest
@testable import Glimmie

final class PuffyStickerMotionTests: XCTestCase {
    func testCurlStripEdgesSeparateCreaseCrestAndAdhesiveLip() throws {
        let p: CGFloat = 0.57
        let motion = PuffyStickerMotion(progress: p)
        let edges = motion.stripEdges()
        let front = 0.48 - 0.68 * p * p * (3 - 2 * p)
        let angle = sin(.pi * p) * 2.36
        let crest = front + 0.21 * (.pi / 2) / angle
        XCTAssertEqual(edges.first ?? 0, -0.72, accuracy: 0.0001)
        XCTAssertEqual(edges.last ?? 0, 0.72, accuracy: 0.0001)
        XCTAssertTrue(zip(edges, edges.dropFirst()).allSatisfy { $0.0 < $0.1 })
        for feature in [front, crest, front + 0.21] {
            XCTAssertTrue(edges.contains { abs($0 - feature) < 0.0001 })
        }
        let vertex = try XCTUnwrap(edges.firstIndex { abs($0 - crest) < 0.0001 })
        XCTAssertGreaterThan(motion.projected(edges[vertex]), motion.projected(edges[vertex - 1]))
        XCTAssertGreaterThan(motion.projected(edges[vertex]), motion.projected(edges[vertex + 1]))
        XCTAssertEqual(PuffyStickerMotion(progress: p, reduceMotion: true).stripEdges().count, 23)
    }

    func testReleaseBoundariesAreFiniteAndDoNotExposeAHalfCurl() {
        XCTAssertEqual(PuffyStickerMotion(progress: -.infinity).phase, .seated)
        XCTAssertEqual(PuffyStickerMotion(progress: .nan).progress, 0)
        XCTAssertEqual(PuffyStickerMotion(progress: 2).phase, .released)
        XCTAssertEqual(PuffyStickerMotion(progress: 1).reveal, 1)
        XCTAssertEqual(PuffyStickerMotion(progress: 0.5).phase, .peeling)
    }

    func testBackingStaysPinnedUntilRelease() {
        let roll = PuffyStickerMotion(progress: 0.45)
        XCTAssertEqual(roll.attachment(-0.4), 1)
        XCTAssertEqual(roll.attachment(0.4), 0)
        XCTAssertGreaterThan(PuffyStickerMotion(progress: 0.7).tension, 0)
        XCTAssertEqual(PuffyStickerMotion(progress: 1).attachment(-0.4), 0)
        let calm = PuffyStickerMotion(progress: 0.7, reduceMotion: true)
        XCTAssertEqual(calm.attachment(-0.4), 0)
        XCTAssertEqual(calm.tension, 0)
    }

    func testPullIsMeasuredInGrabSpaceAndStopsAtRelease() {
        var drag = PuffyContact(id: 0, page: .unicorn, origin: .zero, scale: 1,
                                rotation: 0, grip: CGSize(width: 0, height: -20))
        drag.follow(CGSize(width: 8, height: -14))
        XCTAssertEqual(drag.localPull(side: 120).width, 14, accuracy: 0.001)
        XCTAssertEqual(drag.localPull(side: 120).height, 8, accuracy: 0.001)
        drag.follow(CGSize(width: -90, height: 100))
        XCTAssertEqual(drag.localPull(side: 120), .zero)
    }

    func testRolledEdgeReallyTurnsOverAndReleasesFlat() {
        let roll = PuffyStickerMotion(progress: 0.57)
        XCTAssertEqual(roll.projected(-0.32), -0.32, accuracy: 0.001)
        XCTAssertLessThan(roll.projected(0.42), roll.projected(0.28))
        for p: CGFloat in [0, 1] {
            XCTAssertEqual(PuffyStickerMotion(progress: p).projected(0.38), 0.38)
        }
        XCTAssertEqual(PuffyStickerMotion(progress: 0.57, reduceMotion: true).projected(0.38), 0.38)
    }

    func testTapPeelsBeforeFlyingAndRealDragsNeverReplayThePeel() {
        let tap = PuffyLanding(automatic: true, distance: 60, side: 100, reduced: false)
        XCTAssertGreaterThan(tap.peelDuration, 0)
        XCTAssertGreaterThan(tap.departure, tap.peelDuration)
        XCTAssertEqual(tap.impact, tap.departure + 0.21, accuracy: 0.001)
        let local = PuffyLanding(automatic: false, distance: 60, side: 100, reduced: false)
        XCTAssertEqual(local.peelDuration, 0)
        XCTAssertGreaterThan(local.travelDuration, 0)
        XCTAssertLessThan(local.travelDuration, tap.travelDuration)
        XCTAssertEqual(local.impact, local.departure + local.travelDuration, accuracy: 0.001)
        let seated = PuffyLanding(automatic: false, distance: 1, side: 100, reduced: false)
        XCTAssertEqual(seated.travelDuration, 0)
        XCTAssertEqual(seated.impact, 0)
        let restock = PuffyLanding(automatic: false, distance: 500, side: 100, reduced: false)
        XCTAssertEqual(restock.peelDuration, 0)
        XCTAssertEqual(restock.impact, 0.226, accuracy: 0.001)
        let calm = PuffyLanding(automatic: true, distance: 500, side: 100, reduced: true)
        XCTAssertEqual(calm.peelDuration, 0)
        XCTAssertEqual(calm.impact, 0)
    }

    func testCrestMeetsGripAndTrailingMaterialStaysOnPage() {
        let bend = PuffyStickerMotion(progress: 0.5)
        let pull = CGSize(width: 0.14, height: -0.09)
        let rear = bend.surface(-0.4, grip: 0.42, pull: pull)
        XCTAssertEqual(rear.x + pull.width, -0.4, accuracy: 0.001)
        XCTAssertEqual(rear.y + pull.height, 0, accuracy: 0.001)
        let samples = (-50...50).map { bend.surface(CGFloat($0) / 100, grip: 0.42, pull: pull) }
        XCTAssertEqual(samples.map(\.x).max() ?? 0, 0.42, accuracy: 0.001)
        XCTAssertLessThan(samples.last!.x, 0.42)
        for p: CGFloat in [0, 1] {
            let flat = PuffyStickerMotion(progress: p)
            XCTAssertEqual(flat.surface(0.35, grip: 0.42, pull: pull), CGPoint(x: 0.35, y: 0))
        }
    }

    func testReboundCrossesRestOnceBeforeSmallSettle() {
        let rebound = PuffyStickerMotion.landingScale(progress: 1.0 / 3, reduceMotion: false)
        XCTAssertLessThan(rebound.width, 1)
        XCTAssertGreaterThan(rebound.height, 1)
        XCTAssertLessThan(rebound.height, 1.08)
    }

    func testHoldUsesGrabbedEdgeAndKeepsTapFallback() {
        let book = PuffyBookLayout(size: CGSize(width: 812, height: 375))
        var drag = PuffyContact(id: 1, page: .forest, origin: book.slot(1), scale: 1,
                                rotation: 0, grip: CGSize(width: 0, height: -25))
        drag.holdEdge()
        XCTAssertEqual(drag.edgeAngle, -.pi / 2, accuracy: 0.01)
        XCTAssertTrue(drag.lifted)
        XCTAssertFalse(drag.detached)
        XCTAssertEqual(drag.destination(placed: false, in: book), .tap)
        drag.follow(CGSize(width: -70, height: 0))
        XCTAssertTrue(drag.detached)
        XCTAssertEqual(drag.edgeAngle, -.pi / 2, accuracy: 0.01)
    }

    func testLandingReturnsToOneAndOnlyMovesWithMotionEnabled() {
        XCTAssertEqual(PuffyStickerMotion.landingScale(progress: 1, reduceMotion: false),
                       CGSize(width: 1, height: 1))
        XCTAssertEqual(PuffyStickerMotion.landingScale(progress: 0, reduceMotion: true),
                       CGSize(width: 1, height: 1))
        XCTAssertGreaterThan(PuffyStickerMotion.landingScale(progress: 0, reduceMotion: false).width, 1)
        XCTAssertLessThan(PuffyStickerMotion.landingScale(progress: 0, reduceMotion: false).height, 1)
    }
}
