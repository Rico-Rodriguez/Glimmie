import SwiftUI
import UIKit

/// One availability decision for the stage, all portraits, tools, trays and stickers.
/// Nothing in this cache owns simulator state or writes a visit.
final class SalonFlat {
    struct Part: Decodable {
        var d: String
        var fill, stroke, clip, tintRole: String?
        var opacity, strokeWidth: Double?
        var bbox: [Double]
    }

    struct Item: Decodable {
        var category: String
        var coverage: Bool
        var art, artRect, repo, anchor: [Double]
        var placement: [Double]?
        var fit: String
        var parts: [Part]
    }

    struct Plate: Decodable {
        var file: String
        var design: [Double]
    }

    struct Manifest: Decodable {
        static let schemaID = "glimmie.storybook-salon.v1"
        var schema, id: String
        var plates: [String: Plate]
        var dyes: [String]
        var tips, geometry: [String: [Double]]
        var coverage: [String: [String]]
        var items: [String: Item]

        static var expected: [String: [String]] {
            ["client": ["client-hero"],
             "room": ["wallpaper", "wainscot", "floor", "pendant", "vanity-mirror",
                      "counter-ledge", "bottles-left", "bottles-right"],
             "chair": ["chair-back", "chair-front", "chair-base"],
             "tools": SalonTool.allCases.map { "tool-" + $0.rawValue },
             "clips": HairClip.Kind.allCases.map { "clip-" + $0.rawValue } + ["clip-scrunchie"],
             "capeHair": ["cape", "hair-texture"],
             "finds": SalonFind.allCases.map { "find-" + $0.rawValue }]
        }

        static var pins: [String: [Double]] {
            ["stage": [600, Double(DesignCanvas<EmptyView>.designHeight), Double(SalonWorld.k),
                       Double(SalonWorld.headY), Double(SalonWorld.defaultCenterX)],
             "head": [Double(SalonBody.center.x), Double(SalonBody.center.y), Double(SalonBody.rx), Double(SalonBody.ry)],
             "body": [Double(SalonBody.floorY), Double(SalonBody.capeBottom), Double(SalonBody.bodyDepth)],
             "hairline": [128, 232, 70, 3], "capeTop": [436, 34, 100, 0.6, 2.4],
             "tile": [96, 96, 408, 440], "held": [1.3, 1.15]]
        }

        static let rects: [String: [Double]] = [
            "wainscot": [0,0,112,166], "floor": [0,0,176,105.6], "pendant": [-38,65,76,44],
            "vanity-mirror": [-194,82,388,506.3], "counter-ledge": [0,0,1024,30],
            "bottles-left": [-242,-65,106,65], "bottles-right": [148,-69,110,69],
            "tool-scissors": [0,0,100,100], "tool-clips": [0,0,100,100],
            "chair-front": [115,408,370,306], "chair-back": [115,426,370,288],
            "chair-base": [212,698,176,66], "cape": [98,426,404,294],
            "tool-comb": [9,8,79,86], "tool-shampoo": [17,13,57,82], "tool-shower": [10,14,83,86],
            "tool-towel": [10,28,80,57], "tool-dryer": [3,16,89,82], "tool-star-dryer": [0,16,89,82],
            "tool-curler": [9,9,90,90], "tool-straightener": [29,2,42,98],
            "tool-glitter": [26,6,48,88], "tool-grow": [19,7,62,89], "tool-dye": [24,8,64,90],
            "tool-scissor-half": [-5,-49,39,91],
            "clip-bow": [-28,-18,56,36], "clip-flower": [-22,-22,44,44], "clip-daisy": [-22,-22,44,44],
            "clip-star": [-20,-19,40,39], "clip-heart": [-20,-19,40,39],
            "clip-butterfly": [-26,-23,52,46], "clip-pearl": [-21,-8,42,18],
            "clip-ribbon": [-32,-21,64,59], "clip-daenggi": [-18,-14,36,42],
            "clip-royalDaenggi": [-23,-19,46,62], "clip-pastelBow": [-26,-18,52,43],
            "clip-heartJewel": [-26,-17,52,39], "clip-leaf": [-17,-10,34,20],
            "clip-twig": [-21,-14,42,22], "clip-scrunchie": [-24,-17,48,34]
        ]

        static let placements: [String: [Double]] = [
            "tool-scissor-half": [-5,-45.5,33,91], "cape": [132,426,336,294],
            "tool-curler": [25,9,22,90], "tool-comb": [3,1,79,79],
            "tool-glitter": [17,11,66,63], "tool-dye": [24,8,45,90],
            "tool-shampoo": [12,14,53,83], "tool-shower": [19,15,80,70],
            "tool-star-dryer": [2,11,82,82], "tool-dryer": [3,12,88,85]
        ]

