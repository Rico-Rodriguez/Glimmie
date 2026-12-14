import XCTest
@testable import Glimmie

final class UnpackingViewportTests: XCTestCase {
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
