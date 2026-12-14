import Foundation
import XCTest
@testable import Glimmie

final class UnpackingDurabilityTests: XCTestCase {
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
