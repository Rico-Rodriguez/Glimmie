import XCTest
@testable import Glimmie

final class FeltBoardRoomTests: XCTestCase {
    func testFeltBoardHasOneSeparateDrawerRouteAndRoomForEightPieces() {
        let id = FeltBoardGame.entry.id
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })

        for size in [CGSize(width: 667, height: 316), CGSize(width: 1024, height: 709)] {
            let layout = FeltBoardLayout(size: size)
            XCTAssertGreaterThanOrEqual(layout.board.width, size.width * 0.74)
            XCTAssertGreaterThanOrEqual(layout.pieceSide, 58)
            XCTAssertGreaterThanOrEqual(layout.swatchSide, 44)
            XCTAssertNil(layout.trayIndex(at: CGPoint(x: layout.board.midX, y: layout.board.midY)))

            for piece in 0..<8 {
                let slot = layout.slot(piece)
                XCTAssertTrue(layout.tray.contains(slot))
                XCTAssertEqual(layout.trayIndex(at: slot), piece)
                XCTAssertTrue(layout.board.contains(layout.suggestion(piece)))
            }

            let edge = layout.position(x: 0, y: 0)
            XCTAssertEqual(edge.x, layout.pieceSide / 2, accuracy: 0.001)
        }
    }
}
