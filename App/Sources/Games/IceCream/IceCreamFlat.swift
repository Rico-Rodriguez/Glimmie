import SwiftUI
import UIKit

/// One validated kit for the room, individual tools, order cards, drawer and finds.
/// No lazy per-item fallback: any invalid asset disables the whole kit.
final class IceCreamFlat {
    struct Part: Decodable {
        let d: String
        let bbox: [CGFloat]
        let fill, stroke, tintRole: String?
        let clip: [CGFloat]?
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
        let coverage, tints: [String: [String]]
        let items: [String: Item]

        func validationErrors() -> [String] {
            var cache = [String: [Paint]]()
            return validate(into: &cache)
        }

        fileprivate func validate(into cache: inout [String: [Paint]]) -> [String] {
            var errors = [String]()
            if schema != "glimmie.storybook-icecream.v1" { errors.append("schema") }
            if plates != ["parlor-sky": "icecream-parlor-sky"] { errors.append("plate") }
            if coverage != IceCreamFlat.coverage || Set(items.keys) != Set(IceCreamFlat.coverage.values.flatMap { $0 }) {
                errors.append("coverage")
            }
            if geometry != IceCreamFlat.geometry { errors.append("geometry") }
            if tints != IceCreamFlat.tints { errors.append("tints") }
            for (id, item) in items {
                let pin = IceCreamFlat.pin(id)
                guard item.coverage == id, coverage[item.category]?.contains(id) == true,
                      item.fit == pin.fit, item.anchor == [0.5, pin.y],
                      item.art.count == 2, item.art.allSatisfy({ $0 > 0 && $0 <= 2048 }),
                      IceCreamFlat.valid(item.artRect), IceCreamFlat.valid(item.repo),
                      item.artRect[0] >= 0, item.artRect[1] >= 0,
                      item.artRect[0]+item.artRect[2] <= item.art[0],
                      item.artRect[1]+item.artRect[3] <= item.art[1],
                      item.repo == IceCreamFlat.rectangles[id], !item.parts.isEmpty else {
                    errors.append(id); continue
                }
                let role = id == "shape_snowMound" ? "snow" : (id.hasPrefix("shape_") ? "flavor" : nil)
                if item.parts.contains(where: { $0.tintRole != role }) { errors.append(id + " tint") }
                let paints = item.parts.compactMap { Paint($0) }
                if paints.count != item.parts.count { errors.append(id + " paths") }
                cache[id] = paints
            }
            return errors
        }
    }

    static let coverage: [String: [String]] = [
        "stations": ICStation.allCases.map { "station_" + $0.rawValue },
        "bases": ICBase.allCases.map { "base_" + $0.rawValue },
        "flavors": ICFlavor.allCases.flatMap { ["scoop_\($0)", "swirl_\($0)"] } + ["swirl_twist"],
        "toppings": ICTopping.allCases.map { "top_" + $0.rawValue },
        "fruit": ICFruit.allCases.map { "fruit_\($0)" },
        "shapes": ["shape_scoop", "shape_softSwirl", "shape_snowMound", "tool_dipper"],
        "customers": BakeryPalette.customers.map { "cust_" + $0 },
        "code": ["cheeks", "eyes_happy", "eyes_open", "heart_badge", "mouth_open",
                 "mouth_smile", "snowflake", "sparkle", "sprinkle_bit"],
        "finds": IceCreamFind.allCases.map { "find_" + $0.rawValue }
    ]

