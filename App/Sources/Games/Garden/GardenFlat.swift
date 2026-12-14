import SwiftUI
import UIKit
import ImageIO

struct GardenFlatPart: Decodable {
    let d, fill: String
    let stroke, tintRole: String?
    let strokeWidth: CGFloat?
    let clip: [CGFloat]?
    let opacity: Double
    let bbox: [CGFloat]
}

struct GardenFlatItem: Decodable {
    let category, fit: String
    let coverage: Bool
    let art, artRect, repo, anchor: [CGFloat]
    let parts: [GardenFlatPart]
}

struct GardenFlatFind: Decodable, Equatable {
    let base: String
    let tint: String?
}

private extension Array where Element == CGFloat {
    var gardenRect: CGRect {
        guard count == 4, self[2] > 0, self[3] > 0 else { return .zero }
        return CGRect(x: self[0], y: self[1], width: self[2], height: self[3])
    }

    // Converter bounds include the cubic controls, rounded once to a tenth.
    func matchesGardenBounds(_ r: CGRect) -> Bool {
        count == 4 && !r.isEmpty &&
            zip(self, [r.minX, r.minY, r.width, r.height]).allSatisfy { abs($0 - $1) < 0.051 }
    }
}

fileprivate struct GardenPaint {
    let path: Path
    let fill: Color
    let part: GardenFlatPart
}

struct GardenFlatManifest: Decodable {
    static let schemaID = "glimmie.storybook-garden.v1"
    let schema, id: String
    let coverage, tintSets: [String: [String]]
    let geometry: [String: [CGFloat]]
    let items: [String: GardenFlatItem]
    let finds: [String: GardenFlatFind]
    let plates: [String: String]

    private static var roster: [String: [String]] {
        [
            "plant": PlantKind.allCases.map(\.rawValue),
            "hybrid": HybridKind.allCases.map(\.rawValue),
            "visitor": GVisitorKind.allCases.map(\.rawValue),
            "decor": DecorKind.allCases.map(\.rawValue),
            "tool": ["shovel", "can", "seedPacket", "decorTray"],
            "farmstand": ["bouquet", "jamJar", "basket", "wrapPaper", "ribbon"],
            "growth": ["sprout", "seedling", "bud"],
            "critter": ["butterfly", "ladybug", "bee", "worm"],
            "code": ["fx_heart", "fx_leaf", "fx_moon", "fx_raindrop", "fx_sparkle", "fx_sun", "wish_flower"]
        ]
    }

    private static var dimensions: [String: [[CGFloat]]] {
        let plants: [CGFloat] = [96, 88, 88, 88, 88, 108, 88, 128]
        let hybrids: [CGFloat] = [96, 112, 96, 96, 136, 112]
        let visitors: [CGFloat] = [116, 116, 96, 116, 116, 116, 96]
        return [
            "plant": zip(plants, PlantKind.allCases).map { [$0, $1.height] },
            "hybrid": zip(hybrids, HybridKind.allCases).map { [$0, $1.height] },
            "visitor": zip(visitors, GVisitorKind.allCases).map { [$0, $1.stickerHeight] },
            "decor": DecorKind.allCases.map { [$0.size.width, $0.size.height] },
            "tool": [[70, 196], [206, 128], [64, 84], [56, 46]],
            "farmstand": [[194, 204], [136, 136], [202, 190], [36, 32], [32, 32]],
            "growth": [[24, 16], [40, 40], [52, 72]],
            "critter": [[44, 32], [20, 22], [26, 24], [48, 44]],
            "code": Array(repeating: [100, 100], count: 7)
        ]
    }

