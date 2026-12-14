import XCTest
@testable import Glimmie

final class WaterPaintContactFXTests: XCTestCase {
    func testContactMarkStaysFiniteAndLocal() {
        XCTAssertEqual(WaterPaintContactFX.safeDiameter(.nan), 28)
        XCTAssertEqual(WaterPaintContactFX.safeDiameter(.infinity), 28)
        XCTAssertEqual(WaterPaintContactFX.safeDiameter(-10), 12)
        XCTAssertEqual(WaterPaintContactFX.safeDiameter(240), 120)
        XCTAssertEqual(WaterPaintContactFX.safeDiameter(48), 48)
    }
}
