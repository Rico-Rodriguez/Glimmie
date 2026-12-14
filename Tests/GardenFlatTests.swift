import SwiftUI
import XCTest
@testable import Glimmie

/// Exercise the production bundle, including the painters used in play. These tests
/// must not pass by silently rendering the legacy Garden or a converter preview.
final class GardenFlatTests: XCTestCase {
    private func flat() throws -> GardenFlat {
        XCTAssertTrue(GardenFlat.isAvailable)
        return try XCTUnwrap(GardenFlat.shared)
    }

    func testCompleteBundleInGameOrder() throws {
        let url = try XCTUnwrap(GameFiles.url("storybook-garden", "json", game: "Storybook"))
        let m = try JSONDecoder().decode(GardenFlatManifest.self, from: Data(contentsOf: url))
        XCTAssertEqual(m.schema, "glimmie.storybook-garden.v1")
        XCTAssertEqual(m.id, GardenGame.entry.id)
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.plates, ["backyard": "garden-backyard.png"])
        let art = try flat()
        let plate = try XCTUnwrap(art.plate.cgImage)
        XCTAssertEqual(plate.width, 2048)
        XCTAssertEqual(plate.height, 1536)

        let expected: [String: [String]] = [
            "plant": PlantKind.allCases.map(\.rawValue),
            "hybrid": HybridKind.allCases.map(\.rawValue),
            "visitor": GVisitorKind.allCases.map(\.rawValue),
            "decor": DecorKind.allCases.map(\.rawValue),
            "growth": ["sprout", "seedling", "bud"],
            "tool": ["shovel", "can", "seedPacket", "decorTray"],
            "farmstand": ["bouquet", "jamJar", "basket", "wrapPaper", "ribbon"],
            "critter": ["butterfly", "ladybug", "bee", "worm"],
            "code": ["fx_heart", "fx_leaf", "fx_moon", "fx_raindrop", "fx_sparkle", "fx_sun", "wish_flower"]
        ]
        XCTAssertEqual(m.coverage, expected)
        var ids = Set<String>()
        for (category, names) in expected {
            for name in names {
                let id = category == "code" ? name : category + "_" + name
                ids.insert(id)
                let item = try XCTUnwrap(m.items[id], id)
                XCTAssertEqual(item.category, category, id)
                XCTAssertTrue(item.coverage, id)
            }
        }
        XCTAssertEqual(Set(m.items.keys), ids)
        XCTAssertEqual(ids.count, 56)
    }

    func testStickerBasesAndStateTintSurfaces() throws {
        let m = try flat().manifest
        XCTAssertEqual(Set(m.finds.keys), Set(GardenFind.allCases.map(\.rawValue)))
        let tints = ["#D4829C", "#74B3E0", "#8EC7BA", "#D4829C", "#8E9ED6", "#F4CF65", "#FDF8EE", "#F2A45A"]
        for (i, kind) in PlantKind.allCases.enumerated() {
            let find = try XCTUnwrap(m.finds[GardenFind.special(kind).rawValue])
            XCTAssertEqual(find.base, "plant_" + kind.rawValue)
            XCTAssertEqual(find.tint, tints[i])
            let parts = try XCTUnwrap(m.items[find.base]?.parts)
            XCTAssertEqual(Set(parts.compactMap(\.tintRole)), ["bloom", "shade"], find.base)
            XCTAssertTrue(parts.contains { $0.tintRole == nil }, "Don't recolor the entire plant: \(find.base)")
        }
        for kind in GVisitorKind.allCases {
            let find = try XCTUnwrap(m.finds[kind.rawValue])
            XCTAssertEqual(find.base, "visitor_" + kind.rawValue)
            XCTAssertNil(find.tint)
        }
        let expected = [
            "wrapPaper": WrapPaperStyle.allCases.map(\.rawValue),
            "ribbon": BouquetRibbonColor.allCases.map(\.rawValue),
            "jamLid": JamLidColor.allCases.map(\.rawValue),
            "seedPackets": PlantKind.allCases.map(\.rawValue),
            "orderKinds": FarmstandOrderKind.allCases.map(\.rawValue)
        ]
        XCTAssertEqual(m.tintSets, expected)
        let roles: [String: Set<String>] = [
            "tool_seedPacket": ["packet"],
            "farmstand_bouquet": ["wrap", "accent", "ribbon", "knot"],
            "farmstand_wrapPaper": ["wrap", "accent", "fold"],
            "farmstand_ribbon": ["ribbon", "knot"],
            "farmstand_jamJar": ["lid", "stripe", "jam", "glass", "label"]
        ]
        for (id, required) in roles {
            let item = try XCTUnwrap(m.items[id])
            XCTAssertEqual(Set(item.parts.compactMap(\.tintRole)), required, id)
        }
    }

    func testPathsPaintInStorybookInkAndAnchorsFit() throws {
        for (id, item) in try flat().manifest.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            let bottom = ["plant", "hybrid", "visitor", "decor", "growth"].contains(item.category)
            XCTAssertEqual(item.anchor, bottom ? [0.5, 1] : [0.5, 0.5], id)
            XCTAssertEqual(item.fit, bottom ? "containBottom" : "contain", id)
            for size in [item.repo, item.art] {
                XCTAssertEqual(size.count, 2, id)
                XCTAssertTrue(size.allSatisfy { $0.isFinite && $0 > 0 }, id)
            }
            XCTAssertEqual(item.artRect.count, 4, id)
            XCTAssertTrue(item.artRect.allSatisfy(\.isFinite), id)
            XCTAssertTrue(item.artRect.suffix(2).allSatisfy { $0 > 0 }, id)
            for part in item.parts {
                let path = try XCTUnwrap(StorybookPathParser.path(part.d), id)
                XCTAssertFalse(path.isEmpty, id)
                XCTAssertTrue((0...1).contains(part.opacity), id)
                XCTAssertEqual(part.bbox.count, 4, id)
                XCTAssertTrue(part.bbox.allSatisfy(\.isFinite), id)
                if part.stroke != nil { XCTAssertGreaterThan(part.strokeWidth ?? 0, 0, id) }
                for ink in [part.fill, part.stroke].compactMap({ $0 }) {
                    XCTAssertNotNil(Color(storybookHex: ink), id)
                    XCTAssertFalse(Color.isNearBlack(storybookHex: ink), "\(id) \(ink)")
                    XCTAssertFalse(["#FF8FB8", "#C9B6FF"].contains(ink.uppercased()), id)
                }
            }
        }
    }

    func testRepoSizesAndRestHeights() throws {
        let items = try flat().manifest.items
        for kind in PlantKind.allCases {
            XCTAssertEqual(items["plant_" + kind.rawValue]?.repo.last, CGFloat(kind.height))
        }
        for kind in HybridKind.allCases {
            XCTAssertEqual(items["hybrid_" + kind.rawValue]?.repo.last, CGFloat(kind.height))
        }
        for kind in GVisitorKind.allCases {
            XCTAssertEqual(items["visitor_" + kind.rawValue]?.repo.last, kind.stickerHeight)
        }
        for kind in DecorKind.allCases {
            XCTAssertEqual(items["decor_" + kind.rawValue]?.repo, [kind.size.width, kind.size.height])
        }
    }

    func testContainFitKeepsRestContactAndIconCenters() throws {
        for (id, item) in try flat().manifest.items {
            let slot = CGRect(x: 27, y: 113, width: item.repo[0], height: item.repo[1])
            let bottom = item.fit == "containBottom"
            let fit = GardenFlat.fittedRect(id, in: slot, bottom: bottom)
            XCTAssertFalse(fit.isEmpty, id)
            XCTAssertTrue(slot.insetBy(dx: -0.01, dy: -0.01).contains(fit), id)
            XCTAssertEqual(fit.midX, slot.midX, accuracy: 0.01, id)
            if bottom {
                XCTAssertEqual(fit.maxY, slot.maxY, accuracy: 0.01, id)
            } else {
                XCTAssertEqual(fit.midY, slot.midY, accuracy: 0.01, id)
            }
            XCTAssertEqual(fit.width / fit.height, item.artRect[2] / item.artRect[3], accuracy: 0.001, id)
        }
    }

    func testBedFarmstandAndTileGeometry() throws {
        let g = try flat().manifest.geometry
        func point(_ p: CGPoint) -> [CGFloat] { [p.x, p.y] }
        func rect(_ r: CGRect) -> [CGFloat] { [r.minX, r.minY, r.width, r.height] }
        XCTAssertEqual(g["stage"], [GameChromeLayout.width, GameChromeLayout.height])
        XCTAssertEqual(g["stage"], [1024, 834])
        XCTAssertEqual(g["bed"], [GGeo.bedLeft, GGeo.bedRight, GGeo.soilY, GGeo.bedBottom])
        XCTAssertEqual(g["plotX"], GGeo.plotX)
        XCTAssertEqual(g["yard"], [GGeo.fenceTopY, GGeo.yardY, GGeo.yardMinX, GGeo.yardMaxX, GGeo.lawnY])
        XCTAssertEqual(g["sunPos"], point(GGeo.sunPos))
        XCTAssertEqual(g["treehouse"], point(GGeo.treehouse))
        XCTAssertEqual(g["benchRect"], rect(GGeo.benchRect))
        XCTAssertEqual(g["fireflyJar"], point(GGeo.fireflyJar))
        XCTAssertEqual(g["vase"], point(GGeo.vase))
        XCTAssertEqual(g["flowerCrownSpot"], point(GGeo.flowerCrownSpot))
        XCTAssertEqual(g["basket"], point(GGeo.basket))
        XCTAssertEqual(g["picnic"], point(GGeo.picnic))
        XCTAssertEqual(g["picnicSize"], [GGeo.picnicSize.width, GGeo.picnicSize.height])
        XCTAssertEqual(g["returnBadge"], point(GGeo.returnBadge))
        XCTAssertEqual(g["dock"], [371, 465, 559, 653, 740, 636])
        XCTAssertEqual([GGeo.dockY, GGeo.trayY], [740, 582])
        XCTAssertEqual(g["spout"], [-112, -6])
        XCTAssertEqual(g["tile"], [300, 300, 150, 194, 108, 256, 0.82, -0.06,
                                    224, 176, -0.22, 0.78, 244, 66, 18, 56, 74, 12])

        typealias F = GGeo.Farmstand
        XCTAssertEqual(g["counterRect"], rect(F.counterRect))
        XCTAssertEqual(g["customerSeat"], point(F.customerSeat))
        XCTAssertEqual(g["orderBubbleCenter"], point(F.orderBubbleCenter))
        XCTAssertEqual(g["craftCenter"], point(F.craftCenter))
        XCTAssertEqual(g["craftDropZone"], rect(F.craftDropZone))
        XCTAssertEqual(g["spritzHome"], point(F.spritzHome))
        XCTAssertEqual(g["press"], [F.plungerTopY, F.plungerTravelY])
        XCTAssertEqual(g["serveBell"], point(F.serveBell))
        XCTAssertEqual(g["bellRadius"], [F.serveBellRadius])
        XCTAssertEqual(g["bouquetSlotOffsets"], F.bouquetSlotOffsets.flatMap(point))
        XCTAssertEqual(g["basketSlotOffsets"], F.basketSlotOffsets.flatMap(point))
        XCTAssertEqual(g["wrapSwatchCenters"], F.wrapSwatchCenters.flatMap(point))
        XCTAssertEqual(g["ribbonSwatchCenters"], F.ribbonSwatchCenters.flatMap(point))
        XCTAssertEqual(g["lidSwatchCenters"], F.lidSwatchCenters.flatMap(point))
    }

    func testInvalidBundleFailsWholesale() throws {
        let m = try flat().manifest
        XCTAssertNil(GardenFlat(validating: m, loadPlate: { _ in nil }), "missing image")
        typealias Object = [String: Any]
        let url = try XCTUnwrap(GameFiles.url("storybook-garden", "json", game: "Storybook"))
        let original = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Object)
        func reject(_ key: String, _ value: Any) throws {
            var invalid = original
            invalid[key] = value
            let data = try JSONSerialization.data(withJSONObject: invalid)
            let manifest = try JSONDecoder().decode(GardenFlatManifest.self, from: data)
            XCTAssertNil(GardenFlat(validating: manifest), key)
        }
        try reject("schema", "garden.invalid")
        try reject("plates", Object())
        var items = try XCTUnwrap(original["items"] as? Object)
        items.removeValue(forKey: "visitor_owl")
        try reject("items", items)
        var geometry = try XCTUnwrap(original["geometry"] as? Object)
        geometry["dock"] = [371, 465, 559, 653, GGeo.dockY, GGeo.trayY]
        try reject("geometry", geometry)
        geometry = try XCTUnwrap(original["geometry"] as? Object)
        geometry["plotX"] = [117, 244, 372, 500, 628, 756]
        try reject("geometry", geometry)
    }

    func testRenderingStateDoesNotChangeSaveContract() throws {
        _ = try flat()
        let sim = GardenSim(save: nil)
        sim.showcase()
        sim.discoveredHybrids = [.starlightRose]
        sim.treehouseStage = 1
        sim.picnicFeedCount = 2
        sim.caughtFireflies = 3
        sim.farmstandServedCount = 4
        let order = FarmstandOrder(customer: .bunny, kind: .bouquet, requirements: [.species(.tulip)])
        sim.farmstandPhase = .crafting(order: order, draft: FarmstandDraft(wrap: .mintStripes))
        let data = try JSONEncoder().encode(sim.makeSave())
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(object.keys), [
            "plots", "soil", "wet", "weeds", "decor", "basket", "weather", "bouquet",
            "discoveredHybrids", "treehouseStage", "picnicFeedCount", "season", "caughtFireflies",
            "harvestInventory", "farmstandServedCount", "activeOrder", "savedDraft", "crownColors", "sharedProduce"
        ])
        XCTAssertEqual(try JSONDecoder().decode(GardenSave.self, from: data), sim.makeSave())
        XCTAssertEqual(GardenSim.gameID, "garden")
        XCTAssertEqual(GardenSFX.allCases.count, 18)
    }

    // MARK: Simulator proofs at one pixel per design point

    @MainActor
    private func proof<V: View>(_ name: String, _ view: V) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.uiImage, name)
        let attachment = XCTAttachment(image: image)
        attachment.name = "garden-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func bed(season: GardenSeason, weather: Weather) -> GardenSim {
        let sim = GardenSim(save: nil)
        sim.showcase()
        sim.time = 2
        sim.season = season
        sim.weather = weather
        sim.settleWeather()
        sim.windNow = sim.wind
        sim.treehouseStage = 3
        sim.caughtFireflies = 4
        sim.plots[0].plant = Plant(kind: .sunflower, growth: 1, left: 1, variant: Plant.specialVariant)
        sim.plots[1].plant = Plant(kind: .tulip, growth: 0.65)
        sim.plots[3].pull = 0.5
        sim.plots[4].plant = Plant(kind: .strawberry, growth: 1, left: 3, hybrid: .sparkleBerryVine)
        sim.worm = GWorm(x: 290, depth: 40, dir: 1, peek: 1)
        sim.ladybug.p = CGPoint(x: 412, y: GGeo.soilY)
        sim.bee = GBee(p: CGPoint(x: 335, y: 244), v: .zero, target: .zero, perch: nil)
        sim.butterflies = [GButterfly(p: CGPoint(x: 588, y: 262), v: .zero, target: .zero,
                                      perch: nil, phase: 0.4, look: 0)]
        sim.visitors = [
            GVisitor(kind: .owl, p: CGPoint(x: 706, y: 208), state: .staying, facing: -1, seed: 1),
            GVisitor(kind: .frog, p: CGPoint(x: 236, y: 516), state: .staying, facing: 1, seed: 0)
        ]
        let snack = HarvestItem(source: .plant(kind: .carrot, variant: 0, isGiant: false))
        let position = CGPoint(x: 812, y: 708)
        sim.picnicSnacks = [PicnicSnack(item: snack, pos: GGeo.picnic, placedAt: 0)]
        sim.picnicCritters = [PicnicCritter(id: 1, kind: .bunny, p: position, target: position,
            state: .munching, facing: 1, snackItem: snack, wearingCrown: true,
            crownColors: [GRGB(0xF4CF65), GRGB(0xD4829C), GRGB(0x8E9ED6)])]
        return sim
    }

    @MainActor
    func testBedWithLiveGrowthPullWeatherAndCritters() throws {
        _ = try flat()
        for season in GardenSeason.allCases {
            let scenes = Weather.allCases.map { bed(season: season, weather: $0) }
            let sheet = Canvas { ctx, _ in
                // Reading order: sun, rain, wind, night. Keep the real stage scale.
                let size = CGSize(width: 1024, height: 834)
                for (i, sim) in scenes.enumerated() {
                    var cell = ctx
                    cell.translateBy(x: CGFloat(i % 2) * size.width, y: CGFloat(i / 2) * size.height)
                    cell.clip(to: Path(CGRect(origin: .zero, size: size)))
                    GardenPainter.drawBackdrop(cell, map: GameStageMap(size: size), sim: sim)
                    GardenPainter.drawScene(cell, sim: sim)
                }
            }.frame(width: 2048, height: 1668)
            try proof("bed-" + season.rawValue, sheet)
        }
    }

    @MainActor
    func testCraftStationsWithLiveDraftsAndSeatedCustomers() throws {
        _ = try flat()
        let orders: [(FarmstandOrderKind, GVisitorKind, [PlantKind])] = [
            (.bouquet, .bunny, [.sunflower, .tulip, .lavender]),
            (.jamJar, .owl, [.strawberry, .tomato, .strawberry]),
            (.farmBasket, .frog, [.pumpkin, .tomato, .carrot])
        ]
        for (kind, customer, crops) in orders {
            let sim = GardenSim(save: nil)
            sim.demo = true
            sim.station = .farmstand
            sim.time = 2
            let order = FarmstandOrder(customer: customer, kind: kind, requirements: crops.map { .species($0) })
            let items = crops.map { HarvestItem(source: .plant(kind: $0, variant: 0, isGiant: $0 == .pumpkin)) }
            XCTAssertTrue(items.allSatisfy { kind.accepts($0) })
            let draft = FarmstandDraft(items: items, wrap: .mintStripes, ribbon: .berryPink,
                                       lid: .blueberryGingham, dewSpritzed: kind == .bouquet,
                                       pressProgress: kind == .jamJar ? 0.65 : 0)
            sim.farmstandPhase = .crafting(order: order, draft: draft)
            let before = sim.makeSave()
            let scene = Canvas { ctx, size in
                GardenPainter.drawBackdrop(ctx, map: GameStageMap(size: size), sim: sim)
                GardenPainter.drawScene(ctx, sim: sim)
            }.frame(width: 1024, height: 834)
            try proof("farmstand-" + kind.rawValue, scene)
            XCTAssertEqual(sim.makeSave(), before)
        }
    }

    @MainActor
    func testEverySpeciesAcrossGrowthAndStateTransitions() throws {
        _ = try flat()
        let plants = PlantKind.allCases.map { Plant(kind: $0) }
        let hybrids = HybridKind.allCases.map { Plant(kind: $0.parents.0, hybrid: $0) }
        // Sprout, seedling, bud, growing, ripe, giant, special. Last row
        // exercises droop on hybrids instead of inventing hybrid tint state.
        let levels: [Double] = [0.10, 0.20, 0.38, 0.70, 1, 1, 1]
        for (name, roster) in [("plants", plants), ("hybrids", hybrids)] {
            let sheet = Canvas { ctx, _ in
                for (col, species) in roster.enumerated() {
                    for (row, growth) in levels.enumerated() {
                        var plant = species
                        plant.growth = growth
                        plant.left = growth == 1 ? plant.effectiveCrop : 0
                        plant.giant = row == 5
                        if row == 6 && plant.hybrid == nil { plant.variant = Plant.specialVariant }
                        let base = CGPoint(x: 102 + CGFloat(col) * 204, y: 296 + CGFloat(row) * 332)
                        GardenPlants.draw(ctx, plant: plant, base: base, bend: 0, pop: 0,
                                          pull: 0, time: 2, droop: row == 6 && plant.hybrid != nil)
                    }
                }
            }.frame(width: CGFloat(roster.count * 204), height: 2324).background(Color(hex: 0xFDF8EE))
            try proof(name, sheet)
        }
    }

    @MainActor
    func testVisitorsAtWishCustomerAndPicnicScales() throws {
        _ = try flat()
        let sheet = Canvas { ctx, _ in
            let snack = HarvestItem(source: .plant(kind: .strawberry, variant: 0, isGiant: false))
            for (i, kind) in GVisitorKind.allCases.enumerated() {
                let x = CGFloat(122 + i * 130)
                for row in 0..<2 {
                    let p = CGPoint(x: x, y: CGFloat(244 + row * 202))
                    let visitor = GVisitor(kind: kind, p: p, state: .staying, facing: row == 0 ? 1 : -1,
                                           seed: i, wearingCrown: row == 1,
                                           crownColors: [GRGB(0xF4CF65), GRGB(0xD4829C), GRGB(0x8E9ED6)])
                    GardenVisitorPainter.draw(ctx, visitor, time: 2, night: 0, nowTime: 2)
                }
                GardenVisitorPainter.drawSeatedCustomer(ctx, kind: kind, at: CGPoint(x: x, y: 592),
                                                         time: 2, cheering: false)
                let p = CGPoint(x: x, y: 730)
                let guest = PicnicCritter(id: i, kind: kind, p: p, target: p, state: .munching, snackItem: snack)
                GardenVisitorPainter.drawPicnicCritter(ctx, guest, time: 2, nowTime: 2)
            }
        }.frame(width: 1024, height: 782).background(Color(hex: 0xDDF0DE))
        try proof("visitors", sheet)
    }

    @MainActor
    func testDecorAndToolsAtPlaySize() throws {
        _ = try flat()
        let sheet = Canvas { ctx, _ in
            for (i, kind) in DecorKind.allCases.enumerated() {
                let x = CGFloat(98 + (i % 6) * 180)
                let y = CGFloat(190 + (i / 6) * 204)
                let prop = GDecor(id: i, kind: kind, x: x, y: y, baseY: y, spin: 0.35, water: 1, poke: 1.8)
                GardenDecorPainter.draw(ctx, prop, time: 2, night: 0.3, wind: 0.2)
            }
            let tools: [GardenTool] = [.shovel, .can, .seeds(.lavender), .decor(.unicorn)]
            for (i, tool) in tools.enumerated() {
                let p = CGPoint(x: 134 + CGFloat(i) * 266, y: i == 0 ? 640 : 564)
                GardenPainter.drawTool(ctx, tool, at: p, tilt: 0.14, load: 0, time: 2)
            }
            for (i, kind) in PlantKind.allCases.enumerated() {
                var packet = ctx
                packet.translateBy(x: 72 + CGFloat(i) * 134, y: 736)
                GardenPainter.packet(packet, kind: kind)
            }
        }.frame(width: 1080, height: 810).background(Color(hex: 0xDDF0DE))
        try proof("decor-tools", sheet)
    }

    @MainActor
    func testDrawerTileFindsAndAlmanacScale() throws {
        _ = try flat()
        let grid = Canvas { ctx, _ in
            for (i, find) in GardenFind.allCases.enumerated() {
                var cell = ctx
                cell.translateBy(x: 60 + CGFloat(i % 5) * 120, y: 60 + CGFloat(i / 5) * 120)
                find.drawSticker(cell)
            }
            GardenPlants.drawCrop(ctx, kind: .daisy, variant: 0, at: CGPoint(x: 48, y: 420), size: 0.85, rot: 0)
            for (i, hybrid) in HybridKind.allCases.enumerated() {
                let p = CGPoint(x: 132 + CGFloat(i) * 84, y: 420)
                GardenPlants.drawHybridIcon(ctx, hybrid: hybrid, at: p, size: 0.85)
            }
        }.frame(width: 600, height: 478)
        let content = HStack(spacing: 0) {
            GardenGame.entry.icon().frame(width: 300, height: 300).background(GardenGame.entry.tint)
            grid
        }.background(Color(hex: 0xFDF8EE))
        try proof("tile-finds", content)
    }
}
