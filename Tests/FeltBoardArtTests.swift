import XCTest
@testable import Glimmie

final class FeltBoardArtTests: XCTestCase {
    func testAllSixScenesHaveFourDistinctFullyParsedStitchedPieces() {
        let scenes = FeltBoardArt.sceneIDs
        XCTAssertEqual(scenes, ["princess", "unicorn", "mermaid", "fairy", "bakery", "aquarium"])
        var pieces = Set<String>()
        for scene in scenes {
            XCTAssertTrue(FeltBoardArt.hasCompleteArtwork(scene, scene: true), scene)
            let catalog = FeltBoardArt.catalog(scene)
            XCTAssertEqual(catalog.count, 4, scene)
            for id in catalog {
                XCTAssertTrue(pieces.insert(id).inserted, id)
                XCTAssertTrue(FeltBoardArt.hasCompleteArtwork(id, scene: false), id)
            }
        }
        XCTAssertEqual(pieces.count, 24)
        XCTAssertTrue(FeltBoardArt.catalog("unknown").isEmpty)
    }
}
