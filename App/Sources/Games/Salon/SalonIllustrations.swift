import SwiftUI
import UIKit

enum SalonIllustrations {
    private static let atlas = SpriteAtlas.salon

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

    static func drawLayers(_ id: String, fitting rect: CGRect, in ctx: GraphicsContext,
                           tints: [String: GraphicsContext.Shading] = [:], maxPixelSize: Int = 480) -> Bool {
        guard let sprite = atlas.sprite(id), let canvas = canvasRect(sprite, fitting: rect) else { return false }
        let layers = atlas.layersInPaintOrder(id)
        guard Set(layers.map(\.role)).isSuperset(of: tints.keys) else { return false }
        let images = layers.compactMap { atlas.image($0.image, maxPixelSize: maxPixelSize) }
        guard images.count == layers.count else { return false }
        for (layer, bitmap) in zip(layers, images) {
            let image = Image(uiImage: bitmap)
            if let tint = tints[layer.role] {
                ctx.drawLayer { layerCtx in
                    layerCtx.clipToLayer { $0.draw(image, in: canvas) }
                    layerCtx.draw(image, in: canvas)
                    var finish = layerCtx
                    finish.blendMode = .color
                    finish.fill(Path(canvas), with: tint)
                    finish.blendMode = .multiply
                    finish.opacity = 0.22
                    finish.fill(Path(canvas), with: tint)
                }
            } else {
                ctx.draw(image, in: canvas)
            }
        }
        return true
    }

    static func tile(_ id: String, size: CGSize, startingAt origin: CGPoint, inside rect: CGRect,
                     in ctx: GraphicsContext) -> Bool {
        guard let sprite = atlas.sprite(id),
              let canvas = canvasRect(sprite, fitting: CGRect(origin: origin, size: size)),
              let image = picture(id, maxPixelSize: 480) else { return false }
        var clipped = ctx
        clipped.clip(to: Path(rect))
        var y = origin.y
        while y < rect.maxY {
            var x = origin.x
            while x < rect.maxX {
                clipped.draw(image, in: canvas.offsetBy(dx: x - origin.x, dy: y - origin.y))
                x += size.width
            }
            y += size.height
        }
        return true
    }

    static func surface(_ id: String, on path: Path, opacity: Double, in ctx: GraphicsContext) {
        guard !path.isEmpty else { return }
        var glazed = ctx
        glazed.clip(to: path)
        glazed.blendMode = .softLight
        glazed.opacity = opacity
        glazed.drawLayer { layerCtx in
            _ = drawLayers(id, fitting: path.boundingRect, in: layerCtx)
        }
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
