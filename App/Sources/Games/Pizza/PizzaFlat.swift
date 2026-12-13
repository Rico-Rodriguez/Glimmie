import SwiftUI
import UIKit

/// All surfaces, including the tray, tile and sticker book, share one immutable gate.
final class PizzaFlat {
    struct Part: Decodable {
        var d: String
        var bbox: [Double]
        var fill, stroke, tintRole, clip: String?
        var strokeWidth, opacity: Double?
    }

    struct Item: Decodable {
        var category, fit: String
        var coverage: Bool
        var art, artRect, repo, anchor: [Double]
        var parts: [Part]
    }

    struct Manifest: Decodable {
        var schema, id: String
        var coverage: [String: [String]]
        var fills, plates: [String: String]
        var geometry, profiles, poses: [String: [Double]]
        var items: [String: Item]

        func validationErrors() -> [String] {
            var cache = [String: [Paint]]()
            return validate(into: &cache)
        }

        fileprivate func validate(into cache: inout [String: [Paint]]) -> [String] {
            var errors = [String]()
            if schema != "glimmie.storybook-pizza.v1" || id != "pizza" { errors.append("schema") }
            if plates != ["pizzeria-wall": "pizza-pizzeria-wall"] { errors.append("plate") }
            if geometry != PizzaFlat.geometry || poses != PizzaFlat.poses { errors.append("geometry") }
            if coverage != PizzaFlat.coverage || Set(items.keys) != Set(PizzaFlat.boxes.keys) { errors.append("coverage") }
            if fills != PizzaFlat.fills { errors.append("fills") }
            if Set(profiles.keys) != Set(CrustShape.allCases.map(\.rawValue)) { errors.append("crusts") }
            for shape in CrustShape.allCases {
                // The SVG samples were quantized to a tenth of a design point.
                let radii = profiles[shape.rawValue] ?? []
                if radii.count != PizzaSim.n || zip(radii, shape.profile).contains(where: { abs($0 - Double($1)) > 0.0004 }) {
                    errors.append(shape.rawValue + " profile")
                }
            }
            for (name, item) in items {
                guard let box = PizzaFlat.boxes[name],
                      item.art == box.0, item.artRect == box.1, item.repo == box.2,
                      item.fit == box.3, !item.parts.isEmpty,
                      item.anchor == [0.5, item.category == "props" ? 0.5 : -box.2[1]/box.2[3]],
                      item.coverage == (item.category != "extras"), coverage[item.category]?.contains(name) == true
                else { errors.append(name + " registration"); continue }
                var roles: Set<String> = []
                if item.category == "crusts" { roles = ["dough", "rim"] }
                if name == "cheesePile" { roles = ["cheese"] }
                if name == "sauceBrush" || name == "sauceBowl" { roles = ["sauce"] }
                if Set(item.parts.compactMap(\.tintRole)) != roles { errors.append(name + " roles") }
                let paints = item.parts.compactMap { Paint($0) }
                if paints.count != item.parts.count { errors.append(name + " paths") }
                cache[name] = paints
            }
            return errors
        }
    }

