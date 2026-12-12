import SwiftUI
import XCTest
@testable import Glimmie

/// Sunlit Storybook DressUp flat integration: the shared girl is the model,
/// every wardrobe/hair/face id, background and pet has flat art, paint order
/// and tint behavior match the old doll, and saves/fallback are untouched.
final class DressUpFlatTests: XCTestCase {

    private func flat() throws -> DressUpFlatArt {
        try XCTUnwrap(DressUpFlatArt.shared,
                      "bundled storybook-dressup.json must load and validate")
    }

    func testOpenEyesHaveOnePaperCatchDotPerEye() throws {
        let items = try flat().manifest.items
        for (id, item) in items where item.category == "eyes" {
            // Exclude horizontal lash details on the cat-eye variant.
            let ovals = item.parts.filter {
                $0.tintRole == "eye" && $0.fill != nil && $0.bboxRect.width <= $0.bboxRect.height
            }
            let dots = item.parts.filter { $0.fill == "#FDF8EE" }
            XCTAssertEqual(dots.count, ovals.count, id)
            for oval in ovals {
                let catches = dots.filter { oval.bboxRect.contains($0.bboxRect) }
                XCTAssertEqual(catches.count, 1, id)
            }
        }
    }

    func testHairThumbnailKeepsAuthoredSplitAfterFaceUnlessFringeReplacesIt() throws {
        let art = try flat()
        var look = Look.starter
        for id in ["hb_bob", "hb_long", "hb_wavy", "hb_twintails", "hb_sidepony"] {
            let item = try XCTUnwrap(art.manifest.items[id])
            let split = item.parts.indices.filter { item.parts[$0].role == "hairSplitFront" }
            XCTAssertFalse(split.isEmpty, id)
            look.picks["hairFront"] = nil
            let natural = DressUpFlatPainter.hairPreviewParts(id, look: look, art: art)
            XCTAssertTrue(natural.contains { $0.id == (look.picks["face"] ?? "face_round") }, id)
            XCTAssertEqual(natural.suffix(split.count).map { $0.id }, Array(repeating: id, count: split.count))
            XCTAssertEqual(natural.suffix(split.count).map { $0.index }, split)
            look.picks["hairFront"] = "hf_classic"
            let styled = DressUpFlatPainter.hairPreviewParts(id, look: look, art: art)
            XCTAssertFalse(styled.contains { $0.id == id && split.contains($0.index) }, id)
            XCTAssertEqual(styled.last?.id, "hf_classic")
        }
    }

    func testEveryHairPreviewIncludesFullStyleAndLayeredScalp() throws {
        let art = try flat()
        let styles = art.manifest.items.filter { ["hairBack", "hairFront"].contains($0.value.category) }
        XCTAssertEqual(Set(styles.keys), Set(DressUpFlatHair.frames.keys))
        for (id, item) in styles {
            let preview = DressUpFlatHair.preview(id, look: .starter, art: art)
            let frame = try XCTUnwrap(DressUpFlatHair.frames[id])
            XCTAssertTrue(preview.box.contains(frame), id)
            let face = try XCTUnwrap(preview.layers.firstIndex { $0.category == "face" })
            let crowns = preview.layers.indices.filter { preview.layers[$0].z == DressUpFlatHair.crownZ }
            XCTAssertEqual(crowns.count, 1, id)
            let crown = try XCTUnwrap(crowns.first)
            XCTAssertLessThan(face, crown, id)
            XCTAssertTrue(preview.layers.prefix(face).contains { $0.category == "hairBack" }, id)
            if item.category == "hairBack" {
                XCTAssertTrue(preview.layers.prefix(face).contains { $0.itemID == id }, id)
            } else {
                XCTAssertTrue(preview.layers.dropFirst(crown + 1).contains { $0.itemID == id }, id)
            }
        }
    }

    func testPickerAndDollPaintOpacityUsesAuthoredCheekAndNoseValues() throws {
        let items = try flat().manifest.items
        for (id, value) in [("b_rosy", 0.7), ("b_soft", 0.45), ("n_blush", 0.6)] {
            let item = try XCTUnwrap(items[id])
            XCTAssertTrue(item.parts.contains { $0.paintOpacity == value }, id)
        }
        let opaque = try XCTUnwrap(items["hb_long"]?.parts.first { $0.opacity == nil })
        XCTAssertEqual(opaque.paintOpacity, 1)
    }

