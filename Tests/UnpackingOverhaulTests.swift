import Foundation
import XCTest
@testable import Glimmie

final class UnpackingOverhaulTests: XCTestCase {
    func testAllTenRoomsHaveAllThreeContainerKindsAndGroundedSurfaces() {
        XCTAssertEqual(UnpackingRoomID.allCases.count, 10)
        XCTAssertEqual(UnpackingRooms.all.count, 10)

        let stage = CGRect(x: 0, y: 0, width: GameChromeLayout.width, height: GameChromeLayout.height)
        var seenContainers = Set<UnpackingContainerKind>()
        var seenItems = Set<UnpackingItemKind>()

        for room in UnpackingRooms.all {
            XCTAssertGreaterThanOrEqual(room.boxes.count, 2, room.id.rawValue)
            XCTAssertLessThanOrEqual(room.boxes.count, 3, room.id.rawValue)
            XCTAssertLessThanOrEqual(room.floorY, 760, room.id.rawValue)

            for box in room.boxes {
                seenContainers.insert(box.container)
                XCTAssertTrue(stage.contains(box.rect), "\(room.id.rawValue)/\(box.id) out of bounds")
                XCTAssertLessThanOrEqual(box.rect.maxY, 760, "\(room.id.rawValue)/\(box.id) overlaps Home Indicator")
            }
            for zone in room.surfaces {
                XCTAssertGreaterThanOrEqual(zone.rect.minY, 116, "\(room.id.rawValue)/\(zone.id) clears top rail")
                XCTAssertLessThanOrEqual(zone.restY, 760, "\(room.id.rawValue)/\(zone.id)")
            }
            XCTAssertGreaterThanOrEqual(room.allItems.count, 14, "\(room.id.rawValue) should be richly packed with props")
            XCTAssertLessThanOrEqual(room.allItems.count, 18, room.id.rawValue)
            XCTAssertEqual(Set(room.allItems.map(\.id)).count, room.allItems.count, "duplicate item IDs in \(room.id.rawValue)")
            for item in room.allItems {
                seenItems.insert(item.kind)
                XCTAssertTrue(room.surfaces.contains { zone in
                    item.kind.allowedSurfaces.contains(zone.kind)
                }, "\(room.id.rawValue) missing compatible surface for \(item.kind.rawValue)")
            }
        }

        XCTAssertEqual(seenContainers, Set(UnpackingContainerKind.allCases), "all 3 tactile container styles should be used")
        XCTAssertTrue(seenItems.isSuperset(of: UnpackingItemKind.newUnpackingItems))
    }

