import SwiftUI
import XCTest
@testable import Glimmie

final class PotionLabFlatTests: XCTestCase {
    private typealias Geo = PotionGeometry

    private func kit() throws -> PotionLabFlat {
        XCTAssertTrue(PotionLabFlat.isAvailable, "Do not accept fallback art as a successful proof")
        return try XCTUnwrap(PotionLabFlat.shared)
    }

    func testCompleteKitAndBothRoomPlates() throws {
        let flat = try kit()
        let m = flat.manifest
        XCTAssertEqual(m.schema, "glimmie.storybook-potionlab.v1")
        XCTAssertEqual(m.validationErrors(), [])
        let groups: [String: [String]] = [
            "creatures": LabCreature.allCases.map(\.rawValue),
            "ingredients": PIngredient.allCases.map(\.rawValue),
            "bottles": PBottleShape.allCases.map { String(describing: $0) },
            "cauldron": ["cauldron"],
            "tools": ["paddle", "burner", "flameDial", "drainValve", "basin",
                      "tastingStand", "tripod", "cushion", "waterBucket"],
            "finds": PotionKind.allCases.map(\.rawValue) + ["rainbowUnicorn", "floatingUnicorn"],
            "code": ["eye_open", "eye_closed", "eye_happy", "eye_sparkle", "eye_wince",
                     "mouth_smile", "mouth_grin", "mouth_o", "mouth_wavy", "cheeks", "bubble",
                     "sparkle", "heart", "flame", "moon", "drop", "snowflake", "rainbowArc", "cloud", "cork"]
        ]
        XCTAssertEqual(m.coverage, groups)
        XCTAssertEqual(m.items.count, 61)
        for (category, names) in groups {
            let keys = m.items.filter { $0.value.category == category }.keys
            XCTAssertEqual(Set(keys), Set(names.map { category + "/" + $0 }))
        }
        XCTAssertEqual(m.plates, ["day": "room-arches", "night": "room-arches-night"])
        XCTAssertEqual(Set(flat.plates.keys), Set(m.plates.keys))
        for key in m.plates.keys {
            let image = try XCTUnwrap(flat.plates[key]?.cgImage)
            XCTAssertEqual(image.width, 2048)
            XCTAssertEqual(image.height, 1668)
        }
    }

    func testPinnedStageAndLocalGeometry() throws {
        let m = try kit().manifest
        let expected: [String: [CGFloat]] = [
            "stage": [1024, 834], "cauldron": [540, 432, 138, 88, 250, 8],
            "creature": [185, 567, 0.34], "cushion": [185, 572], "table": [620],
            "burner": [540, 604], "dial": [398, 610, 28], "valve": [668, 570],
            "basin": [694, 590, 48, 32], "fill": [704, 300], "reset": [332, 570],
            "slots": [824, 404, 924, 404, 794, 536, 874, 536, 954, 536],
            "stand": [446, 578, 0.72], "dock": [94, 740], "bottle": [-62, 58, -78],
            "tile": [300, 300, 150, 170], "find": [0, 4, 0.74, 0, 40, 0.15]
        ]
        XCTAssertEqual(m.geometry, expected)
        XCTAssertEqual(m.geometry, PotionLabFlat.geometry)
        // The wire may crop on a wide device, but the animated lights and
        // baked bulbs share one projection and the tabletop stays at 620.
        for size in [CGSize(width: 1024, height: 834), CGSize(width: 1366, height: 1024),
                     CGSize(width: 1812, height: 834), CGSize(width: 768, height: 1024)] {
            let map = GameStageMap(size: size)
            let viewport = CGRect(origin: map.design(.zero),
                                  size: CGSize(width: size.width/map.scale, height: size.height/map.scale))
            let plate = PotionLabFlat.roomFrame(in: viewport)
            let k = plate.width / 1024
            XCTAssertEqual(plate.minY + 620*k, Geo.tableY, accuracy: 0.001)
            XCTAssertTrue(plate.insetBy(dx: -0.001, dy: -0.001).contains(viewport))
            if size.width == 1812 { XCTAssertLessThan(plate.minY + 138*k, viewport.minY) }
        }
        for i in PIngredient.allCases.indices {
            XCTAssertEqual(Geo.dockSlotCenter(i), CGPoint(x: CGFloat(183 + 94*i), y: 740))
        }
    }

