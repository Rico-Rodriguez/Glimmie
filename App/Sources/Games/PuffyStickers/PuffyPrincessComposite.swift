import UIKit

/// The registered wardrobe and the loose puffy use the same transparent bitmap.
/// No scenery, chrome, live gesture pose, or mutable view state enters this image.
/// When `dieCut` is true, a unified thick crisp white vinyl die-cut rim, 3D foam
/// thickness lip, and curved glossy specular highlight wrap the entire dressed
/// princess so she peels and places as ONE cohesive IRL puffy vinyl sticker.
@MainActor
enum PuffyPrincessComposite {
    static let designSize = CGSize(width: 1200, height: 900)
    static let crop = CGRect(x: 280, y: 120, width: 640, height: 640)
    static let pixelScale: CGFloat = 1.5

    private struct Key: Equatable {
        let studio: PuffyStickerPage
        let outfit: [Int]
        let dieCut: Bool
    }

    // Bounded and keyed by art identity, not design UUID or placement.
    private static var recent: [(key: Key, image: UIImage)] = []
    private static let limit = 12
    // Physical stack: hair, dress, shoes, wand, necklace, crown.
    private static let layerSlots = [2, 0, 3, 4, 5, 1]

    private static func supports(_ studio: PuffyStickerPage) -> Bool {
        ["sun-court", "moon-court", "rose-court"].contains(studio.rawValue)
    }

    static func garmentKey(studio: PuffyStickerPage, id: Int) -> String? {
        guard supports(studio), PuffyPrincessDesign.garmentSlot(id) != nil else { return nil }
        if id >= 12 { return "stages/\(studio.rawValue)/wardrobe/\(id).png" }
        // Rose is a new studio, not a legacy sticker board. The familiar
        // twelve starter pieces preserve their Sun shapes and artwork there.
        let catalogStudio: PuffyStickerPage = studio.rawValue == "rose-court" ? .sunCourt : studio
        guard let keys = catalogStudio.sheet?.keys, keys.indices.contains(id) else { return nil }
        return keys[id]
    }

    static func anchor(studio: PuffyStickerPage, id: Int) -> PuffyMannequinSnap.Anchor? {
        guard supports(studio), let slot = PuffyPrincessDesign.garmentSlot(id) else { return nil }
        // All wardrobe variants register to these same authored joints.
        return PuffyMannequinSnap.target(stickerID: slot * 2, boardID: "sun-court")
    }

    static func garmentLabel(studio: PuffyStickerPage, id: Int) -> String? {
        guard supports(studio), let slot = PuffyPrincessDesign.garmentSlot(id) else { return nil }
        if id >= 12 {
            return ["Statement gown", "Storybook tiara", "Ribbon hairstyle",
                    "Party shoes", "Magic wand", "Gem necklace"][slot]
        }
        let catalogStudio: PuffyStickerPage = studio.rawValue == "rose-court" ? .sunCourt : studio
        return catalogStudio.sheet?.sticker(id)?.label
    }

    static func image(studio: PuffyStickerPage, wearing outfit: [Int], dieCut: Bool = true) -> UIImage? {
        guard supports(studio) else { return nil }
        var bySlot: [Int: Int] = [:]
        for id in outfit {
            guard let slot = PuffyPrincessDesign.garmentSlot(id),
                  bySlot.updateValue(id, forKey: slot) == nil else { return nil }
        }
        let ordered = layerSlots.compactMap { bySlot[$0] }
        let key = Key(studio: studio, outfit: ordered, dieCut: dieCut)
        if let entry = recent.firstIndex(where: { $0.key == key }) {
            let hit = recent.remove(at: entry)
            recent.append(hit)
            return hit.image
        }

        guard let base = PuffyRasterArt.boardImage("stages/\(studio.rawValue)/base.png") else { return nil }
        var art: [(UIImage, CGRect)] = [(base, CGRect(origin: .zero, size: designSize))]
        for id in ordered {
            guard let path = garmentKey(studio: studio, id: id),
                  let target = anchor(studio: studio, id: id),
                  let garment = PuffyRasterArt.stickerImage(path) else { return nil }
            let side = CGFloat(target.side) * designSize.height
            let frame = CGRect(x: CGFloat(target.x) * designSize.width - side / 2,
                               y: CGFloat(target.y) * designSize.height - side / 2,
                               width: side, height: side)
            art.append((garment, frame))
        }

        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = pixelScale
        format.preferredRange = .standard
        let raw = UIGraphicsImageRenderer(size: crop.size, format: format).image { context in
            context.cgContext.interpolationQuality = .high
            context.cgContext.translateBy(x: -crop.minX, y: -crop.minY)
            for (part, frame) in art {
                part.draw(in: frame)
            }
        }
        let image = dieCut ? vinylDieCut(raw, format: format) : raw
        recent.append((key, image))
        if recent.count > limit { recent.removeFirst() }
        return image
    }

