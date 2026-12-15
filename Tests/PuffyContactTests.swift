import Foundation
import XCTest
@testable import Glimmie

final class PuffyContactTests: XCTestCase {
    private let book = PuffyBookLayout(size: CGSize(width: 1024, height: 768))

    private func contact(at point: CGPoint? = nil) -> PuffyContact {
        PuffyContact(id: 0, page: .forest, origin: point ?? book.slot(0), scale: 1, rotation: 0)
    }

    func testJitterPeelReleaseAndReversalDoNotLoseContact() {
        var drag = contact()
        drag.follow(CGSize(width: 3, height: 4))
        XCTAssertEqual(drag.destination(placed: false, in: book), .tap)
        drag.follow(CGSize(width: -20, height: 0))
        XCTAssertTrue(drag.lifted)
        XCTAssertFalse(drag.detached)
        drag.follow(CGSize(width: -200, height: 70))
        XCTAssertTrue(drag.detached)
        XCTAssertEqual(drag.point.x, drag.origin.x - 200)
        XCTAssertEqual(drag.point.y, drag.origin.y + 70)
        drag.follow(.zero)
        XCTAssertTrue(drag.detached)
        XCTAssertEqual(drag.destination(placed: false, in: book), .cancel)
    }

    func testPeelTravelIsCappedTo38Through42WithAFourPointDeadzone() {
        XCTAssertEqual(PuffyContact.cappedPeelTravel(10), 38)
        XCTAssertEqual(PuffyContact.cappedPeelTravel(40), 40)
        XCTAssertEqual(PuffyContact.cappedPeelTravel(100), 42)
        XCTAssertEqual(PuffyContact.cappedPeelTravel(.nan), 40)
        XCTAssertEqual(PuffyContact.peelDeadzone, 4)
        var drag = contact()
        drag.follow(CGSize(width: 3, height: 0))
        XCTAssertEqual(drag.peel, 0)
        drag.follow(CGSize(width: 24, height: 0))
        XCTAssertEqual(drag.peel, 0.5, accuracy: 0.001)
        XCTAssertFalse(drag.detached)
        drag.follow(CGSize(width: 44, height: 0))
        XCTAssertTrue(drag.detached)
    }

    func testEndOnlyLiftNeedsOneReplayUnlessAlreadyVisibleOrMotionReduced() {
        var drag = contact()
        XCTAssertFalse(drag.needsReleaseReplay(wasLifted: false, reduceMotion: false))
        drag.follow(CGSize(width: -200, height: 70))
        XCTAssertTrue(drag.detached)
        guard case .page = drag.destination(placed: false, in: book) else {
            return XCTFail("A coalesced release should still land on the page")
        }
        XCTAssertTrue(drag.needsReleaseReplay(wasLifted: false, reduceMotion: false))
        XCTAssertFalse(drag.needsReleaseReplay(wasLifted: true, reduceMotion: false))
        XCTAssertFalse(drag.needsReleaseReplay(wasLifted: false, reduceMotion: true))
    }

    func testGrowthKeepsOffCenterGrabUnderFingerThroughRelease() throws {
        let start = book.slot(0)
        let touch = CGPoint(x: start.x - 45, y: start.y + 12)
        var drag = try XCTUnwrap(book.contact(at: touch, page: .princess, board: .init(), visible: [7]))
        drag.holdEdge()
        drag.follow(.zero)
        XCTAssertEqual(drag.scale, 1)
        var previous = drag.peel
        for x in 8...80 {
            drag.follow(CGSize(width: -CGFloat(x), height: 0))
            XCTAssertGreaterThanOrEqual(drag.peel, previous)
            previous = drag.peel
            XCTAssertEqual(drag.point.x - 45 * CGFloat(drag.scale), drag.finger.x, accuracy: 0.001)
            XCTAssertEqual(drag.point.y + 12 * CGFloat(drag.scale), drag.finger.y, accuracy: 0.001)
        }
        XCTAssertTrue(drag.detached)
        XCTAssertGreaterThan(drag.scale, 1)
    }

    func testPartiallyPeeledCornerCannotCommitOrReturn() {
        let book = PuffyBookLayout(size: CGSize(width: 1024, height: 768))
        var contact = PuffyContact(id: 0, page: .moonlitLibrary, origin: book.spread.origin,
                                   scale: 1.8, rotation: 0)
        contact.follow(CGSize(width: 18, height: 0))
        XCTAssertTrue(contact.lifted)
        XCTAssertFalse(contact.detached)
        XCTAssertEqual(contact.destination(placed: true, in: book), .cancel)
        XCTAssertEqual(contact.destination(placed: false, in: book), .cancel)
    }

