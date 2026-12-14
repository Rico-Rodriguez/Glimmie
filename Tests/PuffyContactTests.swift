import Foundation
import XCTest
@testable import Glimmie

final class PuffyContactTests: XCTestCase {
    private func contact(at point: CGPoint = PuffyBookLayout.slot(0)) -> PuffyContact {
        PuffyContact(id: 0, page: .forest, origin: point, scale: 1, rotation: 0)
    }

    func testJitterPeelReleaseAndReversalDoNotLoseContact() {
        var drag = contact()
        drag.follow(CGSize(width: 3, height: 4))
        XCTAssertEqual(drag.destination(placed: false), .tap)
        drag.follow(CGSize(width: -20, height: 0))
        XCTAssertTrue(drag.lifted)
        XCTAssertFalse(drag.detached)
        drag.follow(CGSize(width: -200, height: 70))
        XCTAssertTrue(drag.detached)
        XCTAssertEqual(drag.point.x, drag.origin.x - 200)
        XCTAssertEqual(drag.point.y, drag.origin.y + 70)
        drag.follow(.zero)
        XCTAssertTrue(drag.detached)
        XCTAssertEqual(drag.destination(placed: false), .cancel)
    }

    func testPageEdgeAndGutterNeverRestock() {
        let page = PuffyBookLayout.spread
        var drag = contact(at: CGPoint(x: page.midX, y: page.midY))
        for x in [page.maxX - 1, page.maxX, PuffyBookLayout.sheet.minX - 1] {
            drag.follow(CGSize(width: x - page.midX, height: 0))
            guard case .page(let p) = drag.destination(placed: true) else { return XCTFail("Lost sticker") }
            XCTAssertLessThan(p.x, 1)
            XCTAssertEqual(p.y, 0.5, accuracy: 0.001)
        }
        drag.follow(CGSize(width: 0, height: -400))
        XCTAssertEqual(drag.destination(placed: true), .cancel)
    }

    func testAnySheetSlotAcceptsReturnButOriginalIDIsRestored() throws {
        var saved = PuffyStickerBoard()
        let store = PuffyStickerStore(read: .missing, write: { saved = $0; return true })
        let origin = PuffyBookLayout.point(x: 0.5, y: 0.5)
        var drag = contact(at: origin)
        XCTAssertTrue(store.place(page: .forest, stickerID: 0, x: 0.5, y: 0.5))
        XCTAssertTrue(store.place(page: .forest, stickerID: 7, x: 0.2, y: 0.3))
        let other = PuffyBookLayout.slot(7)
        drag.follow(CGSize(width: other.x - origin.x, height: other.y - origin.y))
        XCTAssertEqual(drag.destination(placed: true), .sheet)
        XCTAssertEqual(saved.placements(on: .forest).count, 2)
        XCTAssertTrue(store.returnToSheet(page: drag.page, stickerID: drag.id))
        let bytes = try JSONEncoder().encode(saved)
        let board = try JSONDecoder().decode(PuffyStickerBoard.self, from: bytes)
        XCTAssertEqual(board.placements(on: .forest).map(\.id), [7])
    }
}
