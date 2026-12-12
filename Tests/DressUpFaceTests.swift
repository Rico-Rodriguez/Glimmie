import SwiftUI
import XCTest
@testable import Glimmie

final class DressUpFaceTests: XCTestCase {
    func testHeadRigStaysOnNeckAndMovesWearablesTogether() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        let neck = CGPoint(x: 512, y: 535).applying(DressUpFace.head)
        XCTAssertEqual(neck.x, 512, accuracy: 0.001)
        XCTAssertEqual(neck.y, 535, accuracy: 0.001)
        let heads = art.manifest.items.values.filter { $0.category == "face" }
        XCTAssertEqual(heads.count, 5)
        for face in heads {
            let box = try XCTUnwrap(face.parts.map { $0.bboxRect }.max { $0.width < $1.width })
            let placed = box.applying(DressUpFace.head)
            XCTAssertTrue(placed.contains(neck))
            XCTAssertEqual(placed.height, box.height * 0.9, accuracy: 0.001)
            XCTAssertEqual(placed.width, box.width * 0.9, accuracy: 0.001)
        }
        for category in ["hairBack", "hairFront", "hat", "earrings", "glasses", "face",
                         "eyes", "special", "nose", "mouth", "makeup", "cheeks", "brows"] {
            XCTAssertTrue(DressUpFace.isHead(category), category)
        }
        for category in ["body", "dress", "top", "neck", "hold", "shoes"] {
            XCTAssertFalse(DressUpFace.isHead(category), category)
        }
    }

    func testLinerNeverCoversOvalOrDoublesClosedLash() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        var look = Look.starter
        look.picks["makeup"] = "mk_liner"
        look.picks["eyes"] = "e_sparkle"
        let before = look
        let normal = DressUpFlat.layers(look, .normal, art: art)
        let liner = try XCTUnwrap(normal.first { $0.itemID == "mk_liner" })
        let eye = try XCTUnwrap(normal.first { $0.itemID == "e_sparkle" })
        let face = try XCTUnwrap(normal.first { $0.category == "face" })
        XCTAssertLessThan(face.z, liner.z)
        XCTAssertLessThan(liner.z, eye.z)
        for expression in [Expression.blink, .happy] {
            let layers = DressUpFlat.layers(look, expression, art: art)
            XCTAssertFalse(layers.contains { $0.itemID == "mk_liner" || $0.itemID == "e_sparkle" })
            XCTAssertTrue(layers.contains { $0.category == "special" })
        }
        XCTAssertEqual(look, before)
    }
}
