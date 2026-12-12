import SwiftUI
import UIKit

/// A flat pack is an all-or-nothing resource, including the day plate and
/// every face, live-design mask, station split and selectable tray item.
final class FairiesFlat {
    struct Part: Codable {
        var d: String
        var fill, stroke: String?
        var strokeWidth, opacity: Double?
        var bbox: [Double]
        var tintRole, clip: String?
    }

    struct Face: Codable {
        var eyes: [[Double]]
        var mouth: [Double]
        var cover: String
    }

    struct Split: Codable {
        var back, front: [Double]
    }

    struct Item: Codable {
        var category: String
        var coverage: Bool
        var art, artRect, repo, anchor: [Double]
        var fit: String
        var parts: [Part]
        var face: Face?
        var hairTint, wingMask: String?
        var split: Split?

        var repoRect: CGRect { FairiesFlat.rect(repo) }

        func transform(to box: CGRect, stretch: Bool) -> CGAffineTransform {
            let source = FairiesFlat.rect(artRect)
            var sx = box.width / source.width, sy = box.height / source.height
            if !stretch && fit == "contain" {
                sx = min(sx, sy)
                sy = sx
            }
            return CGAffineTransform(a: sx, b: 0, c: 0, d: sy,
                                     tx: box.midX - source.midX * sx,
                                     ty: box.midY - source.midY * sy)
        }
    }

    struct Manifest: Codable {
        static let schemaID = "glimmie.storybook-fairies.v1"
        var schema: String
        var items: [String: Item]
        var plates: [String: String]
        var geometry: [String: [Double]]
        var coverage: [String: [String]]

        /// Derive the inventory from the gameplay enums, not from metadata
        /// supplied by the same file as the artwork.
        static var required: [String: [String]] {
            let kinds = FairyKind.allCases.map(\.rawValue)
            let names: [String: [String]] = [
                "fairy": kinds,
                "hair": ["twinPuffs", "twinTails", "curls", "bob", "braidCrown"],
                "acc": FairyAccessory.allCases.map(\.rawValue),
                "wing": kinds,
                "station": CompactSpot.allCases.map(\.rawValue),
                "stationIcon": FairyStation.allCases.map(\.rawValue),
                "teapot": TeaNectar.allCases.map(\.rawValue),
                "treat": FairyTeaTreatKind.allCases.map(\.rawValue),
                "wish": FairyWish.allCases.map(\.rawValue) + ["thoughtBubble"],
                "topper": WandTopper.allCases.map(\.rawValue),
                "shaft": WandShaft.allCases.map(\.rawValue),
                "ribbon": WandRibbon.allCases.map(\.rawValue),
                "stamp": WingStampKind.allCases.map(\.rawValue),
                "tool": ["brush", "glitterBottle", "wipeSponge", "wandBuilder"],
                "sugarStar": SugarStarKind.allCases.map(\.rawValue),
                "find": FairiesFind.allCases.map(\.rawValue),
                "eyes": ["open", "closed", "happy", "sleepy"],
                "mouth": ["smile", "open", "o"],
                "tea": ["serveBell"]
            ]
            var required: [String: [String]] = [:]
            for (category, values) in names {
                let separator = category == "eyes" || category == "mouth" ? "_" : "-"
                required[category] = values.map { category + separator + $0 }
            }
            return required
        }

