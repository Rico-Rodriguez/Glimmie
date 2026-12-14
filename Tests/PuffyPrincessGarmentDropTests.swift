import Foundation
import XCTest
@testable import Glimmie

final class PuffyPrincessGarmentDropTests: XCTestCase {
    private func dressPoint(_ layout: PuffyPrincessPlayLayout, x: Double, y: Double) -> CGPoint {
        CGPoint(x: layout.panel.minX + CGFloat(x) * layout.panel.width,
                y: layout.panel.minY + CGFloat(y) * layout.panel.height)
    }

    func testCoalescedGestureSeatsAnyMatchingVariantButRejectsWrongZone() throws {
        for size in [CGSize(width: 667, height: 375), CGSize(width: 1024, height: 768)] {
            let layout = PuffyPrincessPlayLayout(size: size)
            let stock = layout.wardrobeCenter
            let grip = PuffyPrincessGrip(start: stock, origin: stock, side: layout.wardrobeSide)
            for id in 0..<18 {
                let slot = try XCTUnwrap(PuffyPrincessDesign.garmentSlot(id))
                let target = try XCTUnwrap(PuffyMannequinSnap.target(stickerID: slot * 2, boardID: "sun-court"))
                let contact = dressPoint(layout, x: target.x + 0.02, y: target.y)
                XCTAssertEqual(PuffyPrincessGarmentDrop.intent(id: id, fromBody: false, grip: grip, finger: contact, layout: layout), .seat)
            }
            let nose = dressPoint(layout, x: 580 / 1200, y: 309 / 900)
            XCTAssertEqual(PuffyPrincessGarmentDrop.intent(id: 12, fromBody: false, grip: grip, finger: nose, layout: layout), .cancel)
            XCTAssertEqual(PuffyPrincessGarmentDrop.intent(id: 50, fromBody: false, grip: grip, finger: stock, layout: layout), .cancel)
        }
    }

    func testRestockRequiresDetachedBodyGarmentMeetingDockAndTapRemainsAvailable() {
        let layout = PuffyPrincessPlayLayout(size: CGSize(width: 667, height: 375))
        let origin = dressPoint(layout, x: 0.48, y: 0.63)
        let grip = PuffyPrincessGrip(start: origin, origin: origin, side: 85)
        func result(_ p: CGPoint, _ motion: PuffyPrincessGrip? = nil) -> PuffyPrincessGarmentDrop.Intent {
            PuffyPrincessGarmentDrop.intent(id: 1, fromBody: true, grip: motion ?? grip, finger: p, layout: layout)
        }
        XCTAssertEqual(result(CGPoint(x: origin.x + 2, y: origin.y)), .tap)
        XCTAssertEqual(result(CGPoint(x: origin.x + 9, y: origin.y)), .cancel)
        XCTAssertEqual(result(layout.wardrobeCenter), .restock)
        XCTAssertEqual(result(dressPoint(layout, x: 0.1, y: 0.1)), .cancel)
        var swept = grip
        swept.follow(layout.wardrobeCenter)
        XCTAssertEqual(result(origin, swept), .cancel, "A returning drag cannot become a tap")
        XCTAssertEqual(result(CGPoint(x: CGFloat.nan, y: 0)), .cancel)
    }
}
