import XCTest
@testable import Glimmie

final class PuffyPrincessPlayGeometryTests: XCTestCase {
    func testEighteenRealWardrobeSlotsRemainReachableWithoutClipping() {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 724, height: 354),
                     CGSize(width: 1024, height: 768)] {
            let g = PuffyPrincessPlayLayout(size: size)
            let ids = (0..<g.wardrobePages).flatMap { g.wardrobeIDs(page: $0) }
            XCTAssertEqual(ids, Array(0..<18))
            XCTAssertGreaterThanOrEqual(g.wardrobeSide, 44)
            let pager: CGFloat = g.wardrobePages > 1 ? 48 : 0
            let height = CGFloat(g.wardrobeRows) * g.wardrobeSide + CGFloat(g.wardrobeRows - 1) * 4 + pager
            XCTAssertGreaterThan(g.wardrobeCenter.y - height / 2, 0)
            XCTAssertLessThan(g.wardrobeCenter.y + height / 2, size.height)
            XCTAssertLessThanOrEqual(g.choiceWidth * 1.5 + 8, size.height)
            XCTAssertEqual(g.wardrobePages, size.width < 900 ? 2 : 1)
            for id in ids {
                let page = g.page(forGarment: id)
                let p = g.wardrobeSlot(id, page: page)
                XCTAssertNotNil(p)
                if let p { XCTAssertTrue(g.wardrobeBounds.contains(p)) }
                if g.wardrobePages > 1 { XCTAssertNil(g.wardrobeSlot(id, page: 1 - page)) }
            }
        }
    }

    func testWholeStickerFitsPhoneAndTabletWithStockSeparated() {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 724, height: 354),
                     CGSize(width: 1024, height: 768)] {
            let g = PuffyPrincessPlayLayout(size: size)
            XCTAssertEqual(g.panel.width / g.panel.height, 4.0 / 3.0, accuracy: 0.001)
            XCTAssertFalse(g.panel.intersects(g.stockTarget))
            XCTAssertGreaterThan(g.stockSide, 80)
            XCTAssertGreaterThanOrEqual(g.wardrobeSide, 44)
            XCTAssertLessThanOrEqual(g.wardrobeSide * CGFloat(g.wardrobeColumns)
                + 4 * CGFloat(g.wardrobeColumns - 1), g.dock - 8)
            let canonical = CGRect(x: 280, y: 120, width: 640, height: 640)
            let fit = g.project(canonical)
            XCTAssertEqual(fit.width, fit.height, accuracy: 0.001)
            XCTAssertTrue(g.panel.contains(fit))
            let area = g.stageArea
            XCTAssertFalse(area.intersects(g.stockTarget))
            XCTAssertTrue(g.stageBackdrop.insetBy(dx: -0.001, dy: -0.001)
                .contains(CGRect(origin: .zero, size: size)))
            XCTAssertGreaterThanOrEqual(area.height, g.panel.height)
            for p in [area.origin, CGPoint(x: area.maxX, y: area.maxY)] {
                let stored = g.placement(for: p)
                let center = g.point(x: Double(stored.x), y: Double(stored.y))
                let pad = g.seatedSide / 2
                XCTAssertGreaterThanOrEqual(center.x - pad, area.minX)
                XCTAssertGreaterThanOrEqual(center.y - pad, area.minY)
                XCTAssertLessThanOrEqual(center.x + pad, area.maxX)
                XCTAssertLessThanOrEqual(center.y + pad, area.maxY)
            }
        }
    }

    func testStageBleedCoversCutoutsButPreservesSafeNormalizedContacts() {
        let g = PuffyPrincessPlayLayout(size: CGSize(width: 724, height: 354),
                                        left: 45, right: 45, top: 0, bottom: 12)
        let frame = g.stageBackdrop.insetBy(dx: -0.001, dy: -0.001)
        XCTAssertTrue(frame.contains(CGRect(x: -45, y: 0, width: 814, height: 366)))
        let saved = CGPoint(x: 0.39, y: 0.66)
        let center = g.stageCenter(x: saved.x, y: saved.y, scale: 1.22)
        let encoded = g.placement(for: center, scale: 1.22)
        XCTAssertEqual(encoded.x, saved.x, accuracy: 0.001)
        XCTAssertEqual(encoded.y, saved.y, accuracy: 0.001)
        XCTAssertFalse(g.stockTarget.contains(center))
    }

    func testCurlKeepsTheStartingGripUnderTheFingerAndDoesNotRedetachOnReversal() {
        let center = CGPoint(x: 200, y: 150)
        let start = CGPoint(x: 161, y: 151)
        var held = PuffyPrincessGrip(start: start, origin: center, side: 100)
        held.follow(CGPoint(x: 165, y: 151))
        XCTAssertFalse(held.moved)
        XCTAssertEqual(held.progress, 0)
        held.follow(CGPoint(x: 180, y: 151))
        XCTAssertTrue(held.moved)
        XCTAssertEqual(held.axis, 0)
        XCTAssertGreaterThan(held.progress, 0)
        XCTAssertLessThan(held.progress, 1)
        XCTAssertEqual(held.point.x, 219)
        held.follow(CGPoint(x: 195, y: 151))
        XCTAssertEqual(held.progress, 1)
        held.follow(start)
        XCTAssertEqual(held.progress, 1)
        XCTAssertTrue(held.moved)
        XCTAssertEqual(held.point, center)
        held.follow(CGPoint(x: CGFloat.nan, y: .zero))
        XCTAssertEqual(held.point, center)
    }
}
