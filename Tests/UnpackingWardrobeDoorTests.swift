import Foundation
import XCTest
@testable import Glimmie

final class UnpackingWardrobeDoorTests: XCTestCase {
    func testWardrobeDoorsOpenAndCloseByTouchAndAnimateProgress() {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .cozyWardrobe, store: store)

        XCTAssertTrue(world.hasWardrobeDoors)
        XCTAssertFalse(world.isWardrobeOpen)
        XCTAssertEqual(world.wardrobeOpenProgress, 0, accuracy: 0.001)

        // Tapping closed oak doors swings them open smoothly.
        let doorCenter = CGPoint(x: UnpackingWorld.wardrobeDoorRect.midX, y: UnpackingWorld.wardrobeDoorRect.midY)
        world.touchDown(doorCenter)
        world.touchUp(doorCenter)
        XCTAssertTrue(world.isWardrobeOpen)
        world.simulate(seconds: 0.35)
        XCTAssertEqual(world.wardrobeOpenProgress, 1, accuracy: 0.02)

        // Tapping the folded left door edge swings them shut again.
        let leftFoldedEdge = CGPoint(x: UnpackingWorld.wardrobeDoorRect.minX - 16, y: UnpackingWorld.wardrobeDoorRect.midY)
        world.touchDown(leftFoldedEdge)
        world.touchUp(leftFoldedEdge)
        XCTAssertFalse(world.isWardrobeOpen)
        world.simulate(seconds: 0.35)
        XCTAssertEqual(world.wardrobeOpenProgress, 0, accuracy: 0.02)
    }

    func testClosedWardrobeGuardsInteriorSurfacesUntilOpenedAndAutoOpensOnDrop() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .cozyWardrobe, store: store)
        let rail = try XCTUnwrap(world.room.surface(id: "ward-rail"))
        let railCenter = CGPoint(x: rail.rect.midX, y: rail.rect.midY)

        // Closed doors prevent surface targeting inside the armoire.
        XCTAssertFalse(world.isWardrobeOpen)
        XCTAssertNil(world.bestSurface(for: .dressHanger, at: railCenter))

        // Opening the doors exposes the brass hanging rail and shelves.
        world.toggleWardrobe()
        XCTAssertTrue(world.isWardrobeOpen)
        XCTAssertEqual(world.bestSurface(for: .dressHanger, at: railCenter)?.id, rail.id)

        // Closing again and directly dropping a hanging dress onto the wardrobe auto-opens the doors.
        world.toggleWardrobe()
        XCTAssertFalse(world.isWardrobeOpen)
        let suitcase = try XCTUnwrap(world.boxes.first)
        world.tapBox(suitcase.id)
        let dress = try XCTUnwrap(world.tapBox(suitcase.id))
        world.simulate(seconds: 0.45)

        XCTAssertTrue(world.dropItem(dress.id, at: railCenter))
        XCTAssertTrue(world.isWardrobeOpen)
        XCTAssertEqual(dress.surfaceID, rail.id)
    }

    func testWardrobeDoorStatePersistsAndDecodesLegacySaves() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .cozyWardrobe, store: store)
        let rail = try XCTUnwrap(world.room.surface(id: "ward-rail"))
        let suitcase = try XCTUnwrap(world.boxes.first)

        world.tapBox(suitcase.id)
        let dress = try XCTUnwrap(world.tapBox(suitcase.id))
        world.simulate(seconds: 0.45)
        XCTAssertTrue(world.dropItem(dress.id, at: CGPoint(x: rail.rect.midX, y: rail.rect.midY)))
        XCTAssertTrue(world.isWardrobeOpen)

        // User explicitly closes the doors with clothes tucked safely inside — saved & restored as closed!
        world.setWardrobeOpen(false)
        XCTAssertFalse(world.isWardrobeOpen)

        let encoded = try JSONEncoder().encode(store.data)
        let reopened = UnpackingStore(loadFromDisk: false)
        reopened.data = try JSONDecoder().decode(UnpackingSave.self, from: encoded)
        let resumed = UnpackingWorld(roomID: .cozyWardrobe, store: reopened)
        XCTAssertFalse(resumed.isWardrobeOpen)
        XCTAssertEqual(resumed.wardrobeOpenProgress, 0, accuracy: 0.001)
        XCTAssertEqual(resumed.items.first(where: { $0.id == dress.id })?.surfaceID, rail.id)

        // Reset closes doors and parks layout; undoReset brings back the saved wardrobe layout.
        resumed.setWardrobeOpen(true)
        resumed.resetRoom()
        XCTAssertFalse(resumed.isWardrobeOpen)
        XCTAssertTrue(resumed.items.isEmpty)
        resumed.undoReset()
        XCTAssertTrue(resumed.isWardrobeOpen)
        XCTAssertEqual(resumed.items.first(where: { $0.id == dress.id })?.surfaceID, rail.id)

        // Legacy save lacking wardrobeOpen decodes cleanly and opens if interior items exist.
        let legacyJSON = Data("""
        {
          "rooms": {
            "cozyWardrobe": {
              "completed": false,
              "placed": [
                {"itemID":"ward-0","kind":"dressHanger","color":0,"surfaceID":"ward-rail","x":300,"y":320,"z":2,"isLit":false}
              ],
              "openedBoxes": ["ward-box-1"]
            }
          }
        }
        """.utf8)
        let legacyStore = UnpackingStore(loadFromDisk: false)
        legacyStore.data = try JSONDecoder().decode(UnpackingSave.self, from: legacyJSON)
        XCTAssertNil(legacyStore.roomSave(for: .cozyWardrobe)?.wardrobeOpen)
        let legacyWorld = UnpackingWorld(roomID: .cozyWardrobe, store: legacyStore)
        XCTAssertTrue(legacyWorld.isWardrobeOpen)
    }

    func testProtectedCreationsPreserveEarnedCompletionAcrossUpdates() {
        let store = UnpackingStore(loadFromDisk: false)
        let finished = SavedUnpackingRoom(completed: true, placed: [], openedBoxes: ["bed-box-1"])
        store.update(room: .bedroom, save: finished, persist: false)
        XCTAssertTrue(store.isCompleted(.bedroom))

        // Rearranging or partially updating the room never clobbers the earned room completion star.
        let rearranged = SavedUnpackingRoom(completed: false, placed: [], openedBoxes: ["bed-box-1"])
        store.update(room: .bedroom, save: rearranged, persist: false)
        XCTAssertTrue(store.isCompleted(.bedroom))
        XCTAssertEqual(store.data.earnedRooms?.contains(UnpackingRoomID.bedroom.rawValue), true)

        // Wardrobe SFX case is wired to the bundled WAV name.
        XCTAssertEqual(TidySFX.wardrobeOpen.rawValue, "wardrobe_open")
    }
}
