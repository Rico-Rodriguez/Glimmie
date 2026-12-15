import XCTest
@testable import Glimmie

final class HomeVillageIconTests: XCTestCase {
    func testEveryLiveDrawerRouteHasAnAuthoredPictureDoor() {
        XCTAssertEqual(VillageDoorIcons.routeIDs, Set(GameRegistry.drawerEntries.map(\.id)))
        XCTAssertEqual(VillageDoorIcons.routeIDs.count, 17)
    }
}