    static let geometry: [String: [CGFloat]] = {
        func xy(_ p: CGPoint) -> [CGFloat] { [p.x, p.y] }
        func rect(_ r: CGRect) -> [CGFloat] { [r.minX, r.minY, r.width, r.height] }
        return [
            "stage": [1024, 834], "tile": [240, 240], "counterY": [ICGeo.counterY],
            "standX": [ICGeo.standX], "nozzle": xy(ICGeo.nozzle), "dockY": [ICGeo.dockY],
            "window": rect(ICGeo.window), "serveBell": xy(ICGeo.serveBell),
            "customer": xy(ICGeo.customer), "customerScale": [ICGeo.customerScale],
            "handOff": xy(ICGeo.handOff), "tubs": ICGeo.tubs.flatMap(xy),
            "tubRX": [ICGeo.tubRX], "tubRY": [ICGeo.tubRY], "well": xy(ICGeo.well),
            "softButtons": ICGeo.softButtons.flatMap(xy), "softButtonR": [ICGeo.softButtonR],
            "snowNozzle": xy(ICGeo.snowNozzle), "snowButton": xy(ICGeo.snowButton),
            "snowButtonR": [ICGeo.snowButtonR], "snowChamber": rect(ICGeo.snowChamber),
            "snowIceTray": rect(ICGeo.snowIceTray), "jarHome": xy(ICGeo.jarHome),
            "jarH": [ICGeo.jarH], "jarBottomHW": [ICGeo.jarBottomHW], "jarTopHW": [ICGeo.jarTopHW],
            "blendButton": xy(ICGeo.blendButton), "bins": ICGeo.bins.flatMap(xy),
            "milkHome": xy(ICGeo.milkHome), "floor": ICBase.allCases.map(\.floor),
            "rim": ICBase.allCases.map(\.rim), "depth": ICBase.allCases.map(\.depth),
            "radius": ICFruit.allCases.map(\.radius)
        ]
    }()

    static let tints: [String: [String]] = {
        func hex(_ c: ICColor) -> String { RGB(c.r, c.g, c.b).hexString }
        return [
            "flavor": ICFlavor.allCases.map { hex($0.color) },
            "soft": ICSoft.allCases.map { hex($0.colors.0) },
            "softSecond": ICSoft.allCases.map { hex($0.colors.1) },
            "fruit": ICFruit.allCases.map { hex($0.juice) },
            "sauce": ICTopping.allCases.compactMap { $0.sauceColor.map(hex) }
        ]
    }()

    static func pin(_ id: String) -> (fit: String, y: CGFloat) {
        if id.hasPrefix("base_") { return ("containTop", 0) }
        if ["station_", "shape_", "scoop_", "swirl_"].contains(where: { id.hasPrefix($0) }) {
            return ("containBottom", 1)
        }
        return ("contain", 0.5)
    }

    static let rectangles: [String: [CGFloat]] = {
        var result = [String: [CGFloat]]()
        func pinSizes(_ category: String, _ sizes: [[CGFloat]]) {
            for (id, size) in zip(coverage[category]!, sizes) {
                result[id] = [-size[0]/2, -size[1]*pin(id).y] + size
            }
        }
        pinSizes("stations", [[432,284], [604,280], [340,330], [420,340]])
        pinSizes("bases", ICBase.allCases.map { [$0.rim*2, $0.depth] })
        pinSizes("fruit", ICFruit.allCases.map { [$0.radius*2, $0.radius*2] })
        pinSizes("toppings", [[72,34], [80,54], [80,54], [64,54], [38,40], [38,80],
                              [52,88], [46,32], [46,32], [46,32], [46,32], [82,52]])
        pinSizes("shapes", [[88,88], [92,112], [128,96], [152,152]])
        pinSizes("flavors", coverage["flavors"]!.map { $0.hasPrefix("scoop_") ? [88,88] : [92,112] })
        pinSizes("customers", Array(repeating: [400,440], count: 8))
        pinSizes("code", Array(repeating: [80,80], count: 9))
        pinSizes("finds", Array(repeating: [100,100], count: 6))
        return result
    }()

    private static func valid(_ a: [CGFloat]) -> Bool {
        a.count == 4 && a.allSatisfy { $0.isFinite && abs($0) <= 4096 } && a[2] > 0 && a[3] > 0
    }

