import Foundation
import XCTest
@testable import Glimmie

final class WaterPaintDampTrailTests: XCTestCase {
    func testMoistureSpreadsThenDriesWithoutLeavingMaterialState() throws {
        let fresh = try XCTUnwrap(WaterPaintDampTrail.pose(age: 0))
        let bloom = try XCTUnwrap(WaterPaintDampTrail.pose(age: 0.22))
        let drying = try XCTUnwrap(WaterPaintDampTrail.pose(age: 0.54))
        XCTAssertGreaterThan(bloom.spread, fresh.spread)
        XCTAssertEqual(drying.spread, bloom.spread)
        XCTAssertEqual(drying.moisture, 0.12, accuracy: 0.0001)
        XCTAssertNil(WaterPaintDampTrail.pose(age: 0.86))
        XCTAssertNil(WaterPaintDampTrail.pose(age: -.infinity))
    }

    func testDropsStayLocalizedBoundedAndPruneWhenNewContactArrives() {
        var trail = WaterPaintDampTrail()
        trail.add(.zero, at: 0)
        trail.add(CGPoint(x: 9, y: 0), at: 0.01)
        XCTAssertEqual(trail.deposits.count, 1)
        for i in 1...50 {
            trail.add(CGPoint(x: i * 10, y: 0), at: 0.01 + Double(i) * 0.01)
        }
        XCTAssertEqual(trail.deposits.map(\.point.x), (42...50).map { CGFloat($0 * 10) })
        trail.add(CGPoint(x: 30, y: 40), at: 2)
        XCTAssertEqual(trail.deposits.map(\.point), [CGPoint(x: 30, y: 40)])
    }
}