    // MARK: Manifest completeness vs inventory

    func testManifestCoversEveryCategoryItemBackgroundAndPet() throws {
        let manifest = try flat().manifest
        let art = DressUpArt.shared
        XCTAssertEqual(manifest.schema, FlatManifest.schemaID)
        XCTAssertEqual(manifest.validationErrors(), [])
        // The 12 procedural Hanbok / jewel-fairy pieces have no flat asset
        // yet; they stay wearable as legacy layers (tested below).
        let procedural: Set<String> = ["t_jeogori", "b_chima", "n_norigae", "h_jokduri",
                                       "h_daenggi", "d_jewelfairy", "h_hearttiara",
                                       "w_jewelwings", "p_starwand", "p_heartcompact",
                                       "h_hanbokCrown", "p_fairyWand"]
        for category in art.categories where category.id != "skin" && category.id != "bg" {
            for id in category.items where !procedural.contains(id) {
                let item = try XCTUnwrap(manifest.items[id],
                                         "missing flat item \(id) (\(category.id))")
                XCTAssertEqual(item.category, category.id, id)
                if !id.hasSuffix("_none") {
                    XCTAssertFalse(item.parts.isEmpty, id)
                }
            }
        }
        // 220 category items + eyes_closed/eyes_happy expression swaps.
        XCTAssertEqual(manifest.items.count, 222)
        let bgIDs = try XCTUnwrap(art.category("bg")).items
        XCTAssertEqual(bgIDs.count, 16)
        for id in bgIDs {
            XCTAssertNotNil(manifest.backgrounds[id], "missing background \(id)")
            XCTAssertNotNil(try flat().backgroundImage(id), "missing backdrop PNG \(id)")
        }
        XCTAssertEqual(PetArt.shared.order.count, 20)
        for kind in PetArt.shared.order {
            let pet = try XCTUnwrap(manifest.pets[kind], "missing flat pet \(kind)")
            XCTAssertFalse(pet.parts.isEmpty, kind)
            // Feet baseline on the 600x660 pet canvas.
            let bbox = pet.bbox
            XCTAssertEqual(bbox[1] + bbox[3], 622, accuracy: 16, kind)
            XCTAssertEqual(bbox[0] + bbox[2] / 2, 300, accuracy: 40, kind)
        }
    }

