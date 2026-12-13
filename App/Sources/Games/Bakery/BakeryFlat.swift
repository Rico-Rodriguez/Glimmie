import SwiftUI
import UIKit

// MARK: - Bakery Sunlit flat system
//
// All 111 traced repo sprites (8 customers, 37 toppings, 5 sprinkle bits,
// treats, kitchen props, oven/counter/window) plus expression code shapes,
// fillers, the apricot backdrop plate and the raster awning ship as ONE
// bundled manifest (App/Resources/Games/Storybook/storybook-bakery.json,
// schema glimmie.storybook-bakery.v1, built by tools/storybook/bakery_flat.py
// from the Dec 11 production assets) plus two raster plates next to it.
//
// Gameplay is untouched: sprite ids, native coordinate spaces, order parts,
// selection/drag/piping/sauce geometry and the bakery.json save file are
// exactly the old ones — this file only changes what things are drawn with.
// Each item maps its flat art (artRect crop) into the old sprite's exact
// union bbox (`repo`) under its fit mode, so every existing call site keeps
// its geometry. Body-color parts carry a tintRole and recolor with the exact
// RGB the call site passes (flavor/frosting/liner/candy/sauce identity);
// natural toppings and props keep traced colors. Customers have baked
// faces, so expression swaps (eyes open/blink/happy/star, mouth
// smile/open/chew) cover the baked features at the manifest face anchors
// before drawing the code shape. If the manifest or a plate is
// missing/invalid, every surface falls back to the old vector art (and the
// staged customer atlas) wholesale.

struct BakeryFlatPart: Decodable, Equatable {
    let d: String
    let fill: String?
    let stroke: String?
    let strokeWidth: Double?
    let opacity: Double?
    let bbox: [Double]
    let tintRole: String?
}

struct BakeryFlatFace: Decodable, Equatable {
    let eyes: [[Double]]
    let mouth: [Double]
    let cover: String
    let ink: String
    let mouthCover: String
}

struct BakeryFlatItem: Decodable, Equatable {
    let category: String
    let coverage: Bool
    let art: [Double]
    let artRect: [Double]
    let repo: [Double]
    let fit: String
    let anchor: [Double]
    let parts: [BakeryFlatPart]
    let face: BakeryFlatFace?

    var repoRect: CGRect {
        guard repo.count == 4 else { return .zero }
        return CGRect(x: repo[0], y: repo[1], width: repo[2], height: repo[3])
    }
}

struct BakeryFlatPlate: Decodable, Equatable {
    let file: String
    let design: [Double]
}

struct BakeryFlatTier: Decodable, Equatable {
    let hw: Double, b: Double, t: Double, ry: Double
}

struct BakeryFlatMeta: Decodable, Equatable {
    let tiers: [BakeryFlatTier]
    let scoopY0: Double
    let scoopDY: Double
}

struct BakeryFlatManifest: Decodable, Equatable {
    static let schemaID = "glimmie.storybook-bakery.v1"
    /// Repo sprites with traced flat items: every bakery.json sprite except
    /// the awning, which ships as a raster plate.
    static let coverageCount = 111

    let schema: String
    let id: String
    let customerRect: [Double]
    let meta: BakeryFlatMeta
    let flavors: [String]
    let frostings: [String]
    let liners: [String]
    let candy: [String]
    let sauces: [String]
    let plates: [String: BakeryFlatPlate]
    let items: [String: BakeryFlatItem]

