import SwiftUI
import UIKit
import XCTest
@testable import Glimmie

final class SpaFlatTests: XCTestCase {
    private func flat() throws -> SpaFlat {
        XCTAssertTrue(SpaFlat.isAvailable, "A legacy fallback must not pass the flat proofs")
        return try XCTUnwrap(SpaFlat.shared)
    }

    func testBundledKitAndOrderedCoverage() throws {
        let art = try flat()
        let m = art.manifest
        XCTAssertEqual(m.schema, "glimmie.storybook-spa.v1")
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.plates, ["sky": "spa-sky"])
        XCTAssertEqual(art.plate.cgImage?.width, 1536)
        XCTAssertEqual(art.plate.cgImage?.height, 1152)
        let expected: [String: [String]] = [
            "hero": ["happy", "zen", "surprised", "sneeze", "giggle", "cozy"].map { "girl-spa-" + $0 },
            "tub": ["tub-back", "tub-front", "claw-foot", "faucet", "mirror", "wall-shelf"],
            "toys": ToyKind.allCases.map { "toy-" + $0.rawValue },
            "bombs": BombKind.allCases.map { "bomb-" + $0.rawValue } + ["bomb-base"],
            "masks": ["mask-cucumber", "mask-strawberry", "mask-honey", "mask-blueberry"],
            "tools": ["soap", "sponge", "shower", "cucumbers", "towel", "sheepTowel", "mist", "wand", "mask"].map { "tool-" + $0 },
            "code": ["water-surface", "bubble-cluster", "foam-cluster", "steam-curl", "sparkle"],
            "finds": SpaFind.allCases.map { "find-" + $0.rawValue },
            "extras": ["overlay-cucumbers-on-eyes", "spa-swimsuit"]
        ]
        XCTAssertEqual(m.coverage, expected)
        XCTAssertEqual(m.items.count, 53)
        XCTAssertEqual(Set(m.items.keys), Set(expected.values.flatMap { $0 }))
        for (category, ids) in expected {
            for id in ids {
                let item = try XCTUnwrap(m.items[id])
                XCTAssertEqual(item.category, category)
                XCTAssertEqual(item.coverage, id)
                if category == "hero" {
                    XCTAssertGreaterThanOrEqual(item.parts.filter { $0.feature == "eyes" }.count, 2)
                    XCTAssertTrue(item.parts.contains { $0.feature == "mouth" })
                }
            }
        }
    }

    private var trays: [[SpaDockItem]] {
        // Include the two treasures regardless of the test device's wallet.
        [BombKind.allCases.map(SpaDockItem.bomb) + [.soap],
         FoamTint.allCases.map(SpaDockItem.sponge) + [.shower],
         MaskKind.allCases.map(SpaDockItem.mask) + [.cucumbers, .towel, .sheepTowel, .mist],
         ToyKind.allCases.map(SpaDockItem.toy) + [.wand]]
    }

    func testDockAndTintOrderTracksTheSavedKinds() throws {
        let m = try flat().manifest
        XCTAssertEqual(SpaCategory.allCases.map(\.rawValue), ["fizz", "wash", "pamper", "toys"])
        XCTAssertEqual(FoamTint.allCases.map(\.rawValue), ["cloud", "berry", "lavender", "mint"])
        XCTAssertEqual(MaskKind.allCases, [.cucumber, .strawberry, .honey, .blueberry])
        XCTAssertEqual(ToyKind.allCases, [.duck, .boat, .whale, .turtle, .goldenDuck])
        XCTAssertEqual(BombKind.allCases, [.rose, .sunshine, .ocean, .mint, .galaxy, .rainbow, .yuzu])
        XCTAssertEqual(SpaFind.allCases, [.rainbowBath, .bubbleCrown, .sneezeGiggle, .cucumberZen,
                                          .strawberryMask, .whaleFountain, .starPopper, .cozyWrap])
        XCTAssertEqual(m.dock.count, 4)
        for (category, row) in zip(SpaCategory.allCases, trays) {
            XCTAssertEqual(m.dock[category.rawValue], row.map(\.id))
        }
        XCTAssertEqual(m.tints, [
            "bomb": ["#E2857E", "#F4CF65", "#74B3E0", "#8EC7BA", "#8E9ED6", "#D4829C", "#F4CF65"],
            "mask": ["#8CB88E", "#D4829C", "#F4CF65", "#8E9ED6"],
            "foam": ["#FDF8EE", "#D4829C", "#8E9ED6", "#8EC7BA"]
        ])
    }

    func testSeatWaterToolsAndTileHavePinnedGeometry() throws {
        let m = try flat().manifest
        let pinned: [String: [CGFloat]] = [
            "stage": [1024, 834], "tub": [122, 862, 624, 448, 468, 678], "columns": [148, 5],
            "handle": [836, 308], "spout": [808, 384], "plugRing": [842, 448], "drain": [802, 618],
            "mirror": [528, 108, 220, 224], "wish": [446, 168], "doll": [0.78, 48, 75.4, 200, 372, 408],
            "head": [300, 290, 140, 134], "features": [238, 326, 362, 326, 300, 362, 300, 388],
            "mask": [158, 196, 284, 232], "grid": [20, 16], "tile": [300, 300, 34, 152, 232, 104],
            "density": [0.42, 0.32, 0.50, 0.62, 0.40], "duck": [42, 36], "boat": [48, 44],
            "whale": [52, 32], "turtle": [42, 24], "goldenDuck": [44, 42]
        ]
        XCTAssertEqual(m.geometry, pinned)
        XCTAssertEqual(m.geometry, SpaFlat.geometry)
        let foot = try XCTUnwrap(m.items["claw-foot"])
        XCTAssertEqual(foot.repo[1] + foot.repo[3], SGeo.floorY)
        XCTAssertEqual(m.items["water-surface"]?.repo, [SGeo.tubL, SGeo.fullY, SGeo.tubR - SGeo.tubL, SGeo.maxDepth])
        for kind in ToyKind.allCases {
            let h = kind.half
            XCTAssertEqual(m.items["toy-" + kind.rawValue]?.repo, [-h.width, -h.height, 2 * h.width, 2 * h.height])
        }
        for kind in SpaFind.allCases {
            XCTAssertEqual(m.items["find-" + kind.rawValue]?.repo, [-50, -50, 100, 100])
        }
    }

    func testEveryPartParsesAndOnlyStatePaintTakesTint() throws {
        let m = try flat().manifest
        let roles = ["tool-sponge": "sponge", "tool-sheepTowel": "sheep", "tool-mask": "mask",
                     "water-surface": "water", "foam-cluster": "foam"]
        for (id, item) in m.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            let bottom = ["tub-front", "tub-back", "claw-foot", "water-surface"].contains(id)
            XCTAssertEqual(item.anchor, [0.5, bottom ? 1 : 0.5], id)
            XCTAssertEqual(item.fit, bottom ? (id == "claw-foot" ? "containBottom" : "fill") : "contain", id)
            for rect in [item.repo, item.artRect] {
                XCTAssertEqual(rect.count, 4, id)
                XCTAssertTrue(rect.allSatisfy(\.isFinite) && rect.suffix(2).allSatisfy { $0 > 0 }, id)
            }
            let role = item.category == "bombs" ? "bomb" : (item.category == "masks" ? "mask" : roles[id])
            XCTAssertEqual(Set(item.parts.compactMap(\.tintRole)), Set([role].compactMap { $0 }), id)
            for p in item.parts {
                XCTAssertFalse(try XCTUnwrap(StorybookPathParser.path(p.d), id).isEmpty, id)
                XCTAssertTrue(p.fill != nil || p.stroke != nil, id)
                for ink in [p.fill, p.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: ink), id)
                }
                if p.stroke != nil { XCTAssertGreaterThan(p.strokeWidth ?? 0, 0, id) }
                XCTAssertEqual(p.bbox.count, 4, id)
                XCTAssertTrue(p.bbox.allSatisfy(\.isFinite), id)
            }
        }
    }

    func testInvalidKitRejectsAllSurfacesTogether() throws {
        _ = try flat()
        let url = try XCTUnwrap(GameFiles.url("storybook-spa", "json", game: "Storybook"))
        typealias Object = [String: Any]
        let source = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Object)
        func reject(_ label: String, _ change: (inout Object) throws -> Void) throws {
            var value = source
            try change(&value)
            let data = try JSONSerialization.data(withJSONObject: value)
            let invalid = try JSONDecoder().decode(SpaFlat.Manifest.self, from: data)
            XCTAssertNil(SpaFlat(validating: invalid), label)
        }
        try reject("schema") { $0["schema"] = "glimmie.storybook-spa.v2" }
        try reject("missing plate") { $0["plates"] = Object() }
        try reject("wrong plate") { $0["plates"] = ["sky": "missing"] }
        try reject("wrong seat") { value in
            var geometry = try XCTUnwrap(value["geometry"] as? Object)
            geometry["doll"] = [0.78, 48, 80, 200, 372, 408]
            value["geometry"] = geometry
        }
        try reject("missing toy") { value in
            var items = try XCTUnwrap(value["items"] as? Object)
            items["toy-goldenDuck"] = nil
            value["items"] = items
        }
        try reject("bad ink") { value in
            var items = try XCTUnwrap(value["items"] as? [String: Object])
            var faucet = try XCTUnwrap(items["faucet"])
            var parts = try XCTUnwrap(faucet["parts"] as? [Object])
            parts[0]["fill"] = "#000000"
            faucet["parts"] = parts
            items["faucet"] = faucet
            value["items"] = items
        }
    }

    private func bath() -> SpaSim {
        let sim = SpaSim(look: .starter)
        sim.quiet = true
        sim.demo = true
        return sim
    }

    func testLegacyDefaultsAndExactSaveKeys() throws {
        XCTAssertEqual(SpaSim.gameID, "spa")
        XCTAssertEqual(BombKind.yuzu.treasure, "spa/yuzuBomb")
        XCTAssertEqual(SpaSFX.allCases.count, 21)
        let legacy = try JSONDecoder().decode(SpaSave.self, from: Data("{}".utf8))
        XCTAssertEqual(legacy.activeWish, .bathBomb)
        XCTAssertEqual(legacy.selectedCategory, .fizz)
        XCTAssertNil(legacy.waterTintHex)
        XCTAssertNil(legacy.starsPopped)
        let sim = bath()
        sim.prepareWarmBath()
        sim.sheepTowelOn = true
        sim.sheepTowelTint = .mint
        sim.activeWish = .whaleToy
        sim.selectedCategory = .toys
        sim.tintA[66] = 0.75
        sim.tint[66] = RGB(hex: "#74B3E0")
        let saved = sim.makeSave()
        let data = try JSONEncoder().encode(saved)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(json.keys), ["vol", "warm", "soap", "foam", "toys", "cucumbersOn",
                                      "sheepTowelOn", "sheepTowelTint", "maskCov", "maskKind",
                                      "activeWish", "wishCompletedCount", "selectedCategory",
                                      "waterTintHex", "waterTintAlpha", "foamTintHex", "foamPuffs", "starsPopped"])
        XCTAssertEqual(try JSONDecoder().decode(SpaSave.self, from: data), saved)
    }

    @MainActor
    private func image<V: View>(_ content: V) throws -> UIImage {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        return try XCTUnwrap(renderer.uiImage)
    }

    @MainActor
    private func proof(_ name: String, _ image: UIImage) {
        let attachment = XCTAttachment(image: image)
        attachment.name = "spa-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Render the production stage at 1:1. Crop only after painting to keep
    /// the game camera, overlay coordinates and backdrop crop unchanged.
    @MainActor
    private func scenes(_ name: String, _ sims: [SpaSim], columns: Int = 1,
                        crop: CGRect = CGRect(x: 0, y: 0, width: 1024, height: 834)) throws {
        let renders = try sims.map { sim -> UIImage in
            let before = sim.makeSave()
            let scene = ZStack {
                SpaBackdropView()
                Canvas { g, _ in SpaPainter.draw(g, sim: sim) }
            }.frame(width: 1024, height: 834)
            let result = try image(scene)
            XCTAssertEqual(before, sim.makeSave(), "Painting changed save state: " + name)
            XCTAssertEqual(result.size, CGSize(width: 1024, height: 834))
            return result
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let rows = (renders.count + columns - 1) / columns
        let size = CGSize(width: crop.width * CGFloat(columns), height: crop.height * CGFloat(rows))
        let sheet = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            for (index, render) in renders.enumerated() {
                let x = CGFloat(index % columns) * crop.width
                let y = CGFloat(index / columns) * crop.height
                ctx.cgContext.saveGState()
                ctx.cgContext.clip(to: CGRect(x: x, y: y, width: crop.width, height: crop.height))
                render.draw(at: CGPoint(x: x - crop.minX, y: y - crop.minY))
                ctx.cgContext.restoreGState()
            }
        }
        proof(name, sheet)
    }

    @MainActor
    func testEmptyAndFullTubsWithStreamFogAndLiveTint() throws {
        _ = try flat()
        let sim = bath()
        XCTAssertFalse(sim.hasWater)
        try scenes("empty", [sim])
        sim.prepareWarmBath()
        sim.vol = SGeo.maxDepth
        sim.flow = 1
        sim.tapOn = true
        sim.handleTurn = 1
        sim.fog = Array(repeating: 0.75, count: sim.fog.count)
        sim.clearMirrorFog(at: CGPoint(x: 622, y: 226))
        for i in sim.tint.indices {
            sim.tint[i] = RGB(hex: "#8EC7BA")
            sim.tintA[i] = CGFloat(i) / CGFloat(SGeo.columns)
            sim.foamTint[i] = FoamTint.lavender.color
        }
        sim.bubbles = [SBubble(star: true, p: CGPoint(x: 495, y: 355), v: .zero, r: 35, life: 5, phase: 0)]
        sim.steam = [SSteam(p: CGPoint(x: 677, y: 375), v: .zero, r: 27, age: 1, life: 2)]
        XCTAssertEqual(sim.surfaceY(SGeo.spout.x), SGeo.fullY)
        try scenes("full", [sim])
    }

    @MainActor
    func testAllExpressionsAndHeadOverlaysInTheTub() throws {
        _ = try flat()
        let expected: [SpaExpression] = [.happy, .zen, .surprised, .sneeze, .giggle, .cozy]
        let sims = expected.map { expression -> SpaSim in
            let sim = bath()
            sim.prepareWarmBath()
            switch expression {
            case .happy: break
            case .zen: sim.cucumbersOn = true
            case .surprised: sim.surprisedUntil = 2
            case .sneeze: sim.sneezeUntil = 2
            case .giggle:
                sim.giggleUntil = 2
                for x in [CGFloat(245), 300, 355] {
                    _ = sim.addFoamPuff(at: CGPoint(x: x, y: 158), radius: 34)
                }
            case .cozy:
                sim.cozyUntil = 2
                sim.sheepTowelOn = true
                sim.sheepTowelTint = .mint
            }
            XCTAssertEqual(sim.spaExpression(), expression)
            return sim
        }
        try scenes("expressions", sims, columns: 2)
    }

    @MainActor
    func testMaskGridShowsPartialAndFullCoverageForEachKind() throws {
        _ = try flat()
        var sims: [SpaSim] = []
        for kind in MaskKind.allCases {
            for partial in [true, false] {
                let sim = bath()
                sim.prepareWarmBath()
                sim.applyFullMask(kind)
                if partial {
                    for i in sim.maskCov.indices where sim.maskCellCenter(i).x > SGeo.headC.x {
                        sim.maskCov[i] = 0
                    }
                }
                sim.giggleUntil = -1
                sim.pops = []
                XCTAssertGreaterThan(sim.maskCoverage, 0)
                sims.append(sim)
            }
        }
        try scenes("masks", sims, columns: 4, crop: CGRect(x: 52, y: 70, width: 460, height: 548))
    }

    @MainActor
    func testMaskPaintCannotEscapeItsCellsOrCoverTheEyes() throws {
        _ = try flat()
        let sim = bath()
        sim.applyFullMask(.honey)
        for i in sim.maskCov.indices where sim.maskCellCenter(i).x > 300 { sim.maskCov[i] = 0 }
        let canvas = Canvas { g, _ in SpaPainter.drawMask(g, sim: sim) }.frame(width: 600, height: 600)
        let cg = try XCTUnwrap(try image(canvas).cgImage)
        let bitmap = try XCTUnwrap(CGContext(data: nil, width: 600, height: 600, bitsPerComponent: 8,
            bytesPerRow: 2400, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let bounds = CGRect(x: 0, y: 0, width: 600, height: 600)
        bitmap.clear(bounds)
        bitmap.draw(cg, in: bounds)
        try withExtendedLifetime(bitmap) {
            let bytes = try XCTUnwrap(bitmap.data).assumingMemoryBound(to: UInt8.self)
            func alpha(_ x: Int, _ y: Int) -> UInt8 { bytes[4 * (600 * y + x) + 3] }
            XCTAssertGreaterThan(alpha(254, 257), 100, "Covered forehead is invisible")
            XCTAssertEqual(alpha(346, 257), 0, "Unpainted forehead received mask")
            XCTAssertGreaterThan(alpha(220, 369), 100, "Covered cheek lost its mask")
            XCTAssertEqual(alpha(205, 367), 0, "Square cell corner escapes the smooth jawline")
            for eye in SGeo.eyes { XCTAssertEqual(alpha(Int(eye.x), Int(eye.y)), 0) }
            XCTAssertEqual(alpha(299, 388), 0, "Mouth is occluded")
        }
    }

    @MainActor
    func testHeldWorkingEndsAndFingerContact() throws {
        _ = try flat()
        let tools: [SpaTool] = [.soap, .sponge(.berry), .shower, .cucumbers, .towel,
                               .sheepTowel, .mist, .wand, .mask(.blueberry)]
        let sims = tools.map { tool -> SpaSim in
            let sim = bath()
            sim.prepareWarmBath()
            let finger = CGPoint(x: 335, y: 406)
            let target = SpaView.lifted(finger, tool)
            sim.pickUp(tool, finger: finger, lifted: target)
            sim.toolP = target
            if tool == .shower {
                for i in -2...2 {
                    let p = CGPoint(x: target.x + CGFloat(i * 9), y: target.y + 28 + CGFloat(abs(i) * 4))
                    sim.drops.append(SDrop(p: p, v: CGVector(dx: 0, dy: 460), r: 4))
                }
            }
            return sim
        }
        try scenes("held-tools", sims, columns: 3, crop: CGRect(x: 45, y: 75, width: 475, height: 515))
        let tip = CGPoint(x: 53, y: 89), grip = CGPoint(x: 61, y: 217)
        for finger in [CGPoint(x: 335, y: 406), CGPoint(x: 65, y: 811), CGPoint(x: 974, y: 811)] {
            let target = SpaView.lifted(finger, .wand)
            let pose = SpaFlat.pose(tip: tip, grip: grip, target: target, finger: finger)
            for (point, expected) in [(tip, target), (grip, finger)] {
                XCTAssertEqual(point.applying(pose).x, expected.x, accuracy: 0.01)
                XCTAssertEqual(point.applying(pose).y, expected.y, accuracy: 0.01)
            }
        }
    }

    @MainActor
    func testEveryToyAndBombHeldFloatingAndSubmerged() throws {
        _ = try flat()
        let sets: [(String, [ThingKind])] = [
            ("toys", ToyKind.allCases.map(ThingKind.toy)),
            ("bombs", BombKind.allCases.map(ThingKind.bomb))
        ]
        for (name, kinds) in sets {
            let sims = kinds.map { kind -> SpaSim in
                let sim = bath()
                sim.vol = SGeo.maxDepth
                var held = SThing(id: 1, kind: kind, p: CGPoint(x: 475, y: 390))
                held.held = true
                var afloat = SThing(id: 2, kind: kind, p: CGPoint(x: 596, y: sim.level))
                afloat.wetFor = 1
                afloat.p.y += (2 * afloat.density - 1) * afloat.half.height
                var under = SThing(id: 3, kind: kind, p: CGPoint(x: 722, y: sim.level + 46))
                under.facing = -1
                under.wetFor = 1
                under.fizz = 0.3
                sim.things = [held, afloat, under]
                return sim
            }
            try scenes(name, sims, crop: CGRect(x: 381, y: 320, width: 476, height: 275))
        }
    }

    @MainActor
    private func centered(_ paint: @escaping (GraphicsContext) -> Void) -> some View {
        Canvas { g, size in
            var ctx = g
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            paint(ctx)
        }
    }

    @MainActor
    func testAllTrayIconsInTheirDockTiles() throws {
        _ = try flat()
        let rows = trays
        let grid = VStack(alignment: .leading, spacing: 14) {
            ForEach(SpaCategory.allCases) { category in
                HStack(spacing: 12) {
                    GameDockTile(size: 62, selected: true, tint: Theme.blush, cornerRadius: 20) {
                        self.centered { SpaIconPainter.drawCategory(category, in: $0) }
                    }
                    ForEach(rows[SpaCategory.allCases.firstIndex(of: category)!]) { item in
                        GameDockTile(size: 76, tint: item.isTreasure ? Theme.lemonWash : Theme.cream, cornerRadius: 22) {
                            self.centered { item.drawIcon(in: $0) }
                        }
                    }
                }
            }
        }.padding(18).background(Color(hex: 0xDCEEFB))
        try proof("trays", image(grid))
    }

    @MainActor
    func testDrawerTileWishBubblesAndFinds() throws {
        _ = try flat()
        let grid = VStack(spacing: 20) {
            SpaTileIcon().frame(width: 300, height: 300)
            HStack(spacing: 36) {
                ForEach(SpaWish.allCases, id: \.rawValue) { wish in
                    SpaWishBubble {
                        self.centered { SpaIconPainter.drawWish(wish, in: $0) }
                    }
                }
            }
            HStack(spacing: 10) {
                ForEach(SpaFind.allCases, id: \.rawValue) { find in
                    self.centered { find.drawSticker($0) }.frame(width: 100, height: 100)
                }
            }
        }.padding(24).background(Color(hex: 0xDCEEFB))
        try proof("tile-wishes-finds", image(grid))
    }
}
