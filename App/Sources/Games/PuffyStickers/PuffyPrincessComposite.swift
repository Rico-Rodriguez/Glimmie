import UIKit

/// The registered wardrobe and the loose puffy use the same transparent bitmap.
/// No scenery, chrome, live gesture pose, or mutable view state enters this image.
@MainActor
enum PuffyPrincessComposite {
    static let designSize = CGSize(width: 1200, height: 900)
    static let crop = CGRect(x: 280, y: 120, width: 640, height: 640)
    static let pixelScale: CGFloat = 1.5

    private struct Key: Equatable {
        let studio: PuffyStickerPage
        let outfit: [Int]
    }

    // Bounded and keyed by art identity, not design UUID or placement. Eight
    // 960-square RGBA outputs cost approximately 28 MiB total.
    private static var recent: [(key: Key, image: UIImage)] = []
    private static let limit = 8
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

    static func image(studio: PuffyStickerPage, wearing outfit: [Int]) -> UIImage? {
        guard supports(studio) else { return nil }
        var bySlot: [Int: Int] = [:]
        for id in outfit {
            guard let slot = PuffyPrincessDesign.garmentSlot(id),
                  bySlot.updateValue(id, forKey: slot) == nil else { return nil }
        }
        let ordered = layerSlots.compactMap { bySlot[$0] }
        let key = Key(studio: studio, outfit: ordered)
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
        let image = UIGraphicsImageRenderer(size: crop.size, format: format).image { context in
            context.cgContext.interpolationQuality = .high
            context.cgContext.translateBy(x: -crop.minX, y: -crop.minY)
            for (part, frame) in art {
                part.draw(in: frame)
            }
        }
        recent.append((key, image))
        if recent.count > limit { recent.removeFirst() }
        return image
    }
}