    static let geometry: [String: [Double]] = {
        func pair(_ point: CGPoint) -> [Double] { [Double(point.x), Double(point.y)] }
        return [
            "design": [Double(PGeo.designWidth), Double(PGeo.designHeight)], "center": pair(PGeo.center),
            "disc": [Double(PGeo.maxR), Double(PGeo.rim), Double(PGeo.half), Double(PGeo.grid), 246],
            "customer": pair(PGeo.customer), "mouth": pair(PGeo.mouth), "card": pair(PGeo.card),
            "actionButton": pair(PGeo.actionButton), "dock": [Double(PGeo.dockY)],
            "window": [190, 104, 304, 400, 440, 0.46],
            "oven": pair(PGeo.ovenCenter) + [Double(PGeo.ovenScale), Double(PGeo.ovenSquash), PGeo.bakeTime],
            "arch": [110, 914, 512, 430, 402], "fire": [315, 300, 315, 338], "tile": [300, 138, 162, 110]
        ]
    }()
    static let coverage: [String: [String]] = [
        "toppings": ToppingKind.allCases.map(\.rawValue),
        "crusts": CrustShape.allCases.map(\.rawValue),
        "tools": ["rollingPin", "sauceBrush", "cheeseShaker", "topping", "cutter"],
        "props": ["oven", "counter"],
        "customers": PizzaOrder.customers,
        "finds": PizzaFind.allCases.map(\.rawValue),
        "extras": ["peel", "sauceBowl", "starCutter", "cornCheeseBowl", "flourSack"],
        "code": ["doughBall", "cheesePile", "saucePool", "sparkle", "heartFX", "flame", "steam", "cheeseBubble", "flourPuff"]
    ]
    static let poses: [String: [Double]] = [
        "rollingPin": [0, 0, -0.35, 1],
        "sauceBrush": [0, 0, -0.42, 0.78],
        "cheeseShaker": [18, -54, -0.36, 0.78],
        "topping": [0, 0, 0, 1.18],
        "cutter": [0, 0, -0.35, 0.88]
    ]
    static let fills = [
        "rawDough": "#F4EBD9",
        "bakedDough": "#F2A45A",
        "rawRim": "#FCE8D2",
        "bakedRim": "#D6833A",
        "tomato": "#E2857E",
        "tomatoShade": "#C2655E",
        "garlicWhite": "#FDF8EE",
        "garlicWhiteShade": "#F4EBD9",
        "goguma": "#F4CF65",
        "gogumaShade": "#D9AE3B",
        "cheese": "#F4CF65",
        "cream": "#FDF2CC",
        "parsley": "#8CB88E"
    ]
    // Source dimensions, painted crop, local destination anchored at zero, fit.
    private static let boxes: [String: ([Double], [Double], [Double], String)] = [
        "pepperoni": ([214, 216], [13, 14, 187, 188], [-23, -23, 46, 46], "contain"),
        "mushroom": ([218, 204], [14, 14, 190, 176], [-24, -22, 48, 44], "contain"),
        "olive": ([208, 207], [14, 13, 180, 180], [-12, -12, 24, 24], "contain"),
        "pepper": ([230, 196], [14, 14, 202, 169], [-23, -13.5, 46, 27], "contain"),
        "pineapple": ([214, 190], [14, 14, 186, 162], [-15, -14, 30, 28], "contain"),
        "basil": ([193, 185], [14, 14, 165, 158], [-22, -23, 44, 46], "contain"),
        "tomato": ([225, 224], [14, 14, 197, 196], [-21, -21, 42, 42], "contain"),
        "ham": ([193, 193], [14, 14, 165, 165], [-17, -15, 34, 30], "contain"),
        "goguma": ([226, 205], [14, 14, 199, 177], [-21, -21, 42, 42], "contain"),
        "cornCheese": ([346, 368], [14, 14, 318, 340], [-20.5, -19, 41, 38], "contain"),
        "round": ([480, 480], [-240, -240, 480, 480], [-240, -240, 480, 480], "contain"),
        "heart": ([480, 480], [-240, -240, 480, 480], [-240, -240, 480, 480], "contain"),
        "star": ([480, 480], [-240, -240, 480, 480], [-240, -240, 480, 480], "contain"),
        "kitty": ([480, 480], [-240, -240, 480, 480], [-240, -240, 480, 480], "contain"),
        "rollingPin": ([292, 90], [14, 14, 264, 62], [-116, -23, 232, 46], "fill"),
        "sauceBrush": ([162, 260], [-38, -34, 76, 236], [-38, -34, 76, 236], "contain"),
        "cheeseShaker": ([209, 207], [14, 14, 181, 181], [-62, -40, 124, 80], "fill"),
        "cutter": ([137, 255], [-36, -36, 72, 230], [-36, -36, 72, 230], "contain"),
        "oven": ([1024, 834], [0, 0, 1024, 834], [0, 0, 1024, 834], "fill"),
        "counter": ([1024, 834], [0, 0, 1024, 834], [0, 0, 1024, 834], "fill"),
        "firstPizza": ([200, 200], [-100, -100, 200, 200], [-50, -50, 100, 100], "contain"),
        "doughTosser": ([200, 200], [-100, -100, 200, 200], [-50, -50, 100, 100], "contain"),
        "woodFiredChef": ([200, 200], [-100, -100, 200, 200], [-50, -50, 100, 100], "contain"),
        "cheesePull": ([200, 200], [-100, -100, 200, 200], [-50, -50, 100, 100], "contain"),
        "threeStarPizzaiolo": ([200, 200], [-100, -100, 200, 200], [-50, -50, 100, 100], "contain"),
        "masterChef": ([200, 200], [-100, -100, 200, 200], [-50, -50, 100, 100], "contain"),
        "peel": ([239, 145], [14, 14, 211, 119], [-39, -26, 78, 52], "contain"),
        "sauceBowl": ([162, 161], [14, 14, 134, 133], [-30, -22, 60, 44], "contain"),
        "starCutter": ([137, 254], [-36, -36, 72, 230], [-36, -36, 72, 230], "contain"),
        "cornCheeseBowl": ([209, 207], [14, 14, 181, 180], [-62, -40, 124, 80], "fill"),
        "flourSack": ([160, 182], [14, 14, 132, 154], [-32, -32, 64, 64], "contain"),
        "doughBall": ([362, 364], [14, 14, 334, 336], [-106, -106, 212, 212], "contain"),
        "cheesePile": ([351, 361], [13, 14, 325, 333], [-62, -40, 124, 80], "contain"),
        "saucePool": ([363, 362], [14, 13, 335, 336], [-60, -60, 120, 120], "contain"),
        "sparkle": ([100, 100], [-50, -50, 100, 100], [-50, -50, 100, 100], "contain"),
        "heartFX": ([100, 100], [-50, -50, 100, 100], [-50, -50, 100, 100], "contain"),
        "flame": ([100, 100], [-50, -50, 100, 100], [-50, -50, 100, 100], "contain"),
        "steam": ([100, 100], [-50, -50, 100, 100], [-50, -50, 100, 100], "contain"),
        "cheeseBubble": ([100, 100], [-50, -50, 100, 100], [-50, -50, 100, 100], "contain"),
        "flourPuff": ([100, 100], [-50, -50, 100, 100], [-50, -50, 100, 100], "contain")
    ]