    func testFingerInsideSheetCanReturnBigStickerWithoutSwallowingPageEdge() {
        var drag = contact(at: book.point(x: 0.5, y: 0.5))
        drag.grip = CGSize(width: 54, height: 0)
        drag.follow(CGSize(width: book.sheet.minX - drag.origin.x - 53, height: 0))
        XCTAssertFalse(drag.overSheet(in: book))
        drag.follow(CGSize(width: book.sheet.minX - drag.origin.x - 34, height: 0))
        XCTAssertTrue(drag.overSheet(in: book))
        XCTAssertEqual(drag.destination(placed: true, in: book), .sheet)
    }

    func testPageEdgeAndGutterNeverRestock() {
        let page = book.spread
        var drag = contact(at: CGPoint(x: page.midX, y: page.midY))
        for x in [page.maxX - 1, page.maxX, book.sheet.minX - 1] {
            drag.follow(CGSize(width: x - page.midX, height: 0))
            guard case .page(let p) = drag.destination(placed: true, in: book) else { return XCTFail("Lost sticker") }
            XCTAssertLessThan(p.x, 1)
            XCTAssertEqual(p.y, 0.5, accuracy: 0.001)
        }
        drag.follow(CGSize(width: 0, height: -500))
        XCTAssertEqual(drag.destination(placed: true, in: book), .cancel)
    }

    func testAnySheetSlotAcceptsReturnButOriginalIDIsRestored() throws {
        var saved = PuffyStickerBoard()
        let store = PuffyStickerStore(read: .missing, write: { saved = $0; return true })
        let origin = book.point(x: 0.5, y: 0.5)
        var drag = contact(at: origin)
        XCTAssertTrue(store.place(page: .forest, stickerID: 0, x: 0.5, y: 0.5))
        XCTAssertTrue(store.place(page: .forest, stickerID: 7, x: 0.2, y: 0.3))
        let other = book.slot(7)
        drag.follow(CGSize(width: other.x - origin.x, height: other.y - origin.y))
        XCTAssertEqual(drag.destination(placed: true, in: book), .sheet)
        XCTAssertEqual(saved.placements(on: .forest).count, 2)
        XCTAssertTrue(store.returnToSheet(page: drag.page, stickerID: drag.id))
        let bytes = try JSONEncoder().encode(saved)
        let board = try JSONDecoder().decode(PuffyStickerBoard.self, from: bytes)
        XCTAssertEqual(board.placements(on: .forest).map(\.id), [7])
    }

    func testPinchIgnoresWobbleAccumulatesIntentAndAllowsFineReversal() {
        var pinch = PuffyPinch()
        let start = CGSize(width: 82, height: 0)
        pinch.begin(start)
        for x in 83...85 {
            XCTAssertNil(pinch.advance(CGSize(width: CGFloat(x), height: 1)))
        }
        let far = CGSize(width: 86, height: 1)
        XCTAssertEqual(pinch.advance(far), start)
        XCTAssertEqual(pinch.advance(CGSize(width: 85, height: 1)), far)
        pinch.begin(nil)
        XCTAssertNil(pinch.advance(start))
        XCTAssertNil(pinch.advance(.zero))
        XCTAssertNil(pinch.advance(far))
    }

    func testPinchLimitsAndTwistCrossesSeam() {
        var drag = contact()
        drag.rotation = 170
        drag.transform(from: CGSize(width: 50, height: 0), to: CGSize(width: 0, height: 100))
        XCTAssertEqual(drag.rotation, -100, accuracy: 0.001)
        XCTAssertEqual(drag.scale, 1.65)
        XCTAssertTrue(drag.detached)
        drag.transform(from: CGSize(width: 0, height: 100), to: CGSize(width: 0, height: 20))
        XCTAssertEqual(drag.scale, 0.65)
        drag.transform(from: .zero, to: CGSize(width: 20, height: 0))
        XCTAssertEqual(drag.scale, 0.65)
        XCTAssertEqual(drag.rotation, -100, accuracy: 0.001)
        drag.follow(CGSize(width: -100, height: -200))
        XCTAssertEqual(drag.point.x, drag.origin.x - 100)
    }