    /// Structural QA mirroring tools/storybook/bakery_flat.py validate, plus
    /// exact agreement with the repo palette/geometry. A manifest with
    /// errors must not render; hosts fall back to old art.
    func validationErrors() -> [String] {
        var errors: [String] = []
        if schema != Self.schemaID { errors.append("schema \(schema)") }
        if customerRect != [16, 0, 368, 440] {
            errors.append("customerRect \(customerRect)")
        }
        let coverage = items.filter { $0.value.coverage }
        if coverage.count != Self.coverageCount {
            errors.append("coverage \(coverage.count) != \(Self.coverageCount)")
        }
        if items["awning"] != nil { errors.append("awning must be a plate") }
        for name in BakeryPalette.customers {
            guard let item = items["cust_\(name)"], let face = item.face else {
                errors.append("cust_\(name): missing face anchors")
                continue
            }
            if item.repo != customerRect || item.fit != "containBottom" {
                errors.append("cust_\(name): rect/fit")
            }
            if face.eyes.count != 2 || face.eyes.contains(where: { $0.count != 4 })
                || face.mouth.count != 4 {
                errors.append("cust_\(name): face rects")
            }
        }
        for tray in BakeryPalette.trays {
            if items[tray.icon] == nil { errors.append("tray icon \(tray.icon)") }
            for entry in tray.items {
                let name = entry.hasPrefix("*")
                    ? "bit_" + entry.dropFirst() : "top_" + entry
                if items[name]?.coverage != true {
                    errors.append("topping \(name) not covered")
                }
            }
        }
        for cone in BakeryPalette.cones where items["cone_\(cone)"] == nil {
            errors.append("cone \(cone)")
        }
        for style in BakeryPalette.frostStyles {
            for stage in 1...3 where items["frost_\(style)\(stage)"] == nil {
                errors.append("frost \(style)\(stage)")
            }
        }
        for i in 0..<3 where items["cake_body\(i)"] == nil
            || items["cake_frost\(i)"] == nil {
            errors.append("cake tier \(i)")
        }
        for key in ["eyes_open", "eyes_blink", "eyes_happy", "eyes_star",
                    "mouth_smile", "mouth_open", "mouth_chew",
                    "oven", "oven_glass", "dial", "counter", "window",
                    "plate", "liner", "cupcake_top", "scoop", "sauce",
                    "bowl_back", "bowl_front", "batter", "pan", "thought",
                    "bell", "heartjar"] where items[key]?.coverage != true {
            errors.append("\(key) not covered")
        }
        // Palette identity: manifest tints are the repo colors, exactly.
        if flavors != BakeryPalette.scoopFlavors.map(\.color.hexString) {
            errors.append("flavors \(flavors)")
        }
        if frostings != BakeryPalette.frostings.map(\.hexString) {
            errors.append("frostings")
        }
        if liners != BakeryPalette.liners.map(\.hexString) {
            errors.append("liners")
        }
        if candy != BakeryPalette.candy.map(\.hexString) {
            errors.append("candy")
        }
        if sauces != BakeryPalette.sauces.map(\.hexString) {
            errors.append("sauces")
        }
        // Treat geometry pinned to the old art meta.
        let art = BakeryArt.shared
        if meta.tiers.count != art.tiers.count
            || zip(meta.tiers, art.tiers).contains(where: {
                $0.hw != Double($1.hw) || $0.b != Double($1.b)
                    || $0.t != Double($1.t) || abs($0.ry - Double($1.ry)) > 0.01
            })
            || meta.scoopY0 != Double(art.scoopY0)
            || meta.scoopDY != Double(art.scoopDY) {
            errors.append("meta geometry")
        }
        // Layer sprites keep their special rects/fits.
        if items["dial"]?.repo != [203, 27, 74, 74] {
            errors.append("dial rect")
        }
        if items["oven_glass"]?.repo != [80, 170, 320, 200]
            || items["oven_glass"]?.parts.contains(where: {
                ($0.opacity ?? 1) >= 1
            }) == true {
            errors.append("oven_glass must stay translucent over the window")
        }
        if items["counter"]?.repo != [0, 0, 1200, 260] {
            errors.append("counter tile rect")
        }
        if Set(plates.keys) != ["backdrop", "awning"] {
            errors.append("plates \(Set(plates.keys))")
        }
        for (itemID, item) in items {
            if item.parts.isEmpty { errors.append("\(itemID): no parts") }
            if item.anchor != [0.5, 1.0] {
                errors.append("\(itemID): anchor \(item.anchor)")
            }
            if !["fill", "contain", "containBottom", "containTop"].contains(item.fit) {
                errors.append("\(itemID): fit \(item.fit)")
            }
            if item.repo.count != 4 || item.repo[2] <= 0 || item.repo[3] <= 0 {
                errors.append("\(itemID): repo rect \(item.repo)")
            }
            if item.artRect.count != 4 || item.artRect[2] <= 0 || item.artRect[3] <= 0 {
                errors.append("\(itemID): artRect \(item.artRect)")
            }
            for part in item.parts {
                for hex in [part.fill, part.stroke].compactMap({ $0 }) {
                    if Color.isNearBlack(storybookHex: hex) {
                        errors.append("\(itemID): near-black \(hex)")
                    }
                }
                if StorybookPathParser.path(part.d) == nil {
                    errors.append("\(itemID): unparseable path data")
                }
            }
        }
        return errors
    }
}

/// The decoded manifest plus every part path parsed once (the stage redraws
/// at 60fps; path parsing must not happen per frame) and plate images cached.
final class BakeryFlatArt {
    static let shared: BakeryFlatArt? = load()

    let manifest: BakeryFlatManifest
    private var itemPaths: [String: [Path]] = [:]
    private var plateImages: [String: UIImage] = [:]

    private init(manifest: BakeryFlatManifest) {
        self.manifest = manifest
        for (id, item) in manifest.items {
            itemPaths[id] = item.parts.map { StorybookPathParser.path($0.d) ?? Path() }
        }
    }

