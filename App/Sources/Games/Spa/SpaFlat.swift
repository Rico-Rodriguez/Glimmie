import SwiftUI
import UIKit

/// One gate for the whole bathroom, including the drawer and sticker book.
/// Paths and plate are resolved once; a partial kit never reaches a painter.
final class SpaFlat {
    struct Part: Decodable {
        let d: String
        let bbox: [CGFloat]
        let fill, stroke, tintRole, piece, feature: String?
        let strokeWidth: CGFloat?
        let opacity: Double?
    }

    struct Item: Decodable {
        let category, coverage, fit: String
        let art, artRect, repo, anchor: [CGFloat]
        let parts: [Part]
    }

    struct Manifest: Decodable {
        let schema: String
        let plates: [String: String]
        let geometry: [String: [CGFloat]]
        let coverage, dock, tints: [String: [String]]
        let items: [String: Item]

        func validationErrors() -> [String] {
            var cache = [String: [Paint]]()
            return validate(into: &cache)
        }

        fileprivate func validate(into cache: inout [String: [Paint]]) -> [String] {
            var errors = [String]()
            if schema != "glimmie.storybook-spa.v1" { errors.append("schema") }
            if plates != ["sky": "spa-sky"] { errors.append("plate") }
            if coverage != SpaFlat.coverage || Set(items.keys) != Set(SpaFlat.coverage.values.flatMap { $0 }) {
                errors.append("coverage")
            }
            if dock != SpaFlat.dock { errors.append("dock") }
            if tints != SpaFlat.tints { errors.append("tints") }
            if geometry != SpaFlat.geometry { errors.append("geometry") }
            for (id, item) in items {
                let bottom = ["claw-foot", "tub-back", "tub-front", "water-surface"].contains(id)
                let fit = bottom ? (id == "claw-foot" ? "containBottom" : "fill") : "contain"
                guard item.coverage == id, coverage[item.category]?.contains(id) == true,
                      item.fit == fit, item.anchor == [0.5, bottom ? 1 : 0.5],
                      item.art.count == 2, item.art.allSatisfy({ $0 > 0 && $0 <= 2048 }),
                      SpaFlat.valid(item.artRect), SpaFlat.valid(item.repo),
                      item.repo == SpaFlat.rectangles[id], !item.parts.isEmpty else {
                    errors.append(id); continue
                }
                let expected = SpaFlat.role(id)
                let roles = Set(item.parts.compactMap(\.tintRole))
                if roles != Set([expected].compactMap { $0 }) { errors.append(id + " tint") }
                let pieces = Set(item.parts.compactMap(\.piece))
                if let required = SpaFlat.pieces[id], pieces != required { errors.append(id + " pieces") }
                if item.category == "hero" {
                    let features = item.parts.compactMap(\.feature)
                    if !features.contains("mouth") || features.filter({ $0 == "eyes" }).count < 2 {
                        errors.append(id + " swaps")
                    }
                }
                let pathParts = item.parts.compactMap { Paint($0) }
                if pathParts.count != item.parts.count { errors.append(id + " paths") }
                cache[id] = pathParts
            }
            return errors
        }
    }

