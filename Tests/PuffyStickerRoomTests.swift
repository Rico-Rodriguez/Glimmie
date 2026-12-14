import XCTest
@testable import Glimmie

final class PuffyStickerRoomTests: XCTestCase {
    func testStandaloneDrawerRouteDoesNotAlterCollectibleCatalog() {
        let id = PuffyStickerStore.gameID
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })
    }

    func testViewportCoverageAndSafeTargetsOnPhoneAndTablet() {
        for size in [CGSize(width: 568, height: 320), CGSize(width: 750, height: 369),
                     CGSize(width: 1024, height: 748), CGSize(width: 1366, height: 1004)] {
            let book = PuffyBookLayout(size: size, left: 47, right: 47, bottom: 21)
            XCTAssertEqual(book.scenery.minX, -47)
            XCTAssertEqual(book.scenery.maxY, size.height + 21)
            XCTAssertEqual(book.scenery.maxX, book.sheet.minX)
            XCTAssertGreaterThanOrEqual(book.scenery.width, 0.83 * size.width)
            XCTAssertFalse(book.spread.intersects(book.sheet))
            XCTAssertGreaterThanOrEqual(book.targetSide, 44)
            XCTAssertGreaterThanOrEqual(book.button, 44)
            for id in 0..<4 {
                let slot = book.slot(id)
                XCTAssertTrue(book.sheet.contains(slot))
                if id > 0 {
                    XCTAssertGreaterThanOrEqual(slot.y - book.slot(id - 1).y, book.targetSide - 0.01)
                }
                XCTAssertLessThan(slot.y + book.targetSide / 2, size.height - book.button)
            }
        }
    }

    func testOnlyTheVisibleDockPageCanBePickedUp() {
        let book = PuffyBookLayout(size: CGSize(width: 812, height: 375))
        let slot = book.slot(1)
        for bank in [[0,1,2,3], [4,5,6,7]] {
            let hit = book.contact(at: slot, page: .princess, board: PuffyStickerBoard(), visible: bank)
            XCTAssertEqual(hit?.id, bank[1])
        }
    }
}
