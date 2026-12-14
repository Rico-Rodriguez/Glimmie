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
    private static let layers = [[4, 5], [0, 1], [6, 7], [8, 9], [10, 11], [2, 3]]

    static func image(studio: PuffyStickerPage, wearing outfit: [Int]) -> UIImage? {
        guard studio.rawValue == "sun-court" || studio.rawValue == "moon-court",
              outfit.allSatisfy({ (0..<12).contains($0) }),
              Set(outfit.map { $0 / 2 }).count == outfit.count,
              let sheet = studio.sheet else { return nil }

        let ordered = layers.compactMap { choices in choices.first(where: outfit.contains) }
        let key = Key(studio: studio, outfit: ordered)
        if let entry = recent.firstIndex(where: { $0.key == key }) {
            let hit = recent.remove(at: entry)
            recent.append(hit)
            return hit.image
        }

        guard let base = PuffyRasterArt.boardImage("stages/\(studio.rawValue)/base.png") else { return nil }
        var art: [(UIImage, CGRect)] = [(base, CGRect(origin: .zero, size: designSize))]
        for id in ordered {
            guard sheet.keys.indices.contains(id),
                  let target = PuffyMannequinSnap.target(stickerID: id, boardID: studio.rawValue),
                  let garment = PuffyRasterArt.stickerImage(sheet.keys[id]) else { return nil }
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
