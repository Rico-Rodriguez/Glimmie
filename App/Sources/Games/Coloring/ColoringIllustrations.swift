import SwiftUI
import UIKit

/// Layered Nano Banana 3 rigs for the Coloring game, mirroring SalonIllustrations.
/// Every sticker and tool icon tries its rig first and falls back to vector art
/// when the atlas has no entry (e.g. the eight NB2.1 stickers pending NB3
/// regeneration, whose Flow previews have opaque white backgrounds).
enum ColoringIllustrations {
    private static let atlas = SpriteAtlas.coloring

    static func rigImage(_ id: String) -> UIImage? {
        guard let sprite = atlas.sprite(id) else { return nil }
        return atlas.image(sprite.image)
    }

    static func picture(_ id: String, maxPixelSize: Int) -> Image? {
        guard let sprite = atlas.sprite(id),
              let bitmap = atlas.image(sprite.image, maxPixelSize: maxPixelSize) else { return nil }
        return Image(uiImage: bitmap)
    }

    @discardableResult
    static func draw(_ id: String, fitting rect: CGRect, in ctx: GraphicsContext,
                     maxPixelSize: Int = 480) -> Bool {
        guard let sprite = atlas.sprite(id), let canvas = canvasRect(sprite, fitting: rect),
              let image = picture(id, maxPixelSize: maxPixelSize) else { return false }
        ctx.draw(image, in: canvas)
        return true
    }

    private static func canvasRect(_ sprite: SpriteEntry, fitting rect: CGRect) -> CGRect? {
        let bounds = sprite.layers.reduce(CGRect.null) { total, layer in
            let part = layer.bounds
            return total.union(CGRect(x: part.x, y: part.y, width: part.w, height: part.h))
        }
        guard !bounds.isEmpty, !rect.isEmpty else { return nil }
        let sx = rect.width / bounds.width
        let sy = rect.height / bounds.height
        return CGRect(
            x: rect.minX - bounds.minX * sx, y: rect.minY - bounds.minY * sy,
            width: atlas.canvas.width * sx, height: atlas.canvas.height * sy
        )
    }
}
