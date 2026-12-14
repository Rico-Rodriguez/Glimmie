import SwiftUI
import XCTest
@testable import Glimmie

final class AquariumFlatTests: XCTestCase {
    private func art() throws -> AquariumFlat {
        XCTAssertTrue(AquariumFlat.isAvailable, "Do not smoke-test the fallback")
        return try XCTUnwrap(AquariumFlat.shared)
    }

    func testCoverageAndPlates() throws {
        let a = try art()
        let m = a.manifest
        XCTAssertEqual(m.schema, "glimmie.storybook-aquarium.v1")
        XCTAssertEqual(m.coverage["fish"], FishKind.allCases.map(\.rawValue))
        XCTAssertEqual(m.coverage["rare"], FishKind.allCases.map { AquaFind.rare($0).rawValue })
        XCTAssertEqual(m.coverage["decor"], AquaDecorKind.allCases.map(\.artName))
        XCTAssertEqual(m.coverage["visitors"], AVisitorKind.allCases.map(\.rawValue))
        XCTAssertEqual(m.coverage["hidden"], AquaHiddenSpotKind.allCases.map(\.rawValue))
        XCTAssertEqual(m.coverage["tools"], ["food", "wiper", "hoop", "net", "egg", "fish", "decor"])
        XCTAssertEqual(m.coverage["eggs"], ["pinkSpeckle", "mintSwirl", "lilacStar"])
        XCTAssertEqual(m.coverage["finds"], AquaFind.allCases.map(\.rawValue))
        XCTAssertEqual(m.coverage["dock"], ["food", "wiper", "hoop", "sub", "net", "drawer"])
        XCTAssertEqual(m.coverage.mapValues { $0.count }, ["fish": 11, "rare": 11, "decor": 16,
            "visitors": 5, "hidden": 4, "tools": 7, "eggs": 3, "finds": 17, "code": 15, "dock": 6])
        XCTAssertEqual(m.items.count, 69)
        XCTAssertEqual(Set(m.plates.keys), ["room-console", "reef-tank", "reef-tank-night"])
        for key in m.plates.keys {
            let image = try XCTUnwrap(a.images[key]?.cgImage)
            XCTAssertEqual(image.width, key == "room-console" ? 2048 : 1864)
            XCTAssertEqual(image.height, key == "room-console" ? 1668 : 1148)
        }
    }

    func testEveryPartAndStateFeature() throws {
        for (key, item) in try art().manifest.items {
            let feet = key.hasPrefix("decor/") || key.hasPrefix("hidden/")
            XCTAssertEqual(item.anchor, [0.5, feet ? 1 : 0.5], key)
            XCTAssertEqual(item.fit, "contain", key)
            XCTAssertEqual(item.ink.count, 4)
            XCTAssertTrue(item.ink.suffix(2).allSatisfy { $0.isFinite && $0 > 0 })
            XCTAssertFalse(item.parts.isEmpty, key)
            for part in item.parts {
                XCTAssertNotNil(StorybookPathParser.path(part.d), key)
                XCTAssertTrue(part.opacity > 0 && part.opacity <= 1)
                let paints = [part.fill, part.stroke].compactMap { $0 }
                XCTAssertFalse(paints.isEmpty, key)
                for color in paints { XCTAssertFalse(Color.isNearBlack(storybookHex: color), key) }
                if part.stroke != nil { XCTAssertGreaterThan(part.strokeWidth ?? 0, 0, key) }
            }
            if key.hasPrefix("fish/") || key.hasPrefix("rare/") {
                XCTAssertTrue(item.parts.contains { $0.tintRole == "main" }, key)
                XCTAssertTrue(item.parts.contains { $0.feature == "eye" }, key)
                XCTAssertFalse(try XCTUnwrap(item.eyes).isEmpty, key)
                XCTAssertEqual(item.mouth?.count, 3, key)
                if key.hasPrefix("fish/") { XCTAssertEqual(item.tints?.count, 2, key) }
            }
        }
    }