        static var pinned: [String: [Double]] {
            func point(_ p: CGPoint) -> [Double] { [Double(p.x), Double(p.y)] }
            let span = FGeo.salonWingHalfSpan
            var pins: [String: [Double]] = [
                "stage": [Double(GameChromeLayout.width), Double(GameChromeLayout.height)],
                "compactCenter": point(FGeo.compactCenter),
                "compactSize": [Double(FGeo.compactWidth), Double(FGeo.compactHeight)],
                "carouselCenter": point(FGeo.carouselCenter),
                "chandelierCenter": point(FGeo.chandelierCenter),
                "returnDropY": [Double(FGeo.returnDropY)],
                "returnBadge": point(FGeo.returnBadgeCenter),
                "wingCenter": [0, 10], "wingHalfSpan": [46, 34],
                "salonWingCenter": point(FGeo.salonWingCenter),
                "salonWingHalfSpan": [Double(span.width), Double(span.height)],
                "salonMirrorCenter": point(FGeo.salonMirrorCenter),
                "wandCenter": point(FGeo.salonWandCenter),
                "wandFairy": point(FGeo.salonWandFairyCenter) + [1.65],
                "wandTip": [40, -11], "wandTail": [20, 20],
                "teaFairy": point(FGeo.teaFairyCenter) + [1.72],
                "teaWish": point(FGeo.teaWishBubbleCenter),
                "teaTable": point(FGeo.teaTableCenter),
                "teaCup": point(FGeo.teaCupCenter),
                "teaPlate": point(FGeo.teaPlateCenter),
                "finds": [-50, -50, 100, 100], "tileFairy": [150, 166, 1.72],
                "bow": [18, -32, 0.28, 0.72], "crown": [0, -44, 0, 0.75],
                "flower": [-19, -30, 0, 0.75], "starClip": [17, -27, 0, 0.70],
                "daenggiRibbon": [20, -26, 0, 0.75]
            ]
            for spot in CompactSpot.allCases {
                pins[spot.rawValue] = point(spot.center) + point(spot.fairyOffset) + [Double(spot.hitRadius)]
            }
            for nectar in TeaNectar.allCases {
                pins[nectar.rawValue] = point(FGeo.teapotShelfCenter(for: nectar))
            }
            return pins
        }

        func validationErrors() -> [String] {
            var cache = [String: Sprite]()
            return validate(into: &cache)
        }

        fileprivate func validate(into cache: inout [String: Sprite]) -> [String] {
            var errors: [String] = []
            if schema != Self.schemaID { errors.append("schema") }
            if plates != ["berry": "fairies-berry.png"] { errors.append("berry plate") }
            for (key, values) in Self.pinned where geometry[key] != values {
                errors.append("geometry: \(key)")
            }
            let required = Self.required
            if coverage != required { errors.append("coverage") }
            for (category, ids) in required {
                for id in ids where items[id]?.category != category || items[id]?.coverage != true {
                    errors.append("missing \(id)")
                }
            }
            let covered = Set(required.values.flatMap { $0 })
            // These staged extras are also live: a treasure, the hanbok
            // tea setting, and the wand halo cannot fall back individually.
            for id in ["scene-chandelier", "tea-cupPlate", "fx_glow"] where items[id] == nil {
                errors.append("missing \(id)")
            }
            if items.count != 128 { errors.append("vector inventory") }
            guard errors.isEmpty else { return errors }
            for (id, item) in items {
                if item.coverage != covered.contains(id) { errors.append("\(id) coverage") }
                guard item.art.count == 2, item.art.allSatisfy({ $0 > 0 && $0.isFinite }),
                      FairiesFlat.validRect(item.artRect), FairiesFlat.validRect(item.repo),
                      item.anchor == (item.category == "fairy" ? [0.5, 1] : [0.5, 0.5]),
                      item.fit == (["fairy", "wing", "station"].contains(item.category) ? "fill" : "contain"),
                      !item.parts.isEmpty else {
                    errors.append("\(id) fit or parts")
                    continue
                }
                if item.category == "fairy" {
                    guard let face = item.face, face.eyes.count == 2,
                          (face.eyes + [face.mouth]).allSatisfy({
                              FairiesFlat.validRect($0) && item.repoRect.contains(FairiesFlat.rect($0))
                          }),
                          face.eyes[0][0] < face.eyes[1][0],
                          face.mouth[1] > max(face.eyes[0][1], face.eyes[1][1]),
                          !Color.isNearBlack(storybookHex: face.cover),
                          let hair = item.hairTint, !Color.isNearBlack(storybookHex: hair),
                          abs(item.repoRect.midX) < 0.01,
                          abs(item.repoRect.minY + 56) < 0.01, abs(item.repoRect.maxY - 39) < 0.01 else {
                        errors.append("\(id) face or pose")
                        continue
                    }
                }
                if item.category == "station", !Self.validStation(id, item) {
                    errors.append("\(id) station split or placement")
                }
                if item.category == "wing", item.repo != [-248, -184, 496, 368] {
                    errors.append("\(id) salon placement")
                }
                if item.category == "find", item.repo != geometry["finds"] {
                    errors.append("\(id) find placement")
                }
                guard let sprite = Sprite(item) else {
                    errors.append("\(id) invalid path, clip, paint or mask")
                    continue
                }
                if (item.category == "fairy" || item.category == "wing")
                    && sprite.mask == nil { errors.append("\(id) missing wing mask") }
                cache[id] = sprite
            }
            return errors
        }

