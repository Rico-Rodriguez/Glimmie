import Foundation
import XCTest
@testable import Glimmie

final class PuffyMannequinSnapTests: XCTestCase {
    func testExactCentersAndMatchedVariantsOnBothPrincessBoards() throws {
        let expected: [(Double, Double, Double)] = [
            (580, 548, 0.40), (580, 201, 0.18), (580, 309, 0.36),
            (580, 708, 0.20), (745, 469, 0.26), (580, 411, 0.14)
        ]
        for board in ["sun-court", "moon-court"] {
            for id in 0..<12 {
                let (x, y, side) = expected[id / 2]
                let anchor = try XCTUnwrap(PuffyMannequinSnap.anchor(
                    stickerID: id, boardID: board, x: (x + 56) / 1200, y: (y - 35) / 900
                ))
                XCTAssertEqual(anchor.x, x / 1200)
                XCTAssertEqual(anchor.y, y / 900)
                XCTAssertEqual(anchor.side, side)
                XCTAssertEqual(PuffyMannequinSnap.target(stickerID: id, boardID: board), anchor)
            }
        }
    }

    func testResolvedPlacementPersistsAndUndoDoesNotMixPrincessBoards() throws {
        let sun = try XCTUnwrap(PuffyStickerPage(rawValue: "sun-court"))
        let moon = try XCTUnwrap(PuffyStickerPage(rawValue: "moon-court"))
        let game = "puffy-mannequin-test-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(at: GameStorage.folder(game)) }
        let file = PuffyStickerStore.file
        func reopen() -> PuffyStickerStore {
            PuffyStickerStore(read: GameStorage.read(PuffyStickerBoard.self, game: game, file: file),
                              write: { GameStorage.save($0, game: game, file: file) })
        }

        let store = reopen()
        let snapped = try XCTUnwrap(PuffyMannequinSnap.anchor(
            stickerID: 2, boardID: sun.rawValue, x: 0.53, y: 0.24
        ))
        XCTAssertTrue(store.place(page: .princess, stickerID: 2, x: 0.25, y: 0.44))
        XCTAssertTrue(store.place(page: sun, stickerID: 2, x: 0.3, y: 0.7, scale: 1.15, rotation: 12))
        XCTAssertTrue(store.place(page: sun, stickerID: 2, x: snapped.x, y: snapped.y, scale: 1.15, rotation: 12))
        XCTAssertTrue(store.place(page: moon, stickerID: 2, x: 0.7, y: 0.68))
        let seated = try XCTUnwrap(reopen().placement(page: sun, stickerID: 2))
        XCTAssertEqual(seated.x, snapped.x)
        XCTAssertEqual(seated.y, snapped.y)
        XCTAssertEqual(seated.scale, 1.15)
        XCTAssertEqual(seated.rotation, 12)
        XCTAssertTrue(store.undo(on: sun))
        let afterUndo = reopen()
        XCTAssertEqual(afterUndo.placement(page: sun, stickerID: 2)?.x, 0.3)
        XCTAssertEqual(afterUndo.placement(page: moon, stickerID: 2)?.x, 0.7)
        XCTAssertEqual(afterUndo.placement(page: .princess, stickerID: 2)?.x, 0.25)
    }

    func testRejectsWrongBodyPartFarEdgeLegacyUnknownAndNonFiniteDrops() {
        XCTAssertNil(PuffyMannequinSnap.anchor(stickerID: 2, boardID: "sun-court", x: 580 / 1200, y: 548 / 900))
        XCTAssertNil(PuffyMannequinSnap.anchor(stickerID: 10, boardID: "sun-court", x: 670 / 1200, y: 470 / 900))
        XCTAssertNil(PuffyMannequinSnap.anchor(stickerID: 2, boardID: "princess", x: 580 / 1200, y: 201 / 900))
        XCTAssertNil(PuffyMannequinSnap.anchor(stickerID: 12, boardID: "sun-court", x: 580 / 1200, y: 201 / 900))
        XCTAssertNil(PuffyMannequinSnap.anchor(stickerID: 0, boardID: "moon-court", x: .nan, y: 0.6))
        XCTAssertNil(PuffyMannequinSnap.anchor(stickerID: 0, boardID: "moon-court", x: 1.1, y: 0.6))
    }
}