    func testGeometryFollowsSimulationNotInventoryEstimates() throws {
        let m = try art().manifest
        XCTAssertEqual(m.geometry["stage"], [1024, 834])
        XCTAssertEqual(AGeo.tank, CGRect(x: 46, y: 122, width: 932, height: 574))
        XCTAssertEqual([AGeo.hoodTop, AGeo.rimY, AGeo.waterY, AGeo.bottomY, AGeo.drawerY], [96,122,158,696,656])
        XCTAssertEqual(m.geometry["dock"], [314,406,498,590,682,774,740])
        XCTAssertEqual(AquaSlot.allCases.map { $0.spot.x }, [262,387,512,637,762,887])
        XCTAssertTrue(AquaSlot.allCases.allSatisfy { $0.spot.y == 740 })
        XCTAssertEqual(m.geometry["tile"], [300,156,140,1.88])
        XCTAssertEqual(m.geometry["growth"], [0.55,0.78,1])
        XCTAssertEqual(AVisitorKind.allCases.map(\.reach), [54,54,54,84,64])
        XCTAssertEqual(AVisitorKind.allCases.map(\.stickerScale), [1.5,1.15,1.2,0.78,1.15])
        XCTAssertEqual(m.items["tools/hoop"]?.ring, [98,97,83])
        XCTAssertEqual(m.items["tools/net"]?.ring, [102,73,59])
        let spans: [[CGFloat]] = [[116,46],[80,32],[78,58],[41,12],[66,42],[100,22],
                                  [62,13],[30,74],[96,30],[54,26],[94,34]]
        for (i, k) in FishKind.allCases.enumerated() {
            XCTAssertEqual([k.length + k.tailLength, k.height], spans[i])
            XCTAssertEqual(m.items["fish/" + k.rawValue]?.size, spans[i])
            XCTAssertEqual(m.items["rare/" + AquaFind.rare(k).rawValue]?.size, spans[i])
        }
        let decor: [[CGFloat]] = [[150,170],[96,70],[70,128],[64,38],[230,150],[150,96],[90,250],[110,110],
                                  [96,76],[110,120],[54,44],[60,36],[84,76],[116,104],[110,140],[168,84]]
        for (i, k) in AquaDecorKind.allCases.enumerated() {
            XCTAssertEqual([k.size.width, k.size.height], decor[i])
            XCTAssertEqual(m.items["decor/" + k.artName]?.size, decor[i])
        }
        XCTAssertEqual(AquaDecorKind.koiBridge.anchorSpecs.first?.offset, CGPoint(x: 0, y: -26))
        XCTAssertEqual(AquaDecorKind.shell.anchorSpecs.first?.offset, CGPoint(x: 0, y: -24))
    }

    func testInvalidBundleRejectedAsAUnit() throws {
        let original = try art().manifest
        func reject(_ change: (inout AquariumFlat.Manifest) -> Void, line: UInt = #line) {
            var m = original
            change(&m)
            XCTAssertNil(AquariumFlat(validating: m), line: line)
        }
        reject { $0.schema = "legacy" }
        reject { $0.coverage["fish"]?.removeLast() }
        reject { $0.plates["reef-tank-night"] = nil }
        reject { $0.plates["room-console"] = "missing.png" }
        reject { $0.geometry["dock"] = AquaSlot.allCases.map { $0.spot.x } + [AGeo.dockY] }
        reject { $0.items["tools/net"] = nil }
        reject { $0.items["decor/ship"]?.anchor = [0.5,0.5] }
        reject { $0.items["fish/betta"]?.size = [100,50] }
        reject { $0.items["fish/guppy"]?.eyes = [] }
        reject { $0.items["fish/goldfish"]?.parts[0].fill = "#111111" }
        reject { $0.items["fish/goldfish"]?.parts[0].d = "broken" }
        reject { $0.items["tools/net"]?.ring = [0,0,0] }
    }

