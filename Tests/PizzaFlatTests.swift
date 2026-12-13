import SwiftUI
import UIKit
import XCTest
@testable import Glimmie

final class PizzaFlatTests: XCTestCase {
    private func flat() throws -> PizzaFlat.Manifest {
        XCTAssertTrue(PizzaFlat.shared.isAvailable, "Legacy art must not pass the flat proofs")
        return try XCTUnwrap(PizzaFlat.shared.manifest)
    }

    func testBundledKitOrderedCoverageAndPlate() throws {
        let m = try flat()
        XCTAssertEqual(m.schema, "glimmie.storybook-pizza.v1")
        XCTAssertEqual(m.id, PizzaSim.gameID)
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.plates, ["pizzeria-wall": "pizza-pizzeria-wall"])
        let url = try XCTUnwrap(GameFiles.url("pizza-pizzeria-wall", "png", game: "Storybook"))
        let plate = try XCTUnwrap(UIImage(contentsOfFile: url.path)?.cgImage)
        XCTAssertEqual(plate.width, 2048)
        XCTAssertEqual(plate.height, 1668)
        let expected: [String: [String]] = [
            "toppings": ToppingKind.allCases.map(\.rawValue),
            "crusts": CrustShape.allCases.map(\.rawValue),
            "tools": ["rollingPin", "sauceBrush", "cheeseShaker", "topping", "cutter"],
            "props": ["oven", "counter"],
            "customers": PizzaOrder.customers,
            "finds": PizzaFind.allCases.map(\.rawValue),
            "extras": ["peel", "sauceBowl", "starCutter", "cornCheeseBowl", "flourSack"],
            "code": ["doughBall", "cheesePile", "saucePool", "sparkle", "heartFX", "flame",
                     "steam", "cheeseBubble", "flourPuff"]
        ]
        XCTAssertEqual(m.coverage, expected)
        XCTAssertEqual(PizzaOrder.customers, BakeryPalette.customers)
        // Shared faces and the in-hand topping reuse their existing sprites.
        let local = expected.filter { $0.key != "customers" }.values.flatMap { $0 }
        XCTAssertEqual(Set(m.items.keys), Set(local).subtracting(["topping"]))
        XCTAssertEqual(m.items.count, 40)
        for (id, item) in m.items {
            XCTAssertTrue(expected[item.category]?.contains(id) == true, id)
            XCTAssertEqual(item.coverage, item.category != "extras", id)
        }
    }

    func testDesignSpaceContactPointsAndToolPoses() throws {
        let m = try flat()
        let expected: [String: [Double]] = [
            "design": [1024, 834], "center": [430, 408], "disc": [218, 18, 240, 96, 246],
            "customer": [882, 214], "mouth": [882, 242], "card": [882, 424],
            "actionButton": [882, 598], "dock": [740], "window": [190, 104, 304, 400, 440, 0.46],
            "oven": [512, 600, 0.92, 0.5, 3.5], "arch": [110, 914, 512, 430, 402],
            "fire": [315, 300, 315, 338], "tile": [300, 138, 162, 110]
        ]
        XCTAssertEqual(m.geometry, expected)
        func xy(_ p: CGPoint) -> [Double] { [Double(p.x), Double(p.y)] }
        XCTAssertEqual(m.geometry["design"], [Double(PGeo.designWidth), Double(PGeo.designHeight)])
        XCTAssertEqual(m.geometry["center"], xy(PGeo.center))
        XCTAssertEqual(m.geometry["disc"], [Double(PGeo.maxR), Double(PGeo.rim), Double(PGeo.half),
                                            Double(PGeo.grid), 246])
        XCTAssertEqual(m.geometry["customer"], xy(PGeo.customer))
        XCTAssertEqual(m.geometry["mouth"], xy(PGeo.mouth))
        XCTAssertEqual(m.geometry["card"], xy(PGeo.card))
        XCTAssertEqual(m.geometry["actionButton"], xy(PGeo.actionButton))
        XCTAssertEqual(m.geometry["dock"], [Double(PGeo.dockY)])
        let oven = xy(PGeo.ovenCenter) + [Double(PGeo.ovenScale), Double(PGeo.ovenSquash), PGeo.bakeTime]
        XCTAssertEqual(m.geometry["oven"], oven)
        XCTAssertEqual(m.poses, [
            "rollingPin": [0, 0, -0.35, 1], "sauceBrush": [0, 0, -0.42, 0.78],
            "cheeseShaker": [18, -54, -0.36, 0.78], "topping": [0, 0, 0, 1.18],
            "cutter": [0, 0, -0.35, 0.88]
        ])
        XCTAssertEqual(m.items["sauceBrush"]?.repo, [-38, -34, 76, 236])
        XCTAssertEqual(m.items["cutter"]?.repo, [-36, -36, 72, 230])
        XCTAssertEqual(m.items["starCutter"]?.repo, m.items["cutter"]?.repo)
        XCTAssertEqual(m.items["cheeseShaker"]?.repo, [-62, -40, 124, 80])
        XCTAssertEqual(m.items["cornCheeseBowl"]?.repo, m.items["cheeseShaker"]?.repo)
        for find in PizzaFind.allCases {
            XCTAssertEqual(m.items[find.rawValue]?.repo, [-50, -50, 100, 100])
        }
    }

    func testCrustSamplesMatchTheLiveRadiiInAngularOrder() throws {
        let m = try flat()
        XCTAssertEqual(PizzaSim.n, 96)
        XCTAssertEqual(Set(m.profiles.keys), Set(CrustShape.allCases.map(\.rawValue)))
        for shape in CrustShape.allCases {
            let samples = try XCTUnwrap(m.profiles[shape.rawValue])
            XCTAssertEqual(samples.count, PizzaSim.n)
            for (i, pair) in zip(samples, shape.profile).enumerated() {
                XCTAssertEqual(pair.0, Double(pair.1), accuracy: 0.0004, "\(shape) radius \(i)")
            }
        }
    }

    func testAllPathsInksClipsRegistrationAndTintRoles() throws {
        let m = try flat()
        XCTAssertEqual(m.fills, [
            "rawDough": "#F4EBD9", "bakedDough": "#F2A45A", "rawRim": "#FCE8D2", "bakedRim": "#D6833A",
            "tomato": "#E2857E", "tomatoShade": "#C2655E", "garlicWhite": "#FDF8EE",
            "garlicWhiteShade": "#F4EBD9", "goguma": "#F4CF65", "gogumaShade": "#D9AE3B",
            "cheese": "#F4CF65", "cream": "#FDF2CC", "parsley": "#8CB88E"
        ])
        for (id, item) in m.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            XCTAssertEqual(item.art.count, 2, id)
            XCTAssertTrue(item.art.allSatisfy { $0.isFinite && $0 > 0 }, id)
            for rect in [item.repo, item.artRect] {
                XCTAssertEqual(rect.count, 4, id)
                XCTAssertTrue(rect.allSatisfy(\.isFinite) && rect.suffix(2).allSatisfy { $0 > 0 }, id)
            }
            let fill = item.category == "props" || ["rollingPin", "cheeseShaker", "cornCheeseBowl"].contains(id)
            XCTAssertEqual(item.fit, fill ? "fill" : "contain", id)
            XCTAssertEqual(item.anchor.count, 2, id)
            XCTAssertTrue(item.anchor.allSatisfy { (0...1).contains($0) }, id)
            if item.category == "props" {
                XCTAssertEqual(item.repo, [0, 0, 1024, 834], id)
            } else if item.anchor.count == 2, item.repo.count == 4 {
                // Origin is the actual working end for the long tools, not the shaft midpoint.
                for axis in 0...1 {
                    let contact = item.repo[axis] + item.anchor[axis] * item.repo[axis + 2]
                    XCTAssertEqual(contact, 0, accuracy: 0.001, id)
                }
            }
            var roles: Set<String> = []
            if item.category == "crusts" { roles = ["dough", "rim"] }
            if id == "sauceBrush" || id == "sauceBowl" { roles = ["sauce"] }
            if id == "cheesePile" { roles = ["cheese"] }
            XCTAssertEqual(Set(item.parts.compactMap(\.tintRole)), roles, id)
            for p in item.parts {
                XCTAssertFalse(try XCTUnwrap(StorybookPathParser.path(p.d), id).isEmpty, id)
                XCTAssertEqual(p.bbox.count, 4, id)
                XCTAssertTrue(p.bbox.allSatisfy(\.isFinite), id)
                XCTAssertEqual(p.clip, p.tintRole == "rim" ? "disc" : nil, id)
                XCTAssertTrue(p.fill != nil || p.stroke != nil, id)
                if p.stroke != nil { XCTAssertGreaterThan(p.strokeWidth ?? 0, 0, id) }
                for ink in [p.fill, p.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: ink), id)
                }
                let alpha = p.opacity ?? 1
                XCTAssertTrue(alpha > 0 && alpha <= 1, id)
            }
        }
    }

    func testMissingOrInvalidArtDisablesTheEntireKit() throws {
        let original = try flat()
        XCTAssertNotNil(PizzaFlat(validating: original))
        func reject(_ label: String, _ change: (inout PizzaFlat.Manifest) -> Void) {
            var m = original
            change(&m)
            XCTAssertNil(PizzaFlat(validating: m), label)
        }
        reject("schema") { $0.schema = "glimmie.storybook-pizza.v2" }
        reject("coverage") { $0.coverage["toppings"]?.removeLast() }
        reject("customer identity") { $0.coverage["customers"]?.reverse() }
        reject("missing topping") { $0.items["cornCheese"] = nil }
        reject("missing find") { $0.items["masterChef"] = nil }
        reject("missing plate") { $0.plates = [:] }
        reject("wrong plate") { $0.plates["pizzeria-wall"] = "missing-pizza-plate" }
        reject("window") { $0.geometry["customer"] = [881, 214] }
        reject("profile") { $0.profiles["heart"]?[0] = 0.1 }
        reject("working end") { $0.poses["cutter"]?[0] = 8 }
        reject("black ink") { $0.items["mushroom"]?.parts[0].fill = "#000000" }
        reject("malformed path") { $0.items["basil"]?.parts[0].d = "M" }
        reject("bad clip") { $0.items["olive"]?.parts[0].clip = "disc" }
    }

    func testLegacySaveAndGameIdentity() throws {
        XCTAssertEqual(PizzaSim.gameID, "pizza")
        XCTAssertEqual(PizzaGame.entry.id, "pizza")
        XCTAssertEqual(PizzaSFX.allCases.count, 20)
        XCTAssertEqual(PizzaPainter.goldOvenTreasureID, "pizza/goldOven")
        XCTAssertEqual(PizzaPainter.starCutterTreasureID, "pizza/starCutter")
        let bytes = Data(#"{"hearts":27,"pizzas":8}"#.utf8)
        let value = try JSONDecoder().decode(PizzaSave.self, from: bytes)
        XCTAssertEqual(value.hearts, 27)
        XCTAssertEqual(value.pizzas, 8)
        let encoded = try JSONEncoder().encode(value)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Int])
        XCTAssertEqual(json, ["hearts": 27, "pizzas": 8])
    }

    // MARK: - 1:1 simulator samples, never a substitute for the face/grip approval gate

    private func kitchen(customer: Int = 0, blink: Bool = false) -> PizzaSim {
        let sim = PizzaSim(load: false)
        sim.demo = true
        sim.rng = SeededRandom(31)
        sim.order = PizzaOrder(customer: customer, wants: [.pepperoni, .basil])
        sim.selectedTopping = .pepperoni
        // t=0 is the blink; at 1/6 s the eyes are open and the chew frame is closed.
        if !blink { for _ in 0..<10 { sim.step(dt: 1.0 / 60) } }
        return sim
    }

    private func assembled(_ shape: CrustShape = .round, baked: Bool = false) -> PizzaSim {
        let sim = kitchen(customer: 1)
        sim.stage = baked ? .slice : .prep
        sim.prepTab = .toppings
        sim.demoDisc(PGeo.maxR, shape: shape)
        sim.demoSauce(.tomato)
        sim.demoCheese(360)
        sim.bake = baked ? 1 : 0
        // Keep the same ten placements on both sides of the bake comparison.
        for (i, kind) in ToppingKind.allCases.enumerated() {
            let angle = Double(i) * .pi / 5
            let distance = min(125, sim.edge(angle) - PGeo.rim - 36)
            let x = PGeo.center.x + distance * CGFloat(cos(angle))
            let y = PGeo.center.y + distance * CGFloat(sin(angle))
            XCTAssertTrue(sim.inSauceArea(CGPoint(x: x, y: y), inset: PGeo.rim + 24), kind.rawValue)
            sim.toppings.append(PizzaTopping(kind: kind, x: x, y: y, rot: Double(i * 23),
                                            scale: 1, seed: i, born: -2, from: nil))
        }
        return sim
    }

    private func oven(slide: Double, bake: Double) -> PizzaSim {
        let sim = assembled()
        sim.stage = .bake
        sim.inOven = true
        sim.hold = true
        sim.ovenSlide = 1
        sim.bake = bake
        for _ in 0..<32 { sim.step(dt: 1.0 / 60) }
        PizzaSound.shared.stopLoops()
        sim.ovenSlide = slide
        return sim
    }

    @MainActor
    private func image<V: View>(_ view: V) throws -> UIImage {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let result = try XCTUnwrap(renderer.uiImage)
        XCTAssertNotNil(result.cgImage)
        return result
    }

    @MainActor
    private func proof(_ name: String, _ image: UIImage) {
        let attachment = XCTAttachment(image: image)
        attachment.name = "pizza-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Freeze time but use the same two canvases, camera and bottom dock as the game.
    /// Crop only after painting, so the window, backdrop and card keep their stage coordinates.
    @MainActor
    private func scenes(_ name: String, count: Int, columns: Int,
                        crop: CGRect = CGRect(x: 0, y: 0, width: 1024, height: 834),
                        make: (Int) -> PizzaSim) throws {
        _ = try flat()
        let map = GMap(size: CGSize(width: 1024, height: 834))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let frames = try (0..<count).map { i -> UIImage in
            try autoreleasepool {
                let sim = make(i)
                let before = (sim.order, sim.bake, sim.r, sim.sauce, sim.cheese, sim.toppings.map(\.kind))
                let grids = PizzaGrids()
                let ui = PizzaView(snapshot: sim)
                let scene = ZStack {
                    Canvas(opaque: true) { g, _ in PizzaPainter.drawCounter(g, map: map) }
                    Canvas { g, _ in PizzaPainter.draw(g, map: map, sim: sim, grids: grids) }
                    ui.bottomDock(map).position(x: 512, y: PGeo.dockY)
                    ui.snapshotAction.position(PGeo.actionButton)
                }.frame(width: 1024, height: 834)
                let rendered = try image(scene)
                XCTAssertEqual(rendered.size, map.size)
                XCTAssertEqual(before.0, sim.order)
                XCTAssertEqual(before.1, sim.bake)
                XCTAssertEqual(before.2, sim.r)
                XCTAssertEqual(before.3, sim.sauce)
                XCTAssertEqual(before.4, sim.cheese)
                XCTAssertEqual(before.5, sim.toppings.map(\.kind))
                if crop.size == map.size { return rendered }
                return UIGraphicsImageRenderer(size: crop.size, format: format).image { _ in
                    rendered.draw(at: CGPoint(x: -crop.minX, y: -crop.minY))
                }
            }
        }
        let rows = (count + columns - 1) / columns
        let size = CGSize(width: crop.width * CGFloat(columns), height: crop.height * CGFloat(rows))
        let sheet = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for (i, frame) in frames.enumerated() {
                frame.draw(at: CGPoint(x: CGFloat(i % columns) * crop.width, y: CGFloat(i / columns) * crop.height))
            }
        }
        proof(name, sheet)
    }

    @MainActor
    func testCounterAndOvenSlideAtGameSize() throws {
        try scenes("counter", count: 2, columns: 2) { i in
            if i == 0 { return self.kitchen() }
            let sim = self.assembled()
            sim.toppings.removeAll()
            sim.demoToppings()
            return sim
        }
        try scenes("oven", count: 3, columns: 3) { i in
            self.oven(slide: [0.6, 1, 1][i], bake: [0, 0.62, 1][i])
        }
    }

    @MainActor
    func testAllCustomersAndOrderCardsInTheActualWindow() throws {
        let n = PizzaOrder.customers.count
        XCTAssertEqual(n, 8)
        let crop = CGRect(x: 750, y: 80, width: 264, height: 462)
        // Rows: open, blink, happy, chew. Each column keeps its Bakery identity.
        try scenes("customers", count: n * 4, columns: n, crop: crop) { i in
            let row = i / n
            let sim = self.kitchen(customer: i % n, blink: row == 1)
            let kinds = ToppingKind.allCases
            sim.order.wants = [kinds[i % kinds.count]]
            if row % 2 == 1 { sim.order.wants.append(kinds[(i + 3) % kinds.count]) }
            if row == 2 { sim.happyUntil = 1 }
            if row == 3 { sim.chewUntil = 1 }
            return sim
        }
    }

    @MainActor
    func testEveryCrustRawToppedAndBakedWithAllTenToppings() throws {
        for shape in CrustShape.allCases {
            try scenes("crusts-" + shape.rawValue, count: 3, columns: 3) { i in
                if i == 0 {
                    let sim = self.kitchen()
                    sim.demoDisc(PGeo.maxR, shape: shape)
                    return sim
                }
                return self.assembled(shape, baked: i == 2)
            }
        }
    }

    @MainActor
    func testLadlesCheeseBowlsAndAllPrepTrays() throws {
        let tip = CGPoint(x: 410, y: 400)
        try scenes("sauces", count: 3, columns: 3) { i in
            let sim = self.kitchen(customer: 2)
            let sauce = SauceKind.allCases[i]
            sim.stage = .prep
            sim.demoDisc(PGeo.maxR)
            sim.demoSauce(sauce)
            sim.pickUp(.sauceBrush(sauce), finger: tip)
            sim.toolDown = true
            return sim
        }
        try scenes("cheeses", count: 4, columns: 2) { i in
            let sim = self.kitchen(customer: 3)
            let cheese = CheeseKind.allCases[i % 2]
            sim.stage = i < 2 ? .prep : .slice
            sim.prepTab = .cheeses
            sim.demoDisc(PGeo.maxR)
            sim.demoSauce(.tomato)
            sim.demoCheese(360, kind: cheese)
            if i < 2 {
                sim.pickUp(.cheeseShaker(cheese), finger: tip)
                sim.toolDown = true
                for j in 0..<8 {
                    sim.falling.append(CheeseShred(
                        x: tip.x + CGFloat(j * 7 - 14), y: tip.y, z: CGFloat(j) * 0.1,
                        vx: 0, vy: 0, vz: 0, ang: Double(j), len: 15, curl: 0.2, tone: 0.7,
                        corn: cheese == .cornCheese))
                }
            } else {
                sim.bake = 1
            }
            return sim
        }
    }

    private func cutting() -> PizzaSim {
        let sim = assembled(baked: true)
        sim.cuts = [0, .pi / 2]
        let tip = CGPoint(x: 575, y: 265)
        sim.pickUp(.cutter, finger: tip)
        sim.stroke = [CGPoint(x: 293, y: 543), PGeo.center, tip]
        sim.toolDown = true
        return sim
    }

    @MainActor
    func testPinCarryCutterServeAndTreasureVariants() throws {
        _ = try flat()
        Coins.shared.resetForTests(balance: 22)
        defer { Coins.shared.resetForTests() }
        try scenes("tools", count: 4, columns: 2) { i in
            switch i {
            case 0:
                let sim = self.kitchen(customer: 6)
                sim.demoDisc(180)
                sim.rollPin.dragging = true
                return sim
            case 1:
                let sim = self.assembled()
                sim.holdTool(.topping(.pepperoni), at: PGeo.center)
                return sim
            case 2: return self.cutting()
            default:
                let sim = self.assembled(baked: true)
                sim.sliceMode = .serve
                sim.cuts = [0, .pi / 4, .pi / 2, 3 * .pi / 4]
                let start = CGPoint(x: 532, y: 366)
                sim.handBegan(start)
                sim.handMoved(CGPoint(x: 612, y: 348), dt: 1.0 / 60)
                XCTAssertNotNil(sim.draggedSlice)
                return sim
            }
        }
        XCTAssertTrue(Coins.shared.buy("pizza/goldOven", price: 12))
        XCTAssertTrue(Coins.shared.buy("pizza/starCutter", price: 10))
        try scenes("treasures", count: 2, columns: 2) { i in
            i == 0 ? self.oven(slide: 1, bake: 0.8) : self.cutting()
        }
    }

    @MainActor
    func testDrawerTileAndAllSixFinds() throws {
        _ = try flat()
        let grid = VStack(spacing: 20) {
            PizzaGame.entry.icon().frame(width: 300, height: 300)
            HStack(spacing: 10) {
                ForEach(PizzaFind.allCases, id: \.rawValue) { find in
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2)
                        find.drawSticker(g)
                    }.frame(width: 100, height: 100)
                }
            }
        }.padding(24).background(Color(hex: 0xF9DCD9))
        try proof("tile-finds", image(grid))
    }
}