    func testExpandedAndTurnedStickerAlwaysFitsPage() {
        let page = book.spread
        let radius = book.stickerSide * 1.65 / sqrt(CGFloat(2))
        for x in [page.minX, page.maxX] {
            for y in [page.minY, page.maxY] {
                let p = book.normalized(CGPoint(x: x, y: y), scale: 1.65)
                let center = book.point(x: Double(p.x), y: Double(p.y))
                XCTAssertTrue(page.insetBy(dx: radius, dy: radius).contains(center))
            }
        }
    }

    func testNearestCenterWinsAndExactOverlapUsesPaintOrder() {
        let store = PuffyStickerStore(read: .missing, write: { _ in true })
        let center = book.point(x: 0.5, y: 0.5)
        func hit(_ p: CGPoint) -> Int? {
            book.contact(at: p, page: .forest, board: store.board, visible: [0,1,2,3])?.id
        }
        XCTAssertNil(hit(center))
        XCTAssertEqual(hit(book.slot(0)), 0)
        XCTAssertTrue(store.place(page: .forest, stickerID: 0, x: 0.5, y: 0.5))
        XCTAssertNil(hit(book.slot(0)))
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.51, y: 0.5))
        XCTAssertEqual(hit(center), 0)
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.5, y: 0.5))
        XCTAssertEqual(hit(center), 1)
    }

    func testDenseSheetPacksAndPicksEveryPhysicalSlotWithoutPaging() throws {
        for key in ["fern-brook", "bonbon-salon", "sun-court", "moon-court"] {
          let page = try XCTUnwrap(PuffyStickerPage(rawValue: key))
          let sheet = try XCTUnwrap(page.sheet)
          XCTAssertTrue((15...25).contains(sheet.board.stickers.count))
          for size in [CGSize(width: 667, height: 375), CGSize(width: 1024, height: 768)] {
            var dense = PuffyBookLayout(size: size)
            dense.denseCount = page.order.count
            XCTAssertTrue(dense.dense)
            XCTAssertGreaterThanOrEqual(dense.targetSide, 44)
            XCTAssertGreaterThan(dense.spread.width, size.width * 0.40)
            for (i, id) in page.order.enumerated() {
                let point = dense.slot(i)
                XCTAssertTrue(dense.sheet.insetBy(dx: dense.stickerSide / 2, dy: dense.stickerSide / 2).contains(point))
                XCTAssertEqual(dense.contact(at: point, page: page, board: PuffyStickerBoard(), visible: page.order)?.id, id)
            }
          }
        }
    }

    func testWholeStockMaximizesTheRealPitchWithoutChangingPlacementPlane() throws {
        let page = try XCTUnwrap(PuffyStickerPage(rawValue: "sun-court"))
        let target = try XCTUnwrap(PuffyMannequinSnap.target(stickerID: 0, boardID: page.rawValue))
        let placed = PuffyStickerPlacement(stickerID: 0, x: target.x, y: target.y, scale: 1, rotation: 0)
        for size in [CGSize(width: 667, height: 375), CGSize(width: 724, height: 354),
                     CGSize(width: 1024, height: 768), CGSize(width: 1194, height: 834)] {
            var book = PuffyBookLayout(size: size)
            book.denseCount = page.order.count
            book.mannequin = true
            book.stockFolded = true
            let stock = book.stockSpread
            XCTAssertGreaterThanOrEqual(stock.pitch / book.densePitch, 1.22)
            XCTAssertEqual(stock.columns * (stock.rows - 1) < page.order.count, true)
            var cells: [CGRect] = []
            for i in page.order.indices {
                let point = stock.slot(i)
                let cell = CGRect(x: point.x - stock.pitch / 2, y: point.y - stock.pitch / 2,
                                  width: stock.pitch, height: stock.pitch)
                XCTAssertTrue(stock.rect.contains(cell))
                XCTAssertFalse(cells.contains { $0.intersection(cell).width > 0 && $0.intersection(cell).height > 0 })
                cells.append(cell)
            }
            XCTAssertEqual(book.center(placed, page: page).x, book.point(x: placed.x, y: placed.y).x, accuracy: 0.001)
            XCTAssertTrue(book.stockFolded)
            XCTAssertEqual(book.sheet.width, 0)
        }
    }

    func testFoldedLayoutKeepsNormalizedPlacementAndHidesStockContacts() throws {
        let page = try XCTUnwrap(PuffyStickerPage(rawValue: "sun-court"))
        let target = try XCTUnwrap(PuffyMannequinSnap.target(stickerID: 0, boardID: page.rawValue))
        let piece = PuffyStickerPlacement(stickerID: 0, x: target.x, y: target.y, scale: 1, rotation: 0)
        var open = PuffyBookLayout(size: CGSize(width: 1024, height: 768))
        open.denseCount = 20
        open.mannequin = true
        var focused = open
        focused.stockFolded = true
        XCTAssertEqual(focused.sheet.width, 0)
        XCTAssertGreaterThan(focused.spread.width, open.spread.width)
        XCTAssertGreaterThan(focused.spread.height, 0.90 * focused.size.height)
        for layout in [open, focused] {
            let point = layout.center(piece, page: page)
            XCTAssertEqual((point.x - layout.spread.minX) / layout.spread.width, piece.x, accuracy: 0.001)
            XCTAssertEqual((point.y - layout.spread.minY) / layout.spread.height, piece.y, accuracy: 0.001)
        }
        XCTAssertNil(focused.contact(at: open.slot(0), page: page, board: PuffyStickerBoard(), visible: page.order))
        XCTAssertEqual(open.contact(at: open.slot(0), page: page, board: PuffyStickerBoard(), visible: page.order)?.id, page.order.first)
    }

    func testEveryTapHasDistinctHomeAndSnapLeavesFreePlayAlone() {
        for page in PuffyStickerPage.allCases where PuffyMannequinSnap.target(stickerID: 0, boardID: page.rawValue) == nil {
            var homes: [CGPoint] = []
            for id in page.stickerIDs {
                let home = book.suggestion(page: page, id: id)
                XCTAssertTrue(book.spread.contains(home))
                XCTAssertFalse(homes.contains(home))
                homes.append(home)
                let near = CGPoint(x: home.x - 9, y: home.y)
                let far = CGPoint(x: home.x + 35, y: home.y)
                XCTAssertEqual(book.assisted(near, page: page, id: id, scale: 1),
                               book.normalized(home, scale: 1))
                XCTAssertEqual(book.assisted(far, page: page, id: id, scale: 1),
                               book.normalized(far, scale: 1))
            }
        }
    }

    func testDressingPanelProjectsSavedGarmentAcrossPhoneAndTablet() throws {
        let page = PuffyStickerPage.sunCourt
        let anchor = try XCTUnwrap(PuffyMannequinSnap.target(stickerID: 0, boardID: page.rawValue))
        let piece = PuffyStickerPlacement(stickerID: 0, x: anchor.x, y: anchor.y, scale: 1, rotation: 0)
        for size in [CGSize(width: 667, height: 375), CGSize(width: 1024, height: 768)] {
            var panel = PuffyBookLayout(size: size)
            panel.mannequin = true
            let expected = panel.point(x: anchor.x, y: anchor.y)
            XCTAssertEqual(panel.spread.width / panel.spread.height, 4.0 / 3.0, accuracy: 0.001)
            XCTAssertEqual(panel.center(piece, page: page).x, expected.x, accuracy: 0.001)
            XCTAssertEqual(panel.center(piece, page: page).y, expected.y, accuracy: 0.001)
            XCTAssertEqual(panel.mannequinAnchor(id: 0, page: page, at: expected), anchor)
            XCTAssertNil(panel.mannequinAnchor(id: 0, page: page, at: panel.suggestion(page: page, id: 0)))
            XCTAssertEqual(panel.visualScale(1, page: page, id: 0) * panel.stickerSide,
                           anchor.side * panel.spread.height, accuracy: 0.001)
        }
    }

    func testSymmetricPinchAndEitherFingerHandoffHaveNoPositionJump() {
        for keepLeft in [false, true] {
            var translation = PuffyTranslation()
            translation.rebase(CGPoint(x: 25, y: 50))
            let left = CGPoint(x: 100, y: 150)
            let right = CGPoint(x: 200, y: 150)
            translation.move(left)
            let expected = CGSize(width: 75, height: 100)
            XCTAssertEqual(translation.delta, expected)
            translation.rebase(left, right)
            let a = CGPoint(x: 65, y: 160)
            let b = CGPoint(x: 235, y: 140)
            translation.move(a, b)
            XCTAssertEqual(translation.delta, expected)
            let survivor = keepLeft ? a : b
            translation.rebase(survivor)
            translation.move(survivor)
            XCTAssertEqual(translation.delta, expected)
            translation.move(CGPoint(x: survivor.x - 20, y: survivor.y + 6))
            XCTAssertEqual(translation.delta, CGSize(width: 55, height: 106))
        }
    }
}
