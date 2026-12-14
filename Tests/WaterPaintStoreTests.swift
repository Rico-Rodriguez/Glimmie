import Foundation
import XCTest
@testable import Glimmie

final class WaterPaintStoreTests: XCTestCase {
    func testNewIllustrationsKeepIndependentMasksAndLeaveExistingArtSaveUnchanged() throws {
        let store = WaterPaintStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.reveal(scene: .princess, cells: [80, 81]))
        XCTAssertTrue(store.reveal(scene: .castleGarden, cells: [100, 101]))
        XCTAssertTrue(store.reveal(scene: .reefParade, cells: [200, 201]))
        let old = store.board.canvas(for: .princess)
        let saved = try JSONDecoder().decode(WaterPaintBoard.self, from: JSONEncoder().encode(store.board))
        let reopened = WaterPaintStore(read: .saved(saved), write: { _ in true })
        XCTAssertTrue(reopened.undo(scene: .castleGarden))
        XCTAssertTrue(reopened.board.canvas(for: .castleGarden).revealed.isEmpty)
        XCTAssertEqual(reopened.board.canvas(for: .reefParade).revealed, [200, 201])
        XCTAssertEqual(reopened.board.canvas(for: .princess), old)
    }

    func testLeavingThePictureBreaksInterpolationButKeepsOneUndo() {
        var stroke = WaterPaintStroke(page: .forest, baseline: [])
        XCTAssertTrue(stroke.sample(.init(x: 0.1, y: 0.5)))
        stroke.leaveCanvas()
        XCTAssertTrue(stroke.sample(.init(x: 0.9, y: 0.5)))
        XCTAssertFalse(stroke.preview.contains(36 * WaterPaintMask.columns + 48))
        let store = WaterPaintStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.reveal(scene: .forest, cells: stroke.preview))
        XCTAssertTrue(store.undo(scene: .forest))
        XCTAssertTrue(store.board.canvas(for: .forest).revealed.isEmpty)
        XCTAssertTrue(store.redo(scene: .forest))
        XCTAssertEqual(Set(store.board.canvas(for: .forest).revealed), stroke.preview)
    }

    func testLiveUnionCommitsAsOneHistoryEntryAndRejectsInvalidCells() {
        let store = WaterPaintStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.reveal(scene: .forest, cells: Set(0..<(WaterPaintMask.columns * WaterPaintMask.rows))))
        let before = store.board
        XCTAssertFalse(store.reveal(scene: .forest, cells: [0, 9_999]))
        XCTAssertEqual(store.board, before)
        XCTAssertTrue(store.undo(scene: .forest))
        XCTAssertTrue(store.board.canvas(for: .forest).revealed.isEmpty)
        XCTAssertTrue(store.redo(scene: .forest))
    }
    private let left = WaterPaintPoint(x: 0.12, y: 0.5)
    private let right = WaterPaintPoint(x: 0.87, y: 0.5)

    func testSparseDragHasContinuousMaskAndSeparateTapsDoNotConnect() {
        let continuous = WaterPaintMask.cells(for: [left, right])
        let taps = WaterPaintMask.cells(for: [left]).union(WaterPaintMask.cells(for: [right]))
        let middle = 36 * WaterPaintMask.columns + 48
        XCTAssertTrue(continuous.contains(middle))
        XCTAssertFalse(taps.contains(middle))
        XCTAssertEqual(continuous, WaterPaintMask.cells(for: [right, left]))
        for col in 12...82 {
            XCTAssertTrue(continuous.contains(36 * WaterPaintMask.columns + col))
        }
        XCTAssertTrue(WaterPaintMask.cells(for: [.init(x: .nan, y: 0)]).isEmpty)
        XCTAssertTrue(WaterPaintMask.cells(for: Array(repeating: left, count: WaterPaintMask.maxSamples + 1)).isEmpty)
    }

    func testKingfisherRevealUndoAndReloadDoNotAlterPriorScene() throws {
        let store = WaterPaintStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.reveal(scene: .forest, points: [left]))
        let oldForest = store.board.canvas(for: .forest)
        let branch = WaterPaintPoint(x: 0.68, y: 0.37)
        XCTAssertTrue(store.reveal(scene: .kingfisher, points: [branch]))
        let saved = try JSONDecoder().decode(WaterPaintBoard.self, from: JSONEncoder().encode(store.board))
        let resumed = WaterPaintStore(read: .saved(saved), write: { _ in true })
        XCTAssertTrue(resumed.board.canvas(for: .kingfisher).isComplete(revealing: WaterPaintMask.cells(for: [branch])))
        XCTAssertTrue(resumed.undo(scene: .kingfisher))
        XCTAssertTrue(resumed.board.canvas(for: .kingfisher).revealed.isEmpty)
        XCTAssertEqual(resumed.board.canvas(for: .forest), oldForest)
    }

    func testCommitOnlySettledStrokeAndRetainOtherSceneAcrossRecovery() throws {
        var saved = WaterPaintBoard()
        var allowWrite = true
        let store = WaterPaintStore(read: .missing, write: {
            guard allowWrite else { return false }
            saved = $0
            return true
        })
        XCTAssertTrue(store.reveal(scene: .princess, points: [left, right]))
        XCTAssertTrue(store.reveal(scene: .mermaid, points: [right]))
        let before = store.board
        allowWrite = false
        XCTAssertFalse(store.undo(scene: .princess))
        XCTAssertEqual(store.board, before)
        XCTAssertEqual(saved, before)
        XCTAssertEqual(store.status, .writeFailed)
        allowWrite = true
        XCTAssertTrue(store.undo(scene: .princess))
        let bytes = try JSONEncoder().encode(saved)
        let loaded = try JSONDecoder().decode(WaterPaintBoard.self, from: bytes)
        let reopened = WaterPaintStore(read: .recovered(loaded), write: { _ in true })
        XCTAssertEqual(reopened.status, .recovered)
        XCTAssertTrue(reopened.redo(scene: .princess))
        XCTAssertEqual(reopened.board, before)
        XCTAssertTrue(reopened.board.canvas(for: .princess).isComplete(revealing: WaterPaintMask.cells(for: [left, right])))
    }

    func testStrictDecodeRejectsCorruptCellsAndKeepsUnknownValidScene() throws {
        let bytes = Data(#"{"version":1,"scenes":{"future":{"revealed":[1,2],"undoStack":[],"redoStack":[]}}}"#.utf8)
        let initial = try JSONDecoder().decode(WaterPaintBoard.self, from: bytes)
        let writer = WaterPaintStore(read: .saved(initial), write: { _ in true })
        XCTAssertTrue(writer.reveal(scene: .forest, points: [left]))
        let encoded = try JSONEncoder().encode(writer.board)
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        let scenes = try XCTUnwrap(root["scenes"] as? [String: Any])
        XCTAssertNotNil(scenes["future"])
        XCTAssertNotNil(scenes["forest"])
        let invalid = Data(#"{"version":1,"scenes":{"forest":{"revealed":[0,99999],"undoStack":[],"redoStack":[]}}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(WaterPaintBoard.self, from: invalid))
        let protected = WaterPaintStore(read: .protected, write: { _ in XCTFail("Protected"); return true })
        XCTAssertFalse(protected.reveal(scene: .forest, points: [left]))
        XCTAssertEqual(protected.status, .protected)
    }
}
