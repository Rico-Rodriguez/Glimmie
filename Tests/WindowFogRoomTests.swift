import XCTest
@testable import Glimmie

final class WindowFogRoomTests: XCTestCase {
    func testFogRoomIsAStandalonePictorialDrawerEntry() {
        let id = WindowFogGame.entry.id
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })
    }
}
