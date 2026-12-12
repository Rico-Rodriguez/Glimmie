import SwiftUI
import UIKit
import XCTest
@testable import Glimmie

/// Phase 2 review fixtures. All PNGs come from simulator painters using
/// bundled resources, never from a sample image, a save, or the user's data.
final class DressUpFaceProofTests: XCTestCase {
    private var base: Look {
        var look = Look.starter
        look.skin = 3
        look.hair = 2
        look.picks["hairBack"] = "hb_bob"
        look.picks["hairFront"] = "hf_classic"
        look.picks["hat"] = nil
        look.picks["dress"] = "d_hearts"
        look.colors["dress"] = 17
        return look
    }

    private var reference: Look {
        var look = base
        look.hair = 15
        look.picks["socks"] = nil
        look.picks["back"] = "w_fairy"
        look.picks["hat"] = "h_bunny"
        look.colors = ["dress": 17, "hat": 4, "back": 11]
        look.patterns = ["dress": "hearts"]
        look.bg = "bg_park"
        var bunny = PetLook(kind: "bunny")
        bunny.dye = 2
        bunny.wear = ["hat": "ph_witch", "glasses": "pg_star", "body": "pb_dress", "back": "pk_bat"]
        bunny.colors = ["hat": 19, "glasses": 9, "body": 3, "back": 20]
        look.pet = bunny
        return look
    }

    @MainActor
    private func picture<V: View>(_ view: V, _ size: CGSize, scale: CGFloat = 1) throws -> UIImage {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = scale
        let image = try XCTUnwrap(renderer.uiImage)
        let pixels = try XCTUnwrap(image.cgImage)
        XCTAssertEqual(pixels.width, Int((size.width * scale).rounded()))
        XCTAssertEqual(pixels.height, Int((size.height * scale).rounded()))
        return image
    }