    func testSaveIdentifiersAndLegacyMigration() throws {
        XCTAssertEqual(AquariumGame.entry.id, "aquarium")
        XCTAssertEqual(AquaStorage.file, "aquarium.json")
        XCTAssertEqual(AquaDecorKind.rainbowCoral.rawValue, "coral2")
        XCTAssertEqual(AquaDecorKind.allCases.compactMap(\.treasure),
                       ["aquarium/crystal","aquarium/coral","aquarium/unicorn","aquarium/koiBridge"])
        XCTAssertEqual(AquaEggPalette.allCases.map(\.rawValue), [0,1,2])
        XCTAssertEqual(AquaSFX.allCases.map(\.rawValue).joined(separator: " "),
                       "bloop pop plop splash splish gulp squeak tink thud shake puff swish chime blub creak bag pick click boing hum pump")
        let data = Data("""
        {"fish":[{"kind":"betta","variant":1}],"decor":[{"kind":"pillar","x":120,"flip":true},
         {"kind":"coral2","x":400,"flip":false}],"algae":[0.2,0.4],"night":true,"pump":false}
        """.utf8)
        var save = try JSONDecoder().decode(AquaSave.self, from: data)
        XCTAssertEqual(save.fish, [AquaFishSave(kind: .betta, variant: 1)])
        XCTAssertEqual(save.decor.map(\.kind), [.rainbowCoral])
        XCTAssertEqual(save.moss.count, AGeo.mossPresets.count)
        XCTAssertEqual(save.moss[0], 0.33, accuracy: 0.001)
        XCTAssertTrue(save.eggs.isEmpty)
        save.eggs = [AquaEggSave(x: 500, taps: 1, palette: .lilacStar, species: .narwhal)]
        let encoded = try JSONEncoder().encode(save)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(Set(root.keys), ["fish", "decor", "moss", "night", "pump", "eggs"])
        func keys(_ k: String) throws -> Set<String> {
            let item = try XCTUnwrap((root[k] as? [[String: Any]])?.first)
            return Set(item.keys)
        }
        XCTAssertEqual(try keys("fish"), ["kind", "variant", "growthStage", "growthBites", "grewUp"])
        XCTAssertEqual(try keys("decor"), ["kind", "x", "flip"])
        XCTAssertEqual(try keys("eggs"), ["x", "taps", "palette", "species"])
    }