        func validationErrors() -> [String] {
            var paths: [String: [Paint]] = [:]
            return validate(into: &paths)
        }

        fileprivate func validate(into paths: inout [String: [Paint]]) -> [String] {
            var errors: [String] = []
            if schema != Self.schemaID || id != "salon" { errors.append("schema/id") }
            if plates.count != 1 || plates["berry"]?.file != "storybook-salon-berry.png"
                || plates["berry"]?.design != [1536,1152] { errors.append("berry plate") }
            if geometry != Self.pins { errors.append("geometry") }
            if dyes != ["#D4829C","#F6DEE6","#E2857E","#F2A45A","#F4CF65","#8CB88E","#8EC7BA",
                        "#74B3E0","#DCEEFB","#8E9ED6","#E3E8F8","#2E4057","#F4EBD9","#C9A47A"] {
                errors.append("dyes")
            }
            if tips.count != SalonTool.allCases.count { errors.append("tips") }
            for tool in SalonTool.allCases where tips[tool.rawValue] != [Double(tool.tip.x), Double(tool.tip.y)] {
                errors.append("tip: \(tool.rawValue)")
            }
            if coverage != Self.expected { errors.append("coverage") }
            let covered = Set(Self.expected.values.flatMap { $0 }).subtracting(["client-hero", "hair-texture", "wallpaper"])
            let required = covered.union(["tool-star-dryer", "tool-scissor-half"])
            if Set(items.keys) != required { errors.append("items") }
            let fixedClips: Set<String> = ["clip-pearl","clip-daisy","clip-royalDaenggi","clip-leaf","clip-twig"]
            for (key, item) in items {
                let rect = Self.rects[key] ?? [-50,-50,100,100]
                let stretch = key.hasPrefix("chair-") || ["cape","clip-pearl","tool-scissor-half",
                    "counter-ledge","wainscot","floor","bottles-left","bottles-right","vanity-mirror"].contains(key)
                if item.coverage != covered.contains(key) || item.parts.isEmpty || item.anchor != [0.5,1]
                    || item.fit != (stretch ? "fill" : "contain") || item.placement != Self.placements[key]
                    || item.art.count != 2 || !item.art.allSatisfy({ $0 > 0 && $0 <= 8192 })
                    || item.repo != rect || !SalonFlat.sane(item.repo) || !SalonFlat.sane(item.artRect)
                    || !SalonFlat.sane(item.placement ?? item.repo) {
                    errors.append("\(key): geometry/coverage")
                }
                let roles = Set(item.parts.compactMap(\.tintRole))
                if key == "cape" {
                    if roles != ["primary","shade"] { errors.append("cape tints") }
                } else if key == "tool-dye" {
                    if roles != ["bristles"] { errors.append("dye bristles") }
                } else if key.hasPrefix("clip-") && !fixedClips.contains(key) {
                    if !roles.contains("primary") || !roles.isSubset(of: ["primary","shade"]) { errors.append("\(key): tint") }
                } else if !roles.isEmpty { errors.append("\(key): unexpected tint") }
                var paints: [Paint] = []
                for part in item.parts {
                    let colors = [part.fill, part.stroke].compactMap { $0 }
                    guard !colors.isEmpty, colors.allSatisfy({ Color(storybookHex: $0) != nil && !Color.isNearBlack(storybookHex: $0) }),
                          (part.opacity ?? 1) > 0, (part.opacity ?? 1) <= 1, part.bbox.count == 4,
                          (part.clip != nil) == (key == "tool-scissor-half"),
                          part.stroke == nil || (part.strokeWidth ?? 0) > 0,
                          part.tintRole == nil || part.fill != nil,
                          let path = StorybookPathParser.path(part.d), !path.isEmpty else {
                        errors.append("\(key): invalid paint"); continue
                    }
                    let clip = part.clip.flatMap { StorybookPathParser.path($0) }
                    if part.clip != nil && clip?.isEmpty != false { errors.append("\(key): clip") }
                    paints.append(Paint(path: path, clip: clip, fill: part.fill.flatMap { Color(storybookHex: $0) },
                                        stroke: part.stroke.flatMap { Color(storybookHex: $0) }, role: part.tintRole,
                                        opacity: part.opacity ?? 1, width: CGFloat(part.strokeWidth ?? 1)))
                }
                paths[key] = paints
            }
            return errors
        }
    }

