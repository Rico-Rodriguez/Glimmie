import SwiftUI
import UIKit

/// Only the current and recently visible art stays decoded. A board costs
/// about 9.3 MiB at 1800x1350; stickers cost about 0.56 MiB at 384px.
enum PuffyRasterArt {
    private static let boards = ArtworkImageCache(countLimit: 2, byteLimit: 24 * 1024 * 1024)
    private static let atlas = ArtworkImageCache(countLimit: 12, byteLimit: 12 * 1024 * 1024)
    private static let stickers = ArtworkImageCache(countLimit: 24, byteLimit: 16 * 1024 * 1024)

    /// Keep a strong reference to just the live scene and its cutouts. The
    /// cache can evict entries even while a finger is down. Full dimensions
    /// use the cache's eager ImageIO decode path too.
    struct Page {
        let id: PuffyStickerPage
        let plate: UIImage?
        let faces: [String: UIImage]
    }

    // Nonisolated async work runs on the generic executor, including the
    // immediate pixel decode. Check cancellation between files on fast turns.
    static func prepare(_ page: PuffyStickerPage, thumbnail: Bool = false) async -> Page? {
        guard let sheet = page.sheet, !Task.isCancelled else { return nil }
        let plate = boardImage(sheet.board.scene, thumbnail: thumbnail)
        var faces = [String: UIImage]()
        let ids = sheet.order.prefix(thumbnail ? 1 : sheet.order.count)
        for id in ids {
            guard !Task.isCancelled else { return nil }
            let key = sheet.keys[id]
            if key.hasSuffix(".png") { faces[key] = stickerImage(key) }
        }
        return Page(id: page, plate: plate, faces: faces)
    }

