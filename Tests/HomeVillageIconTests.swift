import XCTest
@testable import Glimmie

final class HomeVillageIconTests: XCTestCase {
    func testEveryLiveDrawerRouteHasAnAuthoredCottageAndDoorPicture() {
        let liveIDs = Set(GameRegistry.drawerEntries.map(\.id))
        XCTAssertEqual(liveIDs.count, 17)
        XCTAssertFalse(liveIDs.contains("water-paint"))

        XCTAssertEqual(HomeNeighborhood.allOrderedRoomIDs.count, 17)
        XCTAssertEqual(Set(HomeNeighborhood.allOrderedRoomIDs), liveIDs)
        XCTAssertEqual(VillageDoorIcons.routeIDs, liveIDs)
    }
}
