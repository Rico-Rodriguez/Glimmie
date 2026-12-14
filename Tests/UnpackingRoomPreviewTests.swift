import Foundation
import XCTest
@testable import Glimmie

final class UnpackingRoomPreviewTests: XCTestCase {
    func testStagedPieceAppearsAtSavedAnchorAndIsNotCountedInBox() throws {
        let room = UnpackingRooms.spec(for: .koreanKitchen)
        let box = try XCTUnwrap(room.boxes.first)
        let piece = try XCTUnwrap(box.items.first)
        let location = CGPoint(x: 220, y: 500)
        let saved = SavedUnpackingRoom(completed: false, placed: [], openedBoxes: [box.id],
                                      staged: [.init(itemID: piece.id, x: location.x, y: location.y, z: 2)])
        let preview = UnpackingRoomPreview(room: room, saved: saved)
        XCTAssertEqual(preview.staged.map(\.piece.id), [piece.id])
        XCTAssertEqual(preview.staged.first?.anchor, location)
        XCTAssertEqual(preview.remaining(in: box), box.items.count - 1)
        XCTAssertTrue(UnpackingRoomPreview(room: room, saved: nil).staged.isEmpty)
        XCTAssertEqual(UnpackingRoomPreview(room: room, saved: nil).remaining(in: box), box.items.count)
    }
}
