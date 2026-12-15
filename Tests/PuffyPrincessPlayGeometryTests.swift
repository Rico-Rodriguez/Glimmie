import XCTest
@testable import Glimmie

final class PuffyPrincessPlayGeometryTests: XCTestCase {
    func testEighteenBigGlossyWardrobeStickersFitOnOneDenseSheetWithoutClipping() {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 724, height: 354),
                     CGSize(width: 1024, height: 768)] {
            let g = PuffyPrincessPlayLayout(size: size)
            let ids = (0..<g.wardrobePages).flatMap { g.wardrobeIDs(page: $0) }
            // Slot-row order: one garment family per row, variants across.
            XCTAssertEqual(ids, (0..<6).flatMap { [$0 * 2, $0 * 2 + 1, 12 + $0] })
            XCTAssertEqual(Set(ids), Set(0..<18))
            for row in 0..<6 {
                XCTAssertEqual(Set(ids[row * 3..<(row + 1) * 3].compactMap(PuffyPrincessDesign.garmentSlot)), [row])
            }
            XCTAssertEqual(g.wardrobePages, 1, "All 18 wardrobe stickers fit on one dense sheet")
            XCTAssertGreaterThanOrEqual(g.wardrobeSide, 50)
            if size.width >= 1000 {
                XCTAssertGreaterThanOrEqual(g.wardrobeSide, 115, "iPad stickers must be BIG IRL scale")
            }
            let height = g.wardrobeGridHeight
            XCTAssertGreaterThan(g.wardrobeCenter.y - height / 2, 0)
            XCTAssertLessThan(g.wardrobeCenter.y + height / 2, size.height)
            XCTAssertLessThanOrEqual(g.choiceWidth * 1.5 + 10, size.height)
            for id in ids {
                let page = g.page(forGarment: id)
                let p = g.wardrobeSlot(id, page: page)
                XCTAssertNotNil(p)
                if let p { XCTAssertTrue(g.wardrobeSheetRect.contains(p)) }
            }
        }
    }

    func testFullViewportZeroMarginDressingAndAutoTuckingPeelDock() {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 724, height: 354),
                     CGSize(width: 1024, height: 768)] {
            let g = PuffyPrincessPlayLayout(size: size, hasStock: true)
            // Full-height dressing chamber: panel covers entire dressingRegion with zero pink letterboxing!
            XCTAssertEqual(g.panel.width / g.panel.height, 4.0 / 3.0, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(g.panel.height, g.dressingRegion.height - 0.001)
            XCTAssertTrue(g.panel.insetBy(dx: -0.001, dy: -0.001).contains(g.dressingRegion))
            XCTAssertFalse(g.dressingRegion.intersects(g.wardrobeSheetRect))
            XCTAssertGreaterThan(g.stockSide, 100)
            let canonical = CGRect(x: 280, y: 120, width: 640, height: 640)
            let fit = g.project(canonical)
            XCTAssertEqual(fit.width, fit.height, accuracy: 0.001)
            XCTAssertTrue(g.panel.contains(fit))

            let area = g.stageArea
            XCTAssertFalse(area.intersects(g.stockTarget))
            XCTAssertTrue(g.stageBackdrop.insetBy(dx: -0.001, dy: -0.001)
                .contains(CGRect(origin: .zero, size: size)))

            // When all dressed princesses are placed (hasStock == false), peel dock tucks away completely!
            let panoramic = PuffyPrincessPlayLayout(size: size, hasStock: false)
            XCTAssertEqual(panoramic.peelDockWidth, 0)
            XCTAssertGreaterThan(panoramic.stageArea.width, g.stageArea.width + 100)
            for p in [panoramic.stageArea.origin, CGPoint(x: panoramic.stageArea.maxX, y: panoramic.stageArea.maxY)] {
                let stored = panoramic.placement(for: p)
                let center = panoramic.point(x: Double(stored.x), y: Double(stored.y))
                let pad = panoramic.seatedSide / 2
                XCTAssertGreaterThanOrEqual(center.x - pad, panoramic.stageArea.minX - 0.01)
                XCTAssertGreaterThanOrEqual(center.y - pad, panoramic.stageArea.minY - 0.01)
                XCTAssertLessThanOrEqual(center.x + pad, panoramic.stageArea.maxX + 0.01)
                XCTAssertLessThanOrEqual(center.y + pad, panoramic.stageArea.maxY + 0.01)
            }
        }
    }

    func testStageBleedCoversCutoutsButPreservesSafeNormalizedContacts() {
        let g = PuffyPrincessPlayLayout(size: CGSize(width: 724, height: 354),
                                        left: 45, right: 45, top: 0, bottom: 12, hasStock: true)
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
