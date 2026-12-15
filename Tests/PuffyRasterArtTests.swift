import SwiftUI
import XCTest
@testable import Glimmie

final class PuffyRasterArtTests: XCTestCase {
    @MainActor
    func testSheetAndFaceShareTheSameCutoutForLegacyAndPNGArt() throws {
        let side = 96
        @MainActor func mask(_ key: String, silhouette: Bool) throws -> Set<Int> {
            let art = key.hasSuffix(".png") ? try XCTUnwrap(PuffyRasterArt.stickerImage(key)) : nil
            let view = PuffyFace(key: key, silhouette: silhouette, art: art)
                .frame(width: CGFloat(side), height: CGFloat(side))
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            let image = try XCTUnwrap(renderer.cgImage)
            let bitmap = try XCTUnwrap(CGContext(data: nil, width: side, height: side,
                                                 bitsPerComponent: 8, bytesPerRow: side * 4,
                                                 space: CGColorSpaceCreateDeviceRGB(),
                                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            bitmap.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(side), height: CGFloat(side)))
            let bytes = try XCTUnwrap(bitmap.data).assumingMemoryBound(to: UInt8.self)
            defer { withExtendedLifetime(bitmap) {} }
            var pixels = Set<Int>()
            for i in 0..<(side * side) where bytes[i * 4 + 3] >= 128 { pixels.insert(i) }
            return pixels
        }

        let png = try XCTUnwrap(PuffyStickerPage.princess.sheet?.sticker(7)?.image)
        for key in [png, "unicorn", "tea", "sunflower"] {
            let face = try mask(key, silhouette: false)
            let slot = try mask(key, silhouette: true)
            XCTAssertGreaterThan(face.count, 100, key)
            // Allow minor antialiasing differences after compositing.
            XCTAssertLessThanOrEqual(face.symmetricDifference(slot).count, face.count / 100, key)
        }
    }

    @MainActor
    func testSlotGhostHasAWhiteRimAndARecessedNonGreyCavity() throws {
        let side = 96
        let png = try XCTUnwrap(PuffyStickerPage.princess.sheet?.sticker(7)?.image)
        let art = try XCTUnwrap(PuffyRasterArt.stickerImage(png))
        let view = PuffyFace(key: png, slotGhost: true, art: art)
            .frame(width: CGFloat(side), height: CGFloat(side))
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.cgImage)
        let bitmap = try XCTUnwrap(CGContext(data: nil, width: side, height: side,
                                             bitsPerComponent: 8, bytesPerRow: side * 4,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        bitmap.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(side), height: CGFloat(side)))
        let bytes = try XCTUnwrap(bitmap.data).assumingMemoryBound(to: UInt8.self)
        defer { withExtendedLifetime(bitmap) {} }
        var whites = 0, oldFlatGrey = 0, cavity = 0
        for i in 0..<(side * side) where bytes[i * 4 + 3] >= 200 {
            let r = Int(bytes[i * 4]), g = Int(bytes[i * 4 + 1]), b = Int(bytes[i * 4 + 2])
            if r > 245 && g > 245 && b > 245 { whites += 1 }
            if abs(r - 0xD9) < 6 && abs(g - 0xCB) < 6 && abs(b - 0xE0) < 6 { oldFlatGrey += 1 }
            if abs(r - 0xF3) < 10 && abs(g - 0xEA) < 10 && abs(b - 0xF4) < 10 { cavity += 1 }
        }
        XCTAssertGreaterThan(whites, 50, "white die-cut rim")
        XCTAssertGreaterThan(cavity, 50, "pale recessed cavity, not the old flat grey")
        // A few blended pixels may land near the old tone; the slot must
        // not be dominated by it the way the flat silhouette was.
        XCTAssertLessThan(oldFlatGrey, 100)
    }

    func testLivePageRetainsAllCutoutsAndCardsOnlyRetainTheirHero() async throws {
        for page in PuffyStickerPage.allCases {
            let live = await PuffyRasterArt.prepare(page)
            let card = await PuffyRasterArt.prepare(page, thumbnail: true)
            XCTAssertEqual(live?.id, page)
            XCTAssertEqual(live?.plate?.cgImage?.width, 1800)
            XCTAssertEqual(card?.plate?.cgImage?.width, 512)
            XCTAssertEqual(live?.faces.count, page.authoredCount)
            XCTAssertEqual(card?.faces.count, 1)
            let hero = try XCTUnwrap(page.order.first)
            XCTAssertNotNil(card?.faces[page.keys[hero]])
        }
    }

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
        XCTAssertEqual(catalog.boards.count, 19)
        var filenames = Set<String>()
        for board in catalog.boards {
            let art = try XCTUnwrap(PuffyRasterArt.boardImage(board.scene)?.cgImage, board.id)
            XCTAssertEqual(art.width, 1800, board.id)
            XCTAssertEqual(art.height, 1350, board.id)
            XCTAssertTrue(filenames.insert(board.scene).inserted)
            XCTAssertEqual(board.stickers.count, PuffyStickerPage(rawValue: board.id)?.authoredCount)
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
        XCTAssertEqual(filenames.count, 279)
        XCTAssertNil(PuffyRasterArt.stickerImage("missing-file.png"))
    }
}