    private static var pins: [String: [CGFloat]] {
        typealias F = GGeo.Farmstand
        func point(_ p: CGPoint) -> [CGFloat] { [p.x, p.y] }
        func rect(_ r: CGRect) -> [CGFloat] { [r.minX, r.minY, r.width, r.height] }
        return [
            "stage": [GameChromeLayout.width, GameChromeLayout.height],
            "bed": [GGeo.bedLeft, GGeo.bedRight, GGeo.soilY, GGeo.bedBottom],
            "plotX": GGeo.plotX,
            "yard": [GGeo.fenceTopY, GGeo.yardY, GGeo.yardMinX, GGeo.yardMaxX, GGeo.lawnY],
            "sunPos": point(GGeo.sunPos), "treehouse": point(GGeo.treehouse),
            "benchRect": rect(GGeo.benchRect), "fireflyJar": point(GGeo.fireflyJar),
            "vase": point(GGeo.vase), "flowerCrownSpot": point(GGeo.flowerCrownSpot),
            "basket": point(GGeo.basket), "picnic": point(GGeo.picnic),
            "picnicSize": [GGeo.picnicSize.width, GGeo.picnicSize.height],
            "returnBadge": point(GGeo.returnBadge),
            // Authored plate/preview calibration, independent of the live accessible tray.
            "dock": [371, 465, 559, 653, 740, 636],
            "counterRect": rect(F.counterRect), "customerSeat": point(F.customerSeat),
            "orderBubbleCenter": point(F.orderBubbleCenter), "craftCenter": point(F.craftCenter),
            "craftDropZone": rect(F.craftDropZone), "spritzHome": point(F.spritzHome),
            "press": [F.plungerTopY, F.plungerTravelY], "serveBell": point(F.serveBell),
            "bellRadius": [F.serveBellRadius], "bouquetSlotOffsets": F.bouquetSlotOffsets.flatMap(point),
            "basketSlotOffsets": F.basketSlotOffsets.flatMap(point),
            "wrapSwatchCenters": F.wrapSwatchCenters.flatMap(point),
            "ribbonSwatchCenters": F.ribbonSwatchCenters.flatMap(point),
            "lidSwatchCenters": F.lidSwatchCenters.flatMap(point),
            "tile": [300, 300, 150, 194, 108, 256, 0.82, -0.06, 224, 176, -0.22, 0.78, 244, 66, 18, 56, 74, 12],
            "growth": [0.15, 0.25, 0.5, 0.95], "giant": [1.52, 1.24, 1.32], "spout": [-112, -6]
        ]
    }

    // The number of authored paths is part of each sliced stack's contract.
    // A partially decoded visitor, e.g. a face missing an eye, is not usable.
    private static let counts: [String: [Int]] = [
        "plant": [12, 8, 9, 50, 43, 14, 43, 16], "hybrid": [20, 11, 6, 35, 7, 20],
        "decor": [17, 7, 6, 4, 6, 9, 3, 8, 10, 6, 9, 11],
        "visitor": [9, 7, 8, 9, 9, 12, 29], "growth": [4, 5, 6], "critter": [7, 8, 8, 3],
        "tool": [6, 5, 6, 18], "farmstand": [23, 6, 27, 7, 5], "code": Array(repeating: 1, count: 7)
    ]

    // Colors are not interchangeable across stacks. Validate the actual
    // ink-to-role assignment, not just the presence of each role somewhere.
    private static let tintFamilies: [String: [String: String]] = [
        "plant_sunflower": ["#FFE771": "bloom", "#FFB764": "shade"],
        "plant_tulip": ["#D4829C": "bloom", "#C76B88": "shade", "#914E64": "shade"],
        "plant_daisy": ["#F4EBD9": "bloom", "#E6D7BC": "shade"],
        "plant_lavender": ["#9FB0EF": "bloom", "#8E9ED6": "shade", "#7789CA": "shade"],
        "plant_carrot": ["#F2A45A": "bloom", "#EF9240": "shade", "#C68649": "shade"],
        "plant_tomato": ["#D97169": "bloom", "#F2A45A": "bloom", "#C2655E": "shade", "#EF9240": "shade"],
        "plant_strawberry": ["#C76B88": "bloom", "#F2A45A": "bloom", "#B96D67": "shade"],
        "plant_pumpkin": ["#F2A45A": "bloom", "#D6833A": "shade"],
        "tool_seedPacket": ["#D78F71": "packet"],
        "farmstand_bouquet": ["#FCE8D2": "wrap", "#CEBEAC": "accent", "#D4829C": "ribbon", "#AD6A7F": "knot"],
        "farmstand_ribbon": ["#D4829C": "ribbon", "#AD6A7F": "knot"],
        "farmstand_wrapPaper": ["#F9DCD9": "wrap", "#D4829C": "accent", "#CEBEAC": "fold"]
    ]

