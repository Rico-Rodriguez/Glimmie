import Foundation
import XCTest
@testable import Glimmie

final class PuffyPrincessStoreTests: XCTestCase {
    func testThirdVariantsAndRosePaletteRoundTripThroughAllFourBoards() throws {
        let rose = PuffyStickerPage.roseCourt
        let store = PuffyPrincessStore(read: .missing, write: { _ in true })
        let old = try XCTUnwrap(store.create(studio: .sunCourt))
        for id in [0, 6, 4, 10, 8, 2] { XCTAssertTrue(store.wear(id, on: old)) }
        let new = try XCTUnwrap(store.create(studio: rose))
        for family in 0..<6 {
            XCTAssertTrue(store.wear(family * 2 + 1, on: new))
            XCTAssertTrue(store.wear(12 + family, on: new))
        }
        XCTAssertEqual(store.design(new)?.outfit, Array(12..<18))
        XCTAssertFalse(store.move(new, to: rose, x: 0.4, y: 0.5))
        XCTAssertEqual(PuffyPrincessPlacement.sceneChoices,
                       [.princess, .princessGarden, .sunCourt, .moonCourt, .fernBrook, .bonbonSalon])
        for page in PuffyPrincessPlacement.sceneChoices {
            XCTAssertTrue(store.move(new, to: page, x: 0.4, y: 0.5))
            let archive = try JSONDecoder().decode(PuffyPrincessBoard.self, from: JSONEncoder().encode(store.board))
            let relaunch = PuffyPrincessStore(read: .saved(archive), write: { _ in true })
            XCTAssertEqual(relaunch.design(new)?.studio, rose)
            XCTAssertEqual(relaunch.design(new)?.outfit, Array(12..<18))
            XCTAssertEqual(relaunch.design(new)?.placement?.scene, page)
            XCTAssertEqual(relaunch.design(old)?.outfit, [0, 6, 4, 10, 8, 2])
        }
        XCTAssertTrue(store.takeBack(new))
        XCTAssertEqual(store.design(new)?.outfit, Array(12..<18))
    }

    func testDressCopyMovePeelAndUndoPreserveIndependentOutfitsAfterColdReopen() throws {
        let sun = try XCTUnwrap(PuffyStickerPage(rawValue: "sun-court"))
        let moon = try XCTUnwrap(PuffyStickerPage(rawValue: "moon-court"))
        let game = "princess-composite-test-\(UUID())"
        defer { try? FileManager.default.removeItem(at: GameStorage.folder(game)) }
        func open() -> PuffyPrincessStore {
            let file = PuffyPrincessStore.file
            return PuffyPrincessStore(read: GameStorage.read(PuffyPrincessBoard.self, game: game, file: file),
                                      write: { GameStorage.save($0, game: game, file: file) })
        }
        let studio = open()
        let rose = try XCTUnwrap(studio.create(studio: sun))
        let pearl = try XCTUnwrap(studio.create(studio: moon))
        for id in [0, 6, 4, 10, 8, 2] { XCTAssertTrue(studio.wear(id, on: rose)) }
        for id in [1, 7, 5, 11, 9, 3] { XCTAssertTrue(studio.wear(id, on: pearl)) }
        XCTAssertTrue(studio.move(rose, to: .forest, x: 0.28, y: 0.57))
        XCTAssertTrue(studio.move(pearl, to: .forest, x: 0.65, y: 0.59, scale: 0.9, rotation: -5))
        XCTAssertEqual(open().board.designs.compactMap(\.placement).map(\.scene), [.forest, .forest])
        let twin = try XCTUnwrap(studio.copy(rose))
        XCTAssertNotEqual(twin, rose)
        XCTAssertNil(studio.design(twin)?.placement)
        XCTAssertTrue(studio.move(rose, to: .salon, x: 0.4, y: 0.52, scale: 1.2, rotation: 12))
        let beforePeel = studio.design(rose)
        XCTAssertTrue(studio.takeBack(rose))
        let reopened = open()
        XCTAssertNil(reopened.design(rose)?.placement)
        XCTAssertEqual(reopened.design(rose)?.outfit, [0, 6, 4, 10, 8, 2])
        XCTAssertEqual(reopened.design(pearl)?.outfit, [1, 7, 5, 11, 9, 3])
        XCTAssertEqual(reopened.design(twin)?.outfit, [0, 6, 4, 10, 8, 2])
        XCTAssertTrue(reopened.undo())
        XCTAssertEqual(open().design(rose), beforePeel)
        XCTAssertEqual(open().design(pearl)?.placement?.scene, .forest)
    }

    func testWriteFailureAndCapacityNeverPublishOrEvict() throws {
        let sun = try XCTUnwrap(PuffyStickerPage(rawValue: "sun-court"))
        var allowed = true
        let store = PuffyPrincessStore(read: .missing, write: { _ in allowed })
        let first = try XCTUnwrap(store.create(studio: sun))
        XCTAssertTrue(store.wear(0, on: first))
        XCTAssertTrue(store.wear(1, on: first))
        XCTAssertEqual(store.design(first)?.outfit, [1])
        let before = store.board
        allowed = false
        XCTAssertFalse(store.move(first, to: .forest, x: 0.3, y: 0.4))
        XCTAssertFalse(store.undo())
        XCTAssertNil(store.create(studio: sun))
        XCTAssertEqual(store.board, before)
        allowed = true
        for _ in 1..<PuffyPrincessBoard.capacity { XCTAssertNotNil(store.create(studio: sun)) }
        XCTAssertNil(store.copy(first))
        XCTAssertEqual(store.board.designs.count, PuffyPrincessBoard.capacity)
        XCTAssertEqual(store.design(first)?.outfit, [1])
        XCTAssertNil(store.create(studio: .forest))
    }

    func testInvalidArchiveAndDropAreRejected() throws {
        let raw = Data(#"{"version":1,"designs":[{"id":"4C61CDBA-492F-4587-A53C-DFED27041281","studio":"sun-court","outfit":[0,1]}],"history":[]}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(PuffyPrincessBoard.self, from: raw))
        let sun = try XCTUnwrap(PuffyStickerPage(rawValue: "sun-court"))
        let store = PuffyPrincessStore(read: .missing, write: { _ in true })
        let id = try XCTUnwrap(store.create(studio: sun))
        XCTAssertFalse(store.move(id, to: .forest, x: 0.4, y: 0.4))
        XCTAssertFalse(store.wear(18, on: id))
        XCTAssertTrue(store.wear(2, on: id))
        XCTAssertFalse(store.move(id, to: .forest, x: .nan, y: 0.4))
        XCTAssertNil(store.design(id)?.placement)
        XCTAssertTrue(store.move(id, to: .forest, x: 0.4, y: 0.4))
        XCTAssertFalse(store.wear(3, on: id))
    }
}
