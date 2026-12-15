import SwiftUI
import XCTest
@testable import Glimmie

/// Sunlit Storybook Tidy/Unpacking flat integration: every item kind, scene
/// (+front layer) and room has flat art at exact repo geometry, strict color
/// identity survives tinting, and saves/fallback are untouched.
final class TidyFlatTests: XCTestCase {

    private func flat() throws -> TidyFlatArt {
        try XCTUnwrap(TidyFlatArt.shared,
                      "bundled storybook-tidy.json must load and validate")
    }

    // MARK: Manifest completeness vs repo inventory

    func testManifestCoversEveryKindSceneFrontAndRoom() throws {
        let manifest = try flat().manifest
        XCTAssertEqual(manifest.schema, TidyFlatManifest.schemaID)
        XCTAssertEqual(manifest.validationErrors(), [])

        let expectedKinds = Set(TidyKind.allCases.map(\.rawValue))
            .union(UnpackingItemKind.allCases.filter { !UnpackingItemKind.authoredItems.contains($0) }.map(\.rawValue))
        XCTAssertEqual(expectedKinds.count, 65)
        let coverage = manifest.items.filter { $0.value.coverage }
        XCTAssertEqual(Set(coverage.keys), expectedKinds)
        XCTAssertEqual(manifest.items.count, 72, "65 coverage + 7 fillers")
        for (id, item) in manifest.items {
            XCTAssertFalse(item.parts.isEmpty, id)
            XCTAssertEqual(item.anchor, [0.5, 1.0], id)
            XCTAssertEqual(item.fit, "fill", id)
        }

        XCTAssertEqual(Set(manifest.scenes.keys),
                       Set(TidyScene.allCases.map(\.rawValue)))
        XCTAssertEqual(manifest.scenes.count, 12)
        let fronts = Set(manifest.scenes.filter { $0.value.front != nil }.keys)
        XCTAssertEqual(fronts, TidyFlatManifest.frontScenes)
        XCTAssertEqual(fronts.count, 7)
        for scene in TidyScene.allCases {
            let entry = try XCTUnwrap(manifest.scenes[scene.rawValue])
            XCTAssertEqual(entry.design, [760, 500], scene.rawValue)
            XCTAssertEqual(entry.topDown, scene.topDown, scene.rawValue)
            XCTAssertFalse(entry.shapes.isEmpty, scene.rawValue)
            XCTAssertNotNil(try flat().plateImage(entry.file), entry.file)
            if let front = entry.front {
                XCTAssertFalse(entry.frontShapes.isEmpty, scene.rawValue)
                XCTAssertNotNil(try flat().plateImage(front), front)
            }
        }

        XCTAssertEqual(Set(manifest.rooms.keys),
                       Set(UnpackingRoomID.allCases.filter { !UnpackingRoomID.authoredRooms.contains($0) }.map(\.rawValue)))
        XCTAssertEqual(manifest.rooms.count, 6)
        for roomID in UnpackingRoomID.allCases where !UnpackingRoomID.authoredRooms.contains(roomID) {
            let entry = try XCTUnwrap(manifest.rooms[roomID.rawValue])
            XCTAssertEqual(entry.design, [1024, 834], roomID.rawValue)
            XCTAssertNotNil(try flat().plateImage(entry.file), entry.file)
        }
    }

    func testAuthoredRoomBoxesAndNewItemsFitTheirSeatedSurfaces() {
        var kinds = Set<UnpackingItemKind>()
        let stage = CGRect(x: 0, y: 0, width: 1024, height: 834)
        for id in UnpackingRoomID.authoredRooms {
            let room = UnpackingRooms.spec(for: id)
            XCTAssertEqual(room.id, id)
            XCTAssertEqual(room.boxes.count, 2)
            let items = room.boxes.flatMap(\.items)
            XCTAssertTrue((14...18).contains(items.count), id.rawValue)
            XCTAssertEqual(Set(items.map(\.id)).count, items.count)
            for box in room.boxes {
                XCTAssertTrue(stage.contains(box.rect))
                XCTAssertEqual(box.rect.maxY, room.floorY)
            }
            for item in items {
                kinds.insert(item.kind)
                XCTAssertTrue(room.surfaces.contains { zone in
                    item.kind.allowedSurfaces.contains(zone.kind)
                        && zone.rect.width >= item.kind.size.width
                        && zone.restY - zone.rect.minY >= item.kind.size.height
                }, item.id)
            }
        }
        // Authored items span authored rooms plus artNook (paintCup) and livingRoom/bedroom.
        for room in UnpackingRooms.all {
            for item in room.allItems { kinds.insert(item.kind) }
        }
        XCTAssertTrue(kinds.isSuperset(of: UnpackingItemKind.authoredItems))
    }