    static let masks = ["cucumber", "strawberry", "honey", "blueberry"]
    static let coverage: [String: [String]] = [
        "hero": ["happy", "zen", "surprised", "sneeze", "giggle", "cozy"].map { "girl-spa-" + $0 },
        "tub": ["tub-back", "tub-front", "claw-foot", "faucet", "mirror", "wall-shelf"],
        "toys": ToyKind.allCases.map { "toy-" + $0.rawValue },
        "bombs": BombKind.allCases.map { "bomb-" + $0.rawValue } + ["bomb-base"],
        "masks": masks.map { "mask-" + $0 },
        "tools": ["soap", "sponge", "shower", "cucumbers", "towel", "sheepTowel", "mist", "wand", "mask"].map { "tool-" + $0 },
        "code": ["water-surface", "bubble-cluster", "foam-cluster", "steam-curl", "sparkle"],
        "finds": SpaFind.allCases.map { "find-" + $0.rawValue },
        "extras": ["overlay-cucumbers-on-eyes", "spa-swimsuit"]
    ]
    static let dock: [String: [String]] = [
        "fizz": BombKind.allCases.map { SpaDockItem.bomb($0).id } + ["soap"],
        "wash": FoamTint.allCases.map { SpaDockItem.sponge($0).id } + ["shower"],
        "pamper": MaskKind.allCases.map { SpaDockItem.mask($0).id } + ["cucumbers", "towel", "sheepTowel", "mist"],
        "toys": ToyKind.allCases.map { SpaDockItem.toy($0).id } + ["wand"]
    ]
    static let tints = [
        "bomb": ["#E2857E", "#F4CF65", "#74B3E0", "#8EC7BA", "#8E9ED6", "#D4829C", "#F4CF65"],
        "mask": ["#8CB88E", "#D4829C", "#F4CF65", "#8E9ED6"],
        "foam": ["#FDF8EE", "#D4829C", "#8E9ED6", "#8EC7BA"]
    ]
    static let pieces: [String: Set<String>] = [
        "mirror": ["frame", "glass", "glass-shade", "sill"],
        "faucet": ["pipe", "spout", "shade", "handle", "mouth"],
        "tool-mask": ["jar", "lid", "label", "brush"]
    ]
    static let geometry: [String: [CGFloat]] = {
        func pair(_ p: CGPoint) -> [CGFloat] { [p.x, p.y] }
        func box(_ r: CGRect) -> [CGFloat] { [r.minX, r.minY, r.width, r.height] }
        var g: [String: [CGFloat]] = [
            "stage": [GameChromeLayout.width, GameChromeLayout.height],
            "tub": [SGeo.tubL, SGeo.tubR, SGeo.tubBottom, SGeo.lipY, SGeo.fullY, SGeo.floorY],
            "columns": [CGFloat(SGeo.columns), SGeo.colW],
            "handle": pair(SGeo.handle), "spout": pair(SGeo.spout),
            "plugRing": pair(SGeo.plugRing), "drain": pair(SGeo.drain),
            "mirror": box(SGeo.mirror), "wish": pair(SGeo.wishBubbleCenter),
            "doll": [SGeo.dollScale, SGeo.dollOrigin.x, (SGeo.dollOrigin.y*10).rounded()/10, SGeo.bodyL, SGeo.bodyR, SGeo.chinY],
            "head": pair(SGeo.headC) + [SGeo.headRX, SGeo.headRY],
            "features": SGeo.eyes.flatMap(pair) + pair(SGeo.nose) + pair(SGeo.mouth),
            "mask": box(SGeo.maskRect), "grid": [CGFloat(SGeo.maskCols), CGFloat(SGeo.maskRows)],
            "tile": [300, 300, 34, 152, 232, 104], "density": ToyKind.allCases.map(\.density)
        ]
        for toy in ToyKind.allCases { g[toy.rawValue] = [toy.half.width, toy.half.height] }
        return g
    }()
    static let rectangles: [String: [CGFloat]] = {
        var r: [String: [CGFloat]] = [
            "tub-back": [100, 400, 784, 228], "tub-front": [100, 446, 784, 198],
            "claw-foot": [-22, 634, 44, 44], "mirror": geometry["mirror"]!,
            "wall-shelf": [799, 167, 192, 76], "faucet": [791, 292, 60, 156],
            "water-surface": [122, 468, 740, 156], "spa-swimsuit": [-65, -90, 130, 180],
            "overlay-cucumbers-on-eyes": [0, 0, 600, 900]
        ]
        for key in coverage["hero"]! { r[key] = [0, 0, 600, 900] }
        for key in coverage["bombs"]! { r[key] = [-28, -28, 56, 56] }
        for key in coverage["masks"]! { r[key] = geometry["mask"] }
        for key in coverage["finds"]! { r[key] = [-50, -50, 100, 100] }
        for key in coverage["code"]! where key != "water-surface" { r[key] = [-40, -40, 80, 80] }
        for toy in ToyKind.allCases {
            let h = toy.half
            r["toy-" + toy.rawValue] = [-h.width, -h.height, 2*h.width, 2*h.height]
        }
        let tools: [[CGFloat]] = [[68,112], [113,105], [74,136], [110,84], [142,98],
                                  [154,92], [86,120], [68,147], [100,88]]
        for (id, size) in zip(coverage["tools"]!, tools) { r[id] = [-size[0]/2, -size[1]/2] + size }
        return r
    }()

