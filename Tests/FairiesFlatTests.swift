import SwiftUI
import XCTest
@testable import Glimmie

/// Uses the production bundle and painters, not the converter's preview PNGs.
final class FairiesFlatTests: XCTestCase {
    private func flat() throws -> FairiesFlat {
        XCTAssertTrue(FairiesFlat.isAvailable, "Smoke renders must not silently exercise legacy art")
        return try XCTUnwrap(FairiesFlat.shared)
    }

    private func rect(_ fields: [Double]) throws -> CGRect {
        guard fields.count == 4, fields.allSatisfy(\.isFinite), fields[2] > 0, fields[3] > 0 else {
            throw NSError(domain: "Invalid Fairies rect: \(fields)", code: 1)
        }
        return CGRect(x: fields[0], y: fields[1], width: fields[2], height: fields[3])
    }

    func testBundleAndCompleteCoverage() throws {
        let art = try flat()
        let m = art.manifest
        XCTAssertEqual(m.schema, "glimmie.storybook-fairies.v1")
        XCTAssertEqual(m.validationErrors(), [])
        XCTAssertEqual(m.items.count, 128, "130 staged assets minus the two raster backdrops")
        XCTAssertEqual(m.plates, ["berry": "fairies-berry.png"])
        let plate = try XCTUnwrap(art.plate.cgImage)
        XCTAssertEqual(plate.width, 1536)
        XCTAssertEqual(plate.height, 1152)

        var expected: [String: [String]] = [:]
        func require(_ category: String, _ ids: [String], join: String = "-") {
            expected[category] = ids.map { category + join + $0 }
        }
        let kinds = FairyKind.allCases.map(\.rawValue)
        require("fairy", kinds)
        require("hair", ["twinPuffs", "twinTails", "curls", "bob", "braidCrown"])
        require("wing", kinds)
        require("acc", FairyAccessory.allCases.map(\.rawValue))
        require("station", CompactSpot.allCases.map(\.rawValue))
        require("stationIcon", FairyStation.allCases.map(\.rawValue))
        require("teapot", TeaNectar.allCases.map(\.rawValue))
        require("treat", FairyTeaTreatKind.allCases.map(\.rawValue))
        require("wish", FairyWish.allCases.map(\.rawValue) + ["thoughtBubble"])
        require("topper", WandTopper.allCases.map(\.rawValue))
        require("shaft", WandShaft.allCases.map(\.rawValue))
        require("ribbon", WandRibbon.allCases.map(\.rawValue))
        require("stamp", WingStampKind.allCases.map(\.rawValue))
        require("tool", ["brush", "glitterBottle", "wipeSponge", "wandBuilder"])
        require("sugarStar", SugarStarKind.allCases.map(\.rawValue))
        require("find", FairiesFind.allCases.map(\.rawValue))
        require("eyes", ["open", "closed", "happy", "sleepy"], join: "_")
        require("mouth", ["smile", "open", "o"], join: "_")
        require("tea", ["serveBell"])
        XCTAssertEqual(Set(m.coverage.keys), Set(expected.keys))
        for (category, ids) in expected {
            XCTAssertEqual(try XCTUnwrap(m.coverage[category]).sorted(), ids.sorted(), category)
        }
        XCTAssertEqual(m.coverage["fairy"], expected["fairy"], "rail order")
        XCTAssertEqual(Set(m.items.filter { $0.value.coverage }.keys), Set(expected.values.flatMap { $0 }))
    }

