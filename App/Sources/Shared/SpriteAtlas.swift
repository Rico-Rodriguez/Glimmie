import Foundation
import ImageIO
import SwiftUI
import UIKit

// MARK: - Layered sprite atlas models (glimmie.sprite-atlas.v1)

struct SpriteSize: Decodable {
    let w: Double
    let h: Double
}

struct SpriteRect: Decodable {
    let x: Double
    let y: Double
    let w: Double
    let h: Double
}

struct SpritePoint: Decodable {
    let x: Double
    let y: Double
}

struct SpriteAnchorPoint: Decodable {
    let norm: SpritePoint
    let art: SpritePoint
}

struct SpriteLayer: Decodable {
    let id: String
    let role: String
    let image: String
    let zIndex: Int
    let bounds: SpriteRect
}

struct SpriteExpression: Decodable {
    let image: String
    let eyes: String?
    let mouth: String?
}

struct SpriteEyeSplit: Decodable {
    let eyes: String
    let rest: String
    let eyeBounds: SpriteRect
    let centers: [SpritePoint]?
}

struct SpriteWearSlot: Decodable {
    let zOrder: Double
    let anchor: SpritePoint
}

struct SpriteAnchors: Decodable {
    let headCenter: SpriteAnchorPoint
    let eyeCenter: SpriteAnchorPoint
    let mouth: SpriteAnchorPoint
    let neck: SpriteAnchorPoint
    let hat: SpriteAnchorPoint
    let feetY: Double
    let wearSlots: [String: SpriteWearSlot]?
    let vetAnchors: [String: SpritePoint]?
}

struct SpriteBakeryParts: Decodable {
    let base: String
    let eyes: [String: String]
    let mouths: [String: String]
}

struct SpritePetPoseMap: Decodable {
    let eyes: [String: String]
    let mouth: [String: String]
}

struct SpriteVetOverlay: Decodable {
    let zOrder: Double
    let between: [String]
}

struct SpriteEntry: Decodable {
    let id: String
    let image: String
    let sourceCharacter: String
    let faceMergedInHead: Bool
    let bareFurCleaned: Bool
    let layers: [SpriteLayer]
    let expressions: [String: SpriteExpression]
    let anchors: SpriteAnchors
    let eyeTrackSplit: SpriteEyeSplit?
    let furDyeLayers: [String]?
    let bakeryParts: SpriteBakeryParts?
    let petPose: SpritePetPoseMap?
    let vetOverlay: SpriteVetOverlay?
    let vetFaces: [String: String]?

    var sortedLayers: [SpriteLayer] {
        layers.sorted { $0.zIndex < $1.zIndex }
    }

    func layer(role: String) -> SpriteLayer? {
        layers.first { $0.role == role }
    }
}

struct SpriteAtlasFile: Decodable {
    let schema: String
    let game: String
    let canvas: SpriteSize
    let artBox: SpriteSize
    let sprites: [SpriteEntry]
}

// MARK: - Sprite atlas loader & image cache

/// Loads layered character rigs (`glimmie.sprite-atlas.v1`) and caches decoded PNGs for SwiftUI `Canvas` rendering.
/// A cache per consumer. Full-resolution and explicitly requested thumbnail variants
/// never alias, and the cost reflects decoded pixel storage rather than PNG bytes.
final class ArtworkImageCache {
    private let images = NSCache<NSString, UIImage>()
    private let byteLimit: Int

    init(countLimit: Int, byteLimit: Int) {
        self.byteLimit = byteLimit
        images.countLimit = countLimit
        images.totalCostLimit = byteLimit
    }

    /// The identifier is local to this cache; resolve its bundle URL only on a miss.
    func image(_ id: String, maxPixelSize: Int? = nil, resolve: () -> URL?) -> UIImage? {
        if let size = maxPixelSize, size <= 0 || size > 16384 { return nil }
        let variant = maxPixelSize.map { "thumb:\($0)" } ?? "full"
        let key = "\(variant)|\(id)" as NSString
        if let cached = images.object(forKey: key) { return cached }
        guard let url = resolve() else { return nil }
        let image: UIImage?
        if let size = maxPixelSize {
            let readOptions = [kCGImageSourceShouldCache: false] as CFDictionary
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: size,
                kCGImageSourceShouldCacheImmediately: true,
            ]
            image = CGImageSourceCreateWithURL(url as CFURL, readOptions)
                .flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, options as CFDictionary) }
                .map { UIImage(cgImage: $0) }
        } else {
            image = UIImage(contentsOfFile: url.path)
        }
        guard let image else { return nil }
        let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? (1200 * 1200 * 4)
        if cost <= byteLimit { images.setObject(image, forKey: key, cost: cost) }
        return image
    }
}

