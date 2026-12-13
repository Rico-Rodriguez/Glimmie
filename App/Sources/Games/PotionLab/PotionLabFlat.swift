import SwiftUI
import UIKit

/// One immutable kit for all PotionLab surfaces, including thumbnails and Finds.
/// Never publish a partial path cache or a single day/night plate.
final class PotionLabFlat {
    struct Part: Decodable {
        let d: String
        let bbox: [CGFloat]
        let fill, stroke, clip, tintRole, piece: String?
        let strokeWidth: CGFloat?
        let opacity: Double?
    }

    struct Item: Decodable {
        let category, coverage, fit: String
        let art, artRect, repo, anchor: [CGFloat]
        let parts: [Part]

        func projection(_ target: CGRect? = nil) -> CGAffineTransform {
            let r = target ?? CGRect(x: repo[0], y: repo[1], width: repo[2], height: repo[3])
            let a = artRect
            let k = min(r.width/a[2], r.height/a[3])
            let dx = r.minX + (r.width-k*a[2])*anchor[0] - k*a[0]
            let dy = r.minY + (r.height-k*a[3])*anchor[1] - k*a[1]
            return CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: dx, ty: dy)
        }
    }

    struct Manifest: Decodable {
        let schema: String
        let plates: [String: String]
        let geometry, faces: [String: [CGFloat]]
        let coverage: [String: [String]]
        let items: [String: Item]

        func validationErrors() -> [String] {
            var cache = [String: [Paint]]()
            return validate(into: &cache)
        }

        fileprivate func validate(into cache: inout [String: [Paint]]) -> [String] {
            var errors: [String] = []
            if schema != "glimmie.storybook-potionlab.v1" { errors.append("schema") }
            if plates != ["day": "room-arches", "night": "room-arches-night"] { errors.append("plates") }
            if geometry != PotionLabFlat.geometry { errors.append("geometry") }
            if faces != PotionLabFlat.faces { errors.append("faces") }
            if coverage != PotionLabFlat.coverage || Set(items.keys) != Set(PotionLabFlat.rectangles.keys) {
                errors.append("coverage")
            }
            for (id, item) in items {
                let bottom = ["creatures", "bottles", "tools", "cauldron"].contains(item.category)
                guard id == item.category + "/" + item.coverage,
                      item.fit == (bottom ? "containBottom" : "contain"),
                      item.anchor == [0.5, bottom ? 1 : 0.5],
                      item.art.count == 2, item.art.allSatisfy({ $0 > 0 && $0 <= 2048 }),
                      item.artRect.count == 4, item.artRect.allSatisfy({ abs($0) <= 4096 }),
                      item.artRect[2] > 0, item.artRect[3] > 0,
                      item.repo == PotionLabFlat.rectangles[id], !item.parts.isEmpty else {
                    errors.append(id); continue
                }
                let parts = item.parts
                if item.category == "bottles" {
                    if parts.count != 2 || parts.first?.tintRole != "liquid" ||
                        parts.last?.tintRole != nil || parts.first?.d != parts.last?.d ||
                        parts.first?.fill == nil || parts.last?.stroke == nil { errors.append(id+" liquid") }
                } else if parts.contains(where: { $0.tintRole != nil }) { errors.append(id+" tint") }
                if parts.compactMap(\.clip).count != (item.category == "cauldron" ? 1 : 0) {
                    errors.append(id+" clip")
                }
                if id == "tools/burner" || item.category == "cauldron" {
                    let expected: Set<String> = id == "tools/burner" ? ["base", "flame"] : ["back", "front"]
                    let layers = parts.compactMap(\.piece)
                    if layers.count != parts.count || Set(layers) != expected { errors.append(id+" layers") }
                }
                let paths = parts.compactMap { Paint($0, cauldron: item.category == "cauldron") }
                if paths.count != parts.count { errors.append(id+" paths") }
                cache[id] = paths
            }
            return errors
        }
    }

    static let coverage: [String: [String]] = [
        "creatures": LabCreature.allCases.map(\.rawValue),
        "ingredients": PIngredient.allCases.map(\.rawValue),
        "bottles": PBottleShape.allCases.map { String(describing: $0) },
        "cauldron": ["cauldron"],
        "tools": ["paddle", "burner", "flameDial", "drainValve", "basin", "tastingStand", "tripod", "cushion", "waterBucket"],
        "finds": PotionKind.allCases.map(\.rawValue) + PotionFind.unicornStickers,
        "code": ["eye_open", "eye_closed", "eye_happy", "eye_sparkle", "eye_wince", "mouth_smile",
                 "mouth_grin", "mouth_o", "mouth_wavy", "cheeks", "bubble", "sparkle", "heart", "flame",
                 "moon", "drop", "snowflake", "rainbowArc", "cloud", "cork"]
    ]
    static let faces: [String: [CGFloat]] = [
        "unicorn": [139, 325, 331, 232, 391, 1.42, 1.06], "dragon": [111, 332, 232, 222, 295, 1.32, 1.10],
        "kitty": [187, 343, 286, 265, 351, 1.58, 1.12], "frog": [193, 403, 145, 298, 224, 1.75, 1.68]
    ]
    typealias Geo = PotionGeometry
    static let geometry: [String: [CGFloat]] = {
        func xy(_ p: CGPoint) -> [CGFloat] { [p.x, p.y] }
        let b = Geo.basinRect
        return [
            "stage": [Geo.stageWidth, Geo.stageHeight],
            "cauldron": xy(Geo.cauldronCenter) + [Geo.cauldronRadius, Geo.neckHalfWidth, Geo.rimY, Geo.glassThickness],
            "creature": xy(Geo.creatureFeet) + [Geo.creatureScale], "cushion": xy(Geo.cushionCenter),
            "table": [Geo.tableY], "burner": xy(Geo.burnerCenter), "dial": xy(Geo.dialCenter) + [Geo.dialRadius],
            "valve": xy(Geo.valveCenter), "basin": [b.minX, b.minY, b.width, b.height],
            "fill": xy(Geo.bottleFillCenter), "reset": xy(Geo.waterResetCenter), "slots": Geo.standSlots.flatMap(xy),
            "stand": [Geo.standShelfTopY, Geo.standShelfBottomY, Geo.standBottleScale],
            "dock": [Geo.dockSlotCenter(1).x-Geo.dockSlotCenter(0).x, Geo.dockY],
            "bottle": [PBottleShape.mouthY, PBottleShape.bottomY, -78], "tile": [300, 300, 150, 170],
            "find": [0, 4, 0.74, 0, 40, 0.15]
        ]
    }()
    static let rectangles: [String: [CGFloat]] = {
        var r: [String: [CGFloat]] = [
            "tools/paddle": [-21,-275,42,294], "tools/burner": [498,527,84,102],
            "tools/flameDial": [370,582,56,56], "tools/drainValve": [647,525,42,76],
            "tools/basin": geometry["basin"]!, "tools/tastingStand": [754,351,242,269],
            "tools/tripod": [458,417,164,207], "tools/cushion": [81,542,208,79], "tools/waterBucket": [-20,-22,40,44],
            "cauldron/cauldron": [402,244,276,326]
        ]
        let repeated: [String: [CGFloat]] = [
            "creatures": [-300,-660,600,660], "ingredients": [-36,-36,72,72], "bottles": [-51,-62,102,120],
            "finds": [-50,-50,100,100], "code": [-60,-60,120,120]
        ]
        for (group, rect) in repeated {
            for name in coverage[group]! { r[group+"/"+name] = rect }
        }
        return r
    }()

    fileprivate struct Paint {
        let part: Part
        let path: Path
        let clip: Path?
        let fill, stroke: Color?
        init?(_ p: Part, cauldron: Bool) {
            guard p.fill != nil || p.stroke != nil, p.bbox.count == 4, p.bbox[2] >= 0, p.bbox[3] >= 0,
                  p.bbox[2] + p.bbox[3] > 0, (p.opacity ?? 1) > 0, (p.opacity ?? 1) <= 1,
                  p.stroke == nil || (p.strokeWidth ?? 0) > 0,
                  [p.fill, p.stroke].compactMap({ $0 }).allSatisfy({
                      $0.count == 7 && $0.first == "#" && UInt32($0.dropFirst(), radix: 16) != nil &&
                          !Color.isNearBlack(storybookHex: $0)
                  }), let parsed = StorybookPathParser.path(p.d), !parsed.isEmpty else { return nil }
            if let d = p.clip {
                guard let mask = StorybookPathParser.path(d), !mask.isEmpty else { return nil }
                clip = mask
            } else { clip = nil }
            part = p
            // The two cream front traces are a large reflection and a satellite
            // dot. Keep one small plane on the shoulder, clear of the liquid mask.
            if cauldron && p.piece == "front" && p.fill == "#FBF5EB" {
                let box = parsed.boundingRect
                let shrink = CGAffineTransform(translationX: box.midX, y: box.midY)
                    .scaledBy(x: 0.44, y: 0.44)
                    .translatedBy(x: -box.midX, y: -box.midY)
                path = parsed.applying(shrink)
                fill = box.width > 40 ? Theme.cream : nil
            } else {
                path = parsed
                fill = p.fill.map { ink in
                    guard cauldron else { return RGB(hex: ink).color }
                    switch ink {
                    case "#E3E6F6": return Theme.lilacWash
                    case "#6D7CB6": return Theme.lilacShade
                    case "#88A3DB": return Theme.lilac
                    case "#F3D06E": return Theme.lemon
                    default: return RGB(hex: ink).color
                    }
                }
            }
            stroke = p.stroke.map { RGB(hex: $0).color }
        }
    }

    static let shared: PotionLabFlat? = {
        guard let url = GameFiles.url("storybook-potionlab", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let m = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return PotionLabFlat(validating: m)
    }()
    static var isAvailable: Bool { shared != nil }
    let manifest: Manifest
    let plates: [String: UIImage]
    private let cache: [String: [Paint]]
    let interior: Path

    init?(validating manifest: Manifest) {
        var paints = [String: [Paint]]()
        let key = "cauldron/cauldron"
        guard manifest.validate(into: &paints).isEmpty,
              let inside = paints[key]?.compactMap(\.clip).first,
              let transform = manifest.items[key]?.projection() else { return nil }
        var resolved = [String: UIImage]()
        for (id, name) in manifest.plates {
            guard let url = GameFiles.url(name, "png", game: "Storybook"),
                  let image = UIImage(contentsOfFile: url.path),
                  let cg = image.cgImage, cg.width == 2048, cg.height == 1668 else { return nil }
            resolved[id] = image
        }
        self.manifest = manifest
        plates = resolved
        cache = paints
        // Continue the throat behind the translucent lip. The trace's
        // original hole stops at the lower edge of the 50pt glass collar.
        var mask = inside.applying(transform)
        mask.addLines([CGPoint(x: 605, y: 264), CGPoint(x: 475, y: 264),
                       CGPoint(x: 475, y: 312), CGPoint(x: 605, y: 312)])
        mask.closeSubpath()
        interior = mask
    }

    static func roomFrame(in r: CGRect) -> CGRect {
        // Keep the baked worktop pinned on wide screens, even when its sides crop.
        let k = max(r.width/1024, (Geo.tableY-r.minY)/620, (r.maxY-Geo.tableY)/214)
        return CGRect(x: r.midX-512*k, y: Geo.tableY-620*k, width: 1024*k, height: 834*k)
    }

    func background(_ g: GraphicsContext, rect r: CGRect, moonlit: Bool) {
        g.draw(Image(uiImage: plates[moonlit ? "night" : "day"]!), in: Self.roomFrame(in: r))
    }

    func draw(_ key: String, _ ctx: GraphicsContext, _ target: CGRect? = nil, piece: String? = nil) {
        var g = ctx
        g.concatenate(manifest.items[key]!.projection(target))
        for p in cache[key]! where piece == nil || piece == p.part.piece {
            var l = g
            l.opacity *= p.part.opacity ?? 1
            if let color = p.fill { l.fill(p.path, with: .color(color), style: FillStyle(eoFill: true)) }
            if let color = p.stroke {
                let style = StrokeStyle(lineWidth: p.part.strokeWidth!, lineCap: .round, lineJoin: .round)
                l.stroke(p.path, with: .color(color), style: style)
            }
        }
    }

    func sprite(_ key: String, _ g: GraphicsContext, _ center: CGPoint, _ side: CGFloat) {
        draw(key, g, CGRect(x: center.x-side/2, y: center.y-side/2, width: side, height: side))
    }

    /// A paper keyline under a small effect when it meets matching fur.
    func faceEffect(_ key: String, _ g: GraphicsContext, _ center: CGPoint, _ side: CGFloat) {
        let rect = CGRect(x: center.x-side/2, y: center.y-side/2, width: side, height: side)
        var edge = g
        edge.concatenate(manifest.items[key]!.projection(rect))
        let first = cache[key]![0]
        let width = (first.part.strokeWidth ?? 0) + 14
        edge.stroke(first.path, with: .color(Color(hex: 0xFDF8EE)),
                    style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        draw(key, g, rect)
    }

    private static let bands = [0xE2857E, 0xF2A45A, 0xF4CF65, 0x8CB88E, 0x74B3E0, 0x8E9ED6].map { Color(hex: UInt32($0)) }

    /// The same transformed silhouette drives glass, area and the world-level
    /// pour plane. Do not rotate a baked horizon with the dragged bottle.
    func bottle(_ g: GraphicsContext, _ b: PotionBottle, center: CGPoint, angle: CGFloat,
                scale: CGFloat, time: CGFloat, cork: Bool, mystery: Bool = false) {
        let key = "bottles/" + String(describing: b.bottleShape)
        let local = manifest.items[key]!.projection()
        let pose = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle).scaledBy(x: scale, y: scale)
        let parts = cache[key]!
        let glass = parts[0].path.applying(local.concatenating(pose))
        let rim = parts[1]
        let ink = mystery ? Color(hex: 0x8E9ED6) : rim.stroke!
        let stroke = StrokeStyle(lineWidth: rim.part.strokeWidth!*local.a*scale, lineJoin: .round)
        if !mystery && b.glow > 0.2 {
            g.stroke(glass, with: .color(b.color.c(b.glow*0.22)), lineWidth: scale*11)
        }
        g.fill(glass, with: .color(mystery ? Color(hex: 0xE3E8F8) : parts[0].fill!))
        if !mystery && b.fill > 0.01 {
            var outline: [CGPoint] = []
            glass.forEach { element in
                switch element {
                case let .move(to: point), let .line(to: point), let .curve(to: point, control1: _, control2: _):
                    outline.append(point)
                default: break
                }
            }
            let level = PPoly.level(outline, fill: CGFloat(b.fill))
            let bounds = glass.boundingRect
            let depth = max(0, bounds.maxY-level)
            var inner = g
            inner.clip(to: glass)
            let striped = b.potion == .rainbow || b.potion == .wild
            let cols = striped ? Self.bands : [b.color.c()]
            let offset = b.potion == .wild ? abs(Int(time*0.72)) % cols.count : 0
            for i in cols.indices {
                let dy = depth/CGFloat(cols.count)
                let band = CGRect(x: bounds.minX, y: level+CGFloat(i)*dy, width: bounds.width, height: dy+1)
                inner.fill(Path(band), with: .color(cols[(i+offset)%cols.count]))
            }
            inner.fill(Path(CGRect(x: bounds.minX, y: level, width: bounds.width, height: scale*3)),
                       with: .color(Color(hex: 0xFDF8EE).opacity(0.76)))
            if b.sparkle > 0 || b.mainMagic != nil {
                let mark: String
                switch b.mainMagic {
                case .love?: mark = "heart"
                case .bubble?: mark = "bubble"
                case .fire?: mark = "flame"
                case .frost?: mark = "snowflake"
                case .sleepy?: mark = "moon"
                default: mark = "sparkle"
                }
                inner.clip(to: Path(CGRect(x: bounds.minX, y: level, width: bounds.width, height: depth)))
                let pos = CGPoint(x: bounds.midX, y: level + depth*0.48)
                sprite("code/"+mark, inner, pos, 25*scale)
            }
        }
        g.stroke(glass, with: .color(ink), style: stroke)
        var tool = g
        tool.concatenate(pose)
        // Top of the cap at y=22 in the 120px glyph, pinned to local -78.
        if cork { sprite("code/cork", tool, CGPoint(x: 0, y: -78 + CGFloat(38)/3), 40) }
        if mystery || b.potion != nil {
            sprite("code/sparkle", tool, CGPoint(x: mystery ? 0 : 35, y: mystery ? 10 : -39), 19+3*sin(time*3))
        }
    }

    func drop(_ g: GraphicsContext, _ drop: PDrop) {
        let key = "code/drop"
        var l = g
        let r = drop.r*1.5
        let target = CGRect(x: drop.p.x-r, y: drop.p.y-r, width: 2*r, height: 2*r)
        l.concatenate(manifest.items[key]!.projection(target))
        l.fill(cache[key]![0].path, with: .color(drop.color.c(0.92)))
    }

    func tile(_ g: GraphicsContext, time: CGFloat) {
        let b = PotionBottle(id: 0, r: 142/255, g: 158/255, b: 214/255, fill: 0.64, shape: 0,
                             kind: nil, magic: [:], glow: 0, sparkle: 1)
        bottle(g, b, center: CGPoint(x: 150, y: 170), angle: sin(time*1.4)*0.06, scale: 1.55, time: time, cork: true)
        sprite("code/sparkle", g, CGPoint(x: 72, y: 112), 32)
        sprite("code/bubble", g, CGPoint(x: 213, y: 73), 40)
    }

    func find(_ g: GraphicsContext, id: String) {
        var l = g
        if PotionFind.unicornStickers.contains(id) {
            l.translateBy(x: 0, y: 40)
            l.scaleBy(x: 0.15, y: 0.15)
            if id == "floatingUnicorn" {
                let bubble = CGRect(x: -308, y: -586, width: 616, height: 616)
                l.fill(Path(ellipseIn: bubble), with: .color(Color(hex: 0xDCEEFB).opacity(0.55)))
                l.stroke(Path(ellipseIn: bubble), with: .color(Color(hex: 0x74B3E0)), lineWidth: 16)
            }
            draw("finds/"+id, l, CGRect(x: -282, y: -564, width: 564, height: 564))
        } else {
            l.translateBy(x: 0, y: 4)
            l.scaleBy(x: 0.74, y: 0.74)
            draw("finds/"+id, l, CGRect(x: -63, y: -73, width: 126, height: 126))
            if id == "rainbow" || id == "wild" {
                sprite("code/rainbowArc", l, CGPoint(x: 0, y: 7), 55)
            }
        }
    }
}