    func testNoNearBlackAndEveryPathParses() throws {
        let manifest = try flat().manifest
        for (id, item) in manifest.items {
            for part in item.parts {
                for hex in [part.fill, part.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: hex), "\(id) \(hex)")
                }
                XCTAssertNotNil(StorybookPathParser.path(part.d), id)
            }
        }
    }

    // MARK: Paint order / anchors

    func testPaintOrderAnchors() throws {
        let manifest = try flat().manifest
        func z(_ id: String) throws -> Int { try XCTUnwrap(manifest.items[id]).z }
        XCTAssertLessThan(try z("hb_long"), 20, "hairBack behind body")
        XCTAssertGreaterThan(try z("hf_classic"), try z("e_sparkle"), "hairFront above eyes")
        XCTAssertLessThan(try z("mk_shadow"), try z("e_sparkle"), "mk_shadow under eyes")
        XCTAssertGreaterThan(try z("mk_gems"), try z("e_sparkle"), "other makeup over eyes")
        XCTAssertGreaterThan(try z("er_pearl"), try z("hf_classic"), "earrings over hairFront")
        XCTAssertLessThan(try z("w_fairy"), try z("hb_long"), "wings behind hairBack")
        XCTAssertGreaterThan(try z("p_wand"), try z("h_crown"), "hold on top")
        XCTAssertLessThan(try z("s_frilly"), try z("sh_maryjane"), "socks under shoes")
        XCTAssertLessThan(try z("d_princess"), try z("o_cardigan"), "outer over dress")
    }

    func testFringeSitsAboveEyesAndEarringsAtEars() throws {
        let manifest = try flat().manifest
        // Fringe center-bottom is anchored at y360, eyes at y395: the bulk of
        // every hairFront stays above the eye line.
        for category in ["hairFront"] {
            for id in DressUpArt.shared.category(category)?.items ?? [] {
                let item = try XCTUnwrap(manifest.items[id])
                XCTAssertLessThan(item.bbox[1], 360, id)
            }
        }
        // Split earring parts land at both ears (x318 / x706), not as one
        // oversized pair in the middle.
        for id in ["er_pearl", "er_hoop", "er_heart", "er_cherry"] {
            let item = try XCTUnwrap(manifest.items[id])
            let centers = item.parts.map { $0.bboxRect.midX }
            XCTAssertTrue(centers.contains { $0 < 400 }, "\(id) left part \(centers)")
            XCTAssertTrue(centers.contains { $0 > 620 }, "\(id) right part \(centers)")
        }
        // Makeup split parts land at both eyes (x432 / x592).
        for id in ["mk_shadow", "mk_gems", "mk_glitter"] {
            let item = try XCTUnwrap(manifest.items[id])
            let centers = item.parts.map { $0.bboxRect.midX }
            XCTAssertTrue(centers.contains { $0 < 512 }, "\(id) left part")
            XCTAssertTrue(centers.contains { $0 > 512 }, "\(id) right part")
        }
    }

    func testCompositionHidesUnderSleevesAndSplitFront() throws {
        let art = try flat()
        var look = Look.starter  // hb_long + hf_classic + d_princess
        var layers = DressUpFlat.layers(look, .normal, art: art)
        XCTAssertFalse(layers.contains { $0.part?.role == "underSleeve" },
                       "no undershirt sleeves under a dress")
        XCTAssertFalse(layers.contains { $0.part?.role == "underCollar" })
        XCTAssertFalse(layers.contains { $0.part?.role == "hairSplitFront" },
                       "split front suppressed while a hairFront is worn")
        XCTAssertTrue(layers.contains { $0.itemID == "hb_long" })
        XCTAssertTrue(layers.contains { $0.itemID == "hf_classic" })
        // Layers are back-to-front.
        XCTAssertEqual(layers.map(\.z), layers.map(\.z).sorted())

        look.picks["dress"] = nil
        layers = DressUpFlat.layers(look, .normal, art: art)
        XCTAssertTrue(layers.contains { $0.part?.role == "underSleeve" },
                      "underlayer shows when nothing is worn on the torso")

        look.picks["hairFront"] = nil
        layers = DressUpFlat.layers(look, .normal, art: art)
        XCTAssertTrue(layers.contains { $0.part?.role == "hairSplitFront" },
                      "wig split front covers the forehead with no fringe pick")
    }

    func testExpressionSwaps() throws {
        let art = try flat()
        let look = Look.starter
        let blink = DressUpFlat.layers(look, .blink, art: art)
        XCTAssertTrue(blink.contains { $0.itemID == "eyes_closed" })
        XCTAssertFalse(blink.contains { $0.itemID == "e_sparkle" })
        let happy = DressUpFlat.layers(look, .happy, art: art)
        XCTAssertTrue(happy.contains { $0.itemID == "eyes_happy" })
        XCTAssertTrue(happy.contains { $0.itemID == "m_open" })
        XCTAssertFalse(happy.contains { $0.itemID == "m_smile" })
    }

    // MARK: Tint behavior

    func testTintBehavior() throws {
        let manifest = try flat().manifest
        var look = Look.starter
        let dress = try XCTUnwrap(manifest.items["d_princess"])
        let main = try XCTUnwrap(dress.parts.first { $0.tintRole == "main" })
        // No color picked: traced color stands.
        XCTAssertEqual(DressUpFlat.rgb(for: main, category: "dress", look: look),
                       main.fill.map(RGB.init(hex:)))
        // Color picked: main tints, shade follows, accents stay fixed.
        look.colors["dress"] = 8
        let cloth = DressUpArt.shared.cloth[8]
        XCTAssertEqual(DressUpFlat.rgb(for: main, category: "dress", look: look), cloth)
        if let shade = dress.parts.first(where: { $0.tintRole == "shade" }) {
            XCTAssertEqual(DressUpFlat.rgb(for: shade, category: "dress", look: look),
                           Shades.shade(cloth))
        }
        if let accent = dress.parts.first(where: { $0.tintRole == nil && $0.fill != nil }) {
            XCTAssertEqual(DressUpFlat.rgb(for: accent, category: "dress", look: look),
                           accent.fill.map(RGB.init(hex:)))
        }
        // Mixed color wins over the palette index.
        look.mixed["dress"] = "#123456"
        XCTAssertEqual(DressUpFlat.rgb(for: main, category: "dress", look: look),
                       RGB(hex: "#123456"))
        // Hair / skin / eye follow their palettes.
        let hair = try XCTUnwrap(manifest.items["hb_long"])
        let hairMain = try XCTUnwrap(hair.parts.first { $0.tintRole == "hair" })
        look.hair = 5
        XCTAssertEqual(DressUpFlat.rgb(for: hairMain, category: "hairBack", look: look),
                       DressUpArt.shared.hair[5])
        let face = try XCTUnwrap(manifest.items["face_round"])
        let skin = try XCTUnwrap(face.parts.first { $0.tintRole == "skin" })
        look.skin = 3
        XCTAssertEqual(DressUpFlat.rgb(for: skin, category: "face", look: look),
                       DressUpArt.shared.skin[3])
    }

    // MARK: Fallback + save compatibility

    func testInvalidManifestFallsBack() throws {
        let manifest = try flat().manifest
        var broken = manifest
        broken = FlatManifest(schema: "nope", id: manifest.id, canvas: manifest.canvas,
                              petCanvas: manifest.petCanvas, body: manifest.body,
                              items: manifest.items, pets: manifest.pets,
                              backgrounds: manifest.backgrounds)
        XCTAssertFalse(broken.validationErrors().isEmpty)
        XCTAssertNil(DressUpFlatArt(validating: broken),
                     "invalid manifest must not render; hosts use old art")
        XCTAssertEqual(DressUpFlat.layers(Look.starter, .normal, art: nil).count, 0)
    }

    func testProceduralPiecesStayWearableAsLegacyLayers() throws {
        let art = try flat()
        var look = Look.starter
        look.picks["top"] = "t_jeogori"
        look.picks["dress"] = nil
        let layers = DressUpFlat.layers(look, .normal, art: art)
        XCTAssertTrue(layers.contains { $0.itemID == "t_jeogori" && $0.legacy != nil },
                      "Hanbok top draws from old vector art on the flat girl")
    }

    func testSaveKeysRoundTripUnchanged() throws {
        var look = Look.starter
        look.bg = "bg_castle"
        look.colors["dress"] = 4
        look.patterns["dress"] = "dots"
        look.pet = PetLook(kind: "kitty")
        let data = try JSONEncoder().encode(look)
        let decoded = try JSONDecoder().decode(Look.self, from: data).sanitized()
        XCTAssertEqual(decoded.picks, look.picks)
        XCTAssertEqual(decoded.bg, "bg_castle")
        XCTAssertEqual(decoded.colors["dress"], 4)
        XCTAssertEqual(decoded.patterns["dress"], "dots")
        XCTAssertEqual(decoded.pet?.kind, "kitty")
        // An old save (pre-flat keys only) still loads and sanitizes.
        let old = #"{"skin":1,"hair":3,"eye":6,"picks":{"dress":"d_princess"},"bg":"bg_park"}"#
        let oldLook = try JSONDecoder().decode(Look.self, from: Data(old.utf8)).sanitized()
        XCTAssertEqual(oldLook.bg, "bg_park")
        XCTAssertEqual(oldLook.picks["dress"], "d_princess")
    }

    // MARK: Render smoke

    @MainActor
    func testFlatSurfacesRender() throws {
        _ = try flat()
        var look = Look.starter
        look.pet = PetLook(kind: "kitty")
        let doll = ImageRenderer(content: DollView(look: look, box: DressUpView.stageBox)
            .frame(width: 270, height: 380))
        XCTAssertNotNil(doll.uiImage)
        let scene = ImageRenderer(content: SceneView(bg: "bg_bedroom")
            .frame(width: 320, height: 240))
        XCTAssertNotNil(scene.uiImage)
        let thumb = ImageRenderer(content: ItemThumb(item: "d_rainbow", look: look)
            .frame(width: 90, height: 90))
        XCTAssertNotNil(thumb.uiImage)
        let pet = ImageRenderer(content: PetThumb(pet: PetLook(kind: "dragon"))
            .frame(width: 180, height: 198))
        XCTAssertNotNil(pet.uiImage)
        let live = ImageRenderer(content: LiveDollView(
            look: look, box: DressUpView.stageBox, motion: DollMotion(), paused: true)
            .frame(width: 270, height: 380))
        XCTAssertNotNil(live.uiImage)
    }
}