    func testCardboardBoxPeelsTapeThenOpensFlapsAndRustlesTissue() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .bedroom, store: store)
        let cardboard = try XCTUnwrap(world.boxes.first { $0.spec.container == .cardboardBox })

        XCTAssertFalse(cardboard.isOpened)
        XCTAssertEqual(cardboard.tapePeel, 0)
        XCTAssertEqual(cardboard.openProgress, 0)

        // First tap starts tape peel before flaps swing open.
        XCTAssertNil(world.tapBox(cardboard.id))
        XCTAssertTrue(cardboard.isOpened)
        world.simulate(seconds: 0.03)
        XCTAssertGreaterThan(cardboard.tapePeel, 0.15)
        XCTAssertEqual(cardboard.openProgress, 0, "Flaps wait for packing tape to peel back")

        // After 0.42s, tape is fully peeled and cardboard flaps are wide open.
        world.simulate(seconds: 0.40)
        XCTAssertEqual(cardboard.tapePeel, 1, accuracy: 0.02)
        XCTAssertEqual(cardboard.openProgress, 1, accuracy: 0.02)
        XCTAssertTrue(cardboard.didPlayFlapSound)

        // Popping an item rustles tissue paper and spawns tissue flakes.
        let popped = try XCTUnwrap(world.tapBox(cardboard.id))
        XCTAssertEqual(popped.phase, .emerging)
        XCTAssertGreaterThan(cardboard.tissueRustle, 0.9)
        XCTAssertTrue(world.particles.contains { $0.kind == .tissue })
    }

    func testVintageSuitcaseAndWovenBasketOpenPopAndCollapseCleanly() throws {
        for (roomID, containerKind) in [
            (UnpackingRoomID.cozyWardrobe, UnpackingContainerKind.vintageSuitcase),
            (UnpackingRoomID.bathroom, UnpackingContainerKind.wovenBasket),
        ] {
            let world = UnpackingWorld(roomID: roomID, store: UnpackingStore(loadFromDisk: false))
            let box = try XCTUnwrap(world.boxes.first { $0.spec.container == containerKind })
            XCTAssertNil(world.tapBox(box.id))
            world.simulate(seconds: 0.45)
            XCTAssertEqual(box.openProgress, 1, accuracy: 0.02, roomID.rawValue)

            while !box.remaining.isEmpty {
                XCTAssertNotNil(world.tapBox(box.id))
            }
            XCTAssertTrue(box.isCollapsing, roomID.rawValue)
            world.simulate(seconds: 1.0)
            XCTAssertTrue(box.isGone, roomID.rawValue)
        }
    }

    func testWardrobeRailHooksHangingDressesAndCoatsAtBrassRod() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .cozyWardrobe, store: store)
        let suitcase = try XCTUnwrap(world.boxes.first)
        let rail = try XCTUnwrap(world.room.surface(id: "ward-rail"))

        world.tapBox(suitcase.id)
        let dress = try XCTUnwrap(world.tapBox(suitcase.id))
        let coat = try XCTUnwrap(world.tapBox(suitcase.id))
        XCTAssertEqual(dress.kind, .dressHanger)
        XCTAssertEqual(coat.kind, .coatHanger)
        XCTAssertTrue(dress.kind.hangsOnRail)
        XCTAssertTrue(coat.kind.hangsOnRail)
        world.simulate(seconds: 0.45)

        let leftHang = CGPoint(x: rail.rect.minX + 120, y: rail.rect.midY)
        XCTAssertTrue(world.dropItem(dress.id, at: leftHang))
        XCTAssertEqual(dress.surfaceID, rail.id)
        let expectedDressY = rail.rect.minY + 30 + dress.size.height * 0.5 - 10
        XCTAssertEqual(dress.pos.y, expectedDressY, accuracy: 0.5)

        let rightHang = CGPoint(x: rail.rect.minX + 260, y: rail.rect.midY)
        XCTAssertTrue(world.dropItem(coat.id, at: rightHang))
        XCTAssertEqual(coat.surfaceID, rail.id)
        let expectedCoatY = rail.rect.minY + 30 + coat.size.height * 0.5 - 10
        XCTAssertEqual(coat.pos.y, expectedCoatY, accuracy: 0.5)

        // Round-trip save restores hanging garments at their exact brass-rod position!
        let encoded = try JSONEncoder().encode(store.data)
        let reopened = UnpackingStore(loadFromDisk: false)
        reopened.data = try JSONDecoder().decode(UnpackingSave.self, from: encoded)
        let resumed = UnpackingWorld(roomID: .cozyWardrobe, store: reopened)
        let restoredDress = try XCTUnwrap(resumed.items.first { $0.id == dress.id })
        XCTAssertEqual(restoredDress.surfaceID, rail.id)
        XCTAssertEqual(restoredDress.pos.y, expectedDressY, accuracy: 0.5)
    }

    func testWeightClassesAndDynamicLiftShadowTrackFurnitureVsFloor() throws {
        XCTAssertLessThan(UnpackingItemKind.riceCooker.weightClass.tiltScale,
                          UnpackingItemKind.artPoster.weightClass.tiltScale)
        XCTAssertGreaterThan(UnpackingItemKind.riceCooker.weightClass.shadowStrength,
                             UnpackingItemKind.artPoster.weightClass.shadowStrength)

        let world = UnpackingWorld(roomID: .bedroom, store: UnpackingStore(loadFromDisk: false))
        let desk = try XCTUnwrap(world.room.surface(id: "bed-desk"))
        let box = try XCTUnwrap(world.boxes.first)
        world.tapBox(box.id)
        let bunny = try XCTUnwrap(world.tapBox(box.id))
        world.simulate(seconds: 0.45)

        // Hover above the desk: shadow lands on the desk restY, not the distant floor.
        bunny.pos = CGPoint(x: desk.rect.midX, y: desk.restY - 120)
        XCTAssertEqual(world.shadowGroundY(below: bunny), desk.restY, accuracy: 0.5)

        // Move below the desk height: shadow falls onto the room floor.
        bunny.pos = CGPoint(x: desk.rect.midX, y: desk.restY + 80)
        XCTAssertEqual(world.shadowGroundY(below: bunny), world.room.floorY, accuracy: 0.5)
    }

    func testNewInteractiveTreasuresToggleLightsAndEmitEffects() throws {
        // Reading Loft: storyGlobe sparkles & nightLight toggles glow.
        let loft = UnpackingWorld(roomID: .readingLoft, store: UnpackingStore(loadFromDisk: false))
        let box = try XCTUnwrap(loft.boxes.first)
        let shelf = try XCTUnwrap(loft.room.surface(id: "loft-shelf-1"))
        loft.tapBox(box.id)
        var globe: UnpackingItemState?
        var light: UnpackingItemState?
        while !box.remaining.isEmpty {
            let item = loft.tapBox(box.id)
            if item?.kind == .storyGlobe { globe = item }
            if item?.kind == .nightLight { light = item }
        }
        let g = try XCTUnwrap(globe)
        let n = try XCTUnwrap(light)
        loft.simulate(seconds: 0.45)

        XCTAssertTrue(loft.dropItem(g.id, at: CGPoint(x: shelf.rect.minX + 80, y: shelf.rect.midY)))
        XCTAssertTrue(loft.dropItem(n.id, at: CGPoint(x: shelf.rect.maxX - 80, y: shelf.rect.midY)))
        XCTAssertTrue(n.isLit, "Night light turns on gently when placed")
        loft.triggerInteraction(for: n)
        XCTAssertFalse(n.isLit)
        loft.triggerInteraction(for: g)
        XCTAssertGreaterThan(g.interactTimer, 0.9)

        // Garden Shed: wateringCan sprinkles droplets on tap!
        let shed = UnpackingWorld(roomID: .gardenShed, store: UnpackingStore(loadFromDisk: false))
        let shedBox = try XCTUnwrap(shed.boxes.first)
        let bench = try XCTUnwrap(shed.room.surface(id: "shed-worktop"))
        shed.tapBox(shedBox.id)
        let can = try XCTUnwrap(shed.tapBox(shedBox.id))
        XCTAssertEqual(can.kind, .wateringCan)
        shed.simulate(seconds: 0.45)
        XCTAssertTrue(shed.dropItem(can.id, at: CGPoint(x: bench.rect.midX, y: bench.rect.midY)))
        shed.triggerInteraction(for: can)
        XCTAssertTrue(shed.particles.contains { $0.kind == .droplet })
    }
}