    fileprivate struct Paint {
        let part: Part
        let path: Path
        let fill, stroke: Color?

        init?(_ p: Part) {
            guard p.fill != nil || p.stroke != nil, p.bbox.count == 4, p.clip == nil,
                  p.bbox[2] >= 0, p.bbox[3] >= 0, p.bbox[2] + p.bbox[3] > 0,
                  (p.opacity ?? 1) > 0, (p.opacity ?? 1) <= 1,
                  p.stroke == nil || (p.strokeWidth ?? 0) > 0,
                  [p.fill, p.stroke].compactMap({ $0 }).allSatisfy({
                      $0.count == 7 && $0.first == "#" && UInt32($0.dropFirst(), radix: 16) != nil &&
                      !Color.isNearBlack(storybookHex: $0)
                   }),
                  let parsed = StorybookPathParser.path(p.d), !parsed.isEmpty else { return nil }
            part = p
            path = parsed
            fill = p.fill.map { RGB(hex: $0).color }
            stroke = p.stroke.map { RGB(hex: $0).color }
        }
    }

    static let shared: IceCreamFlat? = {
        guard let url = GameFiles.url("storybook-icecream", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let m = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return IceCreamFlat(validating: m)
    }()
    static var isAvailable: Bool { shared != nil }
    let manifest: Manifest
    let plate: UIImage
    private let cache: [String: [Paint]]

    init?(validating manifest: Manifest) {
        var paints = [String: [Paint]]()
        guard manifest.validate(into: &paints).isEmpty,
              let url = GameFiles.url("icecream-parlor-sky", "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path),
              let cg = image.cgImage, cg.width == 1536, cg.height == 1152 else { return nil }
        self.manifest = manifest
        plate = image
        cache = paints
    }

    // Use the same edge for the order, the dock and the dispenser label.
    static func paleTopping(_ id: String) -> Bool {
        id == "top_whip" || id == "top_condensedMilk"
    }

    /// Contain each static sprite; explicit stretch is for live sim surfaces
    /// (the rim and foot, moving scoop profile) or split machine panels only.
    func draw(_ id: String, _ ctx: GraphicsContext, _ destination: CGRect? = nil,
              tint: ICColor? = nil, stretch: Bool = false, crop: CGRect? = nil) {
        guard let item = manifest.items[id], let paints = cache[id] else { return }
        let a = item.artRect, r = item.repo
        let dest = destination ?? CGRect(x: r[0], y: r[1], width: r[2], height: r[3])
        let src = crop ?? CGRect(x: 0, y: 0, width: 1, height: 1)
        let sx = dest.width/(a[2] * src.width), sy = dest.height/(a[3] * src.height)
        let x = stretch ? sx : min(sx, sy), y = stretch ? sy : min(sx, sy)
        var g = ctx
        if crop != nil { g.clip(to: Path(dest)) }
        g.translateBy(x: dest.minX + (dest.width-a[2]*src.width*x)*item.anchor[0],
                      y: dest.minY + (dest.height-a[3]*src.height*y)*item.anchor[1])
        g.scaleBy(x: x, y: y)
        g.translateBy(x: -a[0]-src.minX*a[2], y: -a[1]-src.minY*a[3])
        let pale = Self.paleTopping(id)
        if pale, let body = paints.first {
            // Size the keyline in source space so it follows the sample at 32–60pt.
            g.stroke(body.path, with: .color(Theme.timberShade),
                     style: StrokeStyle(lineWidth: a[2] * 0.075, lineCap: .round, lineJoin: .round))
        }
        for p in paints {
            var b = g
            b.opacity *= p.part.opacity ?? 1
            if let tint, p.part.tintRole != nil {
                let shadow = p.part.fill == "#E6D7BC" || p.part.fill == "#DCF2EC"
                let shade = p.part.tintRole == "snow" ? ICColor(0xDCEEFB) : tint.shade(-0.14)
                b.fill(p.path, with: .color(shadow ? shade.color : tint.color))
            } else if let color = p.fill {
                let fold = pale && p.part.fill == "#E6D7BC"
                b.fill(p.path, with: .color(fold ? Theme.timber : color))
            }
            if let color = p.stroke {
                b.stroke(p.path, with: .color(color), style: StrokeStyle(lineWidth: p.part.strokeWidth ?? 1,
                                                                        lineCap: .round, lineJoin: .round))
            }
        }
    }
}
