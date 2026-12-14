import XCTest
@testable import Glimmie

final class WindowFogArtTests: XCTestCase {
    func testAllPublishedPlatesParseEveryAuthoredShape() {
        XCTAssertEqual(WindowFogArt.ids, ["garden", "lantern", "seaside"])
        XCTAssertTrue(WindowFogArt.ids.allSatisfy(WindowFogArt.hasCompleteArtwork))
        XCTAssertFalse(WindowFogArt.hasCompleteArtwork("missing"))
    }
}
