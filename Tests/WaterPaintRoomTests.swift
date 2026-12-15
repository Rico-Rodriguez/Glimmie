import XCTest
@testable import Glimmie

final class WaterPaintRoomTests: XCTestCase {
    func testEachOriginalPictureParsesAndHasAStandaloneHomeRoute() {
        XCTAssertEqual(WaterPaintArt.ids, WaterPaintScene.allCases.map(\.rawValue))
        XCTAssertTrue(WaterPaintArt.ids.allSatisfy(WaterPaintArt.hasCompleteArtwork))
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == WaterPaintGame.entry.id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == WaterPaintGame.entry.id })
    }

    func testQuadraticCurveScenesHaveCompleteArtwork() {
        XCTAssertTrue(WaterPaintArt.hasCompleteArtwork("castle-garden"))
        XCTAssertTrue(WaterPaintArt.hasCompleteArtwork("reef-parade"))
    }
}
