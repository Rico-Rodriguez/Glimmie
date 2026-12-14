import XCTest
@testable import Glimmie

final class UnpackingViewportTests: XCTestCase {
    func testChromeAndOffscreenPointsCannotReleaseAPropIntoTheRoom() {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 1024, height: 768)] {
            let map = UnpackingViewportMap(size: size)
            XCTAssertFalse(map.acceptsFieldContact(CGPoint(x: size.width / 2, y: map.railHeight - 0.1)))
            XCTAssertTrue(map.acceptsFieldContact(CGPoint(x: size.width / 2, y: map.railHeight)))
            XCTAssertFalse(map.acceptsFieldContact(CGPoint(x: -0.1, y: size.height / 2)))
            XCTAssertFalse(map.acceptsFieldContact(CGPoint(x: size.width, y: size.height / 2)))
            XCTAssertFalse(map.acceptsFieldContact(CGPoint(x: size.width / 2, y: size.height)))
            let safeRoom = CGPoint(x: 512, y: 380)
            XCTAssertTrue(map.acceptsFieldContact(map.fieldScreen(safeRoom)))
        }
    }
    func testControlRowClearsEveryDropSurfaceAndContactsStillRoundTrip() {
        for size in [CGSize(width: 568, height: 320), CGSize(width: 724, height: 354),
                     CGSize(width: 1024, height: 748), CGSize(width: 1194, height: 790)] {
            let map = UnpackingViewportMap(size: size)
            XCTAssertGreaterThanOrEqual(map.controlSide, 48)
            let sx = map.sx * map.fieldAspect.width
            let sy = map.sy * map.fieldScale * map.fieldAspect.height
            XCTAssertEqual(sx, sy, accuracy: 0.001)
            for room in UnpackingRooms.all {
                for surface in room.surfaces {
                    let point = surface.rect.origin
                    let screen = map.fieldScreen(point)
                    XCTAssertGreaterThan(screen.y, map.railHeight, surface.id)
                    let back = map.fieldPoint(screen)
                    XCTAssertEqual(back.x, point.x, accuracy: 0.001)
                    XCTAssertEqual(back.y, point.y, accuracy: 0.001)
                }
            }
        }
    }

    func testLandscapeRoomFillsViewportWithMatchingTouchMapping() {
        for size in [CGSize(width: 1194, height: 834), CGSize(width: 1024, height: 768),
                     CGSize(width: 724, height: 354), CGSize(width: 568, height: 320)] {
            let map = UnpackingViewportMap(size: size)
            XCTAssertEqual(map.sx * map.propAspect.width, map.sy * map.propAspect.height, accuracy: 0.001)
            XCTAssertEqual(map.screen(.zero), .zero)
            let corner = map.screen(CGPoint(x: 1024, y: 834))
            XCTAssertEqual(corner.x, size.width, accuracy: 0.001)
            XCTAssertEqual(corner.y, size.height, accuracy: 0.001)
            let contact = CGPoint(x: 637.25, y: 570.5)
            let recovered = map.room(map.screen(contact))
            XCTAssertEqual(recovered.x, contact.x, accuracy: 0.001)
            XCTAssertEqual(recovered.y, contact.y, accuracy: 0.001)
        }
    }
}
