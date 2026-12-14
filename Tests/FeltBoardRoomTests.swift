import XCTest
@testable import Glimmie

final class FeltBoardRoomTests: XCTestCase {
    func testFeltBoardHasOneSeparateDrawerRouteAndRoomForFourPieces() {
        let id = FeltBoardGame.entry.id
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })
        for size in [CGSize(width: 667, height: 316), CGSize(width: 1024, height: 709)] {
            let layout = FeltBoardLayout(size: size)
            XCTAssertGreaterThanOrEqual(layout.pieceSide, 44)
            for piece in 0..<4 {
                XCTAssertTrue(layout.tray.contains(layout.slot(piece)))
                XCTAssertTrue(layout.board.contains(layout.suggestion(piece)))
            }
            let edge = layout.position(x: 0, y: 0)
            XCTAssertEqual(edge.x, layout.pieceSide / 2, accuracy: 0.001)
        }
    }
}
