import SwiftUI
import XCTest
@testable import Glimmie

final class DressUpFitTests: XCTestCase {
    func testDressAndSeparatesUseOnlyTheirOwnSilhouettes() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        func ids(_ category: String) -> [String] {
            art.manifest.items.compactMap { $0.value.category == category ? $0.key : nil }
        }
        var look = Look.starter
        // Include stale saves containing both a dress and separates.
        for dress in ids("dress") {
            look.picks = ["dress": dress, "top": "t_tee", "bottom": "b_skirt", "face": "face_round"]
            let layers = DressUpFlat.layers(look, .normal, art: art)
            XCTAssertFalse(layers.contains { $0.part?.role?.hasPrefix("under") == true }, dress)
            XCTAssertFalse(layers.contains { $0.category == "top" || $0.category == "bottom" }, dress)
            let hem = try XCTUnwrap(layers.last { $0.itemID == dress })
            let face = try XCTUnwrap(layers.first { $0.category == "face" })
            XCTAssertLessThan(hem.z, face.z, dress)
        }
        for top in ids("top") {
            for bottom in ids("bottom") {
                look.picks = ["top": top, "bottom": bottom, "outer": "o_cardigan"]
                let layers = DressUpFlat.layers(look, .normal, art: art)
                // The open vest needs its cream insert. The cardigan must
                // still suppress the tee sleeves, and bottoms cover shorts.
                let under = layers.filter { $0.part?.role?.hasPrefix("under") == true }
                let expected: Set<String> = top == "t_vest" ? ["under"] : []
                XCTAssertEqual(Set(under.compactMap { $0.part?.role }), expected, top + bottom)
                let shirt = try XCTUnwrap(layers.first { $0.itemID == top })
                XCTAssertTrue(under.allSatisfy { $0.category == "body" && $0.z < shirt.z }, top + bottom)
                let pants = try XCTUnwrap(layers.first { $0.itemID == bottom })
                let outer = try XCTUnwrap(layers.first { $0.category == "outer" })
                XCTAssertLessThan(pants.z, shirt.z, bottom)
                if bottom == "b_overalls" {
                    XCTAssertTrue(layers.contains { $0.part?.role == "bib" && $0.z > shirt.z && $0.z < outer.z })
                }
                XCTAssertFalse(layers.contains { $0.category == "top" && $0.part?.role == "sleeve" })
                XCTAssertLessThan(max(pants.z, shirt.z), outer.z)
            }
        }
    }

    func testWarmEarsAndOpenFramesKeepTheEyesVisible() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        let eyes = try XCTUnwrap(art.manifest.items["e_sparkle"])
        let features = eyes.parts.filter { $0.fill != nil }.map { $0.bboxRect }
        XCTAssertEqual(features.count, 4) // two eyes and two paper dots
        for id in ["h_earmuffs", "g_cateye", "g_round", "g_star", "g_heart"] {
            let item = try XCTUnwrap(art.manifest.items[id])
            let paths = art.paths(item: id)
            XCTAssertEqual(paths.count, item.parts.count)
            for (part, path) in zip(item.parts, paths) {
                let fit = DressUpFit.transform(id: id, item: item, part: part, look: .starter, art: art)
                let fitted = path.applying(fit)
                if part.stroke != nil {
                    XCTAssertNotNil(DressUpFlat.strokeRGB(for: part, category: item.category, look: .starter))
                }
                if id != "h_earmuffs", part.fill != nil {
                    XCTAssertLessThan(part.paintOpacity, 0.6, id)
                    continue
                }
                let ink = part.strokeWidth.map { fitted.strokedPath(StrokeStyle(lineWidth: CGFloat($0))) } ?? fitted
                for feature in features {
                    XCTAssertFalse(ink.contains(CGPoint(x: feature.midX, y: feature.midY)), id)
                    if id == "h_earmuffs" {
                        XCTAssertFalse(ink.contains(CGPoint(x: feature.minX, y: feature.midY)), id)
                        XCTAssertFalse(ink.contains(CGPoint(x: feature.maxX, y: feature.midY)), id)
                    }
                }
            }
        }
    }

    func testHeadwearAndEarringsRegisterToTheDollAndPicker() throws {
        let art = try XCTUnwrap(DressUpFlatArt.shared)
        var look = Look.starter
        for (id, item) in art.manifest.items where item.category == "hat" {
            let box = DressUpFit.thumbnail(id: id, item: item, look: look, art: art)
            for part in item.parts where DressUpFit.visible(id, part) {
                let transform = DressUpFit.transform(id: id, item: item, part: part, look: look, art: art)
                let r = part.bboxRect.applying(transform)
                XCTAssertTrue(box.contains(r), id)
                XCTAssertGreaterThanOrEqual(r.minY, 15, id)
            }
            if id == "h_bunny" {
                XCTAssertEqual(box.midX, 512, accuracy: 2)
                // A low, broad band hugging the crown, not tall ears perched on a ball.
                XCTAssertEqual(box.width, 305 * 1.18, accuracy: 2)
                XCTAssertLessThan(box.height, box.width * 0.75)
            }
        }
        for (faceID, face) in art.manifest.items where face.category == "face" {
            look.picks["face"] = faceID
            for (id, item) in art.manifest.items where item.category == "earrings" {
                let box = DressUpFit.thumbnail(id: id, item: item, look: look, art: art)
                for side in 0...1 {
                    let ear = face.parts[side].bboxRect
                    var ornament = CGRect.null
                    for p in item.parts where (p.bboxRect.midX < 512) == (side == 0) {
                        let t = DressUpFit.transform(id: id, item: item, part: p, look: look, art: art)
                        ornament = ornament.union(p.bboxRect.applying(t))
                    }
                    XCTAssertEqual(ornament.midX, ear.midX, accuracy: 2, faceID + id)
                    XCTAssertTrue(ear.contains(CGPoint(x: ornament.midX, y: ornament.minY)))
                    XCTAssertEqual(box.contains(ornament), side == 0)
                }
            }
        }
    }
}
