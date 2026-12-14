import Foundation
import XCTest
@testable import Glimmie

final class PuffyStickerStoreTests: XCTestCase {
    func testOnePhysicalStickerPerSlotAndStablePaintOrderAcrossRelaunch() throws {
        var saved = PuffyStickerBoard()
        let store = PuffyStickerStore(read: .missing, write: { saved = $0; return true })
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.2, y: 0.3))
        XCTAssertTrue(store.place(page: .forest, stickerID: 2, x: 0.4, y: 0.6))
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.5, y: 0.7, scale: 1.2, rotation: -30))
        XCTAssertTrue(store.place(page: .princess, stickerID: 1, x: 0.3, y: 0.4))
        let bytes = try JSONEncoder().encode(saved)
        let restored = try JSONDecoder().decode(PuffyStickerBoard.self, from: bytes)
        XCTAssertEqual(restored.placements(on: .forest).map(\.id), [2, 1])
        let relaunch = PuffyStickerStore(read: .saved(restored), write: { _ in true })
        let piece = try XCTUnwrap(relaunch.placement(page: .forest, stickerID: 1))
        XCTAssertEqual(piece.scale, 1.2)
        XCTAssertEqual(piece.rotation, -30)
        XCTAssertTrue(relaunch.returnToSheet(page: .forest, stickerID: 1))
        XCTAssertNil(relaunch.placement(page: .forest, stickerID: 1))
        XCTAssertNotNil(relaunch.placement(page: .princess, stickerID: 1))
        XCTAssertFalse(relaunch.returnToSheet(page: .forest, stickerID: 1))
    }

    func testInvalidEditOrFailedWritePreservesLastSettledState() throws {
        let start = PuffyStickerStore(read: .missing, write: { _ in true })
        XCTAssertTrue(start.place(page: .salon, stickerID: 0, x: 0.3, y: 0.4))
        var writes = 0
        var commitWorks = false
        let store = PuffyStickerStore(read: .saved(start.board), write: { _ in writes += 1; return commitWorks })
        XCTAssertFalse(store.place(page: .salon, stickerID: 8, x: 0.4, y: 0.4))
        XCTAssertFalse(store.place(page: .salon, stickerID: 0, x: .nan, y: 0.4))
        XCTAssertFalse(store.place(page: .salon, stickerID: 0, x: 0.4, y: 1.1))
        XCTAssertEqual(writes, 0)
        XCTAssertFalse(store.returnToSheet(page: .salon, stickerID: 0))
        XCTAssertEqual(store.status, .writeFailed)
        XCTAssertEqual(store.board, start.board)
        commitWorks = true
        XCTAssertTrue(store.returnToSheet(page: .salon, stickerID: 0))
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(writes, 2)
    }

    func testInvalidTypedSaveRecoversBackupAndProtectsTwoBadCopies() throws {
        let game = "puffy-test-\(UUID().uuidString)"
        let folder = GameStorage.folder(game)
        defer { try? FileManager.default.removeItem(at: folder) }
        let filename = "board.json"
        let primary = folder.appendingPathComponent(filename)
        let backup = primary.appendingPathExtension("previous")
        let store = PuffyStickerStore(read: .missing, write: { GameStorage.save($0, game: game, file: filename) })
        XCTAssertTrue(store.place(page: .forest, stickerID: 0, x: 0.2, y: 0.3))
        XCTAssertTrue(store.place(page: .princess, stickerID: 0, x: 0.4, y: 0.5))
        let invalid = Data("""
        {"version":1,"pages":{"forest":[{"stickerID":0,"x":0.2,"y":0.3,"scale":1,"rotation":0},{"stickerID":0,"x":0.2,"y":0.3,"scale":1,"rotation":0}]}}
        """.utf8)
        try invalid.write(to: primary, options: .atomic)
        let recovered = PuffyStickerStore(read: GameStorage.read(PuffyStickerBoard.self, game: game, file: filename),
                                          write: { GameStorage.save($0, game: game, file: filename) })
        XCTAssertEqual(recovered.status, .recovered)
        XCTAssertNotNil(recovered.placement(page: .forest, stickerID: 0))
        XCTAssertNil(recovered.placement(page: .princess, stickerID: 0))
        XCTAssertTrue(recovered.place(page: .salon, stickerID: 0, x: 0.4, y: 0.5))
        let archived = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        XCTAssertTrue(archived.contains { $0.lastPathComponent.hasPrefix("board.json.damaged-") })
        try invalid.write(to: primary, options: .atomic)
        try invalid.write(to: backup, options: .atomic)
        let protected = PuffyStickerStore(read: GameStorage.read(PuffyStickerBoard.self, game: game, file: filename),
                                          write: { _ in XCTFail("Must not overwrite protected copy"); return true })
        XCTAssertEqual(protected.status, .protected)
        XCTAssertFalse(protected.place(page: .forest, stickerID: 0, x: 0.2, y: 0.3))
        XCTAssertEqual(try Data(contentsOf: primary), invalid)
        XCTAssertEqual(try Data(contentsOf: backup), invalid)
    }
}
