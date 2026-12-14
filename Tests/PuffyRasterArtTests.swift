import SwiftUI
import XCTest
@testable import Glimmie

final class PuffyRasterArtTests: XCTestCase {
    func testAtlasUsesSeparateBoundedThumbnailVariant() throws {
        let catalog = try PuffyContentCatalog.load()
        let scene = try XCTUnwrap(catalog.boards.first?.scene)
        let thumbnail = try XCTUnwrap(PuffyRasterArt.boardImage(scene, thumbnail: true)?.cgImage)
        let full = try XCTUnwrap(PuffyRasterArt.boardImage(scene)?.cgImage)
        XCTAssertEqual(max(thumbnail.width, thumbnail.height), 512)
        XCTAssertEqual(full.width, 1800)
        XCTAssertEqual(full.height, 1350)
    }
    func testPlateAspectFillPreservesAspectAndBalancesCrop() {
        let native = CGSize(width: 1800, height: 1350)
        let wide = CGRect(x: 12, y: 2, width: 800, height: 300)
        XCTAssertEqual(PuffyRasterArt.aspectFill(native, in: wide), CGRect(x: 12, y: -148, width: 800, height: 600))
        let tall = CGRect(x: 10, y: 4, width: 300, height: 600)
        XCTAssertEqual(PuffyRasterArt.aspectFill(native, in: tall), CGRect(x: -240, y: 4, width: 800, height: 600))
        XCTAssertTrue(PuffyRasterArt.aspectFill(.zero, in: tall).isNull)
    }

    func testCatalogAssetsDecodeAndRecentStickerIsReused() throws {
        let catalog = try PuffyContentCatalog.load()
        XCTAssertEqual(catalog.boards.count, 12)
        var filenames = Set<String>()
        for board in catalog.boards {
            let art = try XCTUnwrap(PuffyRasterArt.boardImage(board.scene)?.cgImage, board.id)
            XCTAssertEqual(art.width, 1800, board.id)
            XCTAssertEqual(art.height, 1350, board.id)
            XCTAssertTrue(filenames.insert(board.scene).inserted)
            XCTAssertEqual(board.stickers.count, 12)
            for sticker in board.stickers {
                XCTAssertTrue(filenames.insert(sticker.image).inserted)
                let image = try XCTUnwrap(PuffyRasterArt.stickerImage(sticker.image), sticker.label)
                let cg = try XCTUnwrap(image.cgImage)
                XCTAssertEqual(cg.width, 384)
                XCTAssertEqual(cg.height, 384)
                XCTAssertNotEqual(cg.alphaInfo, .none)
                XCTAssertTrue(image === PuffyRasterArt.stickerImage(sticker.image))
            }
        }
        XCTAssertEqual(filenames.count, 156)
        XCTAssertNil(PuffyRasterArt.stickerImage("missing-file.png"))
    }
}
