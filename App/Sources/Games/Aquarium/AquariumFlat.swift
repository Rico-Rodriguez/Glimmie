import SwiftUI
import UIKit

/// Load the entire chapter together. No paint call decodes files or parses paths.
final class AquariumFlat {
    struct Part: Codable {
        var d: String
        var fill, stroke, tintRole, feature: String?
        var strokeWidth: CGFloat?
        var opacity: Double
    }

    struct Item: Codable {
        var size, ink, anchor: [CGFloat]
        var fit: String
        var parts: [Part]
        var eyes: [[CGFloat]]?
        var mouth, ring: [CGFloat]?
        var tints: [String]?
    }

    struct Manifest: Codable {
        static let schemaID = "glimmie.storybook-aquarium.v1"
        var schema: String
        var coverage: [String: [String]]
        var geometry: [String: [CGFloat]]
        var plates: [String: String]
        var items: [String: Item]

        static var required: [String: [String]] {
            let eggs = AquaEggPalette.allCases.map { String(describing: $0) }
            let code = "eye_open eye_closed eye_happy mouth_o mouth_smile cheeks bubble sparkle heart flake pearlPellet mossPatch"
            return [
                "fish": FishKind.allCases.map(\.rawValue),
                "rare": FishKind.allCases.map { AquaFind.rare($0).rawValue },
                "decor": AquaDecorKind.allCases.map(\.artName),
                "visitors": AVisitorKind.allCases.map(\.rawValue),
                "hidden": AquaHiddenSpotKind.allCases.map(\.rawValue),
                "tools": ["food","wiper","hoop","net","egg","fish","decor"],
                "code": code.components(separatedBy: " ") + eggs.map { "egg_" + $0 },
                "eggs": eggs, "finds": AquaFind.allCases.map(\.rawValue),
                "dock": AquaSlot.allCases.map(\.rawValue)
            ]
        }

        static var pins: [String: [CGFloat]] {
            let r = AGeo.tank
            return [
                "stage": [GameChromeLayout.width, GameChromeLayout.height],
                "tank": [r.minX, r.minY, r.width, r.height], "hood": [AGeo.hoodTop],
                "water": [AGeo.waterY], "bottom": [AGeo.bottomY], "drawer": [AGeo.drawerY],
                // Authored plate/preview calibration; interactive dock controls use AquaSlot.spot.
                "dock": [314, 406, 498, 590, 682, 774, 740],
                "tile": [300,156,140,1.88], "growth": [0.55,0.78,1],
                "reach": AVisitorKind.allCases.map(\.reach),
                "sticker": AVisitorKind.allCases.map(\.stickerScale)
            ]
        }
    }

    struct Paint {
        let path: Path
        let fill, stroke: Color?
        let part: Part

        init?(_ p: Part) {
            guard (p.fill != nil || p.stroke != nil), p.opacity > 0, p.opacity <= 1,
                  p.stroke == nil || (p.strokeWidth ?? 0) > 0,
                  [p.fill,p.stroke].compactMap({ $0 }).allSatisfy({ !Color.isNearBlack(storybookHex: $0) }),
                  p.feature == nil || p.feature == "eye" || p.feature == "mouth",
                  p.tintRole == nil || p.tintRole == "main" || p.tintRole == "shade",
                  p.d.first == "M", let path = StorybookPathParser.path(p.d), !path.isEmpty else { return nil }
            self.path = path
            part = p
            fill = p.fill.map { RGB(hex: $0).color }
            stroke = p.stroke.map { RGB(hex: $0).color }
        }
    }

