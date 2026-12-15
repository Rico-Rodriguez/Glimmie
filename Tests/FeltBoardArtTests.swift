import XCTest
@testable import Glimmie

final class FeltBoardArtTests: XCTestCase {
    func testAllSixScenesHaveEightDistinctStitchedPiecesAndLegacyOrder() {
        let scenes = FeltBoardArt.sceneIDs
        XCTAssertEqual(scenes, ["princess", "unicorn", "mermaid", "fairy", "bakery", "aquarium"])
        let expectedLegacy: [String: [String]] = [
            "princess": ["princess", "crown", "carriage", "rose"],
            "unicorn": ["unicorn", "rainbow", "star", "foal"],
            "mermaid": ["mermaid", "seahorse", "shell", "kelp"],
            "fairy": ["fairy", "bunny", "mushroom", "butterfly"],
            "bakery": ["bear", "cupcake", "cake", "whisk"],
            "aquarium": ["clownfish", "octopus", "turtle", "coral"]
        ]
        var pieces = Set<String>()
        for scene in scenes {
            XCTAssertTrue(FeltBoardArt.hasCompleteArtwork(scene, scene: true), scene)
            let catalog = FeltBoardArt.catalog(scene)
            XCTAssertEqual(catalog.count, 8, scene)
            XCTAssertEqual(Array(catalog.prefix(4)), expectedLegacy[scene], scene)
            for id in catalog {
                XCTAssertTrue(pieces.insert(id).inserted, id)
                XCTAssertTrue(FeltBoardArt.hasCompleteArtwork(id, scene: false), id)
            }
        }
        XCTAssertEqual(pieces.count, 48)
        XCTAssertTrue(FeltBoardArt.catalog("unknown").isEmpty)
    }

    func testRasterBoardsCutoutsTrayAndNapTileLoadCleanly() throws {
        let tray = try XCTUnwrap(FeltBoardRasterArt.trayImage())
        XCTAssertGreaterThanOrEqual(tray.size.width, 256)
        XCTAssertGreaterThanOrEqual(tray.size.height, 768)

        let nap = try XCTUnwrap(FeltBoardRasterArt.napTileImage())
        XCTAssertGreaterThanOrEqual(nap.size.width, 128)

        for scene in FeltBoardScene.allCases {
            let board = try XCTUnwrap(FeltBoardRasterArt.boardImage(scene.rawValue), scene.rawValue)
            XCTAssertGreaterThanOrEqual(board.size.width, 1024, scene.rawValue)
            XCTAssertGreaterThanOrEqual(board.size.height, 768, scene.rawValue)

            for key in scene.pieceKeys {
                let piece = try XCTUnwrap(FeltBoardRasterArt.pieceImage(key), key)
                XCTAssertGreaterThanOrEqual(piece.size.width, 256, key)
                XCTAssertGreaterThanOrEqual(piece.size.height, 256, key)
            }
        }
    }
}
