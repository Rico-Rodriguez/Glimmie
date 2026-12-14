import Foundation
import XCTest
@testable import Glimmie

final class BubbleGardenStoreTests: XCTestCase {
    func testDistinctScenesAndFiniteStablePlacementAcrossColdResume() throws {
        let id = UUID()
        let store = BubbleGardenStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.discover(scene: .pond, kind: .ladybug, variant: 2, x: 0.25, y: 0.72, id: id))
        XCTAssertFalse(store.discover(scene: .pond, kind: .daisy, x: 0.1, y: 0.1, id: id))
        XCTAssertFalse(store.discover(scene: .pond, kind: .daisy, x: .infinity, y: 0.1))
        XCTAssertFalse(store.discover(scene: .meadow, kind: .bunny, variant: 3, x: 0.3, y: 0.7))
        XCTAssertTrue(store.discover(scene: .meadow, kind: .daisy, x: 0.4, y: 0.65))
        let loaded = try JSONDecoder().decode(BubbleGardenBoard.self, from: JSONEncoder().encode(store.board))
        let reopened = BubbleGardenStore(read: .saved(loaded), write: { _ in true })
        let critter = try XCTUnwrap(reopened.board.creations(for: .pond).first)
        XCTAssertEqual(critter.id, id)
        XCTAssertEqual(critter.artID, "ladybug")
        XCTAssertEqual(critter.variant, 2)
        XCTAssertEqual(critter.x, 0.25)
        XCTAssertEqual(critter.y, 0.72)
        XCTAssertEqual(reopened.board.creations(for: .meadow).first?.artID, "daisy")
        XCTAssertTrue(reopened.board.creations(for: .twilight).isEmpty)
        XCTAssertTrue(reopened.undo(scene: .pond))
        XCTAssertTrue(reopened.board.creations(for: .pond).isEmpty)
        XCTAssertEqual(reopened.board.creations(for: .meadow).count, 1)
    }

    func testBoundedBoardNeverEvictsAndRefillCanSwapPreservedGarden() throws {
        let room = BubbleGardenStore(read: .missing, write: { _ in true })
        for _ in 0..<BubbleGardenPlot.capacity {
            XCTAssertTrue(room.discover(scene: .meadow, kind: .tulip, x: 0.3, y: 0.6))
        }
        let full = room.board.creations(for: .meadow)
        XCTAssertFalse(room.discover(scene: .meadow, kind: .bunny, x: 0.5, y: 0.6))
        XCTAssertEqual(room.board.creations(for: .meadow), full)
        XCTAssertTrue(room.refill(scene: .meadow))
        XCTAssertTrue(room.discover(scene: .meadow, kind: .bunny, x: 0.5, y: 0.6))
        let new = room.board.creations(for: .meadow)
        XCTAssertFalse(room.refill(scene: .meadow))
        let loaded = try JSONDecoder().decode(BubbleGardenBoard.self, from: JSONEncoder().encode(room.board))
        let reopened = BubbleGardenStore(read: .saved(loaded), write: { _ in true })
        XCTAssertTrue(reopened.restore(scene: .meadow))
        XCTAssertEqual(reopened.board.creations(for: .meadow), full)
        XCTAssertTrue(reopened.restore(scene: .meadow))
        XCTAssertEqual(reopened.board.creations(for: .meadow), new)
    }

    func testFailedCommitKeepsActiveAndParkedCreationsUnchanged() {
        var permit = true
        var saved = BubbleGardenBoard()
        let store = BubbleGardenStore(read: .missing, write: {
            guard permit else { return false }
            saved = $0
            return true
        })
        XCTAssertTrue(store.discover(scene: .twilight, kind: .butterfly, x: 0.6, y: 0.46))
        XCTAssertTrue(store.refill(scene: .twilight))
        XCTAssertTrue(store.discover(scene: .twilight, kind: .sunflower, x: 0.2, y: 0.7))
        permit = false
        XCTAssertFalse(store.restore(scene: .twilight))
        XCTAssertEqual(store.board, saved)
        XCTAssertEqual(store.status, .writeFailed)
        permit = true
        XCTAssertTrue(store.restore(scene: .twilight))
        XCTAssertEqual(store.board.creations(for: .twilight).first?.artID, "butterfly")
        XCTAssertEqual(store.status, .ready)
    }

    func testInvalidTypedSnapshotRecoversBackupAndTwoBadCopiesStayProtected() throws {
        let game = "bubble-test-\(UUID().uuidString)"
        let file = BubbleGardenStore.file
        let folder = GameStorage.folder(game)
        let primary = folder.appendingPathComponent(file)
        let backup = primary.appendingPathExtension("previous")
        defer {
            if let good = try? JSONEncoder().encode(BubbleGardenBoard()) {
                try? good.write(to: primary, options: .atomic)
                _ = GameStorage.read(BubbleGardenBoard.self, game: game, file: file)
            }
            try? FileManager.default.removeItem(at: folder)
        }
        let write: (BubbleGardenBoard) -> Bool = { GameStorage.save($0, game: game, file: file) }
        let store = BubbleGardenStore(read: .missing, write: write)
        XCTAssertTrue(store.discover(scene: .meadow, kind: .daisy, x: 0.5, y: 0.6))
        XCTAssertTrue(store.discover(scene: .meadow, kind: .bunny, x: 0.6, y: 0.7))
        let corrupt = Data(#"{"version":9,"plots":{}}"#.utf8)
        try corrupt.write(to: primary, options: .atomic)
        let recovered = BubbleGardenStore(read: GameStorage.read(BubbleGardenBoard.self, game: game, file: file), write: write)
        XCTAssertEqual(recovered.status, .recovered)
        XCTAssertEqual(recovered.board.creations(for: .meadow).map(\.artID), ["daisy"])
        XCTAssertTrue(recovered.discover(scene: .pond, kind: .tulip, x: 0.6, y: 0.7))
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: folder.path).contains { $0.hasPrefix(file + ".damaged-") })
        try corrupt.write(to: primary, options: .atomic)
        try corrupt.write(to: backup, options: .atomic)
        let protected = BubbleGardenStore(read: GameStorage.read(BubbleGardenBoard.self, game: game, file: file), write: write)
        XCTAssertFalse(protected.discover(scene: .pond, kind: .tulip, x: 0.6, y: 0.7))
        XCTAssertEqual(protected.status, .protected)
        XCTAssertEqual(try Data(contentsOf: primary), corrupt)
        XCTAssertEqual(try Data(contentsOf: backup), corrupt)
    }
}
