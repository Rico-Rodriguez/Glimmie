import SwiftUI
import UIKit

/// Loads crisp 2x Retina garden scene plates (`2048x1536`), 4x Retina reveal cutouts
/// (`512x512` RGBA, with colorway variants `v0..v2`), and grounded soap-bottle / hollow-hoop
/// wand props (`512x512` RGBA) from `App/Resources/Games/BubbleGarden/`.
enum BubbleGardenRasterArt {
    /// Measured normalized center and inner radius of the transparent hoop inside `bubble-wand.png`.
    static let wandHoopCenterNormalized = CGPoint(x: 0.5005, y: 0.3002)
    static let wandHoopInnerRadiusNormalized: CGFloat = 0.1727

    private final class Cache {
        static let shared = Cache()
        private var images: [String: UIImage] = [:]
        private var missing: Set<String> = []

        func image(named name: String) -> UIImage? {
            if let cached = images[name] { return cached }
            if missing.contains(name) { return nil }
            let sub = "Games/BubbleGarden"
            let url = GameFiles.url(name, "png", game: "BubbleGarden")
                ?? Bundle(for: Cache.self).url(forResource: name, withExtension: "png", subdirectory: sub)
            guard let url, let img = UIImage(contentsOfFile: url.path) else {
                missing.insert(name)
                return nil
            }
            images[name] = img
            return img
        }
    }

    static func sceneImage(_ id: String) -> UIImage? {
        Cache.shared.image(named: "scene-\(id)")
    }

    static func revealImage(_ kind: String, variant: Int = 0) -> UIImage? {
        let v = ((variant % 3) + 3) % 3
        return Cache.shared.image(named: "reveal-\(kind)-v\(v)")
            ?? Cache.shared.image(named: "reveal-\(kind)")
    }

    static func wandImage() -> UIImage? {
        Cache.shared.image(named: "wand-icon")
    }

    static func soapBottleImage() -> UIImage? {
        Cache.shared.image(named: "soap-bottle")
    }

    static func bubbleWandImage() -> UIImage? {
        Cache.shared.image(named: "bubble-wand")
    }

    @discardableResult
    static func drawScene(_ id: String, in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = sceneImage(id), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = aspectFillRect(imageSize: img.size, in: rect)
        var clipped = ctx
        clipped.clip(to: Path(rect))
        clipped.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    @discardableResult
    static func drawReveal(_ kind: String, variant: Int = 0, in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = revealImage(kind, variant: variant), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = aspectFitRect(imageSize: img.size, in: rect)
        ctx.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    @discardableResult
    static func drawSoapBottle(in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = soapBottleImage(), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = aspectFitRect(imageSize: img.size, in: rect)
        ctx.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    @discardableResult
    static func drawBubbleWand(in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = bubbleWandImage(), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = aspectFitRect(imageSize: img.size, in: rect)
        ctx.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    private static func aspectFillRect(imageSize: CGSize, in bounds: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return bounds }
        let scale = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: bounds.midX - w * 0.5, y: bounds.midY - h * 0.5, width: w, height: h)
    }

    private static func aspectFitRect(imageSize: CGSize, in bounds: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return bounds }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: bounds.midX - w * 0.5, y: bounds.midY - h * 0.5, width: w, height: h)
    }
}