    private static func validTints(_ key: String, _ parts: [GardenFlatPart]) -> Bool {
        if key == "farmstand_jamJar" {
            return parts.map(\.tintRole) == ["glass", "stripe", "jam", "stripe", "label", "lid"]
        }
        let family = tintFamilies[key] ?? [:]
        return Set(parts.compactMap(\.tintRole)) == Set(family.values)
            && parts.allSatisfy { $0.tintRole == family[$0.fill] }
    }

    private static func pathByte(_ b: UInt8) -> Bool {
        // Exactly the converter's absolute M/C/Z, comma, sign, decimal and digits.
        b == 77 || b == 67 || b == 90 || (44...46).contains(b) || (48...57).contains(b)
    }

    private static func ink(_ hex: String) -> Bool {
        guard hex.count == 7, hex.first == "#", let rgb = UInt32(hex.dropFirst(), radix: 16),
              !Color.isNearBlack(storybookHex: hex), ![0xFF8FB8, 0xC9B6FF].contains(rgb)
        else { return false }
        return max(rgb >> 16, (rgb >> 8) & 255, rgb & 255) >= 48
    }

    func validationErrors() -> [String] {
        var parsed: [String: [GardenPaint]] = [:]
        return validate(into: &parsed)
    }

    fileprivate func validate(into parsed: inout [String: [GardenPaint]]) -> [String] {
        var errors: [String] = []
        if schema != Self.schemaID || id != "garden" { errors.append("schema/id") }
        let roster = Self.roster
        if coverage != roster { errors.append("coverage") }
        if geometry != Self.pins { errors.append("geometry") }
        if plates != ["backyard": "garden-backyard.png"] { errors.append("plates") }
        let sets = [
            "wrapPaper": WrapPaperStyle.allCases.map(\.rawValue),
            "ribbon": BouquetRibbonColor.allCases.map(\.rawValue),
            "jamLid": JamLidColor.allCases.map(\.rawValue),
            "seedPackets": PlantKind.allCases.map(\.rawValue),
            "orderKinds": FarmstandOrderKind.allCases.map(\.rawValue)
        ]
        if tintSets != sets { errors.append("tints") }
        let tints = ["#D4829C", "#74B3E0", "#8EC7BA", "#D4829C", "#8E9ED6", "#F4CF65", "#FDF8EE", "#F2A45A"]
        var stickers: [String: GardenFlatFind] = [:]
        for (kind, tint) in zip(PlantKind.allCases, tints) {
            stickers[GardenFind.special(kind).rawValue] = GardenFlatFind(base: "plant_" + kind.rawValue, tint: tint)
        }
        for v in GVisitorKind.allCases {
            stickers[v.rawValue] = GardenFlatFind(base: "visitor_" + v.rawValue, tint: nil)
        }
        if finds != stickers || Set(finds.keys) != Set(GardenFind.allCases.map(\.rawValue)) {
            errors.append("finds")
        }
        let sizes = Self.dimensions
        for (category, names) in roster {
            guard let dims = sizes[category], dims.count == names.count,
                  let counts = Self.counts[category], counts.count == names.count else {
                errors.append(category + ": dimensions")
                continue
            }
            let rooted = ["plant", "hybrid", "visitor", "decor", "growth"].contains(category)
            for (index, name) in names.enumerated() {
                let key = category == "code" ? name : category + "_" + name
                guard let item = items[key], item.category == category, item.coverage,
                      item.fit == (rooted ? "containBottom" : "contain"),
                      item.anchor == [0.5, rooted ? 1 : 0.5], item.repo == dims[index],
                      item.art.count == 2, item.art.allSatisfy({ $0 > 0 && $0 <= 2048 }),
                      !item.artRect.gardenRect.isEmpty, item.parts.count == counts[index],
                      Self.validTints(key, item.parts) else {
                    errors.append(key + ": coverage, fit or tints")
                    continue
                }
                let canvas = CGRect(x: 0, y: 0, width: item.art[0], height: item.art[1])
                var crop = CGRect.null
                var paints: [GardenPaint] = []
                for part in item.parts {
                    guard Self.ink(part.fill), let color = Color(storybookHex: part.fill),
                          part.stroke == nil, part.strokeWidth == nil, part.clip == nil,
                          part.opacity > 0, part.opacity <= 1,
                          part.d.first == "M", part.d.last == "Z", part.d.contains("C"),
                          part.d.utf8.allSatisfy(Self.pathByte),
                          let path = StorybookPathParser.path(part.d),
                          part.bbox.matchesGardenBounds(path.cgPath.boundingBox) else {
                        errors.append(key + ": path, bounds or ink")
                        break
                    }
                    crop = crop.union(path.cgPath.boundingBox)
                    paints.append(GardenPaint(path: path, fill: color, part: part))
                }
                // Only the authored lower petal extends two points past its original canvas.
                let flower = key == "wish_flower" && item.art == [100, 100] && item.artRect == [4, 6, 92, 96]
                if !item.artRect.matchesGardenBounds(crop) || !(canvas.contains(crop) || flower) {
                    errors.append(key + ": crop")
                }
                parsed[key] = paints
            }
        }
        if Set(items.keys) != Set(parsed.keys) { errors.append("item set") }
        return errors
    }
}