final class SpriteAtlas {
    static let petVet = SpriteAtlas(game: "PetVet")
    static let bakery = SpriteAtlas(game: "Bakery")
    static let dressUp = SpriteAtlas(game: "DressUp")
    static let potionLab = SpriteAtlas(game: "PotionLab")
    static let spa = SpriteAtlas(game: "Spa")
    static let tidy = SpriteAtlas(game: "Tidy")
    static let salon = SpriteAtlas(game: "Salon")
    static let coloring = SpriteAtlas(game: "Coloring")

    let rootURL: URL?
    let artBox: CGSize
    let canvas: CGSize
    let spritesByID: [String: SpriteEntry]
    private let orderedLayers: [String: [SpriteLayer]]

    private let cache = ArtworkImageCache(countLimit: 80, byteLimit: 128 * 1024 * 1024)

    private init(game: String) {
        let sub = "Games/\(game)/sprites"
        let atlasURL = Bundle.main.url(forResource: "atlas", withExtension: "json", subdirectory: sub)
            ?? Bundle(for: SpriteAtlas.self).url(forResource: "atlas", withExtension: "json", subdirectory: sub)
        guard let url = atlasURL,
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(SpriteAtlasFile.self, from: data) else {
            self.rootURL = nil
            self.artBox = CGSize(width: 600, height: 660)
            self.canvas = CGSize(width: 1200, height: 1200)
            self.spritesByID = [:]
            self.orderedLayers = [:]
            return
        }
        self.rootURL = url.deletingLastPathComponent()
        self.artBox = CGSize(width: file.artBox.w, height: file.artBox.h)
        self.canvas = CGSize(width: file.canvas.w, height: file.canvas.h)
        let sprites = Dictionary(file.sprites.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        self.spritesByID = sprites
        self.orderedLayers = sprites.mapValues(\.sortedLayers)
    }

    func sprite(_ id: String) -> SpriteEntry? {
        spritesByID[id]
    }

    func layersInPaintOrder(_ id: String) -> [SpriteLayer] {
        orderedLayers[id] ?? []
    }

    func image(_ relativePath: String, maxPixelSize: Int? = nil) -> UIImage? {
        guard let root = rootURL else { return nil }
        return cache.image(relativePath, maxPixelSize: maxPixelSize) {
            root.appendingPathComponent(relativePath)
        }
    }

    func draw(_ relativePath: String, in rect: CGRect, ctx: GraphicsContext) {
        guard let img = image(relativePath) else { return }
        ctx.draw(Image(uiImage: img), in: rect)
    }

    /// Maps a 1:1 square sprite canvas into Pet Vet / Dress Up's 600x660 stage while preserving aspect ratio.
    func petDrawRect(for sprite: SpriteEntry, feetTarget: CGFloat = 632, side: CGFloat = 600) -> CGRect {
        let feetNorm = CGFloat(sprite.anchors.feetY) / max(1, artBox.height)
        let headNormX = CGFloat(sprite.anchors.headCenter.norm.x)
        return CGRect(
            x: 300 - headNormX * side,
            y: feetTarget - feetNorm * side,
            width: side,
            height: side
        )
    }

    /// Maps a 1:1 square sprite canvas into Bakery / Ice Cream / Pizza's 400x440 customer frame.
    func bakeryDrawRect(for sprite: SpriteEntry, bottomTarget: CGFloat = 448, side: CGFloat = 440) -> CGRect {
        let feetNorm = CGFloat(sprite.anchors.feetY) / max(1, artBox.height)
        let headNormX = CGFloat(sprite.anchors.headCenter.norm.x)
        return CGRect(
            x: 200 - headNormX * side,
            y: bottomTarget - feetNorm * side,
            width: side,
            height: side
        )
    }
}
