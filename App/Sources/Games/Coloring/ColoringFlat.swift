import SwiftUI
import UIKit

/// One all-or-nothing resource gate for both interactive and flattened artwork.
/// Coordinates in the cache are already in the legacy centered 100pt square.
final class ColoringFlat {
    struct Part: Decodable {
        let d, fill: String
        let bbox: [CGFloat]
        let tintRole, stroke: String?
        let clip: [CGFloat]?
        let opacity: Double?
    }

    struct Item: Decodable {
        let category, coverage, fit: String
        let art, artRect, repo, anchor: [CGFloat]
        let parts: [Part]
    }

    struct Manifest: Decodable {
        var schema: String
        var plates: [String]
        var geometry: [String: [CGFloat]]
        var coverage: [String: [String]]
        var items: [String: Item]

        func validationErrors() -> [String] {
            var cache = [String: [Paint]]()
            return validate(into: &cache)
        }

        fileprivate func validate(into cache: inout [String: [Paint]]) -> [String] {
            var errors = [String]()
            if schema != "glimmie.storybook-coloring.v1" { errors.append("schema") }
            if geometry != ColoringFlat.geometry { errors.append("geometry") }
            if plates != [ColoringFlat.plateName] { errors.append("plate") }
            if coverage != ColoringFlat.coverage || Set(items.keys) != Set(ColoringFlat.counts.keys) {
                errors.append("coverage")
            }
            for (id, item) in items {
                guard id == item.coverage, ColoringFlat.coverage[item.category]?.contains(id) == true,
                      item.repo == ColoringFlat.geometry["box"], item.anchor == [0.5, 0.5],
                      item.fit == "contain", item.art.count == 2, item.art.allSatisfy({ $0 > 0 && $0 <= 1024 }),
                      item.parts.count == ColoringFlat.counts[id], let rect = ColoringFlat.rect(item.artRect),
                      rect.minX >= -10, rect.minY >= -10, rect.maxX <= item.art[0]+10,
                      rect.maxY <= item.art[1]+10 else { errors.append(id); continue }

                let side: CGFloat = item.category == "stickers" ? 88 : (item.category == "code" ? 100 : 92)
                let k = side / max(rect.width, rect.height)
                let fit = CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: -rect.midX*k, ty: -rect.midY*k)
                var paints = [Paint]()
                var bounds = CGRect.null
                var tints = Set<String>()
                for part in item.parts {
                    guard let box = ColoringFlat.rect(part.bbox), part.stroke == nil, part.clip == nil,
                          (part.opacity ?? 1) == 1, part.fill.hasPrefix("#"),
                          !Color.isNearBlack(storybookHex: part.fill),
                          !["#FF8FB8", "#C9B6FF", "#A8E07A", "#5B3A68"].contains(part.fill.uppercased()),
                          let color = Color(storybookHex: part.fill),
                          part.d.first == "M", part.d.last == "Z", part.d.contains("C"),
                          let path = StorybookPathParser.path(part.d), !path.isEmpty,
                          ColoringFlat.matches(path.cgPath.boundingBox, box) else {
                        errors.append(id + " path"); break
                    }
                    bounds = bounds.union(box)
                    if let role = part.tintRole { tints.insert(role) }
                    // Only the paper-white body of these two die cuts needs a warmer face.
                    let pale = (id == "sticker-cloud" || id == "sticker-bunny") && part.fill == "#FEFFFF"
                    paints.append(Paint(path: path.applying(fit), color: pale ? Theme.cream : color, tint: part.tintRole))
                }
                let required: Set<String> = item.category == "code" ? ["paint"]
                    : (ColoringFlat.tinted.contains(id) ? ["paint", "shade"] : [])
                if tints != required || !ColoringFlat.matches(rect, bounds) { errors.append(id + " fit/tint") }
                cache[id] = paints
            }
            return errors
        }
    }

    private static let plateName = "plate-coloring-buttercup"
    private static let names = ColoringStampShape.allCases.filter { $0 != .cycle }.map(\.rawValue)
    static let coverage: [String: [String]] = [
        "stickers": ColoringVectorSticker.allCases.map { "sticker-" + $0.rawValue },
        "tools": ColoringTool.allCases.map { "tool-" + $0.rawValue },
        "states": names.map { "tool-stamps-" + $0 },
        "code": names.map { "stamp-" + $0 } + ["twinkle"]
    ]
    private static let counts: [String: Int] = {
        let keys = ["stickers", "tools", "states", "code"].flatMap { coverage[$0] ?? [] }
        let values = [27,11,2,2,14,5,13,14,2,3,2,2,10,8,11,5,6,12,24,8,7,4,5,2,7,8,
                      12,8,12,8,9,8,14,5,4,7, 5,6,6, 1,1,1,1]
        return Dictionary(uniqueKeysWithValues: zip(keys, values))
    }()
    private static let tinted = Set(["fill", "marker", "crayon", "pencil", "paint", "glitter", "stamps"]
        .map { "tool-" + $0 } + names.map { "tool-stamps-" + $0 })
    static let geometry: [String: [CGFloat]] = [
        "box": [-50,-50,100,100], "tray": [58,4], "tool": [62,5], "selector": [54,6],
        "paper": [CGFloat(ColoringPaper.width), CGFloat(ColoringPaper.height)],
        "placed": [CGFloat(ColorSticker.baseSize),0.35,4,8], "dieCut": [11,8],
        "stamp": [1.6,1.7,1.6], "plate": [1536,1152]
    ]

    private static func rect(_ a: [CGFloat]) -> CGRect? {
        guard a.count == 4, a[2] > 0, a[3] > 0 else { return nil }
        return CGRect(x: a[0], y: a[1], width: a[2], height: a[3])
    }

    private static func matches(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX-b.minX) < 0.11 && abs(a.maxX-b.maxX) < 0.11 &&
        abs(a.minY-b.minY) < 0.11 && abs(a.maxY-b.maxY) < 0.11
    }

    fileprivate struct Paint {
        let path: Path
        let color: Color
        let tint: String?
    }
    let manifest: Manifest
    let plate: UIImage
    private let cache: [String: [Paint]]

    static let shared: ColoringFlat? = {
        guard let url = GameFiles.url("storybook-coloring", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let m = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return ColoringFlat(validating: m)
    }()
    static var isAvailable: Bool { shared != nil }

    init?(validating manifest: Manifest) {
        var paints = [String: [Paint]]()
        guard manifest.validate(into: &paints).isEmpty,
              let url = GameFiles.url(Self.plateName, "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path), let cg = image.cgImage,
              cg.width == 1536, cg.height == 1152 else { return nil }
        self.manifest = manifest
        plate = image
        cache = paints
    }

    func sticker(_ kind: ColoringVectorSticker, in target: VectorDrawer.Target) -> Bool {
        guard let paints = cache["sticker-" + kind.rawValue] else { return false }
        let d = VectorDrawer(target: target, dieCut: false)
        // Both targets use the same 11/8 die, including the upper contour.
        for p in paints { d.fillAndStroke(p.path, fill: Theme.cream, stroke: Theme.timberShade, width: 11) }
        for p in paints { d.fillAndStroke(p.path, fill: Theme.cream, stroke: Theme.cream, width: 8) }
        // Keep a warm shoulder inside the paper border at minimum scale.
        if (kind == .cloud || kind == .bunny), let face = paints.first {
            d.stroke(face.path, color: Theme.timber, width: 5)
        }
        for p in paints { d.fill(p.path, color: p.color) }
        return true
    }

    /// At 52pt the long handle crowds out the impression. Give the actual
    /// brush mask the lower half of the tile and keep the pad in the chosen ink.
    func stampTool(_ shape: ColoringStampShape, color: PaintColor, in g: GraphicsContext) -> Bool {
        let fill = Color(.sRGB, red: color.r, green: color.g, blue: color.b)
        let edge = ColoringToolIcon.outline(for: color)
        let grip = Path(roundedRect: CGRect(x: -15, y: -46, width: 30, height: 28), cornerRadius: 12)
        g.fill(grip, with: .color(Theme.timber))
        let pad = Path(roundedRect: CGRect(x: -32, y: -27, width: 64, height: 14), cornerRadius: 6)
        g.fill(pad.offsetBy(dx: 0, dy: 4), with: .color(edge))
        StorybookArt.fillAndStroke(g, pad, fill: fill, stroke: edge, width: 2)
        var mark = g
        mark.translateBy(x: 0, y: 20)
        mark.scaleBy(x: 0.80, y: 0.80)
        return selector(shape, fill: fill, edge: edge, in: mark)
    }

    func tool(_ key: String, color: PaintColor, in g: GraphicsContext) -> Bool {
        guard let paints = cache[key] else { return false }
        let shade = color.mix(.hex(0x2E4057), 0.28)
        let light = color.r + color.g + color.b > 650.0/255
        for p in paints {
            if let role = p.tint {
                let c = role == "shade" ? shade : color
                g.fill(p.path, with: .color(Color(.sRGB, red: c.r, green: c.g, blue: c.b)))
                if light {
                    g.stroke(p.path, with: .color(Color(hex: 0x2E4057).opacity(0.47)),
                             style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
                }
            } else {
                g.fill(p.path, with: .color(p.color))
            }
        }
        return true
    }

    func selector(_ shape: ColoringStampShape, fill: Color, edge: Color, in g: GraphicsContext) -> Bool {
        let cycle = shape == .cycle
        let points = [CGPoint(x: -19, y: -12), CGPoint(x: 18, y: -8), CGPoint(x: 0, y: 20)]
        for (i, name) in Self.names.enumerated() where cycle || shape.rawValue == name {
            guard let path = cache["stamp-" + name]?.first?.path else { return false }
            let k: CGFloat = (i == 0 ? (cycle ? 28 : 58) : (cycle ? 32 : 64)) / 100
            let pt = cycle ? points[i] : .zero
            let transform = CGAffineTransform(translationX: pt.x, y: pt.y).scaledBy(x: k, y: k)
            StorybookArt.fillAndStroke(g, path.applying(transform), fill: fill, stroke: edge, width: cycle ? 2.6 : 3.5)
        }
        return true
    }

    /// Only the rubber mask changes. Brushes still owns color, pressure,
    /// spacing, tooth, random tilt, row reversal and stay-in-lines clipping.
    func imprint(_ index: Int, center: CGPoint, size: CGFloat, rotation: CGFloat) -> CGPath? {
        guard Self.names.indices.contains(index),
              let path = cache["stamp-" + Self.names[index]]?.first?.path else { return nil }
        let k = size * (index == 1 ? 1.7 : 1.6) / 100
        // These paths are already y-down like the paper. Brushes reverses
        // the bitmap rows; the old heart helper's extra flip inverts this SVG.
        let t = CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: index == 1 ? rotation : 0).scaledBy(x: k, y: k)
        return path.applying(t).cgPath
    }

    func twinkle(in g: GraphicsContext, center: CGPoint, radius: CGFloat) -> Bool {
        guard let path = cache["twinkle"]?.first?.path else { return false }
        let t = CGAffineTransform(translationX: center.x, y: center.y).scaledBy(x: radius/50, y: radius/50)
        g.fill(path.applying(t), with: .color(Color(hex: 0xFDF8EE)))
        return true
    }
}
