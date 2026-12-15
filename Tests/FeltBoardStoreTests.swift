import Foundation
import XCTest
@testable import Glimmie

final class FeltBoardStoreTests: XCTestCase {
    func testReusableCutoutCreatesIndependentInstancesAndZOrder() throws {
        let store = FeltBoardStore(read: .missing, write: { _ in true })
        XCTAssertEqual(FeltBoardScene.allCases.count, 6)
        for scene in FeltBoardScene.allCases {
            XCTAssertEqual(scene.pieceKeys.count, 8)
            XCTAssertEqual(Set(scene.pieceKeys).count, 8)
            let a = try XCTUnwrap(store.add(scene: scene, materialID: 0, x: 0.25, y: 0.6))
            let b = try XCTUnwrap(store.add(scene: scene, materialID: 5, x: 0.45, y: 0.5))
            XCTAssertNotEqual(a, b)
            XCTAssertTrue(store.move(scene: scene, pieceID: a, x: 0.7, y: 0.5))
            XCTAssertEqual(store.board.placements(on: scene).map(\.id), [b, a])
            XCTAssertEqual(store.board.placements(on: scene).map(\.materialID), [5, 0])
            XCTAssertEqual(store.placement(scene: scene, pieceID: b)?.x, 0.45)
        }
        XCTAssertEqual(try JSONDecoder().decode(FeltBoardSave.self, from: JSONEncoder().encode(store.board)), store.board)
    }

