import SwiftUI
import XCTest
@testable import Glimmie

final class DressUpFaceTests: XCTestCase {
    func testHeadRigStaysOnNeckAndMovesWearablesTogether() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        let neck = CGPoint(x: 512, y: 538).applying(DressUpFace.head)
        XCTAssertEqual(neck.x, 512, accuracy: 0.001)
        XCTAssertEqual(neck.y, 514, accuracy: 0.001)
        // The tailored body contains its own skin bridge, not a runtime insert.
        let bridge = try XCTUnwrap(DressUpFlat.layers(.starter, .normal).first {
            $0.category == "body" && $0.part?.role == "neck" && $0.part?.tintRole == "skin"
        })
        XCTAssertTrue(try XCTUnwrap(bridge.path).contains(neck))
        let heads = art.manifest.items.values.filter { $0.category == "face" }
        XCTAssertEqual(heads.count, 5)
        for face in heads {
            let box = try XCTUnwrap(face.parts.map { $0.bboxRect }.max { $0.width < $1.width })
            let placed = box.applying(DressUpFace.head)
            XCTAssertTrue(placed.contains(CGPoint(x: neck.x, y: neck.y - 1)))
            XCTAssertEqual(placed.height, box.height * 0.67, accuracy: 0.001)
            XCTAssertEqual(placed.width, box.width * 0.67, accuracy: 0.001)
        }
        for category in ["hairBack", "hairFront", "hat", "earrings", "glasses", "face",
                         "eyes", "special", "nose", "mouth", "makeup", "cheeks", "brows"] {
            XCTAssertTrue(DressUpFace.isHead(category), category)
        }
        for category in ["body", "dress", "top", "neck", "hold", "shoes"] {
            XCTAssertFalse(DressUpFace.isHead(category), category)
        }
    }

    func testPaintedLipsKeepTheirSavedCoordinatesOnBothRigs() throws {
        let lip = BeautyStroke(tool: "lip", color: "#E2857E", pts: [290, 388, 310, 388])
        let line = BeautyPainter.lipLine(lip)
        XCTAssertEqual(line.boundingRect.midY, BeautyPainter.lipsCenter.y, accuracy: 0.01)
        XCTAssertEqual(line.applying(DressUpFlat.faceTransform).boundingRect.midY, 470.5, accuracy: 0.01)
        XCTAssertEqual(lip.points.map(\.y), [388, 388])
        let flat = try XCTUnwrap(DressUpFlatArt.shared)
        for (id, face) in flat.manifest.items where face.category == "face" {
            let i = try XCTUnwrap(face.parts.firstIndex { $0.tintRole == "complexion" })
            let clip = try XCTUnwrap(flat.paths(item: id)[safe: i])
            XCTAssertTrue(clip.contains(CGPoint(x: 512, y: 470.5)), id)
            XCTAssertFalse(clip.contains(CGPoint(x: 300, y: 412)), id)
        }
    }

    func testSampleBRegistrationAndEightWarmPalettes() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        let eye = try XCTUnwrap(art.manifest.items["e_sparkle"]?.parts.first)
        let anchor = CGPoint(x: 240, y: 318).applying(DressUpFlat.faceTransform)
        XCTAssertEqual(eye.bboxRect.midX, anchor.x, accuracy: 0.1)
        XCTAssertEqual(eye.bboxRect.midY, anchor.y, accuracy: 0.1)
        let mouth = CGPoint(x: 300, y: 368).applying(DressUpFlat.faceTransform)
        XCTAssertTrue(try XCTUnwrap(art.manifest.items["m_smile"]?.parts.first).bboxRect.contains(mouth))
        let shadow = try XCTUnwrap(art.manifest.items["face_round"]?.parts.first { $0.tintRole == "complexion" })
        let glow = try XCTUnwrap(art.manifest.items["b_soft"]?.parts.first)
        var shades = Set<Int>(), blush = Set<Int>()
        for tone in 0..<8 {
            var look = Look.starter
            look.skin = tone
            let lower = try XCTUnwrap(DressUpFlat.rgb(for: shadow, category: "face", look: look))
            XCTAssertGreaterThan(lower.r, lower.g)
            XCTAssertGreaterThan(lower.g, lower.b)
            XCTAssertLessThan(lower.luminance, DressUpArt.shared.skin[tone].luminance)
            shades.insert(lower.hexInt)
            blush.insert(try XCTUnwrap(DressUpFlat.rgb(for: glow, category: "cheeks", look: look)).hexInt)
            let source = try XCTUnwrap(DressUpArt.shared.items["face_round"])
            XCTAssertEqual(look.paints(for: source).main, lower)
        }
        XCTAssertEqual(shades.count, 8)
        XCTAssertEqual(blush.count, 8)
    }

    func testAllBackStylesHaveOneReplaceableFringeAndNoDoublePaint() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        for id in try XCTUnwrap(DressUpArt.shared.category("hairBack")).items {
            var look = Look.starter
            look.picks["hairBack"] = id
            let custom = DollPainter.layers(look, .normal)
            XCTAssertFalse(custom.contains { $0.2.id == id && $0.0.z >= 40 }, id)
            look.picks["hairFront"] = nil
            XCTAssertTrue(DollPainter.layers(look, .normal).contains { $0.2.id == id && $0.0.z >= 40 }, id)
            XCTAssertTrue(DressUpFlat.layers(look, .normal, art: art).contains {
                $0.itemID == id && $0.part?.role == "hairSplitFront" && $0.z > 40
            }, id)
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