    func testAllPathsPaintAndClipWithStorybookInk() throws {
        for (id, item) in try flat().manifest.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            XCTAssertTrue(["contain", "fill"].contains(item.fit), id)
            XCTAssertEqual(item.anchor, item.category == "fairy" ? [0.5, 1] : [0.5, 0.5], id)
            _ = try rect(item.repo)
            _ = try rect(item.artRect)
            for part in item.parts {
                XCTAssertFalse(part.d.isEmpty, id)
                XCTAssertNotNil(StorybookPathParser.path(part.d), id)
                if let clip = part.clip { XCTAssertNotNil(StorybookPathParser.path(clip), id) }
                XCTAssertTrue((0...1).contains(part.opacity ?? 1), id)
                let paints = [part.fill, part.stroke].compactMap { $0 }
                XCTAssertFalse(paints.isEmpty, id)
                for hex in paints {
                    XCTAssertFalse(Color.isNearBlack(storybookHex: hex), "\(id) \(hex)")
                }
            }
        }
    }

    func testRepoStageSalonTeaAndAccessoryGeometry() throws {
        let g = try flat().manifest.geometry
        func xy(_ point: CGPoint) -> [Double] { [Double(point.x), Double(point.y)] }
        XCTAssertEqual(g["stage"], [Double(GameChromeLayout.width), Double(GameChromeLayout.height)])
        XCTAssertEqual(g["compactCenter"], xy(FGeo.compactCenter))
        XCTAssertEqual(g["compactSize"], [Double(FGeo.compactWidth), Double(FGeo.compactHeight)])
        XCTAssertEqual(g["carouselCenter"], xy(FGeo.carouselCenter))
        XCTAssertEqual(g["chandelierCenter"], xy(FGeo.chandelierCenter))
        XCTAssertEqual(g["returnDropY"], [Double(FGeo.returnDropY)])
        XCTAssertEqual(g["returnBadge"], xy(FGeo.returnBadgeCenter))
        XCTAssertEqual(g["wingCenter"], [0, 10])
        XCTAssertEqual(g["wingHalfSpan"], [46, 34])
        // Authored source geometry; the live editor (FGeo) fits it to a
        // lower, wider-than-tall fan in drawSalonWings.
        XCTAssertEqual(g["salonWingCenter"], [512, 400])
        XCTAssertEqual(g["salonWingHalfSpan"], [248, 184])
        XCTAssertEqual(g["salonMirrorCenter"], xy(FGeo.salonMirrorCenter))
        XCTAssertEqual(g["wandCenter"], xy(FGeo.salonWandCenter))
        XCTAssertEqual(g["wandFairy"], xy(FGeo.salonWandFairyCenter) + [1.65])
        XCTAssertEqual(g["wandTip"], [40, -11])
        XCTAssertEqual(g["wandTail"], [20, 20])
        XCTAssertEqual(g["teaFairy"], xy(FGeo.teaFairyCenter) + [1.72])
        XCTAssertEqual(g["teaWish"], xy(FGeo.teaWishBubbleCenter))
        XCTAssertEqual(g["teaTable"], xy(FGeo.teaTableCenter))
        XCTAssertEqual(g["teaCup"], xy(FGeo.teaCupCenter))
        XCTAssertEqual(g["teaPlate"], xy(FGeo.teaPlateCenter))
        for tea in TeaNectar.allCases {
            XCTAssertEqual(g[tea.rawValue], xy(FGeo.teapotShelfCenter(for: tea)))
        }
        XCTAssertEqual(g["finds"], [-50, -50, 100, 100])
        XCTAssertEqual(g["tileFairy"], [150, 166, 1.72])
        XCTAssertEqual(g["bow"], [18, -32, 0.28, 0.72])
        XCTAssertEqual(g["crown"], [0, -44, 0, 0.75])
        XCTAssertEqual(g["flower"], [-19, -30, 0, 0.75])
        XCTAssertEqual(g["starClip"], [17, -27, 0, 0.70])
        XCTAssertEqual(g["daenggiRibbon"], [20, -26, 0, 0.75])
    }

    func testSeatedStationSlicesExactlyPartitionTheirRects() throws {
        let m = try flat().manifest
        for spot in CompactSpot.allCases {
            let id = spot.rawValue
            let pin = [spot.center.x, spot.center.y, spot.fairyOffset.x, spot.fairyOffset.y, spot.hitRadius]
            XCTAssertEqual(m.geometry[id], pin.map { Double($0) }, id)
            let station = try XCTUnwrap(m.items["station-" + id])
            let dest = try rect(station.repo)
            if spot == .danceStage {
                XCTAssertNil(station.split)
                continue
            }
            let split = try XCTUnwrap(station.split, id)
            let back = try rect(split.back)
            let front = try rect(split.front)
            XCTAssertEqual(back.maxY, front.minY, accuracy: 0.001, id)
            XCTAssertEqual(back.width, dest.width, accuracy: 0.001, id)
            XCTAssertEqual(front.width, dest.width, accuracy: 0.001, id)
            XCTAssertEqual(back.union(front), dest, id)
        }
    }

    func testFaceCoversStayLocalAndSalonHairUsesEachFairysTint() throws {
        let m = try flat().manifest
        for kind in FairyKind.allCases {
            let id = kind.rawValue
            let item = try XCTUnwrap(m.items["fairy-" + id])
            let dest = try rect(item.repo)
            XCTAssertEqual(dest.minY, -56, accuracy: 0.01, id)
            XCTAssertEqual(dest.maxY, 39, accuracy: 0.01, id)
            XCTAssertEqual(dest.midX, 0, accuracy: 0.01, id)
            let face = try XCTUnwrap(item.face, id)
            XCTAssertNotNil(Color(storybookHex: face.cover), id)
            let eyes = try face.eyes.map { try rect($0) }
            let mouth = try rect(face.mouth)
            XCTAssertEqual(eyes.count, 2, id)
            let left = try XCTUnwrap(eyes.first)
            let right = try XCTUnwrap(eyes.last)
            XCTAssertLessThan(left.midX, right.midX, id)
            XCTAssertGreaterThan(mouth.midY, max(left.midY, right.midY), id)
            for area in eyes + [mouth] { XCTAssertTrue(dest.contains(area), id) }

            let tint = try XCTUnwrap(item.hairTint)
            XCTAssertNotNil(Color(storybookHex: tint), id)
            if kind != .silk {
                let hair = try XCTUnwrap(m.items["hair-" + kind.hairStyle.rawValue])
                let base = try XCTUnwrap(hair.parts.first { $0.tintRole == "main" }?.fill)
                XCTAssertNotEqual(tint.uppercased(), base.uppercased(), id)
            }
        }
    }

    func testIncompleteOrMalformedBundlesAreRejectedWholesale() throws {
        let original = try flat().manifest
        func reject(_ label: String, change: (inout FairiesFlat.Manifest) -> Void) {
            var invalid = original
            change(&invalid)
            XCTAssertNil(FairiesFlat(validating: invalid), label)
        }
        reject("bad schema") { $0.schema = "not-fairies" }
        reject("missing fairy") { $0.items["fairy-heart"] = nil }
        reject("missing station") { $0.items["station-cloudBed"] = nil }
        reject("missing berry plate") { $0.plates = [:] }
        reject("unresolvable plate") { $0.plates["berry"] = "missing-berry.png" }
        reject("hit geometry drift") { $0.geometry["wingHalfSpan"] = [45, 33] }
        reject("missing wing mask") { $0.items["fairy-heart"]?.wingMask = nil }
        reject("bad salon mask") { $0.items["wing-star"]?.wingMask = "M 0" }
    }

    // MARK: Saved drawings

    private var denseDesign: FairyWingDesign {
        let colors: [WingBrushColor] = [.rosePearl, .skyOpal, .mintDew, .butterStar, .lilacMist]
        let strokes = (-8...8).map { row in
            WingBrushStroke(color: colors[(row + 8) % colors.count], width: 0.16, points: [
                WingPoint(u: 0, v: Float(row) / 10), WingPoint(u: 1, v: Float(row) / 10)
            ])
        }
        return FairyWingDesign(
            strokes: strokes,
            glitter: [WingGlitterFleck(point: WingPoint(u: 0.67, v: -0.35), colorHex: 0xFFE378)],
            stamps: [WingStamp(kind: .star, point: WingPoint(u: 0.54, v: 0.45), tintHex: 0x6EC4FF)]
        )
    }

    func testMasksDoNotRedefineCanonicalSalonHitTesting() throws {
        _ = try flat()
        let center = FGeo.salonWingCenter
        let span = FGeo.salonWingHalfSpan
        let samples = [WingPoint(u: 0.55, v: -0.35), WingPoint(u: 0.42, v: 0.46)]
        for side in [-1, 1] as [CGFloat] {
            for sample in samples {
                let p = CGPoint(x: center.x + side * CGFloat(sample.u) * span.width, y: center.y + CGFloat(sample.v) * span.height)
                let mapped = try XCTUnwrap(FairyWingPainter.toCanonical(
                    stagePoint: p, wingCenter: center, wingHalfSpan: span))
                XCTAssertEqual(mapped.u, sample.u, accuracy: 0.0001)
                XCTAssertEqual(mapped.v, sample.v, accuracy: 0.0001)
                XCTAssertEqual(FairyWingPainter.toStagePoint(
                    sample, side: side, wingCenter: center, wingHalfSpan: span), p)
            }
        }
        for p in [center, CGPoint(x: 763, y: 400), CGPoint(x: 512, y: 202)] {
            XCTAssertNil(FairyWingPainter.toCanonical(stagePoint: p, wingCenter: center, wingHalfSpan: span))
        }
    }

    // Draw the same pose before and after adding an intentionally over-wide
    // saved design. Check the *rendered* delta, not just the mask metadata.
    // A common raster context avoids assumptions about UIImage channel order.
    @MainActor
    private func rgba(width: Int, height: Int, paint: @escaping (GraphicsContext) -> Void) throws -> [UInt8] {
        let canvas = Canvas { context, _ in paint(context) }
            .frame(width: CGFloat(width), height: CGFloat(height))
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.cgImage)
        let space = CGColorSpaceCreateDeviceRGB()
        let bitmap = try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let bounds = CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height))
        bitmap.clear(bounds)
        bitmap.draw(image, in: bounds)
        return try withExtendedLifetime(bitmap) {
            let bytes = try XCTUnwrap(bitmap.data).assumingMemoryBound(to: UInt8.self)
            return Array(UnsafeBufferPointer(start: bytes, count: width * height * 4))
        }
    }

    @MainActor
    func testSavedInkStaysOnVisibleWingsAndOffBodies() throws {
        let art = try flat()
        let design = denseDesign
        for kind in FairyKind.allCases {
            for salon in [false, true] {
                let id = (salon ? "wing-" : "fairy-") + kind.rawValue
                let item = try XCTUnwrap(art.manifest.items[id])
                XCTAssertNotNil(StorybookPathParser.path(try XCTUnwrap(item.wingMask)), id)
                let dest = salon ? CGRect(x: FGeo.salonWingCenter.x - FGeo.salonWingHalfSpan.width,
                                          y: FGeo.salonWingCenter.y - FGeo.salonWingHalfSpan.height,
                                          width: FGeo.salonWingHalfSpan.width * 2,
                                          height: FGeo.salonWingHalfSpan.height * 2) : item.repoRect
                let mask = try XCTUnwrap(art.wingMask(for: id, in: dest))
                if !salon {
                    for y in [-15, -5, 0, 5, 10, 15] {
                        XCTAssertFalse(mask.contains(CGPoint(x: 0, y: CGFloat(y)), eoFill: true), id)
                    }
                }
                func mapped(_ g: GraphicsContext) -> GraphicsContext {
                    var ctx = g
                    ctx.translateBy(x: 128, y: 128)
                    let scale: CGFloat = salon ? 0.5 : 2
                    ctx.scaleBy(x: scale, y: scale)
                    if salon { ctx.translateBy(x: -FGeo.salonWingCenter.x, y: -FGeo.salonWingCenter.y) }
                    return ctx
                }
                @MainActor func render(_ saved: FairyWingDesign?) throws -> [UInt8] {
                    try rgba(width: 256, height: 256) { g in
                        let ctx = mapped(g)
                        if salon {
                            XCTAssertTrue(FairiesFlat.drawSalonWings(kind, in: ctx, design: saved, time: 0.5))
                        } else {
                            XCTAssertTrue(FairiesFlat.drawFairy(kind, mood: .happy, blink: false,
                                                               in: ctx, design: saved, time: 0.5))
                        }
                    }
                }
                let before = try render(nil)
                let after = try render(design)
                let allowed = try rgba(width: 256, height: 256) { g in
                    let ctx = mapped(g)
                    ctx.fill(mask, with: .color(.white), style: FillStyle(eoFill: true))
                    // Allow one pixel of antialiasing along the clip boundary.
                    ctx.stroke(mask, with: .color(.white), lineWidth: salon ? 4 : 1)
                }
                var left = 0, right = 0
                var leaked = 0
                for i in stride(from: 0, to: before.count, by: 4) {
                    guard (0..<4).contains(where: { abs(Int(after[i + $0]) - Int(before[i + $0])) > 4 })
                    else { continue }
                    if (i / 4) % 256 < 128 { left += 1 } else { right += 1 }
                    if allowed[i + 3] == 0 { leaked += 1 }
                }
                XCTAssertGreaterThan(min(left, right), 0, "\(id) saved design disappeared on one side")
                XCTAssertEqual(leaked, 0, "\(id) changed pixels outside the visible wings")
            }
        }
    }

    func testSaveAndPinnedLookKeepTheirKeysAndDesigns() throws {
        let look = PinnedFairyLook(fairyID: "silk", accessoryID: "daenggiRibbon", wingDesign: denseDesign)
        let save = FairiesSave(spotOccupants: [.danceStage: .silk], accessories: [.silk: .daenggiRibbon],
                               pinnedFairy: .silk, totalCatches: 7, wingDesigns: [.silk: look.wingDesign],
                               wands: [.silk: look.wand], teasServed: 2)
        let encoded = try JSONEncoder().encode(save)
        let keys = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any]).keys
        XCTAssertEqual(Set(keys), ["befriended", "spotOccupants", "accessories", "pinnedFairy",
                                   "totalCatches", "roamingFairies", "wingDesigns", "wands", "teasServed"])
        XCTAssertEqual(try JSONDecoder().decode(FairiesSave.self, from: encoded), save)
        XCTAssertEqual(FairiesSim.gameID, "fairies")
        XCTAssertEqual(FairiesSim.saveFile, "fairies.json")
        XCTAssertEqual(PinnedFairySpec.defaultsKey, "glimmie.pinnedFairy")
        XCTAssertEqual(PinnedFairyLook.defaultsKey, "glimmie.pinnedFairyLook")
        let data = try JSONEncoder().encode(look)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(fields.keys), ["fairyID", "accessoryID", "wingDesign", "wand"])
        XCTAssertEqual(PinnedFairySpec.resolve(fairyID: "silk", lookData: data)?.look, look)
        XCTAssertNil(PinnedFairySpec.resolve(fairyID: "heart", lookData: data)?.look)
    }

    // MARK: Production painter entry points

    @MainActor
    private func proof<V: View>(_ name: String, _ content: V) throws {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.uiImage, name)
        let attachment = XCTAttachment(image: image)
        attachment.name = "fairies-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testDenseDesignAcrossRosterAtCompactScale() throws {
        _ = try flat()
        let design = denseDesign
        let grid = Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xF6DEE6)))
            for (row, kind) in FairyKind.allCases.enumerated() {
                for col in 0...5 {
                    var cell = ctx
                    cell.translateBy(x: CGFloat(60 + col * 120), y: CGFloat(74 + row * 124))
                    let acc: FairyAccessory? = col == 0 ? nil : FairyAccessory.allCases[col - 1]
                    FairiesArt.drawFairy(cell, kind: kind, mood: .happy, accessory: acc,
                                        wingDesign: design, time: 0.5, scale: 0.94)
                }
            }
        }.frame(width: 720, height: 1488)
        try proof("dense-wings", grid)
    }

    @MainActor
    func testOccupiedCompactSalonWandAndTeaScenesRender() throws {
        _ = try flat()
        let suite = "FairiesFlatTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let sim = FairiesSim(persist: false, userDefaults: defaults)
        sim.quiet = true
        sim.deferAllEffectsForTesting = true
        @MainActor func render(_ scene: String) throws {
            let canvas = Canvas { ctx, _ in FairiesArt.drawScene(ctx, sim: sim) }
                .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
            try proof(scene, canvas)
        }
        XCTAssertTrue(sim.placeFairy(.cloud, at: .rainbowSwing))
        XCTAssertTrue(sim.placeFairy(.moon, at: .teacupBath))
        XCTAssertTrue(sim.placeFairy(.silk, at: .treatTable))
        XCTAssertEqual(Set(sim.spotOccupants.keys), [.rainbowSwing, .teacupBath, .treatTable])
        XCTAssertEqual(sim.compactActors.count, FairiesSim.maxCompactFairies)
        _ = sim.spawnCompactWish(for: .blossom, wish: .wingSalon)
        try render("compact")

        sim.selectStation(.salon)
        sim.selectFairy(.heart)
        let point = FairyWingPainter.toStagePoint(WingPoint(u: 0.55, v: -0.35),
            wingCenter: FGeo.salonWingCenter, wingHalfSpan: FGeo.salonWingHalfSpan)
        XCTAssertTrue(sim.applyWingBrushPoint(at: point, color: .mintDew, startNewStroke: true))
        XCTAssertTrue(sim.placeWingStamp(.heart, at: point))
        XCTAssertFalse(sim.wingDesign(for: .heart).isEmpty)
        try render("wing-salon")
        sim.selectSalonTool(.wandBuilder)
        try render("wand-builder")

        sim.selectStation(.teaTable)
        let order = sim.teaSession.wish
        XCTAssertTrue(sim.pourTeapot(order.nectar))
        try render("pouring")
        for _ in 0..<55 { sim.step(dt: 1.0 / 60) }
        XCTAssertTrue(sim.addSugarStar(order.sugarStar))
        XCTAssertTrue(sim.plateTreat(order.treat))
        try render("tea")
    }

    @MainActor
    func testEveryMoodBlinkAndAccessoryRenders() throws {
        _ = try flat()
        let states: [FairyMood] = [.happy, .giggle, .sleepy, .yum, .celebrate]
        let grid = Canvas { ctx, _ in
            for (row, kind) in FairyKind.allCases.enumerated() {
                for (column, mood) in states.enumerated() {
                    for blink in 0...1 {
                        var cell = ctx
                        cell.translateBy(x: CGFloat((2 * column + blink) * 112 + 56), y: CGFloat(row * 124 + 70))
                        FairiesArt.drawFairy(cell, kind: kind, mood: mood,
                                            accessory: FairyAccessory.allCases[column],
                                            time: blink == 1 ? 0.05 : 0.50, blinkSeed: 0)
                    }
                }
            }
        }.frame(width: 1120, height: 1488)
        try proof("moods-blinks", grid)
    }

    @MainActor
    func testTileFindsAndPinnedCompanionRender() throws {
        _ = try flat()
        let spec = try XCTUnwrap(PinnedFairySpec.spec(for: "silk"))
        let look = PinnedFairyLook(fairyID: spec.id, accessoryID: "daenggiRibbon", wingDesign: denseDesign)
        let grid = Canvas { ctx, _ in
            FairiesArt.drawTileIcon(ctx)
            for (index, find) in FairiesFind.allCases.enumerated() {
                var cell = ctx
                cell.translateBy(x: CGFloat(50 + index * 100), y: 350)
                find.drawSticker(cell)
            }
            var pin = ctx
            pin.translateBy(x: 300, y: 0)
            PinnedFairyPainter.draw(spec, look: look, in: pin, size: CGSize(width: 300, height: 300),
                                    t: 0.5, happy: true)
        }.frame(width: 600, height: 400)
        try proof("tile-finds-pin", grid)
    }
}
