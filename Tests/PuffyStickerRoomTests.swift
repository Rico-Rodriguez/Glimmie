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
            XCTAssertGreaterThanOrEqual(book.scenery.width, 0.72 * size.width)
            XCTAssertFalse(book.spread.intersects(book.sheet))
            XCTAssertGreaterThanOrEqual(book.targetSide, 44)
            for page in PuffyStickerPage.allCases {
                let banks = CGFloat(page.sheet?.bankCount ?? 1)
                XCTAssertLessThanOrEqual(banks * book.dotSide + 4 * (banks - 1), book.dockWidth)
            }
            XCTAssertGreaterThanOrEqual(book.button, 44)
            let tools = book.toolCount * book.button + book.gap * (book.toolCount - 1) + 6
            XCTAssertLessThanOrEqual(tools, size.height + 0.01)
            XCTAssertLessThan(book.button + 12, book.spread.minX)
            // Non-dense sheet: 8 stickers on the first screen, 2 columns.
            for id in 0..<PuffySheet.bankSize {
                let slot = book.slot(id)
                XCTAssertTrue(book.sheet.contains(slot))
                if id >= 2 {
                    XCTAssertGreaterThanOrEqual(slot.y - book.slot(id - 2).y, book.targetSide - 0.01)
                }
                XCTAssertLessThan(slot.y + book.targetSide / 2, size.height - book.button)
            }
            XCTAssertLessThan(book.slot(0).x, book.slot(1).x)
            XCTAssertEqual(book.slot(0).y, book.slot(1).y)
        }
    }

    func testAllSceneCardsFitBelowCloseButtonOnWidePhones() {
        for size in [CGSize(width: 724, height: 354), CGSize(width: 812, height: 354),
                     CGSize(width: 1024, height: 748)] {
            let book = PuffyBookLayout(size: size)
            let count = PuffyStickerPage.allCases.count
            let rows = CGFloat((count + 4) / 5)
            let width = book.chooserCardWidth(count: count, columns: 5)
            XCTAssertGreaterThanOrEqual(width * 0.76, 44)
            let grid = rows * width * 0.76 + (rows - 1) * 10
            XCTAssertLessThanOrEqual(grid + book.button + 12, size.height)
        }
    }

    func testOnlyTheVisibleDockPageCanBePickedUp() {
        let book = PuffyBookLayout(size: CGSize(width: 812, height: 375))
        let slot = book.slot(1)
        for bank in [Array(0..<8), Array(8..<16)] {
            let hit = book.contact(at: slot, page: .princess, board: PuffyStickerBoard(), visible: bank)
            XCTAssertEqual(hit?.id, bank[1])
        }
    }

    func testEveryReorderedSlotRemainsPickableAfterReturn() {
        let book = PuffyBookLayout(size: CGSize(width: 750, height: 369), left: 47, right: 47, bottom: 21)
        for page in PuffyStickerPage.allCases {
            let store = PuffyStickerStore(read: .missing, write: { _ in true })
            for (index, id) in page.order.enumerated() {
                let bank = Array(page.order.dropFirst(index / PuffySheet.bankSize * PuffySheet.bankSize).prefix(PuffySheet.bankSize))
                let point = book.slot(index)
                func hit() -> Int? {
                    book.contact(at: point, page: page, board: store.board, visible: bank)?.id
                }
                XCTAssertEqual(hit(), id)
                XCTAssertTrue(store.place(page: page, stickerID: id, x: 0.5, y: 0.5))
                XCTAssertNil(hit())
                XCTAssertTrue(store.returnToSheet(page: page, stickerID: id))
                XCTAssertEqual(hit(), id)
            }
        }
    }

    func testCatalogPickupExpandsToSuggestedSizeAndRestoresTheNamedSlot() throws {
        let page = PuffyStickerPage.princess
        let layout = PuffyBookLayout(size: CGSize(width: 750, height: 369))
        let visible = Array(page.order.prefix(PuffySheet.bankSize))
        let item = try XCTUnwrap(page.sheet?.sticker(7))
        var drag = try XCTUnwrap(layout.contact(at: layout.slot(0), page: page, board: .init(), visible: visible))
        XCTAssertEqual(drag.id, 7)
        XCTAssertEqual(drag.scale, 1)
        let target = layout.point(x: item.x, y: item.y)
        drag.follow(CGSize(width: target.x - drag.origin.x, height: target.y - drag.origin.y))
        XCTAssertGreaterThan(drag.scale, 1)
        XCTAssertEqual(drag.scale, layout.suggestedScale(page: page, id: 7), accuracy: 0.001)
        XCTAssertEqual(drag.destination(placed: false, in: layout), .page(layout.normalized(target, scale: drag.scale)))
    }
}
