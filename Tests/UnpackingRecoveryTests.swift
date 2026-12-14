import XCTest
@testable import Glimmie

final class UnpackingRecoveryTests: XCTestCase {
    func testDamagedActiveAndParkedLayoutsFallBackOrStayProtected() throws {
        let game = "unpacking-test-" + UUID().uuidString
        let folder = GameStorage.folder(game)
        let file = UnpackingStore.fileName
        let primary = folder.appendingPathComponent(file)
        let backup = primary.appendingPathExtension("previous")
        defer {
            try? FileManager.default.removeItem(at: folder)
        }
        let item = SavedUnpackingItem(itemID: "bath-0", kind: .foldedTowel, color: 5,
                                      surfaceID: "bath-upper", x: 650, y: 263, z: 2, isLit: false)
        let room = SavedUnpackingRoom(completed: false, placed: [item], openedBoxes: ["bath-box-1"])
        var original = UnpackingSave()
        original.rooms["bathroom"] = room
        XCTAssertTrue(GameStorage.save(original, game: game, file: file))
        var damaged = original
        damaged.rooms["bathroom"]?.placed.append(item)
        let duplicate = try JSONEncoder().encode(damaged)
        try duplicate.write(to: primary)
        guard case .recovered(let recovered) = GameStorage.read(UnpackingSave.self, game: game, file: file) else {
            return XCTFail("Duplicate placements must trigger backup recovery")
        }
        XCTAssertEqual(recovered, original)
        var parked = room
        parked.placed[0].z = Int.max
        damaged = original
        damaged.suspendedLayouts = ["bathroom": parked]
        try JSONEncoder().encode(damaged).write(to: backup)
        guard case .protected = GameStorage.read(UnpackingSave.self, game: game, file: file) else {
            return XCTFail("A bad parked layout must also protect the file")
        }
        XCTAssertFalse(GameStorage.save(UnpackingSave(), game: game, file: file))
        XCTAssertEqual(try Data(contentsOf: primary), duplicate)
        // Clear the process-wide warning before removing this isolated fixture.
        try JSONEncoder().encode(original).write(to: primary)
        _ = GameStorage.read(UnpackingSave.self, game: game, file: file)
    }
}
