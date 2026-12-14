import XCTest
@testable import Glimmie

final class AccessColorTests: XCTestCase {
    func testSpokenPaletteUsesColorRatherThanCode() {
        XCTAssertEqual(AccessColor.name(hex: "#FFFFFF"), "White")
        XCTAssertEqual(AccessColor.name(hex: "ff0000"), "Red")
        XCTAssertEqual(AccessColor.name(rgb: RGB(0, 0, 1)), "Blue")
        XCTAssertEqual(AccessColor.name(hex: "#zz2233"), "Custom color")
        XCTAssertEqual(AccessColor.name(rgb: RGB(.nan, 1, 1)), "Custom color")
    }

    func testSpokenArtKeysSplitWordsAndNumbers() {
        XCTAssertEqual(AccessColor.words("mintSwirl_12-A"), "mint Swirl 12 A")
        XCTAssertEqual(AccessColor.words("  bow_1__"), "bow 1")
    }
}
