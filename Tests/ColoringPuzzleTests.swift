import XCTest
@testable import Glimmie

final class ColoringPuzzleTests: XCTestCase {
    func testEachPieceHasOneHomeAndFinishesThePictureOnlyOnce() {
        for grid in ColoringPuzzle.Grid.allCases {
            var puzzle = ColoringPuzzle(grid: grid)
            let slots = Array(0..<(grid.rawValue * grid.rawValue))
            XCTAssertEqual(puzzle.tray.sorted(), slots)
            XCTAssertNotEqual(puzzle.tray, slots)
            XCTAssertFalse(puzzle.place(-1, at: -1))
            XCTAssertFalse(puzzle.place(slots.count, at: slots.count))
            for piece in puzzle.tray {
                XCTAssertFalse(puzzle.isComplete)
                XCTAssertFalse(puzzle.place(piece, at: nil))
                XCTAssertFalse(puzzle.place(piece, at: (piece + 1) % slots.count))
                XCTAssertTrue(puzzle.place(piece, at: piece))
                XCTAssertFalse(puzzle.place(piece, at: piece))
            }
            XCTAssertTrue(puzzle.isComplete)
        }
    }

    func testDropsUseTheSameRowsAndColumnsAsTheDrawing() {
        let board = CGRect(x: 10, y: 16, width: 560, height: 420)
        for grid in ColoringPuzzle.Grid.allCases {
            let puzzle = ColoringPuzzle(grid: grid)
            let side = CGFloat(grid.rawValue)
            for slot in puzzle.tray {
                let x = board.minX + (CGFloat(slot % grid.rawValue) + 0.5) * board.width / side
                let y = board.minY + (CGFloat(slot / grid.rawValue) + 0.5) * board.height / side
                XCTAssertEqual(puzzle.slot(at: CGPoint(x: x, y: y), in: board), slot)
            }
            XCTAssertNil(puzzle.slot(at: .zero, in: board))
            XCTAssertNil(puzzle.slot(at: CGPoint(x: board.maxX, y: board.midY), in: board))
            XCTAssertNil(puzzle.slot(at: CGPoint(x: board.midX, y: board.maxY), in: board))
            XCTAssertNil(puzzle.slot(at: .zero, in: .zero))
        }
    }
}