        private static func validStation(_ id: String, _ item: Item) -> Bool {
            let pose: [Double], cut: Double
            switch id {
            case "station-cloudBed": pose = [-70, -55, 140, 100]; cut = 0
            case "station-rainbowSwing": pose = [-78, -53, 156, 113]; cut = 38
            case "station-teacupBath": pose = [-78, -35, 156, 80]; cut = -10
            case "station-treatTable": pose = [-70, -43, 140, 96]; cut = -6
            case "station-danceStage": return item.repo == [-74, 4, 148, 44] && item.split == nil
            default: return false
            }
            guard let split = item.split, item.repo == pose else { return false }
            return split.back == [pose[0], pose[1], pose[2], cut - pose[1]]
                && split.front == [pose[0], cut, pose[2], pose[1] + pose[3] - cut]
        }
    }

    private static func rect(_ a: [Double]) -> CGRect {
        guard a.count == 4 else { return .zero }
        return CGRect(x: a[0], y: a[1], width: a[2], height: a[3])
    }

    private static func validRect(_ a: [Double]) -> Bool {
        a.count == 4 && a.allSatisfy(\.isFinite) && a[2] > 0 && a[3] > 0
    }

    fileprivate struct Paint {
        let path: Path
        let clip: Path?
        let fill, stroke: Color?
        let role: String?
        let opacity, lineWidth: Double

        init?(_ part: Part) {
            guard FairiesFlat.validRect(part.bbox),
                  part.fill != nil || part.stroke != nil,
                  (0...1).contains(part.opacity ?? 1),
                  part.stroke == nil || (part.strokeWidth ?? 0) > 0,
                  [part.fill, part.stroke].compactMap({ $0 }).allSatisfy({ !Color.isNearBlack(storybookHex: $0) }),
                  let parsed = StorybookPathParser.path(part.d), !parsed.isEmpty else { return nil }
            path = parsed
            if let d = part.clip {
                guard let parsed = StorybookPathParser.path(d), !parsed.isEmpty else { return nil }
                clip = parsed
            } else { clip = nil }
            fill = part.fill.map { RGB(hex: $0).color }
            stroke = part.stroke.map { RGB(hex: $0).color }
            opacity = part.opacity ?? 1
            lineWidth = part.strokeWidth ?? 0
            role = part.tintRole
            if let role, role != "main" && role != "shade" { return nil }
        }
    }

    fileprivate struct Sprite {
        let paints: [Paint]
        let mask: Path?

        init?(_ item: Item) {
            paints = item.parts.compactMap { Paint($0) }
            guard paints.count == item.parts.count else { return nil }
            if let d = item.wingMask {
                guard let path = StorybookPathParser.path(d), !path.boundingRect.isEmpty else { return nil }
                mask = path
            } else { mask = nil }
        }
    }