    /// Wrap the entire dressed princess silhouette in one thick crisp white vinyl
    /// die-cut border, a 3D puffy foam side lip, inner pillow bevel, and glossy dome highlight.
    private static func vinylDieCut(_ raw: UIImage, format: UIGraphicsImageRendererFormat) -> UIImage {
        let size = raw.size
        let rect = CGRect(origin: .zero, size: size)
        func tinted(_ color: UIColor) -> UIImage {
            UIGraphicsImageRenderer(size: size, format: format).image { ctx in
                raw.draw(in: rect)
                color.setFill()
                ctx.fill(rect, blendMode: .sourceIn)
            }
        }
        let white = tinted(.white)
        let lip = tinted(UIColor(red: 0.76, green: 0.65, blue: 0.83, alpha: 1))
        let bevelDark = tinted(UIColor(red: 0.30, green: 0.18, blue: 0.38, alpha: 0.20))
        let radius: CGFloat = 15
        let steps = 20
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let g = ctx.cgContext
            g.interpolationQuality = .high
            // 1. Subtle 3D puffy vinyl foam thickness lip offset down-right
            for i in 0..<steps {
                let a = CGFloat(i) * 2 * .pi / CGFloat(steps)
                lip.draw(in: rect.offsetBy(dx: cos(a) * radius + 3.5, dy: sin(a) * radius + 6.5))
            }
            // 2. Crisp continuous pure-white vinyl die-cut rim
            for i in 0..<steps {
                let a = CGFloat(i) * 2 * .pi / CGFloat(steps)
                white.draw(in: rect.offsetBy(dx: cos(a) * radius, dy: sin(a) * radius))
            }
            // 3. Unified dressed princess artwork
            raw.draw(in: rect)
            // 4. Inner lower-right pillow dome depth + glossy curved vinyl specular clipped to composite alpha
            if let cg = raw.cgImage {
                g.saveGState()
                g.translateBy(x: 0, y: size.height)
                g.scaleBy(x: 1, y: -1)
                g.clip(to: rect, mask: cg)
                g.translateBy(x: 0, y: size.height)
                g.scaleBy(x: 1, y: -1)
                // Inner bottom-right depth
                bevelDark.draw(in: rect.offsetBy(dx: 5, dy: 6), blendMode: .sourceAtop, alpha: 0.35)
                // Soft broad upper dome sheen
                let colors = [
                    UIColor.white.withAlphaComponent(0.34).cgColor,
                    UIColor.white.withAlphaComponent(0.08).cgColor,
                    UIColor.clear.cgColor
                ] as CFArray
                if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                             colors: colors, locations: [0, 0.34, 0.72]) {
                    g.drawRadialGradient(gradient,
                                         startCenter: CGPoint(x: size.width * 0.36, y: size.height * 0.16),
                                         startRadius: 12,
                                         endCenter: CGPoint(x: size.width * 0.45, y: size.height * 0.42),
                                         endRadius: size.width * 0.48,
                                         options: [])
                }
                // Crisp curved glossy vinyl specular arc near upper crest
                g.setStrokeColor(UIColor.white.withAlphaComponent(0.42).cgColor)
                g.setLineWidth(6)
                g.setLineCap(.round)
                g.addArc(center: CGPoint(x: size.width * 0.50, y: size.height * 0.44),
                         radius: size.width * 0.24,
                         startAngle: .pi * 1.18,
                         endAngle: .pi * 1.46,
                         clockwise: false)
                g.strokePath()
                g.restoreGState()
            }
        }
    }
}