    @MainActor
    private func proof<V: View>(_ name: String, _ view: V) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.uiImage, name)
        let attachment = XCTAttachment(image: image)
        attachment.name = "aquarium-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testDayAndNightTankComposites() throws {
        _ = try art()
        for night in [false, true] {
            let sim = AquariumSim(save: nil)
            sim.demo = true
            sim.time = 4
            sim.night = night ? 1 : 0
            sim.lightsOn = !night
            sim.moss = []
            sim.fish = []
            sim.decor = []
            sim.eggs = []
            sim.clams = []
            sim.hiddenSpots = []
            sim.snail.p = CGPoint(x: 88, y: 390)
            let xs: [CGFloat] = night ? [111,227,336,483,594,702,820,928] : [127,250,379,523,649,774,873,946]
            let indices = night ? [14,13,8,15,10,5,3,12] : [0,6,4,9,7,1,2,11]
            for (i,x) in xs.enumerated() {
                let kind = AquaDecorKind.allCases[indices[i]]
                var d = AquaDecor(id: i, kind: kind, x: x, y: AGeo.sand(x))
                d.open = night ? 0 : 1
                d.flip = i.isMultiple(of: 2)
                sim.decor.append(d)
            }
            for (i,k) in FishKind.allCases.enumerated() {
                let x = CGFloat(130 + 150 * (i % 6))
                let y = CGFloat(220 + 88 * (i / 6) + 25 * (i % 2))
                let p = CGPoint(x: x, y: y)
                var f = AquaFish(id: i, kind: k, variant: night ? AquaRare.variant : 0, p: p, target: p)
                f.facing = i.isMultiple(of: 2) ? 1 : -1
                f.z = 0.9
                if night && i.isMultiple(of: 2) { f.activity = .sleeping(decorID: nil, nest: p, until: 30) }
                sim.fish.append(f)
            }
            let hoopCenter = CGPoint(x: 402, y: 420)
            sim.hoops = [BubbleHoop(id: 0, p: hoopCenter, vx: 0, baseY: 420, age: 1)]
            sim.fish.append(AquaFish(id: 20, kind: .goldfish, variant: 0, p: hoopCenter, target: hoopCenter))
            sim.fish.append(AquaFish(id: 21, kind: .clownfish, variant: 0, p: .zero, target: .zero, caught: true))
            sim.caught = 21
            sim.tool = .net
            sim.toolP = CGPoint(x: 571, y: 403)
            sim.hold = CGPoint(x: 571, y: 483)
            let spots = [CGPoint(x: 577, y: AGeo.sand(577)), CGPoint(x: 777, y: AGeo.sand(777)),
                         CGPoint(x: 928, y: 325),
                         CGPoint(x: 798, y: 410), CGPoint(x: 177, y: 394)]
            for (i,k) in AVisitorKind.allCases.enumerated() {
                if (k == .crab && night) || (k == .octopus && !night) { continue }
                sim.visitors.append(AVisitor(kind: k, p: spots[i], state: .staying, facing: 1, appear: 1, seed: 0))
            }
            let scene = ZStack {
                Canvas { g, _ in
                    AquaPainter.drawStaticBackdrop(g, night: sim.night)
                    AquaPainter.draw(g, sim: sim)
                }
                AquariumView(exit: {}).dockLayer
            }.frame(width: 1024, height: 834)
            try proof(night ? "tank-night" : "tank-day", scene)
        }
    }

    func testTightSandNeighborsKeepOnePointOfClearance() {
        for gap in stride(from: CGFloat(34), through: 90, by: 1) {
            let clam = AquaSandLayout.clamHalfWidth * AquariumFlat.clamScale(gap: gap)
            let hidden = AquariumFlat.hiddenWidth(gap: gap) * 0.5
            XCTAssertLessThanOrEqual(clam + hidden + 1, gap + 0.001)
        }
        XCTAssertEqual(AquariumFlat.clamScale(gap: 64), 1)
        XCTAssertEqual(AquariumFlat.hiddenWidth(gap: 64), 64)
    }

    @MainActor
    func testSandContactAndSleepBed() throws {
        _ = try art()
        let sim = AquariumSim(save: nil)
        sim.demo = true
        sim.fish = []
        sim.decor = []
        sim.moss = []
        sim.eggs = []
        for (i, k) in AquaEggPalette.allCases.enumerated() {
            let x = CGFloat(160 + 300 * i)
            sim.eggs.append(AquaEgg(id: i, x: x, y: AGeo.sand(x), taps: i, palette: k, species: FishKind.allCases[i]))
        }
        sim.decor = [AquaDecor(id: 0, kind: .shell, x: 530, y: AGeo.sand(530))]
        let anchor = try XCTUnwrap(AquaDecorKind.shell.anchorSpecs.first).worldPoint(for: sim.decor[0])
        var sleeper = AquaFish(id: 0, kind: .goldfish, variant: 0, p: anchor, target: anchor)
        sleeper.activity = .sleeping(decorID: 0, nest: anchor, until: 90)
        sim.fish = [sleeper]
        sim.resolveSandLayout()
        for i in sim.hiddenSpots.indices { sim.hiddenSpots[i].pop = 1 }
        for i in sim.clams.indices { sim.clams[i].open = i.isMultiple(of: 2) ? 0 : 1 }
        let stage = Canvas { g, _ in
            AquaPainter.drawStaticBackdrop(g, night: 0)
            AquaPainter.draw(g, sim: sim)
        }.frame(width: 1024, height: 834)
        try proof("sand-contact", stage)
    }

    @MainActor
    func testTraysDockTileAndEveryFind() throws {
        _ = try art()
        let game = AquariumView(exit: {})
        let grid = VStack(spacing: 10) {
            HStack {
                AquariumTileIcon().frame(width: 150, height: 150)
                game.catalogTabButton(.fish)
                game.catalogTabButton(.decor)
                game.catalogEggTile(key: "egg")
                ForEach(AquaSlot.allCases, id: \.rawValue) { slot in
                    AquaSlotIcon(slot: slot, treatMode: .pearls).frame(width: 82, height: 82)
                }
            }
            HStack(spacing: 6) {
                ForEach(FishKind.allCases, id: \.rawValue) { k in
                    game.catalogFishTile(k, key: k.rawValue)
                }
            }
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(Array(AquaDecorKind.allCases.dropFirst(row * 8).prefix(8)), id: \.rawValue) { k in
                        game.catalogDecorTile(k, key: k.rawValue)
                    }
                }
            }
            Canvas { g, _ in
                for (i,k) in AquaFind.allCases.enumerated() {
                    var c = g
                    c.translateBy(x: CGFloat(64 + i % 9 * 112), y: CGFloat(50 + i / 9 * 100))
                    k.drawSticker(c)
                }
            }.frame(width: 1024, height: 210)
        }.padding().background(Color(hex: 0xFDF8EE))
        try proof("trays-tile-finds", grid)
    }
}