    @MainActor
    private func attach(_ image: UIImage, _ name: String) throws {
        let png = try XCTUnwrap(image.pngData())
        XCTAssertGreaterThan(png.count, 1_000, "Empty proof: \(name)")
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = "face-proof-\(name).png"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The exported stage is the left column at DesignCanvas scale 1. The
    /// background crops against the full viewport; the 480 pt tray + trailing
    /// inset are excluded. No animation, controls, pinned fairies or live data.
    @MainActor
    private func stage(_ look: Look, width: CGFloat = 1112, expression: Glimmie.Expression = .normal) throws -> UIImage {
        let column = width - 480 - 18
        let size = CGSize(width: column, height: 834)
        let fit = DressUpView.fittedDollSize(in: CGSize(width: column, height: 834 - 108))
        let art = ZStack(alignment: .bottom) {
            SceneView(bg: look.bg)
                .frame(width: width, height: size.height)
                .frame(width: column, alignment: .leading)
            Canvas { ctx, size in
                LiveDollPainter.paint(look, expression, motion: DollMotion(), t: 0,
                                      box: DressUpView.stageBox, in: &ctx, size: size)
            }
            .frame(width: fit.width, height: fit.height)
            .padding(.bottom, 108)
        }
        .frame(width: column, height: size.height)
        .clipped()
        return try picture(art, size)
    }

    /// Native component snapshots are arranged on a neutral inspection board.
    @MainActor
    private func sheet(_ cells: [(String, UIImage)], columns: Int, width: CGFloat,
                       height: CGFloat, name: String) throws {
        let gap: CGFloat = 12
        let rowHeight = height + 31
        let size = CGSize(width: CGFloat(columns) * (width + gap) + gap,
                          height: CGFloat((cells.count + columns - 1) / columns) * rowHeight + gap)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: size, format: format).image { g in
            UIColor(Theme.cream).setFill()
            g.fill(CGRect(origin: .zero, size: size))
            for (index, cell) in cells.enumerated() {
                let x = gap + CGFloat(index % columns) * (width + gap)
                let y = gap + CGFloat(index / columns) * rowHeight
                let k = min(width / cell.1.size.width, height / cell.1.size.height)
                let w = cell.1.size.width * k
                let h = cell.1.size.height * k
                cell.1.draw(in: CGRect(x: x + (width - w) / 2, y: y + (height - h) / 2,
                                      width: w, height: h))
                (cell.0 as NSString).draw(at: CGPoint(x: x + 2, y: y + height + 4), withAttributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: 11, weight: .medium),
                    .foregroundColor: UIColor(Theme.ink)
                ])
            }
        }
        try attach(image, name)
    }

    @MainActor
    private func head(_ look: Look, _ expression: Glimmie.Expression = .normal,
                      wide: Bool = false) throws -> UIImage {
        let box = wide ? CGRect(x: 4, y: 4, width: 592, height: 580)
                       : CGRect(x: 70, y: 60, width: 460, height: 488)
        let doll = DollView(look: look, expression: expression, box: box)
        return try picture(doll, CGSize(width: 324, height: 324))
    }

    @MainActor
    func testStageAndWardrobe() throws {
        XCTAssertTrue(DressUpFlat.isAvailable)
        let look = reference
        XCTAssertEqual(look.sanitized().picks, look.picks)
        XCTAssertEqual(look.sanitized().pet?.wear, look.pet?.wear)
        try attach(stage(look, width: 1812), "stage")
        let outfits = [
            ["hb_braids", "hf_part", "h_bunny", "n_pearls", "d_hearts"],
            ["hb_puffs", "hf_curly", "g_round", "t_tee", "b_shorts", "o_jacket"],
            ["hb_wavy", "hf_wavy_long", "t_sweater", "b_pants", "n_scarf"],
            ["hb_buns", "hf_wispy", "er_cherry", "t_blouse", "b_pleated"],
            ["hb_afro", "hf_micro", "h_clips", "d_pinafore", "g_star"],
            ["hb_sidepony", "hf_swept_l", "d_sun", "er_hoop", "h_sunhat"],
            ["hb_bob", "hf_classic", "d_hearts", "mk_shadow", "e_cat", "m_cat", "er_heart"]
        ]
        var cells = [("Starter", try stage(.starter))]
        for (i, ids) in outfits.enumerated() {
            var next = base
            next.hair = [0, 5, 9, 10, 1, 17, 15][i]
            next.skin = [0, 6, 3, 5, 7, 2, 4][i]
            next.bg = ["bg_park", "bg_bedroom", "bg_snow", "bg_castle", "bg_garden", "bg_beach", "bg_park"][i]
            for id in ids {
                let item = try XCTUnwrap(DressUpArt.shared.items[id], id)
                next.wear(id, in: item.category)
            }
            cells.append((ids.joined(separator: " "), try stage(next)))
        }
        try sheet(cells, columns: 4, width: 390, height: 530, name: "wardrobe")
    }

    @MainActor
    func testExpressionsAndTones() throws {
        XCTAssertTrue(DressUpFlat.isAvailable)
        let art = DressUpArt.shared
        XCTAssertEqual(art.skin.count, 8)
        var cells: [(String, UIImage)] = []
        for tone in art.skin.indices {
            var look = base
            look.skin = tone
            cells.append(("SKIN \(tone)", try head(look)))
        }
        try sheet(cells, columns: 4, width: 312, height: 312, name: "tones")
        cells = [("Default", try head(base)), ("Happy", try head(base, .happy)),
                 ("Blink", try head(base, .blink))]
        var pout = base
        pout.picks["mouth"] = "m_pout"
        pout.picks["brows"] = "br_worried"
        cells.append(("Pout", try head(pout)))
        var sleepy = base
        sleepy.picks["mouth"] = "m_tiny"
        cells.append(("Sleepy", try head(sleepy, .blink)))
        for category in ["face", "eyes", "mouth", "brows", "nose", "cheeks", "makeup"] {
            for id in try XCTUnwrap(art.category(category)).items {
                var look = base
                look.wear(id, in: category)
                cells.append((id, try head(look)))
            }
        }
        try sheet(cells, columns: 6, width: 226, height: 226, name: "expressions")
    }

    @MainActor
    func testStylesAndThumbnails() throws {
        XCTAssertTrue(DressUpFlat.isAvailable)
        let art = DressUpArt.shared
        var hair: [(String, UIImage)] = []
        var accessories: [(String, UIImage)] = []
        var thumbs: [(String, UIImage)] = []
        for category in ["hairFront", "hairBack", "face", "eyes", "mouth", "brows", "nose",
                         "cheeks", "makeup", "hat", "earrings", "glasses", "neck"] {
            let ids = try XCTUnwrap(art.category(category)).items
            for (i, id) in ids.enumerated() {
                var look = base
                look.wear(id, in: category)
                if category == "hairBack" || category == "hairFront" {
                    look.hair = i % art.hair.count
                    look.skin = i % art.skin.count
                    hair.append((id, try head(look, wide: true)))
                } else if ["hat", "earrings", "glasses", "neck"].contains(category) {
                    accessories.append((id, try head(look, wide: true)))
                    continue
                }
                let thumb = ItemThumb(item: id, look: base)
                thumbs.append((id, try picture(thumb, CGSize(width: 100, height: 100))))
            }
        }
        XCTAssertEqual(hair.count, 34)
        try sheet(hair, columns: 6, width: 240, height: 240, name: "hair")
        try sheet(accessories, columns: 6, width: 226, height: 226, name: "accessories")
        try sheet(thumbs, columns: 9, width: 100, height: 100, name: "pickers")
    }

    @MainActor
    func testSalonClient() throws {
        var cells: [(String, UIImage)] = []
        for tone in [0, 3, 7] {
            var look = base
            look.skin = tone
            look.picks = look.picks.filter { ["face", "eyes", "brows", "mouth", "nose", "cheeks"].contains($0.key) }
            let recipe = HairRecipe(seed: 108, color: look.hair, length: 2, fringe: 4, curl: 0.15, tangle: 0.05)
            let sim = HairSim(recipe: recipe, palette: SalonWorld.hairPalette)
            sim.settle(seconds: 2)
            let client = look
            let view = Canvas { ctx, size in
                ArtPainter.fit(&ctx, box: CGRect(x: 60, y: 70, width: 480, height: 560), into: size)
                SalonPortrait.paint(look: client, sim: sim, cape: 3, in: ctx)
            }
            cells.append(("Salon • SKIN \(tone)", try picture(view, CGSize(width: 360, height: 420))))
        }
        try sheet(cells, columns: 3, width: 360, height: 420, name: "salon")
    }
}
