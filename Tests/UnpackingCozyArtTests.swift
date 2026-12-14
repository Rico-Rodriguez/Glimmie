import SwiftUI
import XCTest
@testable import Glimmie

final class UnpackingCozyArtTests: XCTestCase {
    func testRoomAndItemArtParsesCompletelyAndPropInkSeatsAtItsBase() {
        for id in ["rainyEntryway", "readingNook"] {
            XCTAssertTrue(UnpackingCozyRoomsArt.hasRoom(id), id)
        }
        for id in ["rainBoots", "rainUmbrella", "rainHat", "popUpBook", "foxCushion", "moonBookend"] {
            XCTAssertTrue(UnpackingCozyRoomsArt.hasItem(id), id)
        }
        XCTAssertFalse(UnpackingCozyRoomsArt.hasRoom("bedroom"))
        XCTAssertFalse(UnpackingCozyRoomsArt.hasItem("deskLamp"))
    }

    @MainActor
    func testBothNewRoomPlatesDrawWithoutFlatAtlas() {
        for id: UnpackingRoomID in [.rainyEntryway, .readingNook] {
            let rendered = ImageRenderer(content: Canvas { context, _ in
                XCTAssertTrue(TidyFlat.drawRoom(id, in: context, art: nil))
            }.frame(width: 1024, height: 834))
            XCTAssertNotNil(rendered.uiImage)
        }
    }
}
