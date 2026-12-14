import XCTest
@testable import Glimmie

final class BubbleGardenArtTests: XCTestCase {
    func testEachSceneAndRevealParsesEveryCanonicalShape() {
        XCTAssertEqual(BubbleGardenArt.sceneIDs, ["meadow", "pond", "twilight"])
        XCTAssertEqual(BubbleGardenArt.revealIDs, ["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"])
        let ids = BubbleGardenArt.sceneIDs + BubbleGardenArt.revealIDs
        XCTAssertEqual(Set(ids).count, 9)
        XCTAssertTrue(ids.allSatisfy(BubbleGardenArt.hasCompleteArtwork))
        XCTAssertFalse(BubbleGardenArt.hasCompleteArtwork("missing"))
    }
}
