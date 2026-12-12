import SwiftUI
import XCTest
@testable import Glimmie

/// Sunlit Storybook Bakery flat integration: every repo sprite (except the
/// raster awning) has flat art at its exact native rect, flavor/frosting/
/// liner/candy tint identity survives, customer expression swaps land on the
/// baked faces, and orders/saves/fallback are untouched.
final class BakeryFlatTests: XCTestCase {

    private func flat() throws -> BakeryFlatArt {
        try XCTUnwrap(BakeryFlatArt.shared,
                      "bundled storybook-bakery.json must load and validate")
    }

    // MARK: Manifest completeness vs repo inventory

    func testManifestCoversEveryRepoSpriteExceptRasterAwning() throws {
        let manifest = try flat().manifest
        XCTAssertEqual(manifest.schema, BakeryFlatManifest.schemaID)
        XCTAssertEqual(manifest.validationErrors(), [])

        let repoIDs = Set(BakeryArt.shared.sprites.keys)
        XCTAssertEqual(repoIDs.count, 112)
        let coverage = manifest.items.filter { $0.value.coverage }
        XCTAssertEqual(Set(coverage.keys), repoIDs.subtracting(["awning"]))
        XCTAssertEqual(manifest.items.count, 125, "111 coverage + 14 extras")
        XCTAssertNotNil(try flat().plateImage("bakery-backdrop.png"))
        XCTAssertNotNil(try flat().plateImage("bakery-awning.png"))
        XCTAssertEqual(Set(manifest.plates.keys), ["backdrop", "awning"])

        for name in BakeryPalette.customers {
            let item = try XCTUnwrap(manifest.items["cust_\(name)"])
            XCTAssertNotNil(item.face, name)
        }
        var toppingCount = 0
        for tray in BakeryPalette.trays {
            XCTAssertNotNil(manifest.items[tray.icon], tray.icon)
            for entry in tray.items {
                let name = entry.hasPrefix("*")
                    ? "bit_" + entry.dropFirst() : "top_" + entry
                XCTAssertEqual(manifest.items[name]?.coverage, true, name)
                toppingCount += 1
            }
        }
        XCTAssertEqual(toppingCount, 42, "37 toppings + 5 sprinkle bits")
        for flavor in BakeryPalette.flavors {
            XCTAssertEqual(manifest.items[flavor.icon]?.coverage, true, flavor.icon)
        }
    }

