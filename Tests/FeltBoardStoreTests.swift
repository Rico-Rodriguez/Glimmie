import Foundation
import XCTest
@testable import Glimmie

final class FeltBoardStoreTests: XCTestCase {
    func testSceneSlotsAndZOrderKeepOnePhysicalCopy() throws {
        let store = FeltBoardStore(read: .missing, write: { _ in true })
        XCTAssertEqual(FeltBoardScene.allCases.count, 6)
        for scene in FeltBoardScene.allCases {
            XCTAssertEqual(Set(scene.pieceKeys).count, 4)
            for id in 0..<scene.pieceCount {
                XCTAssertTrue(store.place(scene: scene, pieceID: id, x: 0.25, y: 0.6))
            }
            XCTAssertFalse(store.place(scene: scene, pieceID: 4, x: 0.25, y: 0.6))
        }
        XCTAssertTrue(store.place(scene: .bakery, pieceID: 0, x: 0.7, y: 0.5))
        XCTAssertEqual(store.board.placements(on: .bakery).map(\.id), [1, 2, 3, 0])
        XCTAssertEqual(store.board.placements(on: .aquarium).map(\.id), [0, 1, 2, 3])
        XCTAssertEqual(store.placement(scene: .bakery, pieceID: 0)?.x, 0.7)
        let data = try JSONEncoder().encode(store.board)
        let decoded = try JSONDecoder().decode(FeltBoardSave.self, from: data)
        XCTAssertEqual(decoded, store.board)
    }

    func testReturnRestocksSinglePieceAndUndoRestoresItsOrderAfterRelaunch() throws {
        let store = FeltBoardStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.place(scene: .fairy, pieceID: 0, x: 0.3, y: 0.6))
        XCTAssertTrue(store.place(scene: .fairy, pieceID: 1, x: 0.4, y: 0.5))
        XCTAssertTrue(store.place(scene: .mermaid, pieceID: 0, x: 0.6, y: 0.6))
        let prior = store.board.placements(on: .fairy)
        XCTAssertTrue(store.returnToTray(scene: .fairy, pieceID: 0))
        XCTAssertNil(store.placement(scene: .fairy, pieceID: 0))
        XCTAssertFalse(store.returnToTray(scene: .fairy, pieceID: 0))
        let data = try JSONEncoder().encode(store.board)
        let saved = try JSONDecoder().decode(FeltBoardSave.self, from: data)
        let reopened = FeltBoardStore(read: .saved(saved), write: { _ in true })
        XCTAssertTrue(reopened.board.canUndo(scene: .fairy))
        XCTAssertTrue(reopened.undo(scene: .fairy))
        XCTAssertEqual(reopened.board.placements(on: .fairy), prior)
        XCTAssertFalse(reopened.undo(scene: .fairy))
        XCTAssertNotNil(reopened.placement(scene: .mermaid, pieceID: 0))
    }

    func testRejectedAndFailedWritesLeaveCommittedCompositionAndUndoIntact() {
        var accepted = FeltBoardSave()
        var writes = 0
        var permit = true
        let store = FeltBoardStore(read: .missing, write: {
            writes += 1
            guard permit else { return false }
            accepted = $0
            return true
        })
        XCTAssertTrue(store.place(scene: .princess, pieceID: 2, x: 0.55, y: 0.55))
        XCTAssertFalse(store.place(scene: .princess, pieceID: 2, x: .nan, y: 0))
        XCTAssertFalse(store.place(scene: .princess, pieceID: 2, x: 0, y: 2))
        XCTAssertEqual(writes, 1)
        permit = false
        XCTAssertFalse(store.returnToTray(scene: .princess, pieceID: 2))
        XCTAssertFalse(store.undo(scene: .princess))
        XCTAssertEqual(store.board, accepted)
        XCTAssertEqual(store.status, .writeFailed)
        permit = true
        XCTAssertTrue(store.undo(scene: .princess))
        XCTAssertNil(store.placement(scene: .princess, pieceID: 2))
        XCTAssertEqual(store.status, .ready)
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
        XCTAssertTrue(store.place(scene: .unicorn, pieceID: 2, x: 0.3, y: 0.6))
        XCTAssertTrue(store.place(scene: .unicorn, pieceID: 1, x: 0.4, y: 0.5))
        let invalid = Data(#"{"version":1,"pages":{"unicorn":{"placed":[{"pieceID":2,"x":0.5,"y":0.5},{"pieceID":2,"x":0.5,"y":0.5}]}}}"#.utf8)
        try invalid.write(to: primary, options: .atomic)
        let recovered = FeltBoardStore(read: GameStorage.read(FeltBoardSave.self, game: game, file: file), write: write)
        XCTAssertEqual(recovered.status, .recovered)
        XCTAssertEqual(recovered.board.placements(on: .unicorn).map(\.id), [2])
        XCTAssertTrue(recovered.place(scene: .unicorn, pieceID: 0, x: 0.6, y: 0.7))
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        let archive = file + ".damaged-"
        XCTAssertTrue(files.contains { $0.hasPrefix(archive) })
        try invalid.write(to: primary, options: .atomic)
        try invalid.write(to: backup, options: .atomic)
        let protected = FeltBoardStore(read: GameStorage.read(FeltBoardSave.self, game: game, file: file), write: write)
        XCTAssertEqual(protected.status, .protected)
        XCTAssertFalse(protected.place(scene: .unicorn, pieceID: 3, x: 0.4, y: 0.6))
        XCTAssertEqual(try Data(contentsOf: primary), invalid)
        XCTAssertEqual(try Data(contentsOf: backup), invalid)
    }
}
