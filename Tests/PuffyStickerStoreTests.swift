import Foundation
import XCTest
@testable import Glimmie

final class PuffyStickerStoreTests: XCTestCase {
    func testOnePhysicalStickerPerSlotAndStablePaintOrderAcrossRelaunch() throws {
        var saved = PuffyStickerBoard()
        let store = PuffyStickerStore(read: .missing, write: { saved = $0; return true })
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.2, y: 0.3))
        XCTAssertTrue(store.place(page: .forest, stickerID: 2, x: 0.4, y: 0.6))
        XCTAssertTrue(store.place(page: .forest, stickerID: 1, x: 0.5, y: 0.7, scale: 1.2, rotation: -30))
        XCTAssertTrue(store.place(page: .princess, stickerID: 1, x: 0.3, y: 0.4))
        let bytes = try JSONEncoder().encode(saved)
        let restored = try JSONDecoder().decode(PuffyStickerBoard.self, from: bytes)
        XCTAssertEqual(restored.placements(on: .forest).map(\.id), [2, 1])
        let relaunch = PuffyStickerStore(read: .saved(restored), write: { _ in true })
        let piece = try XCTUnwrap(relaunch.placement(page: .forest, stickerID: 1))
        XCTAssertEqual(piece.scale, 1.2)
        XCTAssertEqual(piece.rotation, -30)
        XCTAssertTrue(relaunch.returnToSheet(page: .forest, stickerID: 1))
        XCTAssertNil(relaunch.placement(page: .forest, stickerID: 1))
        XCTAssertNotNil(relaunch.placement(page: .princess, stickerID: 1))
        XCTAssertFalse(relaunch.returnToSheet(page: .forest, stickerID: 1))
    }

    func testInvalidEditOrFailedWritePreservesLastSettledState() throws {
        let start = PuffyStickerStore(read: .missing, write: { _ in true })
        XCTAssertTrue(start.place(page: .salon, stickerID: 0, x: 0.3, y: 0.4))
        var writes = 0
        var commitWorks = false
        let store = PuffyStickerStore(read: .saved(start.board), write: { _ in writes += 1; return commitWorks })
        XCTAssertFalse(store.place(page: .salon, stickerID: 99, x: 0.4, y: 0.4))
        XCTAssertFalse(store.place(page: .salon, stickerID: 0, x: .nan, y: 0.4))
        XCTAssertFalse(store.place(page: .salon, stickerID: 0, x: 0.4, y: 1.1))
        XCTAssertEqual(writes, 0)
        XCTAssertFalse(store.returnToSheet(page: .salon, stickerID: 0))
        XCTAssertEqual(store.status, .writeFailed)
        XCTAssertEqual(store.board, start.board)
        commitWorks = true
        XCTAssertTrue(store.returnToSheet(page: .salon, stickerID: 0))
        XCTAssertEqual(store.status, .ready)
        XCTAssertEqual(writes, 2)
    }

    func testFullBookOnDiskSurvivesInterruptedPeelAndCommittedRestock() throws {
        let game = "puffy-test-\(UUID().uuidString)"
        let folder = GameStorage.folder(game)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = PuffyStickerStore.file
        func reopen() -> PuffyStickerStore {
            PuffyStickerStore(read: GameStorage.read(PuffyStickerBoard.self, game: game, file: file),
                              write: { GameStorage.save($0, game: game, file: file) })
        }
        let store = reopen()
        for page in PuffyStickerPage.allCases {
            for id in page.stickerIDs {
                XCTAssertTrue(store.place(page: page, stickerID: id, x: id < 8 ? Double(id + 1) / 10 : 0.35,
                                          y: 0.45, scale: 1.45, rotation: 135))
            }
        }
        let before = store.board
        let book = PuffyBookLayout(size: CGSize(width: 1024, height: 768))
        let location = book.point(x: 0.5, y: 0.45)
        var peel = try XCTUnwrap(book.contact(at: location, page: .salon, board: before, visible: [0,1,2,3]))
        peel.follow(CGSize(width: book.sheet.midX - location.x, height: 0))
        XCTAssertTrue(peel.detached)
        XCTAssertEqual(peel.destination(placed: true, in: book), .sheet)
        let afterInterruption = reopen()
        XCTAssertEqual(afterInterruption.board, before)
        XCTAssertTrue(afterInterruption.returnToSheet(page: .salon, stickerID: peel.id))
        let afterReturn = reopen()
        XCTAssertEqual(afterReturn.board.placements(on: .salon).map(\.id), Array(PuffyStickerPage.salon.stickerIDs).filter { $0 != 4 })
        XCTAssertEqual(afterReturn.board.placements(on: .princess), before.placements(on: .princess))
        XCTAssertEqual(afterReturn.board.placements(on: .forest), before.placements(on: .forest))
        XCTAssertEqual(book.contact(at: book.slot(4), page: .salon,
                                               board: afterReturn.board, visible: Array(0..<8))?.id, 4)
    }

    func testOriginalPrincessAndPaintOrderSurviveBookUpgrade() throws {
        let bytes = Data(#"{"version":1,"pages":{"princess":[{"stickerID":7,"x":0.4,"y":0.7,"scale":1.2,"rotation":12}]}}"#.utf8)
        let old = try JSONDecoder().decode(PuffyStickerBoard.self, from: bytes)
        let store = PuffyStickerStore(read: .saved(old), write: { _ in true })
        XCTAssertEqual(PuffyStickerPage.princess.keys[7], "princess/princess.png")
        XCTAssertEqual(PuffyStickerPage.princess.order.first, 7)
        XCTAssertTrue(store.place(page: .unicorn, stickerID: 19, x: 0.2, y: 0.6))
        let saved = try JSONEncoder().encode(store.board)
        let restored = try JSONDecoder().decode(PuffyStickerBoard.self, from: saved)
        XCTAssertEqual(restored.placements(on: .princess), old.placements(on: .princess))
        XCTAssertEqual(restored.placements(on: .unicorn).first?.id, 19)
    }

    func testFirstOpenSeedingOpensEverySceneDenseAndKeepsSheetStocked() throws {
        let store = PuffyStickerStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.seedFirstOpenIfEmpty())
        for page in PuffyStickerPage.allCases {
            let placed = store.board.placements(on: page)
            XCTAssertGreaterThanOrEqual(placed.count, 12, page.rawValue)
            XCTAssertEqual(Set(placed.map(\.id)).count, placed.count, page.rawValue)
            if page.keys.count > 12 {
                // Pieces remain on the sheet: the book is pre-populated,
                // not emptied onto the board.
                XCTAssertLessThan(placed.count, page.keys.count, page.rawValue)
            }
        }
        // The default first scene opens with its heroine already seated
        // near her authored home, not on an empty castle lawn.
        let heroine = try XCTUnwrap(store.placement(page: .princess, stickerID: 7))
        XCTAssertEqual(heroine.x, 0.45, accuracy: 0.06)
        XCTAssertEqual(heroine.y, 0.72, accuracy: 0.06)
        // Seeding is one-shot: a book with settled pieces is left alone,
        // and the seeded book round-trips through the v3 save schema.
        XCTAssertFalse(store.seedFirstOpenIfEmpty())
        let decoded = try JSONDecoder().decode(PuffyStickerBoard.self, from: JSONEncoder().encode(store.board))
        XCTAssertEqual(decoded, store.board)
    }

    func testFirstOpenSeedingNeverOverwritesAnExistingBook() {
        let start = PuffyStickerStore(read: .missing, write: { _ in true })
        XCTAssertTrue(start.place(page: .forest, stickerID: 1, x: 0.2, y: 0.3))
        let store = PuffyStickerStore(read: .saved(start.board), write: { _ in true })
        XCTAssertFalse(store.seedFirstOpenIfEmpty())
        XCTAssertEqual(store.board, start.board)
    }

    func testCatalogHasNineteenCompleteSheetsAndStableUniqueSlots() {
        XCTAssertEqual(PuffyStickerPage.allCases.count, 19)
        for page in PuffyStickerPage.allCases {
            XCTAssertEqual(page.sheet?.board.id, page.rawValue)
            XCTAssertEqual(page.sheet?.board.stickers.count, page.authoredCount)
            XCTAssertEqual(Set(page.keys).count, page.keys.count)
            XCTAssertEqual(page.order.sorted(), Array(page.stickerIDs))
            XCTAssertEqual(page.order.prefix(page.authoredCount).sorted(), Array(0..<page.authoredCount))
            for id in 0..<page.authoredCount {
                XCTAssertEqual(page.sheet?.sticker(id)?.image, page.keys[id])
            }
        }
    }

    func testNewScenesKeepSeparatePlacedPiecesAcrossReload() throws {
        let store = PuffyStickerStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.place(page: .princess, stickerID: 0, x: 0.3, y: 0.4))
        XCTAssertTrue(store.place(page: .princessGarden, stickerID: 0, x: 0.6, y: 0.4))
        XCTAssertTrue(store.place(page: .unicornCloud, stickerID: 0, x: 0.7, y: 0.6))
        XCTAssertTrue(store.place(page: .moonlitLibrary, stickerID: 0, x: 0.46, y: 0.64, scale: 2.05))
        XCTAssertFalse(store.place(page: .princess, stickerID: 1, x: 0.5, y: 0.5, scale: 2.05))
        let reboot = try JSONDecoder().decode(PuffyStickerBoard.self, from: JSONEncoder().encode(store.board))
        XCTAssertEqual(reboot.placements(on: .princess).first?.x, 0.3)
        XCTAssertEqual(reboot.placements(on: .princessGarden).first?.x, 0.6)
        XCTAssertEqual(reboot.placements(on: .unicornCloud).first?.x, 0.7)
        XCTAssertEqual(reboot.placements(on: .moonlitLibrary).first?.scale, 2.05)
        XCTAssertTrue(reboot.placements(on: .unicorn).isEmpty)
    }

    func testEveryV2PageMigratesWithoutLosingPiecesOrOrder() throws {
        for page in PuffyStickerPage.allCases where !page.originals.isEmpty {
            let old = page.originals.indices.reversed().map {
                PuffyStickerPlacement(stickerID: $0, x: 0.35, y: 0.42, scale: 1.4, rotation: 22)
            }
            let payload = try JSONEncoder().encode([page.rawValue: old])
            let bytes = Data("{\"version\":2,\"pages\":".utf8) + payload + Data("}".utf8)
            let loaded = try JSONDecoder().decode(PuffyStickerBoard.self, from: bytes)
            let ids = loaded.placements(on: page).map(\.id)
            XCTAssertEqual(ids.count, 20)
            XCTAssertEqual(Set(ids).count, 20)
            XCTAssertEqual(ids, old.compactMap { page.sheet?.upgrade[$0.id] })
            let encoded = try JSONEncoder().encode(loaded)
            XCTAssertEqual(try JSONDecoder().decode(PuffyStickerBoard.self, from: encoded), loaded)
        }
        XCTAssertEqual(PuffyStickerPage.aquarium.sheet?.upgrade[6], 0)
        XCTAssertEqual(PuffyStickerPage.princess.sheet?.upgrade[10].map { PuffyStickerPage.princess.keys[$0] }, "sunPrincess")
    }

    func testMigrationDoesNotSubstituteUnrelatedCatalogArt() throws {
        let unmatched: [(PuffyStickerPage, Int, String)] = [
            (.unicorn, 8, "pinkUnicorn"), (.aquarium, 8, "pinkFish"),
            (.aquarium, 7, "blueFish"), (.mermaid, 14, "blueFish"), (.mermaid, 18, "whale"),
            (.garden, 9, "hedgehog"), (.spa, 5, "perfume"), (.princess, 9, "unicorn")
        ]
        for (page, oldID, key) in unmatched {
            let sheet = try XCTUnwrap(page.sheet)
            let currentID = try XCTUnwrap(sheet.upgrade[oldID])
            XCTAssertEqual(sheet.keys[currentID], key)
            let bank = try XCTUnwrap(sheet.order.firstIndex(of: currentID)) / PuffySheet.bankSize
            XCTAssertLessThan(bank, sheet.bankCount)
        }
        XCTAssertEqual(PuffyStickerPage.unicorn.sheet?.upgrade[0], 2)
        XCTAssertEqual(PuffyStickerPage.spa.sheet?.upgrade[1], 0)
        XCTAssertEqual(PuffyStickerPage.garden.sheet?.upgrade[2], 1)
    }

    func testUndoPreservesOtherScenesAndExactTransformsAcrossFailedWrites() throws {
        var disk = PuffyStickerBoard()
        var writable = true
        let store = PuffyStickerStore(read: .missing, write: {
            guard writable else { return false }
            disk = $0
            return true
        })
        XCTAssertFalse(store.undo(on: .princess))
        store.place(page: .princess, stickerID: 7, x: 0.33, y: 0.52, scale: 1.47, rotation: -32)
        store.place(page: .princess, stickerID: 9, x: 0.3, y: 0.5)
        let creation = disk.placements(on: .princess)
        store.place(page: .princess, stickerID: 7, x: 0.51, y: 0.31, scale: 0.8, rotation: 90)
        let edited = disk.placements(on: .princess)
        store.returnToSheet(page: .princess, stickerID: 7)
        store.place(page: .unicorn, stickerID: 1, x: 0.4, y: 0.7)
        writable = false
        XCTAssertFalse(store.undo(on: .princess))
        XCTAssertEqual(store.board, disk)
        XCTAssertTrue(store.canUndo(on: .princess))
        writable = true
        XCTAssertTrue(store.undo(on: .princess))
        XCTAssertEqual(disk.placements(on: .princess), edited)
        XCTAssertTrue(store.undo(on: .princess))
        let restored = try JSONDecoder().decode(PuffyStickerBoard.self, from: JSONEncoder().encode(disk))
        XCTAssertEqual(restored.placements(on: .princess), creation)
        XCTAssertEqual(restored.placements(on: .unicorn).count, 1)
    }

    func testUndoHasBoundedHistoryAndIgnoresNoOps() {
        let store = PuffyStickerStore(read: .missing, write: { _ in true })
        for i in 1...30 {
            for _ in 0..<2 {
                store.place(page: .farm, stickerID: 1, x: Double(i) / 32, y: 0.3)
            }
        }
        for _ in 0..<24 { XCTAssertTrue(store.undo(on: .farm)) }
        XCTAssertFalse(store.canUndo(on: .farm))
        XCTAssertEqual(store.placement(page: .farm, stickerID: 1)?.x, 6.0 / 32)
    }

    func testUnknownVersionAndInvalidGeometryAreRejected() {
        let invalid = [
            #"{"version":4,"pages":{}}"#,
            #"{"version":1,"pages":{"future":[]}}"#,
            #"{"version":1,"pages":{"salon":[{"stickerID":0,"x":-1,"y":0.5,"scale":1,"rotation":0}]}}"#,
            #"{"version":1,"pages":{"salon":[{"stickerID":0,"x":0.5,"y":0.5,"scale":2,"rotation":0}]}}"#,
            #"{"version":1,"pages":{"salon":[{"stickerID":0,"x":0.5,"y":0.5,"scale":1,"rotation":181}]}}"#
        ]
        for value in invalid {
            XCTAssertThrowsError(try JSONDecoder().decode(PuffyStickerBoard.self, from: Data(value.utf8)))
        }
    }

    func testInvalidTypedSaveRecoversBackupAndProtectsTwoBadCopies() throws {
        let game = "puffy-test-\(UUID().uuidString)"
        let folder = GameStorage.folder(game)
        defer { try? FileManager.default.removeItem(at: folder) }
        let filename = "board.json"
        let primary = folder.appendingPathComponent(filename)
        let backup = primary.appendingPathExtension("previous")
        defer {
            // Clear this unique fixture's global warning before deleting its directory.
            if let valid = try? JSONEncoder().encode(PuffyStickerBoard()) {
                try? valid.write(to: primary, options: .atomic)
                _ = GameStorage.read(PuffyStickerBoard.self, game: game, file: filename)
            }
        }
        let store = PuffyStickerStore(read: .missing, write: { GameStorage.save($0, game: game, file: filename) })
        XCTAssertTrue(store.place(page: .forest, stickerID: 0, x: 0.2, y: 0.3))
        XCTAssertTrue(store.place(page: .princess, stickerID: 0, x: 0.4, y: 0.5))
        let invalid = Data("""
        {"version":1,"pages":{"forest":[{"stickerID":0,"x":0.2,"y":0.3,"scale":1,"rotation":0},{"stickerID":0,"x":0.2,"y":0.3,"scale":1,"rotation":0}]}}
        """.utf8)
        try invalid.write(to: primary, options: .atomic)
        let recovered = PuffyStickerStore(read: GameStorage.read(PuffyStickerBoard.self, game: game, file: filename),
                                          write: { GameStorage.save($0, game: game, file: filename) })
        XCTAssertEqual(recovered.status, .recovered)
        XCTAssertNotNil(recovered.placement(page: .forest, stickerID: 0))
        XCTAssertNil(recovered.placement(page: .princess, stickerID: 0))
        XCTAssertTrue(recovered.place(page: .salon, stickerID: 0, x: 0.4, y: 0.5))
        let archived = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        XCTAssertTrue(archived.contains { $0.lastPathComponent.hasPrefix("board.json.damaged-") })
        try invalid.write(to: primary, options: .atomic)
        try invalid.write(to: backup, options: .atomic)
        let protected = PuffyStickerStore(read: GameStorage.read(PuffyStickerBoard.self, game: game, file: filename),
                                          write: { _ in XCTFail("Must not overwrite protected copy"); return true })
        XCTAssertEqual(protected.status, .protected)
        XCTAssertFalse(protected.place(page: .forest, stickerID: 0, x: 0.2, y: 0.3))
        XCTAssertEqual(try Data(contentsOf: primary), invalid)
        XCTAssertEqual(try Data(contentsOf: backup), invalid)
    }
}