    static let shared: FairiesFlat? = {
        guard let url = GameFiles.url("storybook-fairies", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return FairiesFlat(validating: manifest)
    }()
    static var isAvailable: Bool { shared != nil }

    let manifest: Manifest
    let plate: UIImage
    private let sprites: [String: Sprite]

    init?(validating manifest: Manifest) {
        var cache = [String: Sprite]()
        guard manifest.validate(into: &cache).isEmpty,
              let url = GameFiles.url("fairies-berry", "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path),
              let cg = image.cgImage, cg.width == 1536, cg.height == 1152 else { return nil }
        self.manifest = manifest
        self.plate = image
        self.sprites = cache
    }

    @discardableResult
    static func drawPlate(in ctx: GraphicsContext, rect: CGRect) -> Bool {
        guard let image = shared?.plate else { return false }
        let s = max(rect.width / image.size.width, rect.height / image.size.height)
        let w = image.size.width * s, h = image.size.height * s
        var g = ctx
        g.clip(to: Path(rect))
        g.draw(Image(uiImage: image), in: CGRect(x: rect.midX - w / 2, y: rect.midY - h / 2,
                                                width: w, height: h))
        return true
    }

    /// A tint only affects explicitly marked fills, never skin, eyes, traces,
    /// or the stored pen/glitter colours passed to FairyWingPainter.
    @discardableResult
    static func draw(_ id: String, in ctx: GraphicsContext, rect: CGRect,
                     tint: String? = nil, stretch: Bool = false) -> Bool {
        guard let art = shared, let item = art.manifest.items[id],
              let sprite = art.sprites[id], !rect.isEmpty else { return false }
        var g = ctx
        g.concatenate(item.transform(to: rect, stretch: stretch))
        let rgb = tint.map { RGB(hex: $0) }
        let main = rgb?.color, shade = rgb?.mul(0.8, 0.8, 0.8).color
        for paint in sprite.paints {
            var pg = g
            if let clip = paint.clip { pg.clip(to: clip) }
            if paint.opacity < 1 { pg.opacity *= paint.opacity }
            if let fill = paint.fill {
                let tintColor: Color?
                switch paint.role {
                case "main": tintColor = main
                case "shade": tintColor = shade
                default: tintColor = nil
                }
                pg.fill(paint.path, with: .color(tintColor ?? fill))
            }
            if let stroke = paint.stroke {
                pg.stroke(paint.path, with: .color(stroke),
                          style: StrokeStyle(lineWidth: CGFloat(paint.lineWidth),
                                             lineCap: .round, lineJoin: .round))
            }
        }
        return true
    }

    static func hairTint(_ kind: FairyKind) -> String {
        shared?.manifest.items["fairy-" + kind.rawValue]?.hairTint ?? "#5B534C"
    }

    @discardableResult
    static func drawStation(_ spot: CompactSpot, front: Bool, in ctx: GraphicsContext) -> Bool {
        let id = "station-" + spot.rawValue
        guard let item = shared?.manifest.items[id] else { return false }
        var g = ctx
        if let split = item.split {
            // Complementary hard cutlines meet even at fractional stage scale.
            let clipRect = rect(front ? split.front : split.back)
            g.clip(to: Path(clipRect), style: FillStyle(antialiased: false))
        } else if front {
            return true  // dance platform is entirely behind the dancer
        }
        return draw(id, in: g, rect: item.repoRect)
    }

    @discardableResult
    static func drawAccessory(_ accessory: FairyAccessory, in ctx: GraphicsContext,
                              headScale: CGFloat = 1) -> Bool {
        guard let pose = shared?.manifest.geometry[accessory.rawValue] else { return false }
        var g = ctx
        g.scaleBy(x: headScale, y: headScale)
        g.translateBy(x: CGFloat(pose[0]), y: CGFloat(pose[1]))
        g.rotate(by: .radians(pose[2]))
        // Fit art within the on-head mount, not the square tray box:
        // the flower and star fasten below their centers. This keeps the
        // original mount points and clears both stage and pinned eyes.
        let side: CGFloat, y: CGFloat
        switch accessory {
        case .bow: side = 24; y = 0
        case .crown: side = 28; y = 0
        case .flower: side = 23; y = -6
        case .starClip: side = 21; y = -9
        case .daenggiRibbon: side = 21; y = 0
        }
        let d = side * 1.2 * CGFloat(pose[3])
        return draw("acc-" + accessory.rawValue, in: g,
                    rect: CGRect(x: -d / 2, y: y - d / 2, width: d, height: d))
    }

    /// Only the exposed wing pixels are paintable. The body, hair, face,
    /// and dress are already baked into the foreground of the single.
    /// This *additional* clip never moves or shrinks canonical saved points.
    func wingMask(for id: String, in rect: CGRect) -> Path? {
        guard let item = manifest.items[id], let mask = sprites[id]?.mask else { return nil }
        return mask.applying(item.transform(to: rect, stretch: item.category == "wing"))
    }

    private func overlay(_ design: FairyWingDesign, kind: FairyKind, mask: Path,
                         center: CGPoint, span: CGSize,
                         time: Double, in ctx: GraphicsContext) {
        var clipped = ctx
        clipped.clip(to: mask, style: FillStyle(eoFill: true))
        let p = kind.palette
        FairyWingPainter.drawWings(clipped, wingCenter: center, wingHalfSpan: span,
                                   baseHex: p.wing, innerHex: p.wingInner, outlineHex: p.dressAccent,
                                   design: design, time: time, showVeins: false, drawBase: false)
    }

    @discardableResult
    static func drawSalonWings(_ kind: FairyKind, in ctx: GraphicsContext,
                               design: FairyWingDesign?, time: Double) -> Bool {
        let center = FGeo.salonWingCenter, span = FGeo.salonWingHalfSpan
        let id = "wing-" + kind.rawValue
        let box = CGRect(x: center.x - span.width, y: center.y - span.height,
                         width: span.width * 2, height: span.height * 2)
        guard let art = shared, draw(id, in: ctx, rect: box, stretch: true) else { return false }
        if let design, !design.isEmpty, let mask = art.wingMask(for: id, in: box) {
            art.overlay(design, kind: kind, mask: mask, center: center, span: span, time: time, in: ctx)
        }
        return true
    }

    @discardableResult
    static func drawFairy(_ kind: FairyKind, mood: FairyMood, blink: Bool,
                          in ctx: GraphicsContext, design: FairyWingDesign? = nil,
                          time: Double = 0, pinned: Bool = false) -> Bool {
        let id = "fairy-" + kind.rawValue
        guard let art = shared, let item = art.manifest.items[id], let face = item.face else { return false }
        let box = item.repoRect
        if let design, !design.isEmpty, let mask = art.wingMask(for: id, in: box) {
            // Complementary hard clips split the *same* traced art without
            // double-painting translucent edges. Draw the authored body last.
            let style = FillStyle(eoFill: true, antialiased: false)
            var wings = ctx
            wings.clip(to: mask, style: style)
            draw(id, in: wings, rect: box)
            let center = CGPoint(x: 0, y: pinned ? 12 : 10)
            let span = CGSize(width: pinned ? 44 : 46, height: 34)
            art.overlay(design, kind: kind, mask: mask, center: center,
                        span: span, time: time, in: wings)
            var foreground = ctx
            var inverse = Path(box.insetBy(dx: -1, dy: -1))
            inverse.addPath(mask)
            foreground.clip(to: inverse, style: style)
            draw(id, in: foreground, rect: box)
        } else {
            draw(id, in: ctx, rect: box)
        }

        // Replace all baked expressions, including open eyes and the smile.
        // The two cheek planes stay untouched, and sleepy/giggle ignore blink.
        let eyes: String, mouth: String
        switch mood {
        case .giggle: eyes = "eyes_happy"; mouth = "mouth_open"
        case .sleepy: eyes = "eyes_sleepy"; mouth = "mouth_o"
        case .happy, .yum, .celebrate:
            eyes = blink ? "eyes_closed" : "eyes_open"
            mouth = mood == .celebrate ? "mouth_open" : "mouth_smile"
        }
        let cover = RGB(hex: face.cover).color
        let left = rect(face.eyes[0]), right = rect(face.eyes[1])
        for eye in [left, right] {
            let patch = eye.insetBy(dx: -eye.width * 0.09, dy: -eye.height * 0.09)
            ctx.fill(Path(ellipseIn: patch), with: .color(cover))
        }
        let lips = rect(face.mouth)
        ctx.fill(Path(lips.insetBy(dx: -0.4, dy: -0.4)), with: .color(cover))
        if eyes == "eyes_open" {
            // The authored pair has 26 × 38 eyes at x = 35 and 85.
            // Register each half to its own detected center. Stretching the
            // pair to the full measured span flattened wide-set eyes.
            let scale = max(6.5, left.height, right.height) * 1.06 / 38
            for (index, eye) in [left, right].enumerated() {
                let origin = eye.midX - (index == 0 ? 13 : 63) * scale
                let pair = CGRect(x: origin, y: eye.midY - 19 * scale,
                                  width: 76 * scale, height: 38 * scale)
                var half = ctx
                half.clip(to: Path(CGRect(x: eye.midX - 19 * scale, y: pair.minY - 0.4,
                                          width: 38 * scale, height: pair.height + 0.8)))
                draw(eyes, in: half, rect: pair)
            }
        } else {
            let pair = left.union(right)
            draw(eyes, in: ctx, rect: pair.insetBy(dx: 0, dy: pair.height * 0.25), stretch: true)
        }
        // A smile's short box would squash the open mouth or shrink the O
        // into a dot. Grow only the painted plane, never the cover patch.
        var mouthBox = lips
        if mouth != "mouth_smile" {
            let h = mouth == "mouth_o" ? 3.0 : min(3.3, lips.width * 30 / 44)
            mouthBox = lips.insetBy(dx: 0, dy: (lips.height - h) / 2)
        }
        draw(mouth, in: ctx, rect: mouthBox)
        return true
    }
}