    fileprivate struct Paint {
        var path: Path
        var clip: Path?
        var fill, stroke: Color?
        var role: String?
        var opacity: Double
        var width: CGFloat
    }

    static let shared: SalonFlat? = {
        guard let url = GameFiles.url("storybook-salon", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return SalonFlat(validating: manifest)
    }()
    static var isAvailable: Bool { shared != nil }
    let manifest: Manifest
    let plate: UIImage
    let dyes: [RGB]
    private let paints: [String: [Paint]]

    init?(validating manifest: Manifest) {
        var paths: [String: [Paint]] = [:]
        guard manifest.validate(into: &paths).isEmpty,
              let url = GameFiles.url("storybook-salon-berry", "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path),
              image.cgImage?.width == 1536, image.cgImage?.height == 1152 else { return nil }
        self.manifest = manifest
        dyes = manifest.dyes.map { RGB(hex: $0) }
        paints = paths
        plate = image
    }

    private static func sane(_ rect: [Double]) -> Bool {
        rect.count == 4 && rect.allSatisfy { abs($0) < 16384 } && rect[2] > 0 && rect[3] > 0
    }

    private static func rect(_ values: [Double]) -> CGRect {
        CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
    }

    func draw(_ id: String, in ctx: GraphicsContext, rect: CGRect? = nil, tint: RGB? = nil, rainbow: Bool = false) {
        guard let item = manifest.items[id], let parts = paints[id] else { return }
        let source = Self.rect(item.artRect)
        let box = rect ?? Self.rect(item.placement ?? item.repo)
        var sx = box.width / source.width, sy = box.height / source.height
        if item.fit != "fill" { sx = min(sx, sy); sy = sx }
        var g = ctx
        let y = box.midY - sy * source.height / 2
        g.translateBy(x: box.midX - sx * source.width / 2, y: y)
        g.scaleBy(x: sx, y: sy)
        g.translateBy(x: -source.minX, y: -source.minY)
        // Keep the clip's authored grip and colors. A solid narrow cut edge
        // follows the main silhouette in the tray, hand and on wet/dry hair.
        if (id == "clip-pearl" || id == "clip-pastelBow"), let silhouette = parts.first?.path {
            g.stroke(silhouette, with: .color(Color(hex: id == "clip-pearl" ? 0xA8825A : 0xB2607A)),
                     style: StrokeStyle(lineWidth: 2.8 / sx, lineCap: .round, lineJoin: .round))
        }
        for p in parts {
            var layer = g
            layer.opacity *= p.opacity
            if let clip = p.clip { layer.clip(to: clip) }
            if var fill = p.fill {
                if let tint, let role = p.role {
                    fill = (role == "shade" ? tint.mul(0.82, 0.82, 0.82) : tint).color
                }
                if rainbow && p.role == "bristles" { stripes(p.path, in: layer) }
                else { layer.fill(p.path, with: .color(fill)) }
            }
            if let stroke = p.stroke {
                layer.stroke(p.path, with: .color(stroke), style: StrokeStyle(lineWidth: p.width, lineCap: .round, lineJoin: .round))
            }
        }
    }

    func stripes(_ path: Path, in ctx: GraphicsContext) {
        let box = path.boundingRect
        let colors = [2, 3, 4, 5, 7, 9]
        var g = ctx
        g.clip(to: path)
        for (i, index) in colors.enumerated() {
            let w = box.width / CGFloat(colors.count)
            g.fill(Path(CGRect(x: box.minX + CGFloat(i) * w, y: box.minY, width: w + 0.3, height: box.height)),
                   with: .color(dyes[index].color))
        }
    }

    /// Keep the plate's window, wallpaper, sunbeam and timber floor together.
    /// Pin the foot of its skirting board to the game's floor, not the viewport.
    func room(_ ctx: GraphicsContext, bounds: CGRect, floorY: CGFloat, center: CGFloat) {
        let scale = max(bounds.width / 1536, (floorY - bounds.minY) / 933, (bounds.maxY - floorY) / 219)
        let frame = CGRect(x: bounds.midX - 768 * scale, y: floorY - 933 * scale,
                           width: 1536 * scale, height: 1152 * scale)
        ctx.draw(Image(uiImage: plate), in: frame)
        let shelfY = floorY - 184
        draw("vanity-mirror", in: ctx, rect: CGRect(x: center - 194, y: 82, width: 388, height: shelfY - 82))
        draw("counter-ledge", in: ctx, rect: CGRect(x: bounds.minX, y: shelfY, width: bounds.width, height: 30))
        draw("bottles-left", in: ctx, rect: CGRect(x: center - 242, y: shelfY - 65, width: 106, height: 65))
        draw("bottles-right", in: ctx, rect: CGRect(x: center + 148, y: shelfY - 69, width: 110, height: 69))
        for x in [center - 252, center + 252] {
            ctx.fill(Path(CGRect(x: x - 1, y: bounds.minY, width: 2, height: 68 - bounds.minY)),
                     with: .color(Color(hex: 0xC9A47A)))
            draw("pendant", in: ctx, rect: CGRect(x: x - 38, y: 65, width: 76, height: 44))
        }
    }

    /// Replay only the two padded arms of the front trace. Replaying the whole
    /// chair would put its high back and seat in front of the client's cape.
    func arms(yaw: CGFloat, in ctx: GraphicsContext) {
        guard cos(yaw) > 0, let front = manifest.items["chair-front"] else { return }
        var g = ctx
        g.translateBy(x: 300, y: 0)
        g.scaleBy(x: SalonBody.bodyScale(yaw), y: 1)
        g.translateBy(x: -300, y: 0)
        let box = Self.rect(front.repo)
        let source = Self.rect(front.artRect)
        var mask = Path()
        for side in [false, true] {
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                let px = side ? 710 - x : x
                return CGPoint(x: box.minX + (px - source.minX) * box.width / source.width,
                               y: box.minY + (y - source.minY) * box.height / source.height)
            }
            var arm = Path()
            arm.move(to: point(0, 438))
            arm.addCurve(to: point(162, 439), control1: point(90, 386), control2: point(142, 373))
            arm.addLine(to: point(183, 522))
            arm.addQuadCurve(to: point(145, 585), control: point(183, 574))
            arm.addLine(to: point(0, 624))
            arm.closeSubpath()
            mask.addPath(arm)
        }
        g.clip(to: mask)
        draw("chair-front", in: g)
    }

    /// Registration points on the grip ends, after fitting into the tool box.
    /// These are paint coordinates only. Scissors have no finger lift.
    static func grip(_ tool: SalonTool) -> CGPoint? {
        switch tool {
        case .comb: return CGPoint(x: 12, y: 68)
        case .shampoo: return CGPoint(x: 33, y: 85)
        case .shower: return CGPoint(x: 89, y: 79)
        case .towel: return CGPoint(x: 50, y: 77)
        case .dryer: return CGPoint(x: SalonToolArt.hasStarDryer ? 58 : 66, y: 85)
        case .straightener: return CGPoint(x: 50, y: 88)
        case .curler: return CGPoint(x: 36, y: 90)
        case .dye: return CGPoint(x: 46, y: 88)
        case .glitter: return CGPoint(x: 50, y: 66)
        case .grow: return CGPoint(x: 50, y: 88)
        case .scissors, .clips: return nil
        }
    }

    /// A lifted item can be shorter than the existing 96–110 pt finger gap.
    /// Tie its grip to the real touch with a two-tone grab cue, behind the art.
    /// Never stretch a sprite or move its active end to close that gap.
    func touchCue(from grip: CGPoint, to finger: CGPoint, in ctx: GraphicsContext) {
        guard hypot(grip.x - finger.x, grip.y - finger.y) > 10 else { return }
        var cord = Path()
        cord.move(to: grip)
        cord.addLine(to: finger)
        ctx.stroke(cord, with: .color(Theme.cream.opacity(0.85)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        ctx.stroke(cord, with: .color(Color(hex: 0xD4829C)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        let dot = Path(ellipseIn: CGRect(x: finger.x - 7, y: finger.y - 7, width: 14, height: 14))
        ctx.fill(dot, with: .color(Color(hex: 0xD4829C)))
        ctx.stroke(dot, with: .color(Theme.cream), lineWidth: 2)
    }

    func tool(_ tool: SalonTool, dye: RGB, rainbow: Bool, open: CGFloat, star: Bool, in ctx: GraphicsContext) {
        if tool == .scissors {
            for side in [-1.0, 1.0] {
                var blade = ctx
                blade.translateBy(x: 50, y: 56)
                blade.rotate(by: .radians(-side * Double(open) * 0.32))
                blade.scaleBy(x: CGFloat(side), y: 1)
                draw("tool-scissor-half", in: blade)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: 46, y: 52, width: 8, height: 8)), with: .color(Theme.lemon))
        } else {
            let id = tool == .dryer && star ? "tool-star-dryer" : "tool-" + tool.rawValue
            draw(id, in: ctx, tint: dye, rainbow: rainbow)
        }
    }
}