    func testNoNearBlackAndEveryPathParses() throws {
        let manifest = try flat().manifest
        for (id, item) in manifest.items {
            for part in item.parts {
                XCTAssertFalse(Color.isNearBlack(storybookHex: part.fill),
                               "\(id) \(part.fill)")
                XCTAssertNotNil(StorybookPathParser.path(part.d), id)
            }
        }
    }

    // MARK: Anchors / geometry

    func testRepoSizesAndRoomSurfacesMatchExactly() throws {
        let manifest = try flat().manifest
        for kind in TidyKind.allCases {
            XCTAssertEqual(manifest.items[kind.rawValue]?.repo,
                           [Double(kind.size.width), Double(kind.size.height)],
                           kind.rawValue)
        }
        for kind in UnpackingItemKind.allCases where kind.tidyKind == nil && !UnpackingItemKind.authoredItems.contains(kind) {
            XCTAssertEqual(manifest.items[kind.rawValue]?.repo,
                           [Double(kind.size.width), Double(kind.size.height)],
                           kind.rawValue)
        }
        // Book aspect note: front-cover art scale-to-fills the spine slot.
        XCTAssertEqual(manifest.items["book"]?.repo, [34, 140])
        XCTAssertEqual(manifest.items["book"]?.fit, "fill")

        for roomID in UnpackingRoomID.allCases where !UnpackingRoomID.authoredRooms.contains(roomID) {
            let entry = try XCTUnwrap(manifest.rooms[roomID.rawValue])
            let spec = UnpackingRooms.spec(for: roomID)
            XCTAssertEqual(entry.floorY, Double(spec.floorY), roomID.rawValue)
            XCTAssertEqual(entry.surfaces.count, spec.surfaces.count,
                           roomID.rawValue)
            for (flatSurface, zone) in zip(entry.surfaces, spec.surfaces) {
                XCTAssertEqual(flatSurface.id, zone.id)
                XCTAssertEqual(flatSurface.kind, zone.kind.rawValue)
                XCTAssertEqual(flatSurface.rect,
                               [Double(zone.rect.minX), Double(zone.rect.minY),
                                Double(zone.rect.width), Double(zone.rect.height)],
                               zone.id)
                XCTAssertEqual(flatSurface.restY, Double(zone.restY), zone.id)
            }
        }
    }

    // MARK: Tint / strict color identity

    func testStrictKindsTintByColorIndex() throws {
        let manifest = try flat().manifest
        for id in ["book", "crayon", "sock", "block"] {
            let item = try XCTUnwrap(manifest.items[id])
            let main = try XCTUnwrap(item.parts.first { $0.tintRole == "main" },
                                     "\(id) needs a tintable body")
            var seen: Set<String> = []
            for ci in 0..<8 {
                let rgb = TidyFlat.rgb(for: main, colorIndex: ci)
                seen.insert("\(rgb.r)-\(rgb.g)-\(rgb.b)")
                let expected: [UInt32] = [0xE2857E, 0xF2A45A, 0xF4CF65, 0x8CB88E,
                                          0x66A395, 0x74B3E0, 0x8E9ED6, 0xD4829C]
                let token = TRGB(expected[ci])
                XCTAssertEqual(rgb.r, token.r)
                XCTAssertEqual(rgb.g, token.g)
                XCTAssertEqual(rgb.b, token.b)
            }
            XCTAssertEqual(seen.count, 8, "\(id) colors must all differ")
        }
        // Natural kinds keep traced colors whatever the index says.
        for id in ["apple", "carrot", "fork", "teddy", "duck"] {
            let item = try XCTUnwrap(manifest.items[id])
            XCTAssertTrue(item.parts.allSatisfy { $0.tintRole == nil }, id)
        }
    }

    // MARK: Fallback

