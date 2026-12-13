import SwiftUI
import XCTest
@testable import Glimmie

final class SalonFlatTests: XCTestCase {
    private func flat() throws -> SalonFlat {
        XCTAssertTrue(SalonFlat.isAvailable, "Proofs must never silently render the old atlas")
        return try XCTUnwrap(SalonFlat.shared)
    }

    func testCompleteInventoryAndPlate() throws {
        let art = try flat()
        let m = art.manifest
        XCTAssertEqual(m.schema, "glimmie.storybook-salon.v1")
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.coverage.values.flatMap { $0 }.count, 47)
        XCTAssertEqual(m.coverage["tools"], SalonTool.allCases.map { "tool-" + $0.rawValue })
        XCTAssertEqual(m.coverage["clips"], HairClip.Kind.allCases.map { "clip-" + $0.rawValue } + ["clip-scrunchie"])
        XCTAssertEqual(m.coverage["finds"], SalonFind.allCases.map { "find-" + $0.rawValue })
        XCTAssertEqual(m.coverage["room"]?.count, 8)
        XCTAssertEqual(m.coverage["chair"]?.count, 3)
        XCTAssertEqual(m.items.count, 46)
        XCTAssertEqual(m.items.values.flatMap(\.parts).count, 289)
        XCTAssertEqual(m.dyes.count, 14)
        XCTAssertEqual(Set(m.plates.keys), ["berry"])
        XCTAssertEqual(art.plate.size, CGSize(width: 1536, height: 1152))
    }

    func testLayoutAndActiveEnds() throws {
        let m = try flat().manifest
        XCTAssertEqual(m.geometry["stage"], [600,834,1.02,298,487])
        XCTAssertEqual(m.geometry["tile"], [96,96,408,440])
        XCTAssertEqual(m.geometry["head"], [300,287,142,137])
        XCTAssertEqual(m.geometry["body"], [752,720,70])
        XCTAssertEqual(m.items["chair-base"]?.repo, [212,698,176,66])
        XCTAssertEqual(m.items["chair-front"]?.repo, [115,408,370,306])
        XCTAssertEqual(m.items["chair-back"]?.repo, [115,426,370,288])
        XCTAssertEqual(m.items["cape"]?.repo, [98,426,404,294])
        XCTAssertEqual(SalonBody.hairline(-1), HairV(172,302))
        XCTAssertEqual(SalonBody.hairline(0), HairV(300,232))
        XCTAssertEqual(SalonBody.capeTop(334), 436)
        XCTAssertEqual(try XCTUnwrap(SalonBody.capeTop(450)), 595.6, accuracy: 0.001)
        for tool in SalonTool.allCases {
            XCTAssertEqual(m.tips[tool.rawValue], [Double(tool.tip.x), Double(tool.tip.y)])
        }
        for kind in HairClip.Kind.allCases {
            let key = "clip-" + kind.rawValue
            XCTAssertEqual(m.items[key]?.repo, SalonFlat.Manifest.rects[key])
        }
    }

    func testEveryPathAndTint() throws {
        let m = try flat().manifest
        for (key, item) in m.items {
            XCTAssertEqual(item.anchor, [0.5,1], key)
            XCTAssertFalse(item.parts.isEmpty, key)
            for part in item.parts {
                XCTAssertNotNil(StorybookPathParser.path(part.d), key)
                if let clip = part.clip { XCTAssertNotNil(StorybookPathParser.path(clip), key) }
                for c in [part.fill, part.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: c), key)
                }
            }
        }
        XCTAssertEqual(Set(try XCTUnwrap(m.items["cape"]).parts.compactMap(\.tintRole)), ["primary","shade"])
        for id in ["clip-butterfly","clip-scrunchie","clip-heartJewel","tool-dye"] {
            XCTAssertFalse(try XCTUnwrap(m.items[id]).parts.compactMap(\.tintRole).isEmpty, id)
        }
    }

    func testRejectPartialOrMalformedSetWholesale() throws {
        let m = try flat().manifest
        func reject(_ change: (inout SalonFlat.Manifest) -> Void) {
            var candidate = m
            change(&candidate)
            XCTAssertNil(SalonFlat(validating: candidate))
        }
        reject { $0.schema = "old" }
        reject { $0.plates.removeAll() }
        reject { $0.plates["berry"]?.file = "missing.png" }
        reject { $0.coverage["room"] = [] }
        reject { $0.items["tool-star-dryer"] = nil }
        reject { $0.items["clip-leaf"] = nil }
        reject { $0.items["chair-base"]?.repo[1] = 684 }
        reject { $0.items["cape"]?.parts[0].tintRole = nil }
        reject { $0.items["find-bubbleWash"]?.parts[0].fill = "#000000" }
        reject { $0.items["tool-dye"]?.parts[0].d = "?" }
        reject { $0.tips["comb"] = [42,29] }
        reject { $0.dyes[0] = "#FF8FB8" }
    }

    private func client() -> SalonWorld {
        var look = Look.starter
        for cat in ["hairBack","hairFront","hat","dress","top","bottom","shoes","socks"] { look.picks[cat] = nil }
        look.hair = 3
        let recipe = HairRecipe(seed: 108, color: 3, length: 3, fringe: 2, curl: 0.08, tangle: 0.04)
        let sim = HairSim(recipe: recipe, palette: SalonWorld.hairPalette)
        sim.settle(seconds: 1.25)
        return SalonWorld(visit: SalonVisit(look: look, hair: sim.save(positions: true), cape: 3))
    }

    @MainActor
    private func proof<V: View>(_ name: String, _ view: V) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.uiImage, name)
        let attachment = XCTAttachment(image: image)
        attachment.name = "salon-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func grid(_ name: String, worlds: [SalonWorld], columns: Int, scale: CGFloat = 0.55,
                      contact: Bool = false) throws {
        let width = scale * 600, height = scale * 834
        let frame = Date()
        let content = Canvas { ctx, _ in
            for (i, world) in worlds.enumerated() {
                var g = ctx
                g.translateBy(x: CGFloat(i % columns) * width, y: CGFloat(i / columns) * height)
                g.clip(to: Path(CGRect(x: 0, y: 0, width: width, height: height)))
                g.scaleBy(x: scale, y: scale)
                g.translateBy(x: 300 - world.centerX, y: 0)
                world.draw(g, size: CGSize(width: 1024, height: 834), now: frame, drawRoom: true)
                if contact, let f = world.finger {
                    let tip = world.tipDesign(f)
                    g.stroke(Path(ellipseIn: CGRect(x: tip.x - 6, y: tip.y - 6, width: 12, height: 12)),
                             with: .color(Theme.ink), lineWidth: 2)
                    g.stroke(Path(ellipseIn: CGRect(x: f.x - 10, y: f.y - 10, width: 20, height: 20)),
                             with: .color(Theme.pinkShade), lineWidth: 2)
                }
            }
        }.frame(width: width * CGFloat(columns), height: height * CGFloat((worlds.count + columns - 1) / columns))
        try proof(name, content)
    }

    @MainActor
    func testRoomYawAndPhotoCompatibility() throws {
        _ = try flat()
        let w = client()
        let visit = w.visit(positions: true)
        let saved = try JSONEncoder().encode(visit)
        let restored = try JSONDecoder().decode(SalonVisit.self, from: saved)
        XCTAssertEqual(restored.hair.layout, 3)
        XCTAssertEqual(restored.hair.strands.count, 70)
        XCTAssertEqual(restored.id, visit.id)
        let frame = Date()
        try proof("stage", Canvas { g, size in
            w.draw(g, size: size, now: frame, drawRoom: true)
        }.frame(width: 1024, height: 834))
        let side = client(), back = client()
        side.cape = 15
        side.sim.yaw = -.pi / 3
        back.cape = 11
        back.sim.yaw = .pi
        for world in [side, back] { world.sim.settle(seconds: 1.5) }
        try grid("yaw", worlds: [w, side, back], columns: 3, scale: 1)
        try proof("album", HStack {
            SalonTileIcon().frame(width: 176, height: 176).clipped()
            SalonPortraitView(visit: restored).frame(width: 480, height: 560).clipped()
        }.background(Theme.oat))
        XCTAssertEqual(w.sim.save(positions: true).strands.map(\.colors), visit.hair.strands.map(\.colors))
    }

    @MainActor
    func testRibbonsDyesTiesAndEffects() throws {
        let flat = try flat()
        let base = client().visit(positions: true)
        func copy() -> SalonWorld { SalonWorld(visit: base) }
        let states = (0..<12).map { _ in copy() }
        for i in states[0].sim.strands.indices {
            states[1].sim.makeWet(i, 1)
            let n = states[2].sim.strands[i].maxNodes
            states[2].sim.strands[i].curl = Array(repeating: 1, count: n)
            states[3].sim.strands[i].curl = Array(repeating: 0, count: n)
            states[4].sim.strands[i].tangle = 1
            states[5].sim.strands[i].gloss = 1
            states[11].sim.strands[i].color = Array(repeating: flat.dyes[i % 14], count: n)
        }
        for (i, style) in HairTie.Style.allCases.enumerated() {
            let sim = states[i + 6].sim
            sim.yaw = .pi
            sim.settle(seconds: 1.25)
            XCTAssertTrue(sim.tie(at: HairV(300,380), color: 3, style: style))
            sim.settle(seconds: 0.5)
        }
        for i in 0..<24 {
            let p = HairV(CGFloat(210 + i * 8), 198)
            _ = states[9].sim.lather(p, dt: 0.4)
            _ = states[10].sim.sprinkleGlitter(p, color: SalonWorld.glitterColors[i % 6])
        }
        XCTAssertFalse(states[9].sim.foam.isEmpty)
        XCTAssertFalse(states[10].sim.flakes.isEmpty)
        try grid("states", worlds: states, columns: 4)
        let dyed = SalonWorld.dyeColors.map { color -> SalonWorld in
            let w = copy()
            for i in w.sim.strands.indices {
                let n = w.sim.strands[i].maxNodes
                w.sim.strands[i].color = Array(repeating: color, count: n)
            }
            return w
        }
        try grid("dyes", worlds: dyed, columns: 7, scale: 0.4)
    }

    @MainActor
    func testHeldToolsInChairAndClipsOnHair() throws {
        _ = try flat()
        let base = client().visit(positions: true)
        let tools = SalonTool.allCases.map { t -> SalonWorld in
            let w = SalonWorld(visit: base)
            w.tool = t
            let at = w.toDesign(HairV(388, 213))
            if t == .clips {
                w.carry = .clip(.bow, 4)
                w.carryPoint = at
            } else {
                w.press(w.fingerFor(tip: at))
                let q = w.tipDesign(w.finger!)
                XCTAssertEqual(q.x, at.x, accuracy: 1)
                XCTAssertEqual(q.y, at.y, accuracy: 1)
            }
            return w
        }
        try grid("held", worlds: tools, columns: 4, scale: 0.8, contact: true)
        let clips = HairClip.Kind.allCases.map { kind -> SalonWorld in
            let w = SalonWorld(visit: base)
            XCTAssertTrue(w.sim.attach(kind, color: 3, at: HairV(388,213)))
            w.carry = .clip(kind, 4)
            w.carryPoint = w.toDesign(HairV(205, 172))
            return w
        }
        let tie = SalonWorld(visit: base)
        XCTAssertTrue(tie.sim.tie(at: HairV(425,387), color: 9))
        tie.sim.settle(seconds: 0.3)
        tie.carry = .scrunchie(3)
        tie.carryPoint = tie.toDesign(HairV(205,172))
        try grid("clips", worlds: clips + [tie], columns: 5)
    }

    @MainActor
    func testDockTraysTreasureAndFinds() throws {
        let flat = try flat()
        let icons = Canvas { ctx, _ in
            for (i, tool) in SalonTool.allCases.enumerated() {
                var g = ctx
                g.translateBy(x: CGFloat((i % 6) * 112 + 6), y: CGFloat((i / 6) * 112 + 6))
                SalonToolArt.draw(tool, dye: SalonWorld.dyeColors[0], rainbow: true, open: 0.6, in: g)
            }
            for (i, find) in SalonFind.allCases.enumerated() {
                var g = ctx
                g.translateBy(x: CGFloat(i * 112 + 56), y: 280)
                find.drawSticker(g)
            }
            var g = ctx
            g.translateBy(x: 6, y: 336)
            flat.tool(.dryer, dye: flat.dyes[0], rainbow: false, open: 0, star: true, in: g)
            for i in 0...3 {
                g.translateBy(x: 112, y: 0)
                SalonToolArt.draw(.scissors, dye: flat.dyes[0], open: CGFloat(i) / 3, in: g)
            }
        }.frame(width: 672, height: 448)
        try proof("trays", VStack {
            icons
            ForEach(0..<2) { row in
                HStack {
                    ForEach(0..<8) { col in
                        DyeSwatch(index: 8 * row + col, natural: SalonWorld.hairPalette[3], on: col == 0)
                            .frame(width: 68, height: 68)
                    }
                }
            }
            HStack {
                ForEach(0..<6) { i in
                    GlitterSwatch(color: SalonWorld.glitterColors[i], on: i == 0).frame(width: 92, height: 92)
                }
            }
        }.background(Theme.oat))
    }
}
