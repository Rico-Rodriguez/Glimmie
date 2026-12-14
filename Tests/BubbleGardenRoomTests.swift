import XCTest
@testable import Glimmie

final class BubbleGardenRoomTests: XCTestCase {
    func testWandSweepAimsWithoutStackingAndPondAreaScales() throws {
        let size = CGSize(width: 640, height: 360)
        XCTAssertNil(BubbleGardenLayout.aimedSpawn(.zero, occupied: [], in: size))
        let swing = CGSize(width: -90, height: 95)
        let p = try XCTUnwrap(BubbleGardenLayout.aimedSpawn(swing, occupied: [], in: size))
        XCTAssertLessThan(p.x, size.width * 0.76)
        XCTAssertGreaterThan(p.y, size.height * 0.30)
        XCTAssertNil(BubbleGardenLayout.aimedSpawn(swing, occupied: [p], in: size))
        XCTAssertTrue(BubbleGardenLayout.isOverPond(CGPoint(x: 0.82 * size.width, y: 0.87 * size.height), in: size))
        XCTAssertFalse(BubbleGardenLayout.isOverPond(CGPoint(x: 0.2 * size.width, y: 0.87 * size.height), in: size))
    }

    func testRefillingAFreeSlotDoesNotHideTheUnpoppedBubble() {
        for size in [CGSize(width: 568, height: 261), CGSize(width: 1024, height: 709)] {
            let points = BubbleGardenLayout.origins.map { BubbleGardenLayout.point($0, in: size) }
            for vacant in points.indices {
                var occupied = points
                let free = occupied.remove(at: vacant)
                let spawned = BubbleGardenLayout.spawn(sequence: points.count, occupied: occupied, in: size)
                XCTAssertEqual(spawned, free)
            }
        }
    }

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