    static func role(_ id: String) -> String? {
        if id.hasPrefix("bomb-") { return "bomb" }
        if id.hasPrefix("mask-") || id == "tool-mask" { return "mask" }
        return ["tool-sheepTowel": "sheep", "tool-sponge": "sponge",
                "foam-cluster": "foam", "water-surface": "water"][id]
    }

    private static func valid(_ a: [CGFloat]) -> Bool {
        a.count == 4 && a.allSatisfy { $0.isFinite && abs($0) <= 4096 } && a[2] > 0 && a[3] > 0
    }

    fileprivate struct Paint {
        let part: Part
        let path: Path
        let fill, stroke: Color?

        init?(_ p: Part) {
            guard p.fill != nil || p.stroke != nil, p.bbox.count == 4,
                  p.bbox[2] >= 0, p.bbox[3] >= 0, p.bbox[2] + p.bbox[3] > 0,
                  (p.opacity ?? 1) > 0, (p.opacity ?? 1) <= 1,
                  p.stroke == nil || (p.strokeWidth ?? 0) > 0,
                  [p.fill, p.stroke].compactMap({ $0 }).allSatisfy({ !Color.isNearBlack(storybookHex: $0) }),
                  let parsed = StorybookPathParser.path(p.d), !parsed.isEmpty else { return nil }
            part = p
            path = parsed
            fill = p.fill.map { RGB(hex: $0).color }
            stroke = p.stroke.map { RGB(hex: $0).color }
        }
    }

    static let shared: SpaFlat? = {
        guard let url = GameFiles.url("storybook-spa", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let m = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return SpaFlat(validating: m)
    }()
    static var isAvailable: Bool { shared != nil }
    let manifest: Manifest
    let plate: UIImage
    private let cache: [String: [Paint]]

    var mirrorGlass: Path? {
        cache["mirror"]?.first(where: { $0.part.piece == "glass" })?.path
    }

    init?(validating manifest: Manifest) {
        var paints = [String: [Paint]]()
        guard manifest.validate(into: &paints).isEmpty,
              let url = GameFiles.url("spa-sky", "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path),
              let cg = image.cgImage, cg.width == 1536, cg.height == 1152 else { return nil }
        self.manifest = manifest
        plate = image
        cache = paints
    }

    func background(_ ctx: GraphicsContext, _ r: CGRect) {
        // The floor seam is at 955/1152. Cover both sides of the floor
        // anchor independently so wide screens cannot lift the claw feet.
        let floor: CGFloat = 661
        let k = max(r.width / plate.size.width, (floor-r.minY)/955, (r.maxY-floor)/197)
        let w = plate.size.width * k, h = plate.size.height * k
        var g = ctx
        g.clip(to: Path(r))
        g.translateBy(x: r.midX, y: floor-955*k)
        g.scaleBy(x: -1, y: 1)
        g.draw(Image(uiImage: plate), in: CGRect(x: -w/2, y: 0, width: w, height: h))
    }

    func draw(_ id: String, _ ctx: GraphicsContext, _ destination: CGRect? = nil,
              tint: Color? = nil, native: Bool = false, include: (Part) -> Bool = { _ in true }) {
        guard let item = manifest.items[id], let paints = cache[id] else { return }
        var g = ctx
        if !native {
            let a = item.artRect, r = item.repo
            let dest = destination ?? CGRect(x: r[0], y: r[1], width: r[2], height: r[3])
            let sx = dest.width/a[2], sy = dest.height/a[3]
            let x = item.fit == "fill" ? sx : min(sx, sy)
            let y = item.fit == "fill" ? sy : min(sx, sy)
            let dx = (dest.width-a[2]*x)*item.anchor[0], dy = (dest.height-a[3]*y)*item.anchor[1]
            g.translateBy(x: dest.minX+dx, y: dest.minY+dy)
            g.scaleBy(x: x, y: y)
            g.translateBy(x: -a[0], y: -a[1])
        }
        for p in paints where include(p.part) {
            var b = g
            b.opacity *= p.part.opacity ?? 1
            if let color = (p.part.tintRole != nil ? tint : nil) ?? p.fill {
                b.fill(p.path, with: .color(color))
            }
            if let color = p.stroke {
                b.stroke(p.path, with: .color(color), style: StrokeStyle(lineWidth: p.part.strokeWidth ?? 1,
                                                                        lineCap: .round, lineJoin: .round))
            }
        }
    }
}
