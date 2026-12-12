import SwiftUI
import XCTest
@testable import Glimmie

final class DressUpGlyphTests: XCTestCase {
    @MainActor
    func testAllTrayRoutesHaveParsedDrawings() {
        let groups = ["me", "clothes", "sets", "extras", "scene"]
        let tabs = MeSubTab.allCases.map(\.rawValue)
        let categories = DressUpArt.shared.categories.map(\.id)
        for id in groups + tabs + categories {
            XCTAssertTrue(DressUpGlyph.hasDrawing(id), id)
        }
    }

    func testFeatureCropsKeepSmallChoicesLegible() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        for (id, item) in art.manifest.items
        where ["eyes", "brows", "nose", "mouth", "cheeks", "makeup"].contains(item.category) {
            let crop = try XCTUnwrap(DressUpFlatPainter.detailBox(id, category: item.category), id)
            XCTAssertEqual(crop.midX, 512, id)
            XCTAssertLessThan(crop.width, 400, id)
            if item.category == "nose" {
                for part in item.parts { XCTAssertTrue(crop.contains(part.bboxRect), id) }
            }
        }
    }
}
