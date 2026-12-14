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
        let page = PuffyBookLayout.spread
        let radius = PuffyBookLayout.stickerSide * 1.65 / sqrt(CGFloat(2))
        for x in [page.minX, page.maxX] {
            for y in [page.minY, page.maxY] {
                let p = PuffyBookLayout.normalized(CGPoint(x: x, y: y), scale: 1.65)
                let center = PuffyBookLayout.point(x: Double(p.x), y: Double(p.y))
                XCTAssertTrue(page.insetBy(dx: radius, dy: radius).contains(center))
            }
        }
    }

    func testNearestCenterWinsAndExactOverlapUsesPaintOrder() {
        let store = PuffyStickerStore(read: .missing, write: { _ in true })
        let center = PuffyBookLayout.point(x: 0.5, y: 0.5)
        func hit(_ p: CGPoint) -> Int? {
            PuffyBookLayout.contact(at: p, page: .forest, board: store.board)?.id
        }
        XCTAssertNil(hit(center))
        XCTAssertEqual(hit(PuffyBookLayout.slot(0)), 0)
        XCTAssertTrue(store.place(page: .forest, stickerID: 0, x: 0.5, y: 0.5))
        XCTAssertNil(hit(PuffyBookLayout.slot(0)))
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.51, y: 0.5))
        XCTAssertEqual(hit(center), 0)
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.5, y: 0.5))
        XCTAssertEqual(hit(center), 1)
    }

    func testEveryTapHasDistinctHomeAndSnapLeavesFreePlayAlone() {
        for page in PuffyStickerPage.allCases {
            var homes: [CGPoint] = []
            for id in PuffyStickerPage.stickerIDs {
                let home = PuffyBookLayout.suggestion(page: page, id: id)
                XCTAssertTrue(PuffyBookLayout.spread.insetBy(dx: 67, dy: 67).contains(home))
                XCTAssertFalse(homes.contains(home))
                homes.append(home)
                let near = CGPoint(x: home.x - 9, y: home.y)
                let far = CGPoint(x: home.x + 35, y: home.y)
                XCTAssertEqual(PuffyBookLayout.assisted(near, page: page, id: id, scale: 1),
                               PuffyBookLayout.normalized(home, scale: 1))
                XCTAssertEqual(PuffyBookLayout.assisted(far, page: page, id: id, scale: 1),
                               PuffyBookLayout.normalized(far, scale: 1))
            }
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
