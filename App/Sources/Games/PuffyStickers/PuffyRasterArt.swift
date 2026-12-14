import SwiftUI
import UIKit

/// Only the current and recently visible art stays decoded. A board costs
/// about 9.3 MiB at 1800x1350; stickers cost about 0.56 MiB at 384px.
enum PuffyRasterArt {
    private static let boards = ArtworkImageCache(countLimit: 2, byteLimit: 24 * 1024 * 1024)
    private static let atlas = ArtworkImageCache(countLimit: 12, byteLimit: 12 * 1024 * 1024)
    private static let stickers = ArtworkImageCache(countLimit: 24, byteLimit: 16 * 1024 * 1024)

    /// Aspect-preserving plate projection, cropping equally around the center.
    static func aspectFill(_ native: CGSize, in rect: CGRect) -> CGRect {
        guard native.width.isFinite, native.height.isFinite, rect.width.isFinite, rect.height.isFinite,
              native.width > 0, native.height > 0, rect.width > 0, rect.height > 0 else { return .null }
        let s = max(rect.width / native.width, rect.height / native.height)
        let w = native.width * s
        let h = native.height * s
        return CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
    }

    static func boardImage(_ path: String, thumbnail: Bool = false) -> UIImage? {
        if thumbnail {
            return atlas.image(path, maxPixelSize: 512) { PuffyContentCatalog.resourceURL(path) }
        }
        return boards.image(path) { PuffyContentCatalog.resourceURL(path) }
    }

    static func stickerImage(_ path: String) -> UIImage? {
        stickers.image(path) { PuffyContentCatalog.resourceURL(path) }
    }

    @discardableResult
    static func drawScene(_ path: String, in rect: CGRect, ctx: GraphicsContext, thumbnail: Bool = false) -> Bool {
        guard let art = boardImage(path, thumbnail: thumbnail) else { return false }
        let frame = aspectFill(art.size, in: rect)
        guard !frame.isNull else { return false }
        var g = ctx
        g.clip(to: Path(rect))
        g.draw(Image(uiImage: art), in: frame)
        return true
    }

    @discardableResult
    static func drawSticker(_ path: String, in rect: CGRect, ctx: GraphicsContext, silhouette: Bool = false) -> Bool {
        guard rect.width > 0, rect.height > 0, let art = stickerImage(path) else { return false }
        let s = min(rect.width / art.size.width, rect.height / art.size.height)
        let frame = CGRect(x: rect.midX - art.size.width * s / 2, y: rect.midY - art.size.height * s / 2,
                           width: art.size.width * s, height: art.size.height * s)
        let swiftImage = Image(uiImage: art)
        if silhouette {
            // Recolor the source alpha in an isolated layer. No second geometry,
            // icon approximation or transform difference between art and slot.
            ctx.drawLayer { layer in
                layer.draw(swiftImage, in: frame)
                layer.blendMode = .sourceIn
                layer.fill(Path(frame), with: .color(Color(hex: 0xAD928A)))
            }
        } else {
            ctx.draw(swiftImage, in: frame)
        }
        return true
    }
}
