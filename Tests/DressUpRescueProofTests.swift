import SwiftUI
import UIKit
import XCTest
@testable import Glimmie

/// Pixel proofs from the app's actual painters, not recolored copies of the
/// supplied JPEG or the generator's pre-fit SVGs. The same fixtures can be
/// exported from this test's attachments in Xcode. No LookStore or saves.
final class DressUpRescueProofTests: XCTestCase {
    private var reference: Look {
        // Inferred from the reference screenshot, not the user's save file.
        var look = Look.starter
        look.skin = 3
        look.hair = 15
        look.eye = 0
        look.picks = [
            "face": "face_heart", "eyes": "e_cat", "mouth": "m_cat",
            "brows": "br_soft", "nose": "n_dot", "cheeks": "b_lines",
            "hairBack": "hb_curly", "hairFront": "hf_swept_l",
            "hat": "h_bunny", "dress": "d_hearts", "earrings": "er_heart",
            "makeup": "mk_shadow", "back": "w_fairy", "shoes": "sh_maryjane"
        ]
        look.colors = ["dress": 17, "hat": 4, "earrings": 4, "makeup": 16, "back": 11]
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
        attachment.name = "dressup-proof-\(name).png"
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
            DollView(look: look, expression: expression, box: DressUpView.stageBox)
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
    func testRescueStageAndWardrobeProofs() throws {
        XCTAssertTrue(DressUpFlat.isAvailable)
        let look = reference
        XCTAssertEqual(look.sanitized().picks, look.picks)
        XCTAssertEqual(look.sanitized().pet?.wear, look.pet?.wear)
        try attach(stage(look, width: 1812), "reference-stage")
        let fixtures: [(String, String?, String, [String], String?)] = [
            ("hb_long", "hf_classic", "bg_bedroom", ["d_princess", "h_twobows"], nil),
            ("hb_buns", "hf_wispy", "bg_garden", ["t_tank", "b_skirt", "h_sunhat"], "kitty"),
            ("hb_sidepony", "hf_swept_l", "bg_beach", ["d_sun", "g_sun", "er_hoop"], nil),
            ("hb_puffs", "hf_spiky", "bg_park", ["t_tee", "b_shorts", "o_jacket", "g_round"], "puppy"),
            ("hb_braids", "hf_pixie", "bg_castle", ["d_hearts", "n_pearls", "h_bunny"], nil),
            ("hb_drills", "hf_curtain", "bg_sunset", ["t_blouse", "b_pleated", "o_cardigan"], "fox"),
            ("hb_wavy", "hf_wavy_long", "bg_snow", ["t_sweater", "b_pants", "n_scarf"], nil),
            ("hb_long", nil, "bg_forest", ["d_pinafore", "er_cherry", "h_beret"], "panda")
        ]
        var cells = [("Screenshot look (inferred)", try stage(look, width: 1024))]
        for (i, fixture) in fixtures.enumerated() {
            var next = Look.starter
            next.bg = fixture.2
            next.hair = [3, 0, 11, 6, 15, 1, 5, 2][i]
            next.skin = [1, 4, 2, 6, 0, 3, 5, 7][i]
            next.picks["hairBack"] = fixture.0
            next.picks["hairFront"] = fixture.1
            next.picks["hat"] = nil
            for id in fixture.3 {
                let item = try XCTUnwrap(DressUpArt.shared.items[id], id)
                next.wear(id, in: item.category)
            }
            if let kind = fixture.4 { next.pet = PetLook(kind: kind) }
            let label = "\(fixture.0) · \(fixture.1 ?? "no fringe")"
            cells.append((label, try stage(next)))
        }
        var face = look
        face.picks["eyes"] = "e_sparkle"
        face.picks["makeup"] = "mk_liner"
        face.picks["mouth"] = "m_smile"
        face.picks["hat"] = nil
        face.pet = nil
        XCTAssertEqual(face.sanitized().picks, face.picks)
        for pose in [Expression.normal, .blink, .happy] {
            cells.append(("e_sparkle + liner · \(pose)", try stage(face, expression: pose)))
        }
        try sheet(cells, columns: 3, width: 332, height: 451, name: "wardrobe")
    }

    @MainActor
    func testRescuePickerAndBackgroundProofs() throws {
        XCTAssertTrue(DressUpFlat.isAvailable)
        let art = DressUpArt.shared
        var cells: [(String, UIImage)] = []
        for category in ["hairFront", "hairBack"] {
            for id in try XCTUnwrap(art.category(category)).items {
                let thumb = ItemThumb(item: id, look: reference)
                cells.append((id, try picture(thumb, CGSize(width: 82, height: 82), scale: 2)))
            }
        }
        XCTAssertEqual(cells.count, 34)
        try sheet(cells, columns: 6, width: 142, height: 142, name: "hair-picker")

        cells = []
        for id in ["me", "clothes", "sets", "extras", "scene", "skin", "hair", "eyes",
                   "mouthAndBlush", "faceShape", "dress", "top", "bottom", "outer", "socks",
                   "shoes", "earrings", "hat", "glasses", "neck", "back", "hold"] {
            let glyph = DressUpGlyph(id: id)
            cells.append((id, try picture(glyph, CGSize(width: 58, height: 58), scale: 2)))
        }
        for id in ["d_hearts", "t_blouse", "b_pants", "o_cardigan", "h_bunny", "h_crown",
                   "g_star", "er_heart", "n_bow", "b_lines", "mk_shadow", "e_cat", "m_smile"] {
            let thumb = ItemThumb(item: id, look: reference)
            cells.append((id, try picture(thumb, CGSize(width: 82, height: 82), scale: 2)))
        }
        let actions: [(String, String, Color)] = [
            ("Activities", "square.grid.2x2.fill", Theme.lilacShade),
            ("Take Photo", "camera.fill", Theme.pink),
            ("Surprise", "dice.fill", Theme.mintShade),
            ("Undo", "arrow.uturn.backward", Theme.sky)
        ]
        for (label, icon, tint) in actions {
            let button = ChromeIcon(name: icon, size: icon == "camera.fill" ? 28 : 30)
                .foregroundStyle(Theme.cream)
                .frame(width: 64, height: 64)
                .background(Circle().fill(tint))
                .overlay(Circle().stroke(Theme.cream, lineWidth: 4))
                .shadow(color: Theme.ledge, radius: 0, y: 4)
            cells.append((label, try picture(button, CGSize(width: 82, height: 82), scale: 2)))
        }
        try sheet(cells, columns: 7, width: 112, height: 112, name: "controls")

        cells = []
        for bg in try XCTUnwrap(art.category("bg")).items {
            let view = SceneView(bg: bg)
            cells.append((bg, try picture(view, CGSize(width: 1812, height: 834), scale: 0.5)))
        }
        XCTAssertEqual(cells.count, 16)
        try sheet(cells, columns: 4, width: 452, height: 208, name: "scenes")
    }
}