    private static func load() -> BakeryFlatArt? {
        guard let url = GameFiles.url("storybook-bakery", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(BakeryFlatManifest.self, from: data),
              manifest.validationErrors().isEmpty else { return nil }
        let art = BakeryFlatArt(manifest: manifest)
        // Every plate must resolve too, or the whole system falls back.
        guard manifest.plates.values.allSatisfy({ art.plateImage($0.file) != nil })
        else { return nil }
        return art
    }

    /// Test seam: build from an in-memory manifest (fallback tests).
    convenience init?(validating manifest: BakeryFlatManifest) {
        guard manifest.validationErrors().isEmpty else { return nil }
        self.init(manifest: manifest)
    }

    func paths(item id: String) -> [Path] { itemPaths[id] ?? [] }

    func plateImage(_ file: String) -> UIImage? {
        if let cached = plateImages[file] { return cached }
        let name = (file as NSString).deletingPathExtension
        guard let url = GameFiles.url(name, "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        plateImages[file] = image
        return image
    }
}

enum BakeryFlat {
    static var isAvailable: Bool { BakeryFlatArt.shared != nil }

    /// The color a flat part is drawn with: tint-family parts recolor with
    /// the call site's RGB (main/shade/light planes, matching the old "c"
    /// role math); everything else keeps its traced fill.
    static func rgb(for part: BakeryFlatPart, base: RGB) -> RGB? {
        switch part.tintRole {
        case "main": return base
        case "shade": return Shades.shade(base)
        case "light": return Shades.light(base)
        default: return part.fill.map { RGB(hex: $0) }
        }
    }

    private static func isDark(_ hex: String) -> Bool {
        let rgb = RGB(hex: hex)
        return 0.3 * rgb.r + 0.59 * rgb.g + 0.11 * rgb.b < 0.3
    }

    /// Destination rect for flat art under the item's fit mode.
    static func destRect(item: BakeryFlatItem, in rect: CGRect) -> CGRect {
        guard item.fit != "fill", item.artRect.count == 4 else { return rect }
        let aw = CGFloat(item.artRect[2]), ah = CGFloat(item.artRect[3])
        guard aw > 0, ah > 0 else { return rect }
        let s = min(rect.width / aw, rect.height / ah)
        let dw = aw * s, dh = ah * s
        let dx = rect.minX + (rect.width - dw) / 2
        let dy: CGFloat
        switch item.fit {
        case "containBottom": dy = rect.maxY - dh
        case "containTop": dy = rect.minY
        default: dy = rect.minY + (rect.height - dh) / 2
        }
        return CGRect(x: dx, y: dy, width: dw, height: dh)
    }

    /// Draw one flat item into `rect` (native sprite coordinates).
    /// False -> caller paints old art.
    @discardableResult
    static func drawItem(_ id: String, color: RGB, in rect: CGRect,
                         ctx: GraphicsContext, ink: RGB? = nil,
                         art: BakeryFlatArt? = .shared) -> Bool {
        guard let art, let item = art.manifest.items[id],
              item.artRect.count == 4, item.artRect[2] > 0, item.artRect[3] > 0,
              rect.width > 0, rect.height > 0 else { return false }
        let dest = destRect(item: item, in: rect)
        let sx = dest.width / CGFloat(item.artRect[2])
        let sy = dest.height / CGFloat(item.artRect[3])
        var g = ctx
        g.translateBy(x: dest.minX - CGFloat(item.artRect[0]) * sx,
                      y: dest.minY - CGFloat(item.artRect[1]) * sy)
        g.scaleBy(x: sx, y: sy)
        let paths = art.paths(item: id)
        for (index, part) in item.parts.enumerated() {
            guard index < paths.count else { continue }
            var pg = g
            if let opacity = part.opacity, opacity < 1 { pg.opacity *= opacity }
            if let fill = rgb(for: part, base: color) {
                let resolved = (ink != nil && part.fill.map(isDark) == true)
                    ? ink! : fill
                pg.fill(paths[index], with: .color(resolved.color))
            }
            if let stroke = part.stroke {
                let resolved = (ink != nil && isDark(stroke))
                    ? ink! : RGB(hex: stroke)
                let width = CGFloat(part.strokeWidth ?? 6)  // art units; ctx is scaled
                pg.stroke(paths[index], with: .color(resolved.color),
                          style: StrokeStyle(lineWidth: width,
                                             lineCap: .round, lineJoin: .round))
            }
        }
        return true
    }

    /// Draw one flat sprite at its exact repo rect. False -> old art.
    @discardableResult
    static func draw(_ name: String, color: RGB, in ctx: GraphicsContext,
                     art: BakeryFlatArt? = .shared) -> Bool {
        guard let art, let item = art.manifest.items[name] else { return false }
        return drawItem(name, color: color, in: item.repoRect, ctx: ctx, art: art)
    }

    /// Flat customer with expression swap over the baked face, in
    /// Box.customer (400x440) coordinates. False -> atlas/old art.
    @discardableResult
    static func drawCustomer(_ name: String, eyes: String, mouth: String,
                             in ctx: GraphicsContext,
                             art: BakeryFlatArt? = .shared) -> Bool {
        guard let art, let item = art.manifest.items["cust_\(name)"],
              let face = item.face else { return false }
        if name == "piggy" {
            // Leave the existing eye and mouth landmarks intact for expression swaps.
            let p = Bakehouse(g: ctx)
            for x in [CGFloat(78), 322] {
                p.oval(x, 71, 48, 54, Theme.pinkShade)
                p.oval(x, 65, 37, 40, Theme.pink)
                p.oval(x, 70, 24, 26, Theme.pinkWash)
                p.oval(x, 318, 39, 56, Theme.pinkShade)
                p.oval(x, 312, 35, 47, Theme.pink)
            }
            p.oval(200, 338, 117, 127, Theme.pinkShade)
            p.oval(195, 325, 108, 120, Theme.pink)
            p.oval(200, 359, 75, 91, Theme.peachWash)
            p.oval(200, 139, 145, 121, Theme.pinkShade)
            p.oval(195, 131, 140, 119, Theme.peach)
            for x in [CGFloat(142), 259] {
                p.oval(x, 128, 10, 16, Theme.ink)
                p.oval(x-3, 122, 4, 4, Theme.cream)
                p.oval(x < 200 ? 105 : 295, 164, 20, 11, Theme.pink)
            }
            p.oval(200, 167, 45, 26, Theme.pinkShade)
            p.oval(200, 161, 45, 26, Theme.pink)
            for x in [CGFloat(184), 216] { p.oval(x, 161, 6, 9, Theme.pinkShade) }
            var smile = Path()
            smile.move(to: CGPoint(x: 184, y: 201))
            smile.addQuadCurve(to: CGPoint(x: 216, y: 201), control: CGPoint(x: 200, y: 216))
            ctx.stroke(smile, with: .color(Theme.cocoa), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            for x in [CGFloat(170), 230] { p.block(x-25, 252, 50, 45, 16, Theme.mintShade) }
            p.oval(200, 273, 18, 20, Theme.mint)
        } else if !drawItem("cust_\(name)", color: RGB(1, 1, 1),
                            in: item.repoRect, ctx: ctx, art: art) { return false }
        let ink = RGB(hex: face.ink)
        if eyes != "open", face.eyes.count == 2 {
            for eye in face.eyes where eye.count == 4 {
                let r = CGRect(x: eye[0], y: eye[1], width: eye[2], height: eye[3])
                let pad = r.width * 0.06
                ctx.fill(Path(ellipseIn: r.insetBy(dx: -pad, dy: -pad)),
                         with: .color(name == "piggy" ? Theme.peach : RGB(hex: face.cover).color))
            }
            let pairW = face.eyes[1][0] + face.eyes[1][2] - face.eyes[0][0]
            let pairH = max(face.eyes[0][3], face.eyes[1][3]) * 1.6
            let pairCY = face.eyes[0][1] + face.eyes[0][3] / 2
            let pair = CGRect(x: face.eyes[0][0], y: pairCY - pairH / 2,
                              width: pairW, height: pairH)
            drawItem("eyes_\(eyes)", color: RGB(1, 1, 1), in: pair,
                     ctx: ctx, ink: ink, art: art)
        }
        if mouth != "smile", face.mouth.count == 4 {
            let r = CGRect(x: face.mouth[0], y: face.mouth[1],
                           width: face.mouth[2], height: face.mouth[3])
            ctx.fill(Path(ellipseIn: r),
                     with: .color(name == "piggy" ? Theme.peach : RGB(hex: face.mouthCover).color))
            let expanded = CGRect(x: r.minX - r.width * 0.15,
                                  y: r.minY - r.height * 0.35,
                                  width: r.width * 1.3, height: r.height * 1.7)
            drawItem("mouth_\(mouth)", color: RGB(1, 1, 1), in: expanded,
                     ctx: ctx, ink: ink, art: art)
        }
        return true
    }

    static func plateImage(_ key: String,
                           art: BakeryFlatArt? = .shared) -> UIImage? {
        guard let art, let plate = art.manifest.plates[key] else { return nil }
        return art.plateImage(plate.file)
    }
}