    func testPathsClipsInkAndDynamicLayerRoles() throws {
        let flat = try kit()
        XCTAssertTrue(flat.interior.contains(Geo.cauldronCenter))
        XCTAssertFalse(flat.interior.contains(Geo.burnerCenter))
        for (key, item) in flat.manifest.items {
            let bottom = ["creatures", "cauldron", "bottles", "tools"].contains(item.category)
            XCTAssertEqual(item.fit, bottom ? "containBottom" : "contain", key)
            XCTAssertEqual(item.anchor, [0.5, bottom ? 1 : 0.5], key)
            XCTAssertFalse(item.parts.isEmpty, key)
            XCTAssertEqual(item.parts.compactMap(\.clip).count, item.category == "cauldron" ? 1 : 0, key)
            XCTAssertEqual(item.parts.compactMap(\.tintRole), item.category == "bottles" ? ["liquid"] : [], key)
            for p in item.parts {
                let path = try XCTUnwrap(StorybookPathParser.path(p.d), key)
                XCTAssertFalse(path.isEmpty, key)
                if let d = p.clip {
                    let mask = try XCTUnwrap(StorybookPathParser.path(d), key)
                    XCTAssertFalse(mask.isEmpty, key)
                }
                let inks = [p.fill, p.stroke].compactMap { $0 }
                XCTAssertFalse(inks.isEmpty, key)
                for ink in inks { XCTAssertFalse(Color.isNearBlack(storybookHex: ink), key) }
            }
        }
    }

    func testFeetSeatsEyeAnchorsAndGlassContact() throws {
        let m = try kit().manifest
        for (key, item) in m.items {
            let a = item.artRect
            let transform = item.projection()
            let projected = CGRect(x: a[0], y: a[1], width: a[2], height: a[3]).applying(transform)
            let box = item.repo
            XCTAssertEqual(projected.midX, box[0] + box[2]/2, accuracy: 0.001, key)
            XCTAssertLessThanOrEqual(projected.width, box[2] + 0.001, key)
            XCTAssertLessThanOrEqual(projected.height, box[3] + 0.001, key)
            if item.fit == "containBottom" {
                XCTAssertEqual(projected.maxY, box[1] + box[3], accuracy: 0.001, key)
            } else {
                XCTAssertEqual(projected.midY, box[1] + box[3]/2, accuracy: 0.001, key)
            }
            if item.category == "creatures" {
                let face = try XCTUnwrap(m.faces[item.coverage])
                XCTAssertEqual(projected.maxY, 0, accuracy: 0.001, key)
                XCTAssertLessThan(face[0], face[3], key)
                XCTAssertGreaterThan(face[1], face[3], key)
                XCTAssertLessThan(face[2], face[4], key)
                for x in face.prefix(2) {
                    let eye = CGPoint(x: x, y: face[2]).applying(transform)
                    XCTAssertTrue(projected.contains(eye), key)
                }
                XCTAssertTrue(projected.contains(CGPoint(x: face[3], y: face[4]).applying(transform)), key)
            }
            if item.category == "bottles" {
                XCTAssertEqual(projected.minY, PBottleShape.mouthY, accuracy: 0.1, key)
                XCTAssertEqual(projected.maxY, PBottleShape.bottomY, accuracy: 0.001, key)
                for (i, slot) in Geo.standSlots.enumerated() {
                    let foot = slot.y + projected.maxY * Geo.standBottleScale
                    let shelf = i < 2 ? Geo.standShelfTopY : Geo.standShelfBottomY
                    XCTAssertEqual(foot, shelf, accuracy: 0.25, key)
                }
            }
        }
    }