    func testLegacyPlacementAndUndoSurviveMigrationWithoutIDReuse() throws {
        let v1 = Data(#"{"version":1,"pages":{"fairy":{"placed":[{"pieceID":2,"x":0.3,"y":0.6}],"previous":[{"pieceID":2,"x":0.2,"y":0.6}]}}}"#.utf8)
        let decoded = try JSONDecoder().decode(FeltBoardSave.self, from: v1)
        let store = FeltBoardStore(read: .saved(decoded), write: { _ in true })
        XCTAssertEqual(store.placement(scene: .fairy, pieceID: 2)?.materialID, 2)
        XCTAssertEqual(store.placement(scene: .fairy, pieceID: 2)?.x, 0.3)
        XCTAssertTrue(store.undo(scene: .fairy))
        XCTAssertEqual(store.placement(scene: .fairy, pieceID: 2)?.x, 0.2)
        let id = try XCTUnwrap(store.add(scene: .fairy, materialID: 2, x: 0.77, y: 0.8))
        XCTAssertTrue(store.undo(scene: .fairy))
        let reopened = FeltBoardStore(read: .saved(try JSONDecoder().decode(FeltBoardSave.self, from: JSONEncoder().encode(store.board))), write: { _ in true })
        let nextID = try XCTUnwrap(reopened.add(scene: .fairy, materialID: 2, x: 0.7, y: 0.65))
        XCTAssertGreaterThan(nextID, id)
        XCTAssertFalse(reopened.move(scene: .fairy, pieceID: id, x: 0.6, y: 0.6))
        XCTAssertEqual(reopened.placement(scene: .fairy, pieceID: 2)?.x, 0.2)
    }

    func testV2FourPieceCatalogSaveMigratesCleanlyWithoutCollision() throws {
        // Older v2 saves could have nextID == 5 (under the old 4-piece catalog).
        let oldV2 = Data(#"{"version":2,"pages":{"princess":{"nextID":5,"placed":[{"pieceID":4,"material":2,"x":0.4,"y":0.7}]}}}"#.utf8)
        let decoded = try JSONDecoder().decode(FeltBoardSave.self, from: oldV2)
        let store = FeltBoardStore(read: .saved(decoded), write: { _ in true })
        XCTAssertEqual(store.placement(scene: .princess, pieceID: 4)?.materialID, 2)
        let newID = try XCTUnwrap(store.add(scene: .princess, materialID: 6, x: 0.55, y: 0.75))
        XCTAssertGreaterThanOrEqual(newID, 5)
        XCTAssertEqual(store.board.placements(on: .princess).count, 2)
    }

    func testRemoveMultiUndoAndSmoothPreservesUndo() throws {
        let store = FeltBoardStore(read: .missing, write: { _ in true })
        let a = try XCTUnwrap(store.add(scene: .unicorn, materialID: 0, x: 0.3, y: 0.6, tilt: -2.0, smoothness: 0.58))
        let b = try XCTUnwrap(store.add(scene: .unicorn, materialID: 4, x: 0.6, y: 0.4, tilt: 3.0, smoothness: 0.58))

        XCTAssertTrue(store.smooth(scene: .unicorn, pieceID: a, adhesion: 1.0))
        XCTAssertEqual(store.placement(scene: .unicorn, pieceID: a)?.adhesion ?? 0, 1.0, accuracy: 0.001)
        XCTAssertTrue(store.board.canUndo(scene: .unicorn))

        XCTAssertTrue(store.remove(scene: .unicorn, pieceID: b))
        XCTAssertNil(store.placement(scene: .unicorn, pieceID: b))

        // Undo remove restores b; subsequent undos unwind b then a
        XCTAssertTrue(store.undo(scene: .unicorn))
        XCTAssertNotNil(store.placement(scene: .unicorn, pieceID: b))
        XCTAssertTrue(store.undo(scene: .unicorn))
        XCTAssertNil(store.placement(scene: .unicorn, pieceID: b))
        XCTAssertTrue(store.undo(scene: .unicorn))
        XCTAssertTrue(store.board.placements(on: .unicorn).isEmpty)
    }

    func testFullBoardAndFailedWritesDoNotEvictOrConsumeUndo() {
        var permit = true
        var saved = FeltBoardSave()
        let store = FeltBoardStore(read: .missing, write: {
            guard permit else { return false }
            saved = $0
            return true
        })
        for _ in 0..<FeltBoardSave.capacity {
            XCTAssertNotNil(store.add(scene: .bakery, materialID: 1, x: 0.6, y: 0.5))
        }
        XCTAssertFalse(store.board.hasRoom(on: .bakery))
        XCTAssertNil(store.add(scene: .bakery, materialID: 1, x: 0.3, y: 0.5))
        XCTAssertNil(store.add(scene: .aquarium, materialID: 1, x: .nan, y: 0.5))
        permit = false
        XCTAssertFalse(store.undo(scene: .bakery))
        XCTAssertEqual(saved, store.board)
        XCTAssertEqual(store.status, .writeFailed)
        permit = true
        XCTAssertTrue(store.undo(scene: .bakery))
        XCTAssertEqual(store.board.placements(on: .bakery).count, FeltBoardSave.capacity - 1)
    }

    func testCorruptPrimaryFallsBackAndDoesNotOverwriteTwoDamagedCopies() throws {
        let game = "felt-test-\(UUID().uuidString)"
        let file = FeltBoardStore.file
        let folder = GameStorage.folder(game)
        let primary = folder.appendingPathComponent(file)
        let backup = primary.appendingPathExtension("previous")
        defer {
            if let bytes = try? JSONEncoder().encode(FeltBoardSave()) {
                try? bytes.write(to: primary, options: .atomic)
                _ = GameStorage.read(FeltBoardSave.self, game: game, file: file)
            }
            try? FileManager.default.removeItem(at: folder)
        }
        let write: (FeltBoardSave) -> Bool = { GameStorage.save($0, game: game, file: file) }
        let store = FeltBoardStore(read: .missing, write: write)
        XCTAssertNotNil(store.add(scene: .unicorn, materialID: 2, x: 0.3, y: 0.6))
        XCTAssertNotNil(store.add(scene: .unicorn, materialID: 1, x: 0.4, y: 0.5))
        let invalid = Data(#"{"version":1,"pages":{"unicorn":{"placed":[{"pieceID":2,"x":0.5,"y":0.5},{"pieceID":2,"x":0.5,"y":0.5}]}}}"#.utf8)
        try invalid.write(to: primary, options: .atomic)
        let recovered = FeltBoardStore(read: GameStorage.read(FeltBoardSave.self, game: game, file: file), write: write)
        XCTAssertEqual(recovered.status, .recovered)
        XCTAssertEqual(recovered.board.placements(on: .unicorn).map(\.materialID), [2])
        XCTAssertNotNil(recovered.add(scene: .unicorn, materialID: 0, x: 0.6, y: 0.7))
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        let archive = file + ".damaged-"
        XCTAssertTrue(files.contains { $0.hasPrefix(archive) })
        try invalid.write(to: primary, options: .atomic)
        try invalid.write(to: backup, options: .atomic)
        let protected = FeltBoardStore(read: GameStorage.read(FeltBoardSave.self, game: game, file: file), write: write)
        XCTAssertEqual(protected.status, .protected)
        XCTAssertNil(protected.add(scene: .unicorn, materialID: 3, x: 0.4, y: 0.6))
        XCTAssertEqual(try Data(contentsOf: primary), invalid)
        XCTAssertEqual(try Data(contentsOf: backup), invalid)
    }
}
