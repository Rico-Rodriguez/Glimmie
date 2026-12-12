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

    private let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 80
        c.totalCostLimit = 128 * 1024 * 1024
        return c
    }()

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
            return
        }
        self.rootURL = url.deletingLastPathComponent()
        self.artBox = CGSize(width: file.artBox.w, height: file.artBox.h)
        self.canvas = CGSize(width: file.canvas.w, height: file.canvas.h)
        self.spritesByID = Dictionary(file.sprites.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    func sprite(_ id: String) -> SpriteEntry? {
        spritesByID[id]
    }

    func image(_ relativePath: String, maxPixelSize: Int? = nil) -> UIImage? {
        let key = (maxPixelSize.map { "\(relativePath)@\($0)" } ?? relativePath) as NSString
        if let cached = cache.object(forKey: key) {
            return cached
        }
        guard let root = rootURL else { return nil }
        let url = root.appendingPathComponent(relativePath)
        let decoded: UIImage?
        if let maxPixelSize {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            ]
            decoded = CGImageSourceCreateWithURL(url as CFURL, nil)
                .flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, options as CFDictionary) }
                .map { UIImage(cgImage: $0) }
        } else {
            decoded = UIImage(contentsOfFile: url.path)
        }
        guard let img = decoded else { return nil }
        let cost = img.cgImage.map { $0.bytesPerRow * $0.height } ?? (1200 * 1200 * 4)
        cache.setObject(img, forKey: key, cost: cost)
        return img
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
