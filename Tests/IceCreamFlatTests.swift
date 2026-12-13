import SwiftUI
import UIKit
import XCTest
@testable import Glimmie

final class IceCreamFlatTests: XCTestCase {
    private func kit() throws -> IceCreamFlat {
        XCTAssertTrue(IceCreamFlat.isAvailable, "Fallback must never pass a flat proof")
        return try XCTUnwrap(IceCreamFlat.shared)
    }

    func testBundledKit() throws {
        let url = try XCTUnwrap(GameFiles.url("storybook-icecream", "json", game: "Storybook"))
        let m = try JSONDecoder().decode(IceCreamFlat.Manifest.self, from: Data(contentsOf: url))
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.schema, "glimmie.storybook-icecream.v1")
        XCTAssertEqual(m.plates, ["parlor-sky": "icecream-parlor-sky"])
        let art = try kit()
        XCTAssertEqual(art.plate.cgImage?.width, 1536)
        XCTAssertEqual(art.plate.cgImage?.height, 1152)
        XCTAssertEqual(m.coverage.mapValues { $0.count }, [
            "stations": 4, "bases": 5, "flavors": 13, "toppings": 12, "fruit": 6,
            "shapes": 4, "customers": 8, "code": 9, "finds": 6
        ])
        XCTAssertEqual(m.coverage["stations"], ICStation.allCases.map { "station_" + $0.rawValue })
        XCTAssertEqual(m.coverage["bases"], ICBase.allCases.map { "base_" + $0.rawValue })
        XCTAssertEqual(m.coverage["fruit"], ICFruit.allCases.map { "fruit_\($0)" })
        XCTAssertEqual(m.coverage["toppings"], ICTopping.allCases.map { "top_" + $0.rawValue })
        XCTAssertEqual(m.coverage["customers"], BakeryPalette.customers.map { "cust_" + $0 })
        XCTAssertEqual(m.coverage["finds"], IceCreamFind.allCases.map { "find_" + $0.rawValue })
        XCTAssertEqual(m.coverage["flavors"], ICFlavor.allCases.flatMap { ["scoop_\($0)", "swirl_\($0)"] } + ["swirl_twist"])
        XCTAssertEqual(m.tints["soft"], ["#FFF6DE", "#9A6040", "#FFF6DE", "#FFB3C9"])
        XCTAssertEqual(m.tints["softSecond"]?[2], "#9A6040")
        XCTAssertEqual(m.items.count, 67)
    }

    func testGeometry() throws {
        let g = try kit().manifest.geometry
        XCTAssertEqual(g, IceCreamFlat.geometry)
        XCTAssertEqual(g["stage"], [1024, 834])
        XCTAssertEqual(g["tile"], [240, 240])
        XCTAssertEqual(g["counterY"], [662])
        XCTAssertEqual(g["window"], [748, 150, 262, 372])
        XCTAssertEqual(g["customer"], [879, 372])
        XCTAssertEqual(g["tubs"], [112,432,240,432,368,432,112,548,240,548,368,548])
        XCTAssertEqual(g["softButtons"], [162,232,262,232,362,232,462,232])
        XCTAssertEqual(g["snowChamber"], [536,112,128,162])
        XCTAssertEqual(g["jarHome"], [154,566])
        XCTAssertEqual(g["bins"], [298,326,392,326,486,326,298,446,392,446,486,446])
        XCTAssertEqual(g["floor"], ICBase.allCases.map(\.floor))
        XCTAssertEqual(g["rim"], ICBase.allCases.map(\.rim))
        XCTAssertEqual(g["depth"], ICBase.allCases.map(\.depth))
        XCTAssertEqual(g["radius"], ICFruit.allCases.map(\.radius))
    }

    func testAllPathsPaintAndAnchors() throws {
        let m = try kit().manifest
        for (key, item) in m.items {
            XCTAssertEqual(item.coverage, key)
            XCTAssertEqual(item.anchor, [0.5, IceCreamFlat.pin(key).y])
            XCTAssertEqual(item.fit, IceCreamFlat.pin(key).fit)
            XCTAssertEqual(item.repo, IceCreamFlat.rectangles[key])
            XCTAssertFalse(item.parts.isEmpty)
            for part in item.parts {
                let path = try XCTUnwrap(StorybookPathParser.path(part.d), key)
                XCTAssertFalse(path.isEmpty)
                if key.hasPrefix("shape_") { XCTAssertNotNil(part.tintRole) }
                for c in [part.fill, part.stroke].compactMap({ $0 }) {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: c), key)
                }
            }
        }
    }

    func testInvalidKitFailsWholesale() throws {
        let url = try XCTUnwrap(GameFiles.url("storybook-icecream", "json", game: "Storybook"))
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        func reject(_ key: String, _ value: Any) throws {
            var bad = root
            bad[key] = value
            let data = try JSONSerialization.data(withJSONObject: bad)
            let m = try JSONDecoder().decode(IceCreamFlat.Manifest.self, from: data)
            XCTAssertNil(IceCreamFlat(validating: m), key)
        }
        try reject("schema", "old")
        try reject("plates", ["parlor-sky": "absent"])
        try reject("tints", ["flavor": ["#000000"]])
        var items = try XCTUnwrap(root["items"] as? [String: [String: Any]])
        let cherry = try XCTUnwrap(items.removeValue(forKey: "top_cherry"))
        try reject("items", items)
        items["top_cherry"] = cherry
        items["top_cherry"]?["anchor"] = [1, 1]
        try reject("items", items)
        items["top_cherry"] = cherry
        var paths = try XCTUnwrap(cherry["parts"] as? [[String: Any]])
        paths[0]["clip"] = [1, 1, 1, 1]
        items["top_cherry"]?["parts"] = paths
        try reject("items", items)
        paths[0]["clip"] = nil
        paths[0]["fill"] = "#000000"
        items["top_cherry"]?["parts"] = paths
        try reject("items", items)
    }

    func testLegacyShopSave() throws {
        let data = Data(#"{"hearts":4,"served":13}"#.utf8)
        let save = try JSONDecoder().decode(ICSave.self, from: data)
        XCTAssertEqual(save, ICSave(hearts: 4, served: 13))
        let encoded = try JSONEncoder().encode(save)
        XCTAssertEqual(try JSONSerialization.jsonObject(with: encoded) as? [String: Int], ["hearts":4,"served":13])
        XCTAssertEqual(IceSim.gameID, "icecream")
    }

    private let samples = [
        ICOrder(customer: 0, kind: .scoops, base: .waffle, flavors: [1, 2], topping: .cherry),
        ICOrder(customer: 2, kind: .soft, base: .cup, flavors: [2], topping: .wafer),
        ICOrder(customer: 6, kind: .smoothie, base: .glass, flavors: [0, 2], topping: .straw),
        ICOrder(customer: 3, kind: .bingsu, base: .bowl, flavors: [2], topping: .condensedMilk)
    ]

    @MainActor
    private func capture<V: View>(_ name: String, _ content: V) throws {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.uiImage, name)
        XCTAssertGreaterThan(image.size.width, 0)
        let attachment = XCTAttachment(image: image)
        attachment.name = "icecream-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func dock(_ sim: IceSim, _ order: ICOrder) -> some View {
        let layout = IceCreamView.dockLayout(for: sim.station)
        let width: CGFloat = layout.hasBase ? 972 : (layout.toppings.count == 4 ? 592 : 684)
        return ZStack {
            GameTrayCard(cornerRadius: 34, paddingH: 0, paddingV: 0) {
                Color.clear.frame(width: width, height: 100)
            }.position(x: 512, y: ICGeo.dockY)
            ForEach(layout.baseSpots.indices, id: \.self) { i in
                ICBaseInlineButton(base: ICBase.parlorBases[i], sim: sim, order: order,
                                   waiting: true, tap: {}).position(layout.baseSpots[i])
            }
            ForEach(layout.toppings.indices, id: \.self) { i in
                ICDockPlate(topping: layout.toppings[i], wanted: layout.toppings[i] == order.topping)
                    .position(layout.spots[i])
            }
        }
    }

    @MainActor
    private func stage(_ sim: IceSim, _ order: ICOrder, active: Bool) -> some View {
        let map = ICMap(size: CGSize(width: 1024, height: 834))
        return ZStack {
            Canvas { ctx, _ in ICScene.drawBackdrop(ctx, map: map, station: sim.station) }
            IceCreamView.customer(order, eyes: active ? "happy" : "open", mouth: "smile", bob: false, custX: 0)
            Canvas { ctx, _ in ICScene.draw(ctx, map: map, sim: sim) }
            ICStationSwitcher(active: sim.station, disabled: false, select: { _ in })
                .position(x: 300, y: 50)
            HStack(spacing: 6) {
                ICPictureView(build: order.picture()).frame(width: 112, height: 136)
                ICOrderParts(order: order, sim: sim).frame(width: 100)
            }
            .frame(width: 244, height: 158)
            .background(RoundedRectangle(cornerRadius: 32).fill(Theme.cream))
            .position(x: 874, y: 188)
            ICServeBellButton(sim: sim, waiting: true, bob: false, action: {}).position(ICGeo.serveBell)
            dock(sim, order)
        }.frame(width: 1024, height: 834)
    }

    @MainActor
    func testProductionStationsAndHeldContact() throws {
        _ = try kit()
        for (station, order) in zip(ICStation.allCases, samples) {
            let sim = IceSim()
            sim.station = station
            sim.order = order
            sim.build = order.picture()
            sim.S = sim.standTarget()
            if station == .smoothie {
                sim.jarPaint.add(ICFruit.strawberry.juice, 1)
                sim.jarVolume = 0.34
                sim.chunks = ICFruit.allCases.enumerated().map { i, fruit in
                    ICChunk(fruit: fruit, p: CGPoint(x: i%2 == 0 ? -20 : 20, y: CGFloat(-70-i*32)), v: .zero,
                            r: fruit.radius, rot: 0, spin: 0, seed: i)
                }
            }
            let before = sim.build
            try capture(station.rawValue, stage(sim, order, active: false))
            XCTAssertEqual(sim.build, before)
            switch station {
            case .scoop:
                sim.held = .scoop
                sim.tip = ICGeo.tubs[1]
                sim.tubs[1].level = 0.6
                sim.tubs[1].marks = [[CGPoint(x: -36, y: 0), CGPoint(x: 22, y: 5)]]
                sim.ball = 0.45
                sim.ballFlavor = .chocolate
            case .soft:
                sim.demo = true
                sim.build = ICBuild()
                sim.placeBase(.waffle)
                for _ in 0..<36 { sim.step(dt: 1.0/60) }
                sim.pressLever(2)
                for _ in 0..<132 { sim.step(dt: 1.0/60) }
            case .smoothie:
                sim.held = .fruit(.strawberry)
                sim.tip = CGPoint(x: 150, y: 235)
            case .bingsu:
                sim.build = ICBuild()
                sim.build.base = .bowl
                sim.build.snowLevel = 0.6
                sim.build.rebuildProfile()
                sim.shaving = true
                sim.shavePress = 1
            }
            sim.finger = FingerLift.finger(for: sim.tip, bottom: 834, width: 1024)
            try capture(station.rawValue + "-active", stage(sim, order, active: true))
        }
    }

    @MainActor
    func testPouringOverAScoop() throws {
        _ = try kit()
        let sim = IceSim()
        sim.demo = true
        sim.station = .scoop
        let order = ICOrder(customer: 1, kind: .scoops, base: .choco, flavors: [0], topping: .berrySauce)
        sim.order = order
        sim.build = order.picture()
        sim.build.sauces = []
        sim.S = sim.standTarget()
        let tip = CGPoint(x: sim.S.x, y: sim.S.y-155)
        sim.pickUp(.topping(.berrySauce), at: tip)
        sim.carry(to: tip, finger: FingerLift.finger(for: tip, lift: FingerLift.pour, bottom: 834, width: 1024))
        for _ in 0..<42 { sim.step(dt: 1.0/60) }
        XCTAssertFalse(sim.build.sauces.isEmpty)
        try capture("sauce-pour", stage(sim, order, active: false))
    }

    @MainActor
    func testEveryToppingAndBase() throws {
        _ = try kit()
        let orderList = ICTopping.allCases.enumerated().map { i, topping -> ICOrder in
            var order = samples[i >= 7 ? 3 : (i == 6 ? 2 : 0)]
            if i < 6 { order.base = ICBase.parlorBases[i%3] }
            if i == 3 { order = samples[1] }
            order.topping = topping
            return order
        }
        let compositions = Canvas { ctx, _ in
            for (i, order) in orderList.enumerated() {
                let rim = CGPoint(x: CGFloat(110 + i%4*220), y: CGFloat(260 + i/4*465))
                ICArt.drawBuild(ctx, order.picture(), at: rim, time: 0)
            }
        }.frame(width: 880, height: 1395).background(Theme.skyWash)
        try capture("treats", compositions)
    }

    // Prove the actual shared renderer: the traced reference stills are
    // insufficient to evaluate expression swaps or customer/window contact.
    @MainActor
    func testAllCustomerExpressionsInWindow() throws {
        _ = try kit()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: 1024, height: 834)
        let map = ICMap(size: size)
        let crop = CGRect(x: 724, y: 134, width: 300, height: 408)
        for mood in ["open", "happy"] {
            var panels = [UIImage]()
            for index in BakeryPalette.customers.indices {
                var order = samples[0]
                order.customer = index
                let sim = IceSim()
                let content = ZStack {
                    Canvas { g, _ in ICScene.drawBackdrop(g, map: map, station: .scoop) }
                    IceCreamView.customer(order, eyes: mood, mouth: mood == "open" ? "smile" : "open",
                                          bob: false, custX: 0)
                    Canvas { g, _ in ICScene.draw(g, map: map, sim: sim) }
                }.frame(width: size.width, height: size.height)
                let renderer = ImageRenderer(content: content)
                renderer.scale = 1
                let panel = try XCTUnwrap(renderer.uiImage?.cgImage?.cropping(to: crop))
                panels.append(UIImage(cgImage: panel))
            }
            let sheetSize = CGSize(width: crop.width*4, height: crop.height*2)
            let sheet = UIGraphicsImageRenderer(size: sheetSize, format: format).image { _ in
                for (i, panel) in panels.enumerated() {
                    panel.draw(at: CGPoint(x: CGFloat(i%4)*crop.width, y: CGFloat(i/4)*crop.height))
                }
            }
            let attachment = XCTAttachment(image: sheet)
            attachment.name = "icecream-proof-customers-" + mood
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    @MainActor
    func testTileAndFinds() throws {
        _ = try kit()
        let finds = Canvas { ctx, _ in
            for (i, find) in IceCreamFind.allCases.enumerated() {
                var g = ctx
                g.translateBy(x: CGFloat(i*120+60), y: 60)
                find.drawSticker(g)
            }
        }.frame(width: 720, height: 120).background(Theme.cream)
        let page = HStack {
            IceCreamTileIcon().frame(width: 240, height: 240)
            finds
        }.background(Theme.skyWash)
        try capture("tile-finds", page)
    }
}