    /// Aspect-preserving plate projection, cropping equally around the center.
    static func aspectFill(_ native: CGSize, in rect: CGRect) -> CGRect {
        guard native.width.isFinite, native.height.isFinite, rect.width.isFinite, rect.height.isFinite,
              native.width > 0, native.height > 0, rect.width > 0, rect.height > 0 else { return .null }
        let s = max(rect.width / native.width, rect.height / native.height)
        let w = native.width * s
        let h = native.height * s
        return CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h)
    }

    static func boardImage(_ path: String, thumbnail: Bool = false) -> UIImage? {
        if thumbnail {
            return atlas.image(path, maxPixelSize: 512) { PuffyContentCatalog.resourceURL(path) }
        }
        return boards.image(path, maxPixelSize: 1800) { PuffyContentCatalog.resourceURL(path) }
    }

    static func stickerImage(_ path: String) -> UIImage? {
        stickers.image(path, maxPixelSize: 384) { PuffyContentCatalog.resourceURL(path) }
    }

    @discardableResult
    static func drawScene(_ art: UIImage, in rect: CGRect, ctx: GraphicsContext) -> Bool {
        let frame = aspectFill(art.size, in: rect)
        guard !frame.isNull else { return false }
        var g = ctx
        g.clip(to: Path(rect))
        g.draw(Image(uiImage: art), in: frame)
        return true
    }

    @discardableResult
    static func drawSticker(
        _ art: UIImage,
        in rect: CGRect,
        ctx: GraphicsContext,
        silhouette: Bool = false,
        slotGhost: Bool = false,
        adhesiveBack: Bool = false,
        glossShift: CGSize = .zero,
        pressCompression: CGFloat = 0
    ) -> Bool {
        guard rect.width > 0, rect.height > 0 else { return false }
        let s = min(rect.width / art.size.width, rect.height / art.size.height)
        let frame = CGRect(x: rect.midX - art.size.width * s / 2, y: rect.midY - art.size.height * s / 2,
                           width: art.size.width * s, height: art.size.height * s)
        let swiftImage = Image(uiImage: art)
        if slotGhost {
            // Empty die-cut slot: a white rim dilated from the sticker's own
            // alpha, a recessed inner shadow crescent along the top edge,
            // and a pale cavity floor shifted down so the bottom rim catches
            // the light. Replaces the old flat grey silhouette.
            let rim = max(2, min(frame.width, frame.height) * 0.024)
            func ghostLayer(_ color: Color, dx: CGFloat, dy: CGFloat, scale: CGFloat = 1) {
                ctx.drawLayer { layer in
                    layer.translateBy(x: frame.midX + dx, y: frame.midY + dy)
                    layer.scaleBy(x: scale, y: scale)
                    layer.translateBy(x: -frame.midX, y: -frame.midY)
                    layer.draw(swiftImage, in: frame)
                    layer.blendMode = .sourceIn
                    layer.fill(Path(frame), with: .color(color))
                }
            }
            for (ux, uy) in [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0),
                             (0.71, 0.71), (0.71, -0.71), (-0.71, 0.71), (-0.71, -0.71)] {
                ghostLayer(.white.opacity(0.96), dx: rim * CGFloat(ux), dy: rim * CGFloat(uy))
            }
            ghostLayer(Color(hex: 0x9A86B4).opacity(0.55), dx: -rim * 0.18, dy: -rim * 0.30, scale: 0.992)
            ghostLayer(Color(hex: 0xF3EAF4).opacity(0.94), dx: rim * 0.16, dy: rim * 0.34, scale: 0.982)
            ctx.drawLayer { layer in
                layer.translateBy(x: frame.midX + rim * 0.16, y: frame.midY + rim * 0.34)
                layer.scaleBy(x: 0.982, y: 0.982)
                layer.translateBy(x: -frame.midX, y: -frame.midY)
                layer.draw(swiftImage, in: frame)
                layer.blendMode = .sourceAtop
                let cavity = Gradient(stops: [
                    .init(color: Theme.ink.opacity(0.20), location: 0.0),
                    .init(color: .clear, location: 0.45),
                    .init(color: .white.opacity(0.35), location: 1.0)
                ])
                layer.fill(Path(frame), with: .linearGradient(
                    cavity,
                    startPoint: CGPoint(x: frame.midX, y: frame.minY),
                    endPoint: CGPoint(x: frame.midX, y: frame.maxY)))
            }
        } else if silhouette {
            // Recolor the source alpha in an isolated layer. No second geometry,
            // icon approximation or transform difference between art and slot.
            ctx.drawLayer { layer in
                layer.draw(swiftImage, in: frame)
                layer.blendMode = .sourceIn
                layer.fill(Path(frame), with: .color(Theme.ink))  // alpha mask only (peel cast shadow); empty slots use slotGhost
            }
        } else if adhesiveBack {
            // Glossy pearl-cream tacky vinyl underside with subtle lavender depth & sticky sheen
            ctx.drawLayer { layer in
                layer.draw(swiftImage, in: frame)
                layer.blendMode = .sourceIn
                let backGrad = Gradient(stops: [
                    .init(color: Color(hex: 0xFFFBF5), location: 0.0),
                    .init(color: Color(hex: 0xFBF4EA), location: 0.55),
                    .init(color: Color(hex: 0xEAE0EC), location: 1.0)
                ])
                layer.fill(
                    Path(frame),
                    with: .linearGradient(
                        backGrad,
                        startPoint: CGPoint(x: frame.minX, y: frame.minY),
                        endPoint: CGPoint(x: frame.maxX, y: frame.maxY)
                    )
                )
            }
            ctx.drawLayer { layer in
                layer.draw(swiftImage, in: frame)
                layer.blendMode = .sourceAtop
                let tackSheen = Gradient(stops: [
                    .init(color: .white.opacity(0.45), location: 0.0),
                    .init(color: .white.opacity(0.12), location: 0.42),
                    .init(color: .clear, location: 0.82)
                ])
                layer.fill(
                    Path(frame),
                    with: .radialGradient(
                        tackSheen,
                        center: CGPoint(x: frame.midX - frame.width * 0.14, y: frame.minY + frame.height * 0.25),
                        startRadius: frame.width * 0.04,
                        endRadius: frame.width * 0.72
                    )
                )
            }
        } else {
            // The same source alpha cuts out both the curved dome gloss and the
            // lower bevel, shifting smoothly as the puffy sticker tilts under light.
            let sx = glossShift.width.isFinite ? max(-0.35, min(0.35, glossShift.width)) : 0
            let sy = glossShift.height.isFinite ? max(-0.35, min(0.35, glossShift.height)) : 0
            let flare = pressCompression.isFinite ? max(0, min(1, pressCompression)) : 0
            ctx.drawLayer { layer in
                layer.draw(swiftImage, in: frame)
                layer.blendMode = .sourceAtop
                let light = Gradient(stops: [
                    .init(color: .white.opacity(0.05 + 0.08 * Double(flare)), location: 0),
                    .init(color: .white.opacity(0.38 + 0.16 * Double(flare)), location: 0.25),
                    .init(color: .white.opacity(0.08 + 0.06 * Double(flare)), location: 0.32),
                    .init(color: .clear, location: 0.58),
                    .init(color: Theme.ink.opacity(0.14), location: 1)
                ])
                let center = CGPoint(
                    x: frame.midX + frame.width * (-0.16 + sx),
                    y: frame.minY + frame.height * (-0.28 + sy)
                )
                layer.fill(Path(frame), with: .radialGradient(light, center: center,
                                                            startRadius: frame.width * 0.22,
                                                            endRadius: frame.width * 1.24))
            }
        }
        return true
    }
}
