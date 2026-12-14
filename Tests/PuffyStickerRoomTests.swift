import XCTest
@testable import Glimmie

final class PuffyStickerRoomTests: XCTestCase {
    func testStandaloneDrawerRouteDoesNotAlterCollectibleCatalog() {
        let id = PuffyStickerStore.gameID
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })
    }

    func testSheetSlotsAreDistinctAndDropClampsAwayFromPageEdge() {
        let spread = PuffyBookLayout.spread
        let sheet = PuffyBookLayout.sheet
        XCTAssertFalse(spread.intersects(sheet))
        for index in 0..<8 {
            let slot = PuffyBookLayout.slot(index)
            XCTAssertTrue(sheet.insetBy(dx: 46, dy: 46).contains(slot), "\(index)")
            for other in 0..<index {
                let p = PuffyBookLayout.slot(other)
                XCTAssertGreaterThan(max(abs(p.x - slot.x), abs(p.y - slot.y)), PuffyBookLayout.targetSide)
            }
        }
        let p = PuffyBookLayout.normalized(CGPoint(x: 0, y: 0))
        let seated = PuffyBookLayout.point(x: Double(p.x), y: Double(p.y))
        XCTAssertGreaterThanOrEqual(PuffyBookLayout.targetSide * (CGFloat(320) / 834), 44)
        let halfDiagonal = PuffyBookLayout.stickerSide * 1.24 / sqrt(CGFloat(2))
        XCTAssertGreaterThan(seated.x - spread.minX, halfDiagonal)
        XCTAssertGreaterThan(seated.y - spread.minY, halfDiagonal)
    }
}