    func testInvalidKitIsRejectedWholesale() throws {
        let m = try kit().manifest
        func reject(_ label: String, schema: String? = nil, plates: [String: String]? = nil,
                    items: [String: PotionLabFlat.Item]? = nil, geometry: [String: [CGFloat]]? = nil) {
            let bad = PotionLabFlat.Manifest(schema: schema ?? m.schema, plates: plates ?? m.plates,
                                             geometry: geometry ?? m.geometry, faces: m.faces,
                                             coverage: m.coverage, items: items ?? m.items)
            XCTAssertNil(PotionLabFlat(validating: bad), label)
        }
        reject("schema", schema: "invalid")
        for key in m.plates.keys {
            var plates = m.plates
            plates[key] = nil
            reject(key, plates: plates)
        }
        for key in ["creatures/dragon", "ingredients/fairyRose", "bottles/heart", "cauldron/cauldron",
                    "tools/burner", "finds/floatingUnicorn", "code/eye_closed"] {
            var items = m.items
            XCTAssertNotNil(items.removeValue(forKey: key))
            reject(key, items: items)
        }
        var geometry = m.geometry
        geometry["creature"] = [185, 550, 0.34]
        reject("feet", geometry: geometry)
    }

    func testSaveKeysAndLegacyDoseMigrationStayUnchanged() throws {
        XCTAssertEqual(PotionSim.gameID, "potionlab")
        XCTAssertEqual(PotionSFX.allCases.count, 29)
        let legacy = #"{"doses":{"petals":2,"stars":1},"lightsOn":false,"heat":2,"made":7,"creature":"kitty"}"#
        let old = try JSONDecoder().decode(PotionSave.self, from: Data(legacy.utf8))
        let sim = PotionSim(save: old)
        sim.demo = true
        sim.trackRewards = false
        XCTAssertEqual(sim.ingredients, [.fairyRose: 2, .starGlitter: 1])
        XCTAssertEqual(sim.creature, .kitty)
        XCTAssertEqual(sim.burner, .boil)
        XCTAssertTrue(sim.moonlit)
        sim.stand = [bottle(.diamond, fill: 0.52)]
        let data = try JSONEncoder().encode(sim.makeSave())
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let keys = ["bottles", "nextID", "volume", "pr", "pg", "pb", "pa", "doses", "lightsOn", "heat",
                    "made", "ingredients", "creature", "moonlit", "creatureWish", "mixProgress", "pendingPayouts"]
        XCTAssertEqual(Set(object.keys), Set(keys))
        let restored = try JSONDecoder().decode(PotionSave.self, from: data)
        XCTAssertEqual(restored.bottles, sim.stand)
        XCTAssertEqual(restored.creatureWish, sim.creatureWish)
        XCTAssertEqual(restored.mixProgress, sim.mixProgress)
        XCTAssertEqual(restored.made, 7)
    }

    // MARK: - Simulator review sheets: 1pt = 1px, no sprite re-layout or converter images

    private func bottle(_ shape: PBottleShape, fill: Double) -> PotionBottle {
        let kinds: [PotionKind] = [.moonlight, .frost, .love, .rainbow, .mermaid, .wild, .golden]
        let kind = kinds[shape.rawValue]
        let c = kind.color
        return PotionBottle(id: shape.rawValue + 1, r: c.r, g: c.g, b: c.b, fill: fill,
                            shape: shape.rawValue, kind: kind.rawValue, magic: [:], glow: 0.25, sparkle: 0.7)
    }

    private func room(_ creature: LabCreature = .unicorn, moonlit: Bool = false) -> PotionSim {
        let contents = moonlit ? ["sleepyLavender": 1, "starGlitter": 1] : ["fairyRose": 1, "starGlitter": 1]
        let sim = PotionSim(save: PotionSave(ingredients: contents, creature: creature.rawValue, moonlit: moonlit))
        sim.demo = true
        sim.trackRewards = false
        sim.time = 0.6
        return sim
    }

