import Foundation
import XCTest
@testable import Glimmie

final class UnpackingDurabilityTests: XCTestCase {
    func testOpenCartonPeekDoesNotAllocateAndColdUndoRestoresSameNextPiece() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .rainyEntryway, store: store)
        let box = try XCTUnwrap(world.boxes.first)
        let origin = CGPoint(x: box.spec.rect.midX, y: box.spec.rect.minY + 12)
        XCTAssertNil(box.peek)
        world.touchDown(origin)
        world.touchUp(origin)
        XCTAssertEqual(box.peek?.id, "rain-0")
        XCTAssertEqual(box.openProgress, 0, "Flaps don't gate actual pickup")
        XCTAssertTrue(world.items.isEmpty)
        XCTAssertEqual(box.remaining.count, 4)

        world.touchDown(origin)
        world.touchMoved(CGPoint(x: origin.x + 110, y: origin.y - 110))
        let live = try XCTUnwrap(world.items.first)
        XCTAssertEqual(world.heldID, live.id)
        XCTAssertEqual(live.id, "rain-0")
        XCTAssertGreaterThan(live.pos.x, origin.x + 45)
        XCTAssertEqual(box.peek?.id, "rain-1")
        world.cancelTouch()
        XCTAssertEqual(live.phase, .staged)

        world.resetRoom()
        let reloaded = UnpackingStore(loadFromDisk: false)
        reloaded.data = try JSONDecoder().decode(UnpackingSave.self, from: JSONEncoder().encode(store.data))
        let resumed = UnpackingWorld(roomID: .rainyEntryway, store: reloaded)
        XCTAssertNil(resumed.boxes.first?.peek)
        resumed.undoReset()
        XCTAssertEqual(resumed.boxes.first?.peek?.id, "rain-1")
        XCTAssertEqual(resumed.items.map(\.id), ["rain-0"])
        XCTAssertEqual(resumed.makeRoomSave().staged?.map(\.itemID), ["rain-0"])
    }

    func testOneCoalescedPullCanOpenClosedCartonAndSeatThatSamePiece() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .rainyEntryway, store: store)
        let box = try XCTUnwrap(world.boxes.first)
        let grip = CGPoint(x: box.spec.rect.midX, y: box.spec.rect.minY + 12)
        world.touchDown(grip)
        XCTAssertEqual(box.peek?.id, "rain-0")
        let template = UnpackingItemState(spec: try XCTUnwrap(box.peek))
        let aim = CGPoint(x: 435, y: 700)
        let carryAtGrip = world.carriedPoint(for: template, finger: grip)
        let release = world.finger(toHold: template, at: CGPoint(
            x: aim.x - grip.x + carryAtGrip.x, y: aim.y - grip.y + carryAtGrip.y
        ))
        world.touchUp(release)
        let piece = try XCTUnwrap(world.items.first)
        XCTAssertEqual(piece.id, "rain-0")
        XCTAssertEqual(piece.surfaceID, "rain-boot-tray")
        XCTAssertEqual(box.peek?.id, "rain-1")
        XCTAssertEqual(store.roomSave(for: .rainyEntryway)?.placed.map(\.itemID), ["rain-0"])
    }
    func testRainyEntrywayDedicatedSeatsAndOrdinaryFloorStayForgiving() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .rainyEntryway, store: store)
        let box = try XCTUnwrap(world.boxes.first)
        world.tapBox(box.id)
        let boots = try XCTUnwrap(world.tapBox(box.id))
        let umbrella = try XCTUnwrap(world.tapBox(box.id))
        world.simulate(seconds: 0.5)
        XCTAssertEqual(boots.kind, .rainBoots)
        XCTAssertEqual(umbrella.kind, .rainUmbrella)

        let bootAim = CGPoint(x: 435, y: 700)
        let standAim = CGPoint(x: 697, y: 690)
        XCTAssertEqual(world.bestSurface(for: boots, at: bootAim)?.id, "rain-boot-tray")
        XCTAssertEqual(world.bestSurface(for: umbrella, at: standAim)?.id, "rain-umbrella-stand")
        XCTAssertEqual(world.bestSurface(for: umbrella, at: bootAim)?.id, "rain-floor")
        XCTAssertEqual(world.bestSurface(for: boots, at: CGPoint(x: 800, y: 380)), nil)
        XCTAssertTrue(world.dropItem(boots.id, at: bootAim))
        XCTAssertTrue(world.dropItem(umbrella.id, at: standAim))
        XCTAssertEqual(boots.pos, CGPoint(x: 435, y: 678.5))
        XCTAssertEqual(umbrella.pos, CGPoint(x: 697, y: 662))

        world.resetRoom()
        let reloaded = UnpackingStore(loadFromDisk: false)
        reloaded.data = try JSONDecoder().decode(UnpackingSave.self, from: JSONEncoder().encode(store.data))
        let resumed = UnpackingWorld(roomID: .rainyEntryway, store: reloaded)
        XCTAssertTrue(resumed.items.isEmpty)
        resumed.undoReset()
        XCTAssertEqual(Set(resumed.items.compactMap(\.surfaceID)), ["rain-boot-tray", "rain-umbrella-stand"])
        XCTAssertEqual(resumed.items.first(where: { $0.id == "rain-1" })?.pos, CGPoint(x: 697, y: 662))
    }

    func testReadingNookSeatsCushionOnWindowBenchAndKeepsEarlierRoomIntact() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let original = UnpackingWorld(roomID: .bedroom, store: store)
        let originalBox = try XCTUnwrap(original.boxes.first)
        original.tapBox(originalBox.id)
        let earlier = try XCTUnwrap(original.tapBox(originalBox.id))
        let before = try XCTUnwrap(store.roomSave(for: .bedroom)?.staged)
        XCTAssertEqual(before.map(\.itemID), [earlier.id])
        let nook = UnpackingWorld(roomID: .readingNook, store: store)
        let box = try XCTUnwrap(nook.boxes.first)
        nook.tapBox(box.id)
        _ = nook.tapBox(box.id)
        let cushion = try XCTUnwrap(nook.tapBox(box.id))
        nook.simulate(seconds: 0.5)
        XCTAssertTrue(nook.dropItem(cushion.id, at: CGPoint(x: 724, y: 510)))
        XCTAssertEqual(cushion.surfaceID, "read-window-seat")
        XCTAssertEqual(cushion.pos, CGPoint(x: 724, y: 501.5))
        XCTAssertEqual(store.roomSave(for: .bedroom)?.staged?.map(\.itemID), before.map(\.itemID))
    }

    func testCoalescedFinalContactMovesPlacedItemInsteadOfTriggeringTap() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .koreanKitchen, store: store)
        let box = try XCTUnwrap(world.boxes.first)
        world.tapBox(box.id)
        let item = try XCTUnwrap(world.tapBox(box.id))
        world.simulate(seconds: 0.5)
        let counter = try XCTUnwrap(world.room.surface(id: "kit-counter"))
        let first = CGPoint(x: counter.rect.midX - 85, y: counter.rect.midY)
        XCTAssertTrue(world.dropItem(item.id, at: first))
        let start = item.pos
        world.touchDown(start)
        world.touchUp(CGPoint(x: start.x + 140, y: start.y))
        XCTAssertEqual(item.interactTimer, 0, "A move must not also play the item's tap interaction")
        XCTAssertEqual(item.phase, .settling)
        let saved = try XCTUnwrap(store.roomSave(for: .koreanKitchen)?.placed.first)
        XCTAssertEqual(saved.surfaceID, counter.id)
        XCTAssertEqual(saved.x, start.x + 140, accuracy: 1)
        world.simulate(seconds: 0.6)
        XCTAssertEqual(item.phase, .placed)
        XCTAssertEqual(item.pos.x, saved.x, accuracy: 1)
    }
    func testCoalescedFirstContactStillGrabsTheOriginalPiece() throws {
        let world = UnpackingWorld(roomID: .bedroom, store: UnpackingStore(loadFromDisk: false))
        let box = try XCTUnwrap(world.boxes.first)
        world.tapBox(box.id)
        let item = try XCTUnwrap(world.tapBox(box.id))
        world.simulate(seconds: 0.5)
        let start = item.pos
        let latest = CGPoint(x: start.x, y: start.y - 120)
        world.beginContact(at: start, latest: latest)
        XCTAssertEqual(item.phase, .held)
        XCTAssertLessThan(item.pos.y, start.y - 60)
        world.cancelTouch()
        XCTAssertEqual(item.phase, .staged)
        XCTAssertEqual(world.makeRoomSave().staged?.map(\.itemID), [item.id])
    }

    func testInterruptedPopAndRejectedDropRetainExactlyOneStagedPiece() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .koreanKitchen, store: store)
        let box = try XCTUnwrap(world.boxes.first)
        world.tapBox(box.id)
        let item = try XCTUnwrap(world.tapBox(box.id))
        XCTAssertEqual(store.roomSave(for: .koreanKitchen)?.staged?.map(\.itemID), [item.id])
        world.simulate(seconds: 0.5)
        let wall = try XCTUnwrap(world.room.surface(id: "kit-wall"))
        XCTAssertFalse(world.dropItem(item.id, at: CGPoint(x: wall.rect.midX, y: wall.rect.midY)))
        XCTAssertEqual(world.makeRoomSave().staged?.map(\.itemID), [item.id])

        let resumedStore = UnpackingStore(loadFromDisk: false)
        resumedStore.data = try JSONDecoder().decode(UnpackingSave.self, from: JSONEncoder().encode(store.data))
        let resumed = UnpackingWorld(roomID: .koreanKitchen, store: resumedStore)
        let allocated = try XCTUnwrap(resumed.items.first)
        XCTAssertEqual(allocated.id, item.id)
        XCTAssertEqual(allocated.phase, .staged)
        XCTAssertEqual(allocated.pos, item.homeStagedPos)
        XCTAssertFalse(resumed.boxes.flatMap(\.remaining).contains { $0.id == item.id })
    }

    func testColdUndoExchangesStagedPiecesBetweenLayouts() throws {
        let store = UnpackingStore(loadFromDisk: false)
        let world = UnpackingWorld(roomID: .bedroom, store: store)
        let first = try XCTUnwrap(world.boxes.first)
        world.tapBox(first.id)
        let a = try XCTUnwrap(world.tapBox(first.id))
        world.resetRoom()
        let last = try XCTUnwrap(world.boxes.last)
        world.tapBox(last.id)
        let b = try XCTUnwrap(world.tapBox(last.id))
        XCTAssertNotEqual(a.id, b.id)
        let reopened = UnpackingStore(loadFromDisk: false)
        reopened.data = try JSONDecoder().decode(UnpackingSave.self, from: JSONEncoder().encode(store.data))
        let resumed = UnpackingWorld(roomID: .bedroom, store: reopened)
        XCTAssertEqual(resumed.items.map(\.id), [b.id])
        resumed.undoReset()
        XCTAssertEqual(resumed.items.map(\.id), [a.id])
        resumed.undoReset()
        XCTAssertEqual(resumed.items.map(\.id), [b.id])
    }

    func testOldSaveWithoutStagedFieldAndDuplicateValidation() throws {
        let legacy = Data(#"{"rooms":{"bedroom":{"completed":false,"placed":[],"openedBoxes":[]}}}"#.utf8)
        XCTAssertNil(try JSONDecoder().decode(UnpackingSave.self, from: legacy).rooms["bedroom"]?.staged)
        let invalid = Data(#"{"rooms":{"bedroom":{"completed":false,"placed":[],"openedBoxes":[],"staged":[{"itemID":"a","x":10,"y":10,"z":1},{"itemID":"a","x":10,"y":10,"z":2}]}}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(UnpackingSave.self, from: invalid))
    }

    func testSlippersNudgePastBoxEdgeButDoNotSeatThroughTheBox() throws {
        let world = UnpackingWorld(roomID: .bedroom, store: UnpackingStore(loadFromDisk: false))
        let source = try XCTUnwrap(world.boxes.first)
        let obstruction = try XCTUnwrap(world.boxes.dropFirst().first)
        world.tapBox(source.id)
        var slippers: UnpackingItemState?
        while !source.remaining.isEmpty {
            guard let item = world.tapBox(source.id) else { break }
            if item.kind == .slippers { slippers = item; break }
        }
        let pair = try XCTUnwrap(slippers)
        let floor = try XCTUnwrap(world.room.surface(id: "bed-floor"))
        let box = obstruction.spec.rect
        let nearEdge = CGPoint(x: box.maxX + pair.size.width / 2 - 8, y: floor.rect.midY)
        XCTAssertNil(world.bestSurface(for: pair, at: CGPoint(x: box.midX, y: nearEdge.y)))
        XCTAssertEqual(world.bestSurface(for: pair, at: nearEdge)?.id, floor.id)
        let target = world.resolvedPoint(for: pair, on: floor, near: nearEdge)
        XCTAssertTrue(world.dropItem(pair.id, at: nearEdge))
        XCTAssertEqual(pair.pos, target)
        XCTAssertEqual(pair.pos.x, box.maxX + pair.size.width / 2 + 1, accuracy: 0.01)
        XCTAssertEqual(pair.pos.y + pair.size.height / 2, floor.restY, accuracy: 0.01)
    }
}
