import XCTest
@testable import Glimmie

final class RevealPlateLayoutTests: XCTestCase {
    func testSubjectsStayProportionalAndTheInteractiveBackgroundFillsThePane() {
        for viewport in [CGSize(width: 568, height: 320), CGSize(width: 724, height: 354),
                         CGSize(width: 1024, height: 748), CGSize(width: 1194, height: 790)] {
            let paint = WaterPaintLayout.surface(in: viewport)
            XCTAssertEqual(paint.width + WaterPaintLayout.rail, viewport.width)
            let controls: CGFloat = 240 // Five 48-point buttons.
            let spacing: CGFloat = 5 * 7 + 12 // Include the spacer and vertical padding.
            XCTAssertGreaterThanOrEqual(paint.height, controls + spacing)
            let glass = CGSize(width: viewport.width, height: viewport.height - 59)
            for size in [paint, glass] {
                let pane = CGRect(origin: .zero, size: size)
                let layout = RevealPlateLayout(art: CGSize(width: 400, height: 300), in: pane)
                XCTAssertEqual(layout.background, pane)
                XCTAssertEqual(layout.subject.midX, pane.midX, accuracy: 0.001)
                XCTAssertEqual(layout.subject.height, pane.height)
                XCTAssertEqual(layout.subject.width / layout.subject.height, 4.0 / 3, accuracy: 0.001)
            }
        }
    }
}