    @MainActor
    private func proof<V: View>(_ name: String, _ content: V) throws {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.uiImage, name)
        let attachment = XCTAttachment(image: image)
        attachment.name = "potionlab-proof-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Clip real room draws rather than reproducing the sim's layer order or poses in tests.
    @MainActor
    private func grid(_ sims: [PotionSim], columns: Int, crop: CGRect) -> some View {
        let rows = (sims.count + columns - 1) / columns
        return Canvas { context, _ in
            for (i, sim) in sims.enumerated() {
                var cell = context
                cell.translateBy(x: CGFloat(i % columns) * crop.width, y: CGFloat(i / columns) * crop.height)
                cell.clip(to: Path(CGRect(origin: .zero, size: crop.size)))
                cell.translateBy(x: -crop.minX, y: -crop.minY)
                PotionPainter.drawStage(cell, sim: sim, liquid: PotionLiquid())
            }
        }.frame(width: CGFloat(columns)*crop.width, height: CGFloat(rows)*crop.height)
    }

    @MainActor
    func testDayAndMoonlitRoomsAtDesignSize() throws {
        _ = try kit()
        let stage = CGRect(x: 0, y: 0, width: Geo.stageWidth, height: Geo.stageHeight)
        for night in [false, true] {
            let sim = room(night ? .dragon : .unicorn, moonlit: night)
            sim.burner = night ? .boil : .off
            sim.stand = PBottleShape.allCases.prefix(5).map { bottle($0, fill: 0.72) }
            if night {
                let pos = FingerLift.point(CGPoint(x: 320, y: 317), lift: 68, bottom: stage.height, width: stage.width)
                sim.draggedStandBottle = (3, pos, -1.35)
            } else {
                let pos = FingerLift.point(CGPoint(x: 571, y: 254), lift: 74, bottom: stage.height, width: stage.width)
                sim.draggedIngredient = (.fairyRose, pos)
            }
            let image = ZStack {
                grid([sim], columns: 1, crop: stage)
                GameTrayCard(cornerRadius: 32, paddingH: 18, paddingV: 10) {
                    HStack(spacing: 12) {
                        ForEach(PIngredient.allCases) { kind in
                            GameDockTile(size: 82, selected: sim.ingredients[kind] != nil,
                                         tint: Color(hex: 0xE3E8F8), cornerRadius: 24) {
                                IngredientIconView(kind: kind).padding(10)
                            }
                            .opacity(sim.draggedIngredient?.kind == kind ? 0.45 : 1)
                        }
                    }
                }
                .position(x: stage.midX, y: Geo.dockY)
            }.frame(width: stage.width, height: stage.height)
            try proof(night ? "night" : "day", image)
        }
    }

    @MainActor
    func testAllFaceStatesOnCushionAndAllTransformationLayers() throws {
        _ = try kit()
        // Rows: unicorn, dragon, kitty, frog. Columns: calm, blink, happy, sparkle, open, ouch.
        var faces = [PotionSim]()
        for kind in LabCreature.allCases {
            for state in 0..<6 {
                let sim = room(kind)
                switch state {
                case 1: sim.creatureState.blink = -0.05
                case 2: sim.creatureState.giggle = 1
                case 3: sim.creatureState.activeEffect = .galaxy
                case 4: sim.creatureState.activeEffect = .bubbleFloat
                case 5: sim.creatureState.activeEffect = .frostCrown
                default: break
                }
                faces.append(sim)
            }
        }
        try proof("faces", grid(faces, columns: 6, crop: CGRect(x: 31, y: 268, width: 308, height: 364)))
        var effects = [PotionSim]()
        for (i, effect) in TransformationEffect.allCases.enumerated() {
            let sim = room(LabCreature.allCases[i % 4], moonlit: effect == .moonlight)
            sim.creatureState.activeEffect = effect
            if effect.isFloating { sim.creatureState.floatY = -72 }
            effects.append(sim)
        }
        let hiccup = room(.dragon)
        hiccup.creatureState.activeEffect = .dragonFire
        hiccup.creatureState.hiccupKick = 0.65
        effects.append(hiccup)
        try proof("effects", grid(effects, columns: 4, crop: CGRect(x: 9, y: 186, width: 352, height: 448)))
    }

