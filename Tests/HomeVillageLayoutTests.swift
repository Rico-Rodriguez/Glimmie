import Foundation
import XCTest
@testable import Glimmie

final class HomeVillageLayoutTests: XCTestCase {
    func testEveryExistingRouteAppearsOnceAndReturnsToItsPage() {
        let routes = ["dressup", "coloring", "petvet", "bakery", "icecream", "pizza", "garden",
                      "spa", "aquarium", "potionlab", "salon", "tidy", "fairies",
                      "puffy-stickers", "water-paint", "window-fog", "bubble-garden", "felt-board"]
        let doors = HomeVillageLayout.ordered(routes)
        XCTAssertEqual(Array(doors.prefix(3)), ["puffy-stickers", "dressup", "petvet"])
        XCTAssertEqual(doors.count, routes.count)
        XCTAssertEqual(Set(doors), Set(routes))
        XCTAssertEqual(HomeVillageLayout.page(for: "puffy-stickers", in: doors), 0)
        for (index, id) in doors.enumerated() {
            XCTAssertEqual(HomeVillageLayout.page(for: id, in: doors), index / 3)
        }
        XCTAssertNil(HomeVillageLayout.page(for: "not-a-room", in: doors))
    }

    func testDoorsRemainLargeWithSeparateArrowsAndHero() {
        for size in [CGSize(width: 568, height: 222), CGSize(width: 667, height: 289),
                     CGSize(width: 1024, height: 676)] {
            let layout = HomeVillageLayout(size: size)
            XCTAssertGreaterThan(layout.doorWidth, 90)
            XCTAssertGreaterThan(layout.doorCenter(0).x - layout.doorWidth / 2,
                                 layout.arrowCenter(next: false).x + HomeVillageLayout.arrowSide / 2)
            XCTAssertLessThan(layout.doorCenter(2).x + layout.doorWidth / 2,
                              layout.arrowCenter(next: true).x - HomeVillageLayout.arrowSide / 2)
            XCTAssertLessThanOrEqual(layout.doorFoot, layout.heroCenter.y - layout.heroSide / 2)
            XCTAssertGreaterThan(layout.doorCenter(0).y - layout.doorHeight / 2, 0)
            let sign = layout.doorSignRect
            XCTAssertGreaterThanOrEqual(sign.width, 44)
            XCTAssertEqual(sign.midX, layout.doorWidth / 2, accuracy: 0.001)
            XCTAssertEqual(sign.midY, layout.doorHeight * 0.66, accuracy: 0.001)
            XCTAssertTrue(CGRect(x: 0, y: 0, width: layout.doorWidth, height: layout.doorHeight).contains(sign))
        }
    }
}
