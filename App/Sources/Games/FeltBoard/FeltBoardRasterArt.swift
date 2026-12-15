import SwiftUI
import UIKit

/// Loads handcrafted matte woven wool-felt 2x Retina diorama backdrops (`2048x1536`),
/// 4x Retina fuzzy-edged wool appliqué cutouts (`512x512` RGBA), the 8-pocket oatmeal
/// wool tray backing, and the seamless directional brushed wool-nap sheen overlay tile.
enum FeltBoardRasterArt {
    private final class Cache {
        static let shared = Cache()
        private var images: [String: UIImage] = [:]
        private var missing: Set<String> = []

        func image(named name: String) -> UIImage? {
            if let cached = images[name] { return cached }
            if missing.contains(name) { return nil }
            let sub = "Games/FeltBoard"
            let url = GameFiles.url(name, "png", game: "FeltBoard")
                ?? Bundle(for: Cache.self).url(forResource: name, withExtension: "png", subdirectory: sub)
            guard let url, let img = UIImage(contentsOfFile: url.path) else {
                missing.insert(name)
                return nil
            }
            images[name] = img
            return img
        }
    }

    static func boardImage(_ sceneID: String) -> UIImage? {
        Cache.shared.image(named: "board-\(sceneID)")
    }

    static func pieceImage(_ key: String) -> UIImage? {
        Cache.shared.image(named: "piece-\(key)")
    }

    static func trayImage() -> UIImage? {
        Cache.shared.image(named: "tray-felt")
    }

    static func napTileImage() -> UIImage? {
        Cache.shared.image(named: "wool-nap-tile")
    }

    @discardableResult
    static func drawBoard(_ sceneID: String, in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = boardImage(sceneID), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = aspectFillRect(imageSize: img.size, in: rect)
        var clipped = ctx
        clipped.clip(to: Path(rect))
        clipped.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    @discardableResult
    static func drawPiece(_ key: String, in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = pieceImage(key), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = aspectFitRect(imageSize: img.size, in: rect)
        ctx.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    private static func aspectFillRect(imageSize: CGSize, in bounds: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return bounds }
        let scale = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: bounds.midX - w * 0.5, y: bounds.midY - h * 0.5, width: w, height: h)
    }

    private static func aspectFitRect(imageSize: CGSize, in bounds: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return bounds }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: bounds.midX - w * 0.5, y: bounds.midY - h * 0.5, width: w, height: h)
    }
}