    fileprivate struct Paint {
        let part: Part
        let path: Path
        let fill: RGB?
        let stroke: Color?

        init?(_ p: Part) {
            guard p.fill != nil || p.stroke != nil, p.bbox.count == 4,
                  p.bbox[2] >= 0, p.bbox[3] >= 0, p.bbox[2] + p.bbox[3] > 0,
                  (p.opacity ?? 1) > 0, (p.opacity ?? 1) <= 1,
                  p.stroke == nil || (p.strokeWidth ?? 0) > 0,
                  p.clip == (p.tintRole == "rim" ? "disc" : nil),
                  [p.fill, p.stroke].compactMap({ $0 }).allSatisfy({
                      !Color.isNearBlack(storybookHex: $0) && !["#FF8FB8", "#FF9EC0", "#C9B6FF"].contains($0.uppercased())
                  }),
                  p.d.first == "M", p.d.utf8.allSatisfy({ (48...57).contains($0) || [77, 67, 90, 44, 45, 46, 32].contains($0) }),
                  let parsed = StorybookPathParser.path(p.d), !parsed.isEmpty else { return nil }
            part = p
            path = parsed
            fill = p.fill.map { RGB(hex: $0) }
            stroke = p.stroke.map { RGB(hex: $0).color }
        }
    }

    static let shared: PizzaFlat = {
        guard let url = GameFiles.url("storybook-pizza", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let m = try? JSONDecoder().decode(Manifest.self, from: data),
              let valid = PizzaFlat(validating: m) else { return PizzaFlat() }
        return valid
    }()
    let manifest: Manifest?
    let plate: UIImage?
    private let cache: [String: [Paint]]
    var isAvailable: Bool { manifest != nil }

    private init() { manifest = nil; plate = nil; cache = [:] }

    init?(validating m: Manifest) {
        var paints = [String: [Paint]]()
        guard m.validate(into: &paints).isEmpty,
              let url = GameFiles.url("pizza-pizzeria-wall", "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path),
              let cg = image.cgImage, cg.width == 2048, cg.height == 1668 else { return nil }
        manifest = m
        plate = image
        cache = paints
    }

    @discardableResult
    func draw(_ key: String, _ ctx: GraphicsContext, in rect: CGRect? = nil,
              sauce: SauceKind? = nil, roast: Double = 0) -> Bool {
        guard let item = manifest?.items[key], let paints = cache[key] else { return false }
        let r = item.repo, a = item.artRect
        let dest = rect ?? CGRect(x: r[0], y: r[1], width: r[2], height: r[3])
        let sx = dest.width / a[2], sy = dest.height / a[3]
        let x = item.fit == "fill" ? sx : min(sx, sy)
        let y = item.fit == "fill" ? sy : min(sx, sy)
        var g = ctx
        g.translateBy(x: dest.minX + (dest.width-a[2]*x)*item.anchor[0],
                      y: dest.minY + (dest.height-a[3]*y)*item.anchor[1])
        g.scaleBy(x: x, y: y)
        g.translateBy(x: -a[0], y: -a[1])
        for paint in paints {
            var b = g
            b.opacity *= paint.part.opacity ?? 1
            if paint.part.clip == "disc", let disc = paints.first { b.clip(to: disc.path) }
            if var rgb = paint.fill {
                if paint.part.tintRole == "sauce", let sauce { rgb = Self.inks[sauce.rawValue]! }
                if key == "mushroom" {
                    // A sand cap vanishes on raw dough. Keep the gills darker through roasting.
                    if paint.part.fill == "#E6D7BC" { rgb = Self.mushroomCap }
                    if paint.part.fill == "#C7927B" { rgb = Self.cocoa }
                }
                if roast > 0 { rgb = rgb.mix(Self.cocoa, roast * 0.19) }
                b.fill(paint.path, with: .color(rgb.color))
            }
            if let stroke = paint.stroke {
                let edge = paint.part.tintRole == "rim" ? Self.rawCrust.color : stroke
                b.stroke(paint.path, with: .color(edge), style: StrokeStyle(
                    lineWidth: paint.part.strokeWidth ?? 1, lineCap: .round, lineJoin: .round))
            }
        }
        return true
    }

    // The manifest keeps the source swatches for validation. Resolve the rim
    // here for both the traced picker and the live deformable dough.
    static let rawCrust = RGB(hex: "#D78F71")
    static let mushroomCap = RGB(hex: "#C9A47A")
    static let inks = fills.mapValues { RGB(hex: $0) }
    static let cocoa = RGB(hex: "#5B534C")
    static let shade = Color(hex: 0xA8825A)
    static let paper = Color(hex: 0xFDF8EE)
    static let navy = Color(hex: 0x2E4057)
    static let gold = Color(hex: 0xF4CF65)
    static let rose = Color(hex: 0xE2857E)
    static let apricot = Color(hex: 0xF2A45A)
}
