import SwiftUI
import XCTest
@testable import Glimmie

final class PuffyStickerMotionTests: XCTestCase {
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