    static let shared: AquariumFlat? = {
        guard let url = GameFiles.url("storybook-aquarium", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let m = try? JSONDecoder().decode(Manifest.self, from: data) else { return nil }
        return AquariumFlat(validating: m)
    }()
    static var isAvailable: Bool { shared != nil }
    let manifest: Manifest
    let images: [String: UIImage]
    private let paths: [String: [Paint]]

    init?(validating m: Manifest) {
        guard m.schema == Manifest.schemaID, m.coverage == Manifest.required,
              m.geometry == Manifest.pins, m.items.count == 69, m.plates.count == 3 else { return nil }
        var images = [String: UIImage]()
        for id in ["room-console", "reef-tank", "reef-tank-night"] {
            let name = "aquarium-" + id
            let room = id == "room-console"
            guard m.plates[id] == name + ".png",
                  let url = GameFiles.url(name, "png", game: "Storybook"),
                  let image = UIImage(contentsOfFile: url.path), let cg = image.cgImage,
                  cg.width == (room ? 2048 : 1864), cg.height == (room ? 1668 : 1148) else { return nil }
            images[id] = image
        }
        var cache = [String: [Paint]]()
        for group in ["fish","rare","decor","visitors","hidden","tools","code"] {
            for (index,name) in (m.coverage[group] ?? []).enumerated() {
                let key = group + "/" + name
                let feet = group == "decor" || group == "hidden"
                guard let it = m.items[key], it.fit == "contain", it.anchor == [0.5, feet ? 1 : 0.5],
                      it.size.count == 2, it.size.allSatisfy({ $0.isFinite && $0 > 0 }),
                      it.ink.count == 4, it.ink.allSatisfy(\.isFinite), it.ink[2] > 0, it.ink[3] > 0,
                      !it.parts.isEmpty else { return nil }
                if group == "fish" || group == "rare" {
                    let k = FishKind.allCases[index]
                    guard it.size == [k.length + k.tailLength, k.height],
                          let eyes = it.eyes, eyes.count == ([4,8,9,10].contains(index) ? 2 : 1),
                          let mouth = it.mouth, mouth.count == 3, mouth[2] >= 0,
                          (eyes + [mouth]).allSatisfy({ a in
                              a.count == 3 && a[0] >= it.ink[0] && a[0] <= it.ink[0]+it.ink[2]
                                  && a[1] >= it.ink[1] && a[1] <= it.ink[1]+it.ink[3]
                          }), eyes.allSatisfy({ $0[2] > 0 }),
                          it.parts.contains(where: { $0.tintRole == "main" }),
                          it.parts.contains(where: { $0.feature == "eye" }) else { return nil }
                    if group == "fish" {
                        guard let tints = it.tints, tints.count == 2,
                              tints.allSatisfy({ !Color.isNearBlack(storybookHex: $0) }) else { return nil }
                    }
                }
                if group == "decor" {
                    let size = AquaDecorKind.allCases[index].size
                    guard it.size == [size.width, size.height] else { return nil }
                }
                if key == "tools/hoop" && it.ring != [98,97,83] { return nil }
                if key == "tools/net" && it.ring != [102,73,59] { return nil }
                let paints = it.parts.compactMap { Paint($0) }
                guard paints.count == it.parts.count else { return nil }
                cache[key] = paints
            }
        }
        manifest = m
        self.images = images
        paths = cache
    }

    func sprite(_ key: String, _ ctx: GraphicsContext, _ w: CGFloat? = nil, _ h: CGFloat? = nil,
                at p: CGPoint = .zero, bottom: Bool? = nil, variant: Int = 0,
                sleep: Bool = false, gulp: Bool = false) {
        guard let item = manifest.items[key], let paints = paths[key] else { return }
        let b = item.ink
        let scale = min((w ?? item.size[0])/b[2], (h ?? item.size[1])/b[3])
        let y = bottom.map { $0 ? CGFloat(1) : CGFloat(0.5) } ?? item.anchor[1]
        var g = ctx
        g.translateBy(x: p.x, y: p.y)
        g.scaleBy(x: scale, y: scale)
        g.translateBy(x: -b[0] - b[2]/2, y: -b[1] - b[3]*y)
        let tint = (1...2).contains(variant) ? item.tints.map { RGB(hex: $0[variant-1]) } : nil
        let main = tint?.color, shade = tint?.mul(0.84,0.84,0.84).color
        for paint in paints {
            let part = paint.part
            if sleep && part.feature == "eye" || gulp && part.feature == "mouth" { continue }
            var c = g
            c.opacity *= part.opacity
            if let fill = paint.fill {
                let color = part.tintRole == "main" ? main : (part.tintRole == "shade" ? shade : nil)
                c.fill(paint.path, with: .color(color ?? fill))
                // One broad saddle on the body plane, below the face and sleep overlays.
                // The tank, catalogue and sticker all use this same art-space transform.
                if key == "rare/lavenderSeaBunny" && part.tintRole == "main" {
                    c.clip(to: paint.path)
                    var saddle = Path()
                    saddle.move(to: CGPoint(x: 92, y: 72))
                    saddle.addCurve(to: CGPoint(x: 230, y: 76),
                                    control1: CGPoint(x: 174, y: 238), control2: CGPoint(x: 244, y: 191))
                    saddle.closeSubpath()
                    c.fill(saddle, with: .color(Theme.lilac))
                }
            }
            if let stroke = paint.stroke, let line = part.strokeWidth {
                c.stroke(paint.path, with: .color(stroke),
                         style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
            }
        }
        guard let eyes = item.eyes, let m = item.mouth, let first = eyes.first,
              key.hasPrefix("fish/") || key.hasPrefix("rare/") else { return }
        if sleep {
            for e in eyes {
                sprite("code/eye_closed", g, e[2]*1.08, e[2], at: CGPoint(x: e[0], y: e[1]))
            }
        }
        let d = gulp ? first[2]*0.85 : m[2]
        if d > 0 {
            sprite(gulp ? "code/mouth_o" : "code/mouth_smile", g, d, d, at: CGPoint(x: m[0], y: m[1]))
        }
    }

    func fish(_ g: GraphicsContext, _ k: FishKind, variant: Int, gulp: CGFloat, puff: CGFloat, sleeping: Bool) {
        let key = variant >= AquaRare.variant ? "rare/" + AquaFind.rare(k).rawValue : "fish/" + k.rawValue
        var c = g
        let scale = k == .puffer ? 1 + 0.55 * aqClamp(puff) : 1
        c.scaleBy(x: scale, y: scale)
        sprite(key, c, variant: variant, sleep: sleeping, gulp: gulp > 0.08)
    }

    /// Place the opening on the simulation point. The handle is deliberately
    /// asymmetric. Use identical hard clip boundaries on either side of the fish.
    func ring(_ g: GraphicsContext, net: Bool, radius: CGFloat, front: Bool) {
        let key = net ? "tools/net" : "tools/hoop"
        guard let item = manifest.items[key], let r = item.ring else { return }
        var c = g
        let cut: CGFloat = net ? 14 : 0
        c.clip(to: Path(CGRect(x: -220, y: front ? cut : cut-300, width: 440, height: 300)),
               style: FillStyle(antialiased: false))
        let b = item.ink, s = radius / r[2]
        let center = CGPoint(x: (b[0] + b[2]/2 - r[0])*s, y: (b[1] + b[3]/2 - r[1])*s)
        sprite(key, c, b[2]*s, b[3]*s, at: center)
    }

    func tank(_ g: GraphicsContext, night: Bool) {
        guard let room = images["room-console"], let reef = images[night ? "reef-tank-night" : "reef-tank"] else { return }
        let stage = CGRect(x: 0, y: 0, width: GameChromeLayout.width, height: GameChromeLayout.height)
        g.draw(Image(uiImage: room), in: stage)
        if night { g.fill(Path(stage), with: .color(Color(hex: 0x2E4057).opacity(0.32))) }
        g.draw(Image(uiImage: reef), in: AGeo.tank)
        // The plate's crest falls below simulation sand near x=310.
        var lip = Path()
        lip.move(to: CGPoint(x: AGeo.left, y: 641))
        for x in stride(from: AGeo.left, through: AGeo.right, by: 4) {
            lip.addLine(to: CGPoint(x: x, y: AGeo.sand(x)-7))
        }
        lip.addLine(to: CGPoint(x: AGeo.right, y: 641))
        lip.closeSubpath()
        g.fill(lip, with: .color(Color(hex: night ? 0x5B534C : 0xE6D7BC)))
    }

    func decor(_ g: GraphicsContext, _ k: AquaDecorKind, time: CGFloat, sway: CGFloat,
               open: CGFloat, seed: Int, boosted: Bool) {
        var c = g
        if k.sways {
            let a = 0.036 * sin(time*1.35 + CGFloat(seed)) + 0.07 * max(-1, min(1, sway))
            c.concatenate(CGAffineTransform(a: 1, b: 0, c: a, d: 1, tx: 0, ty: 0))
        }
        let key = "decor/" + k.artName
        if k == .chest {
            // The trace is open. Compress only its lid, with the hinge fixed.
            let hinge: CGFloat = -36
            let cut = CGRect(x: -55, y: hinge, width: 110, height: 42)
            var base = c
            base.clip(to: Path(cut), style: FillStyle(antialiased: false))
            sprite(key, base)
            c.clip(to: Path(CGRect(x: -55, y: hinge-60, width: 110, height: 60)),
                   style: FillStyle(antialiased: false))
            c.translateBy(x: 0, y: hinge)
            c.scaleBy(x: 1, y: 0.42 + 0.58 * aqClamp(open))
            c.translateBy(x: 0, y: -hinge)
        }
        sprite(key, c)
        if boosted && k == .bubbler {
            sprite("code/sparkle", c, 14, 14, at: CGPoint(x: 12, y: -34))
        }
    }

    // AquaSandLayout guarantees only 34pt between a hidden spot and its
    // nearest clam. Share tight slots in paint space, never in hit testing.
    static func clamScale(gap: CGFloat) -> CGFloat {
        max(0.78, min(1, gap / 44))
    }

    static func hiddenWidth(gap: CGFloat) -> CGFloat {
        let clear = gap - AquaSandLayout.clamHalfWidth * clamScale(gap: gap) - 1
        return min(64, max(24, 2 * clear))
    }

    func visitor(_ g: GraphicsContext, _ v: AVisitor, react: CGFloat, rise: CGFloat, t: CGFloat) {
        var c = g
        let feet = v.kind == .crab || v.kind == .octopus
        if !feet { c.translateBy(x: 0, y: 2 * sin(t*2 + CGFloat(v.seed))) }
        let s = v.kind == .octopus ? 0.4 + 0.6 * rise : 1
        c.scaleBy(x: s*(1-0.08*react), y: s*(1+0.13*react))
        sprite("visitors/" + v.kind.rawValue, c, bottom: feet)
    }

    func find(_ g: GraphicsContext, _ find: AquaFind) {
        if find.fish != nil {
            sprite("rare/" + find.rawValue, g, 84, 84)
            sprite("code/sparkle", g, 14, 14, at: CGPoint(x: -30, y: -29))
        } else if let k = find.visitor {
            var c = g
            c.translateBy(x: 0, y: k.stickerOffset)
            c.scaleBy(x: k.stickerScale, y: k.stickerScale)
            let feet = k == .crab || k == .octopus
            let maxSide = 88 / k.stickerScale
            sprite("visitors/" + k.rawValue, c, maxSide, feet ? (k.stickerOffset + 44)/k.stickerScale : maxSide,
                   bottom: feet)
        } else {
            sprite("code/pearlPellet", g, 60, 60)
            sprite("code/sparkle", g, 18, 18, at: CGPoint(x: 24, y: -22))
        }
    }
}

extension AquaDecorKind {
    var artName: String { self == .rainbowCoral ? "rainbowCoral" : rawValue }
}