    @MainActor
    func testInvalidManifestFallsBack() throws {
        let manifest = try flat().manifest
        let broken = TidyFlatManifest(schema: "nope", id: manifest.id,
                                      sceneDesign: manifest.sceneDesign,
                                      roomDesign: manifest.roomDesign,
                                      items: manifest.items,
                                      scenes: manifest.scenes,
                                      rooms: manifest.rooms)
        XCTAssertFalse(broken.validationErrors().isEmpty)
        XCTAssertNil(TidyFlatArt(validating: broken),
                     "invalid manifest must not render; hosts use old art")

        var missingKind = manifest.items
        missingKind["book"] = nil
        let incomplete = TidyFlatManifest(schema: manifest.schema,
                                          id: manifest.id,
                                          sceneDesign: manifest.sceneDesign,
                                          roomDesign: manifest.roomDesign,
                                          items: missingKind,
                                          scenes: manifest.scenes,
                                          rooms: manifest.rooms)
        XCTAssertFalse(incomplete.validationErrors().isEmpty)
        XCTAssertNil(TidyFlatArt(validating: incomplete))

        // Draw entry points report false with no art, so callers paint legacy.
        let renderer = ImageRenderer(content: Canvas { ctx, _ in
            XCTAssertFalse(TidyFlat.drawItem("book", colorIndex: 0,
                                             size: TidyKind.book.size,
                                             in: ctx, art: nil))
            XCTAssertFalse(TidyFlat.drawSceneBack(.fridge, in: ctx, art: nil))
            XCTAssertFalse(TidyFlat.drawSceneFront(.fridge, in: ctx, art: nil))
            XCTAssertFalse(TidyFlat.drawRoom(.bedroom, in: ctx, art: nil))
        }.frame(width: 10, height: 10))
        _ = renderer.uiImage
    }

    // MARK: Save compatibility

    func testSaveKeysRoundTripUnchanged() throws {
        // Unpacking save (Games/tidy/unpacking.json shape) still round-trips.
        var save = UnpackingSave()
        save.rooms["bedroom"] = SavedUnpackingRoom(
            completed: true,
            placed: [SavedUnpackingItem(itemID: "bed-0", kind: .plushBunny,
                                        color: 7, surfaceID: "bed-bed",
                                        x: 200, y: 487, z: 0, isLit: false),
                     SavedUnpackingItem(itemID: "bed-8", kind: .fairyLights,
                                        color: 2, surfaceID: "bed-wall-right",
                                        x: 700, y: 200, z: 1, isLit: true)],
            openedBoxes: ["bed-box-1", "bed-box-2", "bed-box-3"])
        let data = try JSONEncoder().encode(save)
        let decoded = try JSONDecoder().decode(UnpackingSave.self, from: data)
        XCTAssertEqual(decoded, save)
        XCTAssertEqual(decoded.rooms["bedroom"]?.placed.first?.kind, .plushBunny)
        XCTAssertEqual(decoded.rooms["bedroom"]?.placed.last?.isLit, true)

        // An old save (pre-flat keys only) still loads.
        let old = #"{"rooms":{"artNook":{"completed":false,"placed":[],"openedBoxes":[]}}}"#
        let oldSave = try JSONDecoder().decode(UnpackingSave.self,
                                               from: Data(old.utf8))
        XCTAssertEqual(oldSave.rooms["artNook"]?.completed, false)

        // Classic progress keys are level ids, untouched by art.
        XCTAssertEqual(Set(TidyLevels.all.map(\.id)).count, 24)
    }

    // MARK: Render smoke

    @MainActor
    func testFlatSurfacesRender() throws {
        _ = try flat()
        // Classic scene + items + front, thumbnail path.
        let scene = ImageRenderer(content: Canvas { ctx, _ in
            var c = ctx
            c.scaleBy(x: 0.5, y: 0.5)
            TidyRenderer.thumbnail(TidyLevels.fridge2, filled: true, c)
            TidyRenderer.thumbnail(TidyLevels.bookshelf2, filled: false, c)
        }.frame(width: 380, height: 500))
        XCTAssertNotNil(scene.uiImage)
        // Unpacking room + saved items, thumbnail path.
        let room = ImageRenderer(content: Canvas { ctx, _ in
            var c = ctx
            c.scaleBy(x: 0.5, y: 0.5)
            UnpackingRenderer.thumbnail(roomID: .bedroom, saved: nil, in: c)
        }.frame(width: 512, height: 417))
        XCTAssertNotNil(room.uiImage)
        // Every item kind draws flat at both rects it can appear in.
        let items = ImageRenderer(content: Canvas { ctx, _ in
            for kind in TidyKind.allCases {
                var c = ctx
                c.translateBy(x: 80, y: 80)
                TidyArt.draw(kind, color: kind.defaultColor, in: c)
            }
            for kind in UnpackingItemKind.allCases {
                var c = ctx
                c.translateBy(x: 220, y: 80)
                UnpackingItemArt.draw(kind, color: 2, in: c,
                                      isLit: kind.isLighting,
                                      interactPhase: 0.5, time: 1)
            }
        }.frame(width: 320, height: 180))
        XCTAssertNotNil(items.uiImage)
    }
}