/// One immutable load for the bed, shop, picker, drawer and sticker book.
/// A corrupt plate or even one bad path disables the entire flat set.
final class GardenFlat {
    static let shared: GardenFlat? = {
        guard let url = GameFiles.url("storybook-garden", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(GardenFlatManifest.self, from: data)
        else { return nil }
        return GardenFlat(validating: manifest)
    }()

    static var isAvailable: Bool { shared != nil }

    let manifest: GardenFlatManifest
    let plate: UIImage
    private let paints: [String: [GardenPaint]]

    static func loadPlate(_ file: String) -> UIImage? {
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard let url = GameFiles.url((file as NSString).deletingPathExtension, "png", game: "Storybook"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let pixels = CGImageSourceCreateImageAtIndex(source, 0, options),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else { return nil }
        return UIImage(cgImage: pixels)
    }

    init?(validating manifest: GardenFlatManifest, loadPlate: (String) -> UIImage? = GardenFlat.loadPlate) {
        var parsed: [String: [GardenPaint]] = [:]
        guard manifest.validate(into: &parsed).isEmpty,
              let file = manifest.plates["backyard"], let plate = loadPlate(file),
              let pixels = plate.cgImage, pixels.width == 2048, pixels.height == 1536 else { return nil }
        self.manifest = manifest
        self.plate = plate
        paints = parsed
    }

    @discardableResult
    static func drawBackdrop(_ ctx: GraphicsContext, in rect: CGRect) -> Bool {
        guard let plate = shared?.plate, !rect.isEmpty else { return false }
        var g = ctx
        g.clip(to: Path(rect))
        let s = max(rect.width / plate.size.width, rect.height / plate.size.height)
        let w = plate.size.width * s, h = plate.size.height * s
        g.draw(Image(uiImage: plate), in: CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2, width: w, height: h))
        return true
    }

    static func fittedRect(_ id: String, in rect: CGRect, bottom: Bool = false) -> CGRect {
        guard let src = shared?.manifest.items[id]?.artRect.gardenRect, !rect.isEmpty else { return .zero }
        let s = min(rect.width / src.width, rect.height / src.height)
        let w = src.width * s, h = src.height * s
        return CGRect(x: rect.midX - w / 2, y: bottom ? rect.maxY - h : rect.midY - h / 2, width: w, height: h)
    }

    @discardableResult
    static func draw(_ ctx: GraphicsContext, _ id: String, in rect: CGRect, bottom: Bool = false,
                     tints: [String: Color] = [:], roles: Set<String>? = nil) -> Bool {
        guard let flat = shared, let paints = flat.paints[id],
              let src = flat.manifest.items[id]?.artRect.gardenRect else { return false }
        let dst = fittedRect(id, in: rect, bottom: bottom)
        guard !dst.isEmpty else { return true }
        var g = ctx
        g.translateBy(x: dst.minX, y: dst.minY)
        g.scaleBy(x: dst.width / src.width, y: dst.height / src.height)
        g.translateBy(x: -src.minX, y: -src.minY)
        let statue = id == "decor_bunny" || id == "decor_unicorn"
        for (index, paint) in paints.enumerated() {
            let p = paint.part
            if let roles, !roles.contains(p.tintRole ?? "") { continue }
            var layer = g
            layer.opacity *= p.opacity
            let fill = p.tintRole.flatMap { tints[$0] } ?? paint.fill
            if statue && index == 0 {
                // Carved stone stays distinct from the live visitors, even on cream.
                layer.stroke(paint.path, with: .color(Theme.timberShade),
                             style: StrokeStyle(lineWidth: 7, lineJoin: .round))
                layer.fill(paint.path, with: .color(Theme.blush), style: FillStyle(eoFill: true))
                layer.clip(to: paint.path, style: FillStyle(eoFill: true))
                let shift = CGAffineTransform(translationX: -src.width * 0.12, y: -src.height * 0.04)
                layer.fill(paint.path.applying(shift), with: .color(Theme.oat), style: FillStyle(eoFill: true))
            } else {
                layer.fill(paint.path, with: .color(fill), style: FillStyle(eoFill: true))
            }
        }
        if statue && roles == nil {
            let base = CGRect(x: src.minX + src.width * 0.08, y: src.maxY - src.height * 0.09,
                              width: src.width * 0.84, height: src.height * 0.09)
            g.fill(Path(roundedRect: base, cornerRadius: 6), with: .color(Theme.timberShade))
            g.fill(Path(roundedRect: CGRect(x: base.minX, y: base.minY, width: base.width, height: base.height * 0.58),
                        cornerRadius: 5), with: .color(Theme.timber))
        }
        return true
    }

    /// Register the head at its simulation height without elongating petals,
    /// lanterns or birdhouses. Only the portion below the cut changes length.
    @discardableResult
    static func drawWithStem(_ ctx: GraphicsContext, _ id: String, in rect: CGRect,
                             split: CGFloat, height: CGFloat, tints: [String: Color] = [:]) -> Bool {
        let fit = fittedRect(id, in: rect, bottom: true)
        guard !fit.isEmpty, split > 0, split < 1, height > fit.height * split else { return false }
        let top = fit.maxY - height
        let cut = top + fit.height * split
        var head = ctx
        head.clip(to: Path(CGRect(x: rect.minX, y: top, width: rect.width, height: cut - top + 0.3)))
        head.translateBy(x: 0, y: top - fit.minY)
        draw(head, id, in: rect, bottom: true, tints: tints)

        var stem = ctx
        stem.clip(to: Path(CGRect(x: rect.minX, y: cut, width: rect.width, height: fit.maxY - cut)))
        stem.translateBy(x: 0, y: fit.maxY)
        stem.scaleBy(x: 1, y: (fit.maxY - cut) / (fit.height * (1 - split)))
        stem.translateBy(x: 0, y: -fit.maxY)
        return draw(stem, id, in: rect, bottom: true, tints: tints)
    }
}