    @MainActor
    func testCauldronLevelsBurnersDrainAndPaddle() throws {
        _ = try kit()
        var sims = [PotionSim]()
        for (i, ratio) in [CGFloat(0), 0.2, 0.46, 0.9].enumerated() {
            let sim = room(.kitty, moonlit: i == 3)
            sim.volume = Geo.capacity * ratio
            sim.updateLiquid()
            sim.burner = [BurnerLevel.off, .off, .simmer, .boil][i]
            sim.temp = sim.burner.targetTemp
            sim.draining = i == 1
            sim.basinFill = sim.draining ? 0.68 : 0
            sim.basinColor = sim.meanColor().0
            if i >= 2 {
                sim.bubbles = [PBubble(p: CGPoint(x: 542, y: 487), r: 8, phase: 1, fizzy: true)]
                sim.glitter = [PGlitter(p: CGPoint(x: 580, y: 460), color: PotionKind.golden.color, size: 9, phase: 0)]
                sim.spoonHeld = true
                sim.spoon = CGPoint(x: 589, y: 497)
            }
            sims.append(sim)
        }
        try proof("controls", grid(sims, columns: 2, crop: CGRect(x: 350, y: 131, width: 400, height: 520)))
    }

    @MainActor
    func testEveryIngredientHeldFallingAndInLiquid() throws {
        _ = try kit()
        let point = FingerLift.point(CGPoint(x: 571, y: 254), lift: 74, bottom: Geo.stageHeight, width: Geo.stageWidth)
        let sims = PIngredient.allCases.map { kind -> PotionSim in
            let sim = room()
            sim.draggedIngredient = (kind, point)
            sim.pieces = [
                PPiece(kind: kind, p: CGPoint(x: 563, y: 296), v: .zero, ang: 0.45, spin: 0, seed: 1),
                PPiece(kind: kind, p: CGPoint(x: 560, y: sim.level + 20), v: .zero,
                       ang: -0.4, spin: 0, state: .liquid, seed: 2)
            ]
            return sim
        }
        try proof("ingredients", grid(sims, columns: 4, crop: CGRect(x: 387, y: 120, width: 306, height: 471)))
    }

    @MainActor
    func testBottleShapesEmptyPartialFullAndTipped() throws {
        _ = try kit()
        var stands = [PotionSim]()
        for fill in [0.0, 0.42, 1.0] {
            for offset in [0, 4] {
                let sim = room()
                sim.stand = (0..<5).map { i in
                    bottle(PBottleShape.allCases[(offset + i) % 7], fill: fill)
                }
                stands.append(sim)
            }
        }
        let pours = PBottleShape.allCases.map { shape -> PotionSim in
            let sim = room()
            sim.stand = [bottle(shape, fill: 0.54)]
            let point = FingerLift.point(CGPoint(x: 320, y: 317), lift: 68, bottom: Geo.stageHeight, width: Geo.stageWidth)
            sim.draggedStandBottle = (0, point, -1.35)
            return sim
        }
        let image = VStack(spacing: 0) {
            grid(stands, columns: 3, crop: CGRect(x: 731, y: 298, width: 290, height: 340))
            grid(pours, columns: 7, crop: CGRect(x: 226, y: 177, width: 142, height: 144))
        }
        try proof("bottles", image.background(Color(hex: 0xE3E8F8)))
    }

    @MainActor
    func testDrawerTileFindsAndRecipeSilhouettes() throws {
        let flat = try kit()
        let image = Canvas { g, size in
            g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0xE3E8F8)))
            flat.tile(g, time: 0.5)
            for (i, id) in (PotionKind.allCases.map(\.rawValue) + PotionFind.unicornStickers).enumerated() {
                var cell = g
                cell.translateBy(x: CGFloat(348 + i % 6 * 108), y: CGFloat(92 + i / 6 * 112))
                if let kind = PotionKind(rawValue: id) {
                    PotionFind.drawPotion(cell, kind)
                } else {
                    PotionFind.drawUnicorn(cell, id)
                }
            }
            for shape in PBottleShape.allCases {
                let p = CGPoint(x: CGFloat(76 + 126 * shape.rawValue), y: 380)
                PotionBottlePainter.mysterySilhouette(g, shape: shape, center: p, scale: 0.74, time: 0.5)
            }
        }.frame(width: 950, height: 460)
        try proof("tile-finds", image)
    }
}
