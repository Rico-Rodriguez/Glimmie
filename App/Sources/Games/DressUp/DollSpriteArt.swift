import SwiftUI

// MARK: - Layered watercolor doll sprites (DressUp atlas)
//
// The human doll in Dress Up / Salon / Spa used to be pure vector art, which reads as creepy
// next to the watercolor animals. The base doll (starter look) is now layered Flow art in the
// DressUp atlas (`glimmie.sprite-atlas.v1`, single-layer rigs like Salon). Every other variant
// keeps its vector fallback: a sprite is used only when the look's pick for that part is the
// starter item AND the atlas actually has the rig, so the game never breaks for missing art.
//
// Tinting: the Salon `.color` + `.multiply` blend cannot reproduce the skin range (it takes
// luminosity from the base, so dark skin over a light base renders as light tan). Skin and hair
// layers are therefore painted neutral white / very light grey and tinted with multiply-only
// (base x tint: white base gives the tint exactly, grey shading darkens it like the vector
// shade tones). Eyes use the Salon blend instead, because `.color` keeps the white sparkle
// highlights white (multiply-only would turn them eye-colored and kill the sparkle).

enum DollSpriteArt {
    struct Ref {
        let id: String
        /// Expression key whose image replaces the layer image (nil = base image).
        let expression: String?
        /// role -> resolved tint color. Empty = fixed colors, no tint.
        let tints: [String: Color]
        /// Design-space rect (600x900 doll coords) the sprite's content bbox maps to.
        let fitting: CGRect
    }

    /// Tint channels: which PaintSet color a tint role takes.
    private enum Channel { case skin, main }

    /// item id -> (sprite id, expression key, fitting rect, tint roles).
    /// Only the starter items are covered; every other variant stays vector.
    private static let covered: [String: (sprite: String, expression: String?, fitting: CGRect,
                                          tints: [String: Channel])] = [
        "body": ("doll-body", nil,
                 CGRect(x: 203, y: 404, width: 194, height: 336), ["skin": .skin]),
        "face_round": ("doll-head", nil,
                       CGRect(x: 146.5, y: 150, width: 307, height: 274), ["skin": .skin]),
        "hb_long": ("doll-hair-back", nil,
                    CGRect(x: 137, y: 138.3, width: 326, height: 510.4), ["hair": .main]),
        "hf_classic": ("doll-hair-front", nil,
                       CGRect(x: 134.3, y: 124, width: 331.4, height: 263.3), ["hair": .main]),
        "e_sparkle": ("doll-eyes", "normal",
                      CGRect(x: 186.8, y: 278.7, width: 226.4, height: 96.8), ["eyes": .main]),
        "eyes_closed": ("doll-eyes", "blink",
                        CGRect(x: 186.8, y: 278.7, width: 226.4, height: 96.8), ["eyes": .main]),
        "eyes_happy": ("doll-eyes", "happy",
                       CGRect(x: 186.8, y: 278.7, width: 226.4, height: 96.8), ["eyes": .main]),
        "br_soft": ("doll-brows", nil,
                    CGRect(x: 212, y: 258, width: 176, height: 22), ["hair": .main]),
        "m_smile": ("doll-mouth", "normal",
                    CGRect(x: 275, y: 375, width: 50, height: 30), [:]),
        "m_open": ("doll-mouth", "happy",
                   CGRect(x: 275, y: 375, width: 50, height: 30), [:]),
        "n_dot": ("doll-nose", nil,
                  CGRect(x: 292, y: 355, width: 16, height: 14), ["skin": .skin]),
        "b_soft": ("doll-cheeks", nil,
                   CGRect(x: 178, y: 360, width: 244, height: 28), [:]),
    ]

    /// Roles tinted with the Salon `.color` + `.multiply` blend (keeps white highlights white).
    /// Every other tinted role uses multiply-only (exact tint + shading).
    private static let salonBlendRoles: Set<String> = ["eyes"]

    /// The sprite draw for `item`, or nil when the item is not covered or the atlas lacks the rig.
    static func ref(for item: ArtItem, paints: PaintSet) -> Ref? {
        guard let spec = covered[item.id] else { return nil }
        let atlas = SpriteAtlas.dressUp
        guard atlas.sprite(spec.sprite) != nil else { return nil }
        var tints: [String: Color] = [:]
        for (role, channel) in spec.tints {
            switch channel {
            case .skin: tints[role] = paints.skin.color
            case .main: tints[role] = paints.main.color
            }
        }
        return Ref(id: spec.sprite, expression: spec.expression, tints: tints, fitting: spec.fitting)
    }

    /// Draws one doll sprite into `ctx` (already in doll art coordinates). Returns false when
    /// the sprite or its image is missing, so callers can fall back to vector art.
    @discardableResult
    static func draw(_ ref: Ref, in ctx: GraphicsContext) -> Bool {
        let atlas = SpriteAtlas.dressUp
        guard let sprite = atlas.sprite(ref.id), let layer = sprite.sortedLayers.first else { return false }
        let imagePath = ref.expression.flatMap { sprite.expressions[$0]?.image } ?? layer.image
        guard let bitmap = atlas.image(imagePath, maxPixelSize: 840) else { return false }
        let bounds = CGRect(x: layer.bounds.x, y: layer.bounds.y, width: layer.bounds.w, height: layer.bounds.h)
        guard !bounds.isEmpty, !ref.fitting.isEmpty else { return false }
        let sx = ref.fitting.width / bounds.width
        let sy = ref.fitting.height / bounds.height
        let canvas = CGRect(
            x: ref.fitting.minX - bounds.minX * sx, y: ref.fitting.minY - bounds.minY * sy,
            width: atlas.canvas.width * sx, height: atlas.canvas.height * sy
        )
        let image = Image(uiImage: bitmap)
        guard let tint = ref.tints[layer.role] else {
            ctx.draw(image, in: canvas)
            return true
        }
        if salonBlendRoles.contains(layer.role) {
            ctx.drawLayer { layerCtx in
                layerCtx.clipToLayer { $0.draw(image, in: canvas) }
                layerCtx.draw(image, in: canvas)
                var finish = layerCtx
                finish.blendMode = .color
                finish.fill(Path(canvas), with: .color(tint))
                finish.blendMode = .multiply
                finish.opacity = 0.22
                finish.fill(Path(canvas), with: .color(tint))
            }
        } else {
            // Multiply-only: a neutral-white base gives the tint exactly; grey shading in the
            // base darkens it, like the vector shade tones. Never use `.color` here: it takes
            // luminosity from the base, so dark skin/hair over a light base would render pale.
            ctx.drawLayer { layerCtx in
                layerCtx.clipToLayer { $0.draw(image, in: canvas) }
                layerCtx.draw(image, in: canvas)
                var finish = layerCtx
                finish.blendMode = .multiply
                finish.fill(Path(canvas), with: .color(tint))
            }
        }
        return true
    }
}
