import SwiftUI

enum TidyCharacterArt {
    struct Motion {
        var pivot = CGPoint.zero
        var radians = 0.0
    }

    static func draw(
        _ id: String,
        fitting rect: CGRect,
        in ctx: GraphicsContext,
        atlas: SpriteAtlas = .tidy,
        tints: [String: Color] = [:],
        motions: [String: Motion] = [:],
        expression: String? = nil
    ) -> Bool {
        guard let sprite = atlas.sprite(id), !sprite.layers.isEmpty else { return false }
        let layers = sprite.sortedLayers
        let roles = Set(layers.map(\.role))
        guard roles.isSuperset(of: tints.keys), roles.isSuperset(of: motions.keys) else { return false }
        let face = expression.flatMap { sprite.expressions[$0]?.image }
        if expression != nil && (face == nil || !roles.contains("face")) { return false }
        let images = layers.compactMap { layer in
            // At this scale several layered toys can share the canvas in one room.
            atlas.image(layer.role == "face" ? face ?? layer.image : layer.image, maxPixelSize: 480)
        }
        guard images.count == layers.count else { return false }

        let bounds = layers.reduce(CGRect.null) { bounds, layer in
            let part = layer.bounds
            return bounds.union(CGRect(x: part.x, y: part.y, width: part.w, height: part.h))
        }
        guard !bounds.isEmpty else { return false }
        let sx = rect.width / bounds.width
        let sy = rect.height / bounds.height
        let canvas = CGRect(
            x: rect.minX - bounds.minX * sx,
            y: rect.minY - bounds.minY * sy,
            width: atlas.canvas.width * sx,
            height: atlas.canvas.height * sy
        )

        for (layer, bitmap) in zip(layers, images) {
            var part = ctx
            if let motion = motions[layer.role] {
                part.translateBy(x: motion.pivot.x, y: motion.pivot.y)
                part.rotate(by: .radians(motion.radians))
                part.translateBy(x: -motion.pivot.x, y: -motion.pivot.y)
            }
            let image = Image(uiImage: bitmap)
            if let tint = tints[layer.role] {
                part.drawLayer { layerCtx in
                    layerCtx.clipToLayer { $0.draw(image, in: canvas) }
                    layerCtx.draw(image, in: canvas)
                    var color = layerCtx
                    color.blendMode = .color
                    color.fill(Path(canvas), with: .color(tint))
                    color.blendMode = .multiply
                    color.opacity = 0.28
                    color.fill(Path(canvas), with: .color(tint))
                }
            } else {
                part.draw(image, in: canvas)
            }
        }
        return true
    }
}