    func testNoNearBlackAndEveryPathParses() throws {
        let manifest = try flat().manifest
        for (id, item) in manifest.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            XCTAssertEqual(item.anchor, [0.5, 1.0], id)
            for part in item.parts {
                for hex in [part.fill, part.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: hex),
                                   "\(id) \(hex)")
                }
                XCTAssertNotNil(StorybookPathParser.path(part.d), id)
            }
        }
    }

    // MARK: Anchors / geometry

    func testRepoRectsAndFaceAnchorsMatchRepoGeometry() throws {
        let manifest = try flat().manifest
        XCTAssertEqual(manifest.customerRect, [16, 0, 368, 440])
        for name in BakeryPalette.customers {
            let item = try XCTUnwrap(manifest.items["cust_\(name)"])
            XCTAssertEqual(item.repo, manifest.customerRect, name)
            XCTAssertEqual(item.fit, "containBottom", name)
            let face = try XCTUnwrap(item.face)
            XCTAssertEqual(face.eyes.count, 2, name)
            // Eye pair sits inside the customer frame, left before right,
            // mouth below the eyes.
            XCTAssertLessThan(face.eyes[0][0], face.eyes[1][0], name)
            for eye in face.eyes {
                XCTAssertGreaterThanOrEqual(eye[0], 0, name)
                XCTAssertLessThanOrEqual(eye[0] + eye[2], 400, name)
                XCTAssertGreaterThanOrEqual(eye[1], 0, name)
                XCTAssertLessThan(eye[1] + eye[3], 300, name)
            }
            XCTAssertGreaterThan(face.mouth[1], face.eyes[0][1], name)
            XCTAssertLessThan(face.mouth[1] + face.mouth[3], 440, name)
        }
        // Layer sprites keep the rects their neighbours align to.
        XCTAssertEqual(manifest.items["dial"]?.repo, [203, 27, 74, 74])
        XCTAssertEqual(manifest.items["oven_glass"]?.repo, [80, 170, 320, 200])
        XCTAssertTrue(manifest.items["oven_glass"]?.parts.allSatisfy {
            ($0.opacity ?? 1) < 1
        } == true, "glass stays translucent so the pan shows through")
        XCTAssertEqual(manifest.items["counter"]?.repo, [0, 0, 1200, 260])
        XCTAssertEqual(manifest.items["oven"]?.repo, [20, 20, 440, 420])
        XCTAssertEqual(manifest.items["window"]?.repo, [0, 0, 320, 260])
        // Toppings stay centered on 0,0 in their ~100pt box.
        for tray in BakeryPalette.trays {
            for entry in tray.items where !entry.hasPrefix("*") {
                let repo = try XCTUnwrap(manifest.items["top_\(entry)"]?.repo)
                XCTAssertLessThan(abs(repo[0] + repo[2] / 2), 25, entry)
                XCTAssertLessThan(abs(repo[1] + repo[3] / 2), 25, entry)
            }
        }
        // Treat meta pinned to the old art.
        XCTAssertEqual(manifest.meta.scoopY0, Double(BakeryArt.shared.scoopY0))
        XCTAssertEqual(manifest.meta.scoopDY, Double(BakeryArt.shared.scoopDY))
        XCTAssertEqual(manifest.meta.tiers.count, BakeryArt.shared.tiers.count)
    }

    // MARK: Tint identity

    func testFlavorFrostingLinerCandyTintsMatchPalette() throws {
        let manifest = try flat().manifest
        XCTAssertEqual(manifest.flavors,
                       BakeryPalette.scoopFlavors.map(\.color.hexString))
        XCTAssertEqual(manifest.flavors.count, 13)
        XCTAssertEqual(manifest.frostings, BakeryPalette.frostings.map(\.hexString))
        XCTAssertEqual(manifest.liners, BakeryPalette.liners.map(\.hexString))
        XCTAssertEqual(manifest.candy, BakeryPalette.candy.map(\.hexString))
        XCTAssertEqual(manifest.sauces, BakeryPalette.sauces.map(\.hexString))

        // Every tinted surface recolors its body with the passed RGB.
        for id in ["bottle", "tub", "scoop", "batter", "cupcake_top",
                   "liner", "cone_cup", "sauce", "saucebottle", "pipingbag",
                   "cake_body0", "cake_frost0", "frost_swirl1",
                   "frost_cloud2", "frost_dome3", "top_heart", "top_cream",
                   "top_donut", "top_macaron", "bit_sprinkle", "bit_curl"] {
            let item = try XCTUnwrap(manifest.items[id], id)
            let main = try XCTUnwrap(item.parts.first { $0.tintRole == "main" },
                                     "\(id) needs a tintable body")
            let pink = RGB(hex: "#E2857E")
            let blue = RGB(hex: "#74B3E0")
            XCTAssertEqual(BakeryFlat.rgb(for: main, base: pink), pink, id)
            XCTAssertEqual(BakeryFlat.rgb(for: main, base: blue), blue, id)
        }
        // Shade/light planes derive from the same base color.
        let liner = try XCTUnwrap(manifest.items["liner"])
        let base = RGB(hex: "#F4CF65")
        for part in liner.parts where part.tintRole != nil {
            let expected = part.tintRole == "main" ? base
                : part.tintRole == "shade" ? Shades.shade(base)
                : Shades.light(base)
            XCTAssertEqual(BakeryFlat.rgb(for: part, base: base), expected)
        }
        // Natural toppings/props keep traced colors whatever color is passed.
        for id in ["top_strawberry", "top_cherry", "top_banana", "oven",
                   "counter", "window", "cust_bunny", "flour", "eggs"] {
            let item = try XCTUnwrap(manifest.items[id], id)
            XCTAssertTrue(item.parts.allSatisfy { $0.tintRole == nil }, id)
        }
    }

    // MARK: Fallback

    @MainActor
    func testInvalidManifestFallsBack() throws {
        let manifest = try flat().manifest
        var broken = manifest
        broken = BakeryFlatManifest(
            schema: "nope", id: manifest.id,
            customerRect: manifest.customerRect, meta: manifest.meta,
            flavors: manifest.flavors, frostings: manifest.frostings,
            liners: manifest.liners, candy: manifest.candy,
            sauces: manifest.sauces, plates: manifest.plates,
            items: manifest.items)
        XCTAssertFalse(broken.validationErrors().isEmpty)
        XCTAssertNil(BakeryFlatArt(validating: broken),
                     "invalid manifest must not render; hosts use old art")

        var missing = manifest.items
        missing["top_strawberry"] = nil
        let incomplete = BakeryFlatManifest(
            schema: manifest.schema, id: manifest.id,
            customerRect: manifest.customerRect, meta: manifest.meta,
            flavors: manifest.flavors, frostings: manifest.frostings,
            liners: manifest.liners, candy: manifest.candy,
            sauces: manifest.sauces, plates: manifest.plates, items: missing)
        XCTAssertFalse(incomplete.validationErrors().isEmpty)
        XCTAssertNil(BakeryFlatArt(validating: incomplete))

        // Draw entry points report false with no art, so callers paint legacy.
        let renderer = ImageRenderer(content: Canvas { ctx, _ in
            XCTAssertFalse(BakeryFlat.draw("top_strawberry", color: RGB(1, 0, 0),
                                           in: ctx, art: nil))
            XCTAssertFalse(BakeryFlat.drawCustomer("bunny", eyes: "happy",
                                                   mouth: "open", in: ctx,
                                                   art: nil))
            XCTAssertNil(BakeryFlat.plateImage("backdrop", art: nil))
        }.frame(width: 10, height: 10))
        _ = renderer.uiImage
    }

    // MARK: Save / order compatibility

    func testSaveAndOrderRoundTripUnchanged() throws {
        var treat = Treat.sample(.cake, seed: 4)
        treat.toppings.append(PlacedTopping(sprite: "bit_sprinkle",
                                            x: 300, y: 380, rot: 30, color: 4))
        let order = BakeryOrder.random(customer: 2, seed: 11)
        let save = BakerySave(draft: BakeryDraft(treat: treat, order: order, step: 3),
                              hearts: 7, served: [treat],
                              importedIceCreamHearts: true)
        let decoded = try JSONDecoder().decode(
            BakerySave.self, from: JSONEncoder().encode(save))
        XCTAssertEqual(decoded.draft?.treat, treat)
        XCTAssertEqual(decoded.draft?.order, order)
        XCTAssertEqual(decoded.hearts, 7)
        XCTAssertEqual(decoded.served, [treat])

        // A legacy bakery.json save (pre-flat, no swoosh/filling keys) loads.
        let legacy = #"{"hearts":3,"served":[{"kind":"cupcake","flavor":1,"tiers":1,"frosting":2,"frostStyle":"swirl","frostStage":3,"liner":0,"cone":"waffle","scoops":[],"toppings":[{"id":"00000000-0000-0000-0000-000000000001","sprite":"top_cherry","x":300,"y":196,"rot":0,"scale":1,"color":0}]}]}"#
        let old = try JSONDecoder().decode(BakerySave.self,
                                           from: Data(legacy.utf8))
        XCTAssertEqual(old.hearts, 3)
        XCTAssertEqual(old.served.first?.toppings.first?.sprite, "top_cherry")

        // Orders still match their picture exactly under flat art ids.
        for seed in 0..<40 {
            let o = BakeryOrder.random(customer: seed % BakeryPalette.customers.count,
                                       seed: seed)
            XCTAssertEqual(o.matchCount(o.picture), 4)
            XCTAssertEqual(try flat().manifest.items[o.topping]?.coverage, true)
        }
    }

    // MARK: Render smoke

    @MainActor
    func testFlatSurfacesRender() throws {
        _ = try flat()
        XCTAssertTrue(BakeryFlat.isAvailable)
        // Shop scene: backdrop plate, customer expressions, counter, treat.
        let scene = ImageRenderer(content: ZStack {
            ShopBackground()
            Canvas { ctx, _ in
                var c = ctx
                c.scaleBy(x: 0.5, y: 0.5)
                BakeryArt.shared.drawCustomer("panda", eyes: "star",
                                              mouth: "open", in: c)
                var t = ctx
                t.translateBy(x: 220, y: 60)
                t.scaleBy(x: 0.35, y: 0.35)
                TreatPainter.draw(Treat.sample(.cake, seed: 4), in: t)
                var u = ctx
                u.translateBy(x: 60, y: 300)
                u.scaleBy(x: 0.3, y: 0.3)
                TreatPainter.draw(Treat.sample(.cupcake, seed: 7), in: u)
                var v = ctx
                v.translateBy(x: 300, y: 300)
                v.scaleBy(x: 0.3, y: 0.3)
                TreatPainter.draw(Treat.sample(.iceCream, seed: 12), in: v)
            }
        }.frame(width: 512, height: 417))
        XCTAssertNotNil(scene.uiImage)
        // Every customer expression state draws.
        let faces = ImageRenderer(content: Canvas { ctx, _ in
            for (i, name) in BakeryPalette.customers.enumerated() {
                for (j, state) in [("open", "smile"), ("blink", "smile"),
                                   ("happy", "open"), ("star", "chew")]
                    .enumerated() {
                    var c = ctx
                    c.translateBy(x: CGFloat(j * 110), y: CGFloat(i * 60))
                    c.scaleBy(x: 0.25, y: 0.125)
                    BakeryArt.shared.drawCustomer(name, eyes: state.0,
                                                  mouth: state.1, in: c)
                }
            }
        }.frame(width: 440, height: 480))
        XCTAssertNotNil(faces.uiImage)
    }
}
