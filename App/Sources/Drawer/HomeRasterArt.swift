import SwiftUI
import UIKit

/// Cached loader for crisp 2x/4x Bluey picture-book Home & Picker PNGs under `App/Resources/Games/Home/`.
enum HomeRasterArt {
    enum MascotPose: String, CaseIterable {
        case awake
        case blink
        case wave

        var assetName: String { "mascot-\(rawValue)" }
    }

    private final class Cache {
        static let shared = Cache()
        private let lock = NSLock()
        private var images: [String: UIImage] = [:]
        private var missing: Set<String> = []

        func image(named name: String) -> UIImage? {
            lock.lock()
            if let cached = images[name] {
                lock.unlock()
                return cached
            }
            if missing.contains(name) {
                lock.unlock()
                return nil
            }
            lock.unlock()

            let sub = "Games/Home"
            let url = GameFiles.url(name, "png", game: "Home")
                ?? Bundle(for: Cache.self).url(forResource: name, withExtension: "png", subdirectory: sub)
            guard let url, let img = UIImage(contentsOfFile: url.path) else {
                lock.lock()
                missing.insert(name)
                lock.unlock()
                return nil
            }
            lock.lock()
            images[name] = img
            lock.unlock()
            return img
        }
    }

    static func backdropImage(_ neighborhood: HomeNeighborhood) -> UIImage? {
        Cache.shared.image(named: neighborhood.backdropAssetName)
    }

    static func cottageImage(_ roomID: String) -> UIImage? {
        Cache.shared.image(named: HomeNeighborhood.cottageAssetName(for: roomID))
    }

    static func mascotImage(_ pose: MascotPose) -> UIImage? {
        Cache.shared.image(named: pose.assetName)
    }

    static func tabEmblemImage(_ neighborhood: HomeNeighborhood) -> UIImage? {
        Cache.shared.image(named: neighborhood.tabAssetName)
    }

    @discardableResult
    static func drawBackdrop(_ neighborhood: HomeNeighborhood, in rect: CGRect, ctx: GraphicsContext) -> Bool {
        guard let img = backdropImage(neighborhood), rect.width > 0, rect.height > 0 else { return false }
        let drawRect = HomeVillageLayout.backdropDrawRect(imageSize: img.size, in: rect)
        var clipped = ctx
        clipped.clip(to: Path(rect))
        clipped.draw(Image(uiImage: img), in: drawRect)
        return true
    }

    static func drawBottomSeated(_ image: UIImage, in rect: CGRect, ctx: GraphicsContext) {
        guard image.size.width > 0, image.size.height > 0, rect.width > 0, rect.height > 0 else { return }
        let scale = min(rect.width / image.size.width, rect.height / image.size.height)
        let w = image.size.width * scale
        let h = image.size.height * scale
        let drawRect = CGRect(x: rect.midX - w * 0.5, y: rect.maxY - h, width: w, height: h)
        ctx.draw(Image(uiImage: image), in: drawRect)
    }
}
