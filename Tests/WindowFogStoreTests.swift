import Foundation
import XCTest
@testable import Glimmie

final class WindowFogStoreTests: XCTestCase {
    func testAssistPicksAnUnclearedCellIncludingTheLastCorner() {
        let first = 3 * WindowFogMask.columns + 3
        XCTAssertEqual(WindowFogMask.nextPatch(excluding: []), first)
        XCTAssertEqual(WindowFogMask.nextPatch(excluding: [first]), first + 5)
        var full = Set(0..<WindowFogMask.count)
        XCTAssertNil(WindowFogMask.nextPatch(excluding: full))
        full.remove(0)
        XCTAssertEqual(WindowFogMask.nextPatch(excluding: full), 0)
    }

    func testConnectedWipeNeverBridgesSeparateTaps() {
        let a = WindowFogPoint(x: 0.04, y: 0.5)
        let b = WindowFogPoint(x: 0.9, y: 0.5)
        let line = WindowFogMask.cells(for: [a, b])
        XCTAssertEqual(line, WindowFogMask.cells(for: [b, a]))
        for col in 4...85 {
            XCTAssertTrue(line.contains(36 * WindowFogMask.columns + col))
        }
        let taps = WindowFogMask.cells(for: [a]).union(WindowFogMask.cells(for: [b]))
        XCTAssertFalse(taps.contains(36 * WindowFogMask.columns + 48))
        XCTAssertTrue(WindowFogMask.cells(for: [.init(x: .nan, y: 0)]).isEmpty)
    }

    func testReFogAndRestoreKeepBothCreationsAcrossColdLaunch() throws {
        let store = WindowFogStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.wipe(scene: .seaside, cells: [500]))
        XCTAssertTrue(store.wipe(scene: .garden, cells: [10, 20]))
        XCTAssertTrue(store.refog(scene: .garden))
        XCTAssertTrue(store.wipe(scene: .garden, cells: [11, 22]))
        XCTAssertFalse(store.refog(scene: .garden))
        let reopened = try JSONDecoder().decode(WindowFogBoard.self, from: JSONEncoder().encode(store.board))
        let room = WindowFogStore(read: .saved(reopened), write: { _ in true })
        XCTAssertTrue(room.restore(scene: .garden))
        XCTAssertEqual(room.board.canvas(for: .garden).revealed, [10, 20])
        XCTAssertTrue(room.restore(scene: .garden))
        XCTAssertEqual(room.board.canvas(for: .garden).revealed, [11, 22])
        XCTAssertEqual(room.board.canvas(for: .seaside).revealed, [500])
    }

    func testUndoOnlyRemovesNewCellsAndFailedWritesDoNotPublish() throws {
        var permit = true
        var accepted = WindowFogBoard()
        let store = WindowFogStore(read: .missing, write: {
            guard permit else { return false }
            accepted = $0
            return true
        })
        XCTAssertTrue(store.wipe(scene: .lantern, cells: [1, 2]))
        XCTAssertTrue(store.wipe(scene: .lantern, cells: [2, 3]))
        permit = false
        XCTAssertFalse(store.undo(scene: .lantern))
        XCTAssertEqual(store.status, .writeFailed)
        XCTAssertEqual(store.board, accepted)
        permit = true
        XCTAssertTrue(store.undo(scene: .lantern))
        XCTAssertEqual(store.board.canvas(for: .lantern).revealed, [1, 2])
        XCTAssertFalse(store.undo(scene: .lantern))
        XCTAssertFalse(store.wipe(scene: .lantern, cells: [-1]))
    }

    func testCorruptPrimaryRecoversAndProtectsTwoBadCopies() throws {
        let game = "fog-test-\(UUID().uuidString)"
        let folder = GameStorage.folder(game)
        let file = WindowFogStore.file
        let primary = folder.appendingPathComponent(file)
        let backup = primary.appendingPathExtension("previous")
        defer {
            if let good = try? JSONEncoder().encode(WindowFogBoard()) {
                try? good.write(to: primary, options: .atomic)
                _ = GameStorage.read(WindowFogBoard.self, game: game, file: file)
            }
            try? FileManager.default.removeItem(at: folder)
        }
        let store = WindowFogStore(read: .missing, write: { GameStorage.save($0, game: game, file: file) })
        XCTAssertTrue(store.wipe(scene: .garden, cells: [1]))
        XCTAssertTrue(store.wipe(scene: .garden, cells: [2]))
        let invalid = Data(#"{"version":1,"scenes":{"garden":{"revealed":[99999]}}}"#.utf8)
        try invalid.write(to: primary, options: .atomic)
        let recovered = WindowFogStore(read: GameStorage.read(WindowFogBoard.self, game: game, file: file),
                                       write: { GameStorage.save($0, game: game, file: file) })
        XCTAssertEqual(recovered.status, .recovered)
        XCTAssertEqual(recovered.board.canvas(for: .garden).revealed, [1])
        XCTAssertTrue(recovered.wipe(scene: .garden, cells: [9]))
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: folder.path).contains { $0.hasPrefix(file + ".damaged-") })
        try invalid.write(to: primary, options: .atomic)
        try invalid.write(to: backup, options: .atomic)
        let protected = WindowFogStore(read: GameStorage.read(WindowFogBoard.self, game: game, file: file),
                                       write: { _ in XCTFail("Must not replace damaged save"); return true })
        XCTAssertEqual(protected.status, .protected)
        XCTAssertFalse(protected.wipe(scene: .garden, cells: [42]))
        XCTAssertEqual(try Data(contentsOf: primary), invalid)
        XCTAssertEqual(try Data(contentsOf: backup), invalid)
    }
}
