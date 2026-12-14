import XCTest
@testable import Glimmie

final class BubbleGardenRoomTests: XCTestCase {
    func testSeparateDrawerRouteAndPictorialSpawnLayout() {
        let id = BubbleGardenGame.entry.id
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })
        XCTAssertEqual(BubbleGardenLayout.origins.count, 7)
        let phone = CGSize(width: 667, height: 316)
        let radius = BubbleGardenLayout.radius(phone)
        XCTAssertGreaterThanOrEqual(radius * 2, 44)
        let first = BubbleGardenLayout.point(BubbleGardenLayout.origins[0], in: phone)
        XCTAssertEqual(first.x, 186.76, accuracy: 0.001)
        XCTAssertEqual(first.y, 158, accuracy: 0.001)
        for size in [phone, CGSize(width: 1024, height: 709)] {
            let side = BubbleGardenLayout.radius(size) * 1.75
            let topLeft = BubbleGardenLayout.revealCenter(.zero, in: size)
            XCTAssertGreaterThanOrEqual(topLeft.x, side / 2)
            XCTAssertGreaterThanOrEqual(topLeft.y, side * 0.8)
        }
    }
}
