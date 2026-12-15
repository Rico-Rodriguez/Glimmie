import SwiftUI
import UIKit

// MARK: - Crisp 4x Retina Unpacking Item Sprite Cache

final class UnpackingItemSpriteCache {
    static let shared = UnpackingItemSpriteCache()
    private var images: [String: UIImage] = [:]
    private var missing: Set<String> = []

    func sprite(for kind: UnpackingItemKind, colorIndex ci: Int) -> UIImage? {
        let paletteCount = max(1, TidyPalette.families.count)
        let normColor = ((ci % paletteCount) + paletteCount) % paletteCount
        let variantKey = "\(kind.rawValue)-c\(normColor)"
        if let img = load(name: variantKey) { return img }
        return load(name: kind.rawValue)
    }

    private func load(name: String) -> UIImage? {
        if let cached = images[name] { return cached }
        if missing.contains(name) { return nil }
        let sub = "Games/Tidy/unpacking-items"
        let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: sub)
            ?? Bundle(for: UnpackingItemSpriteCache.self).url(forResource: name, withExtension: "png", subdirectory: sub)
        guard let url, let img = UIImage(contentsOfFile: url.path) else {
            missing.insert(name)
            return nil
        }
        images[name] = img
        return img
    }
}

// MARK: - Unpacking Item Art

enum UnpackingItemArt {
    /// Draws any Unpacking item centered on `(0, 0)` at its `kind.size`.
    /// Prefers crisp 4x Retina flat Bluey picture-book PNG cutouts, falling back
    /// cleanly to `TidyFlat` vector art and legacy SwiftUI paths.
    static func draw(
        _ kind: UnpackingItemKind,
        color ci: Int,
        in ctx: GraphicsContext,
        isLit: Bool = false,
        interactPhase: Double = 0,
        time: Double = 0
    ) {
        if let sprite = UnpackingItemSpriteCache.shared.sprite(for: kind, colorIndex: ci) {
            if isLit { drawLitGlow(kind, in: ctx, time: time) }
            var g = ctx
            if interactPhase > 0.01 {
                switch kind {
                case .wateringCan:
                    g.rotate(by: .radians(-0.26 * sin(interactPhase * .pi)))
                case .alarmClock:
                    g.rotate(by: .radians(sin(time * 42) * 0.14 * interactPhase))
                case .wallClock, .musicBox, .riceCooker, .kettle, .teapot:
                    g.rotate(by: .radians(sin(interactPhase * .pi * 3) * 0.13 * interactPhase))
                case .plushBunny, .plushCat, .teddy, .hanbokDoll, .duck:
                    let hop = CGFloat(sin(interactPhase * .pi)) * 8
                    let sway = sin(interactPhase * .pi * 3) * 0.12 * interactPhase
                    g.translateBy(x: 0, y: -hop)
                    g.rotate(by: .radians(sway))
                default:
                    break
                }
            }
            let s = kind.size
            let target = CGRect(x: -s.width * 0.5, y: -s.height * 0.5, width: s.width, height: s.height)
            g.draw(Image(uiImage: sprite).interpolation(.high), in: target)
            if interactPhase > 0.01 {
                drawInteractSparkle(kind, in: ctx, phase: interactPhase)
                if kind == .storyGlobe {
                    let swirl = CGFloat(sin(time * 10) * 7 * interactPhase)
                    let snowPts: [(CGFloat, CGFloat)] = [(-12, -16), (10, -20), (0, -24), (14, -6), (-14, -4)]
                    for (sx, sy) in snowPts {
                        let dot = CGRect(x: sx + swirl - 2.2, y: sy - abs(swirl) * 0.3 - 2.2, width: 4.4, height: 4.4)
                        ctx.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.9 * interactPhase)))
                    }
                }
            }
            return
        }

        // Sunlit flat art at the exact Unpacking rect, with the lit glow and
        // interact sparkle the old vector art drew baked into its shapes.
        if let art = TidyFlatArt.shared, art.manifest.items[kind.rawValue] != nil {
            if isLit { drawLitGlow(kind, in: ctx, time: time) }
            if TidyFlat.drawItem(kind.rawValue, colorIndex: ci, size: kind.size,
                                 in: ctx, art: art) {
                if interactPhase > 0.01 {
                    drawInteractSparkle(kind, in: ctx, phase: interactPhase)
                }
                return
            }
        }
        drawLegacy(kind, color: ci, in: ctx, isLit: isLit,
                   interactPhase: interactPhase, time: time)
    }

    private static func drawLitGlow(_ kind: UnpackingItemKind,
                                    in ctx: GraphicsContext, time: Double) {
        let s = kind.size
        let pulse = 0.92 + 0.08 * sin(time * 3.2)
        let r = max(s.width, s.height) * 0.90
        let rect = CGRect(x: -r, y: -r, width: r * 2, height: r * 2)
        ctx.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0xFFF3B0, alpha: 0.54 * pulse),
                    Color(hex: 0xFFE38A, alpha: 0.18 * pulse),
                    Color(hex: 0xFFE38A, alpha: 0),
                ]),
                center: .zero, startRadius: 4, endRadius: r
            )
        )
        if kind == .deskLamp {
            let minY = -s.height * 0.5
            let maxY = s.height * 0.5
            var cone = Path()
            cone.move(to: CGPoint(x: -14, y: minY + 34))
            cone.addLine(to: CGPoint(x: 24, y: minY + 34))
            cone.addLine(to: CGPoint(x: 54, y: maxY + 6))
            cone.addLine(to: CGPoint(x: -42, y: maxY + 6))
            cone.closeSubpath()
            ctx.fill(
                cone,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0xFFF3B0, alpha: 0.52 * pulse),
                        Color(hex: 0xFFE38A, alpha: 0.16 * pulse),
                        Color(hex: 0xFFE38A, alpha: 0),
                    ]),
                    startPoint: CGPoint(x: 4, y: minY + 34),
                    endPoint: CGPoint(x: 4, y: maxY + 6)
                )
            )
        } else if kind == .fairyLights {
            // Lit bulbs gently glowing along the draped fairy-light wire.
            for i in 0..<6 {
                let u = (CGFloat(i) + 0.5) / 6
                let x = -s.width / 2 + s.width * u
                let sag = sin(u * .pi) * s.height * 0.24
                let y = -s.height * 0.08 + sag
                ctx.fill(Path(ellipseIn: CGRect(x: x - 11, y: y - 11, width: 22, height: 22)),
                         with: .color(Color(hex: 0xFFE38A, alpha: 0.36 * pulse)))
                ctx.fill(Path(ellipseIn: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)),
                         with: .color(Color(hex: 0xFFF6C4, alpha: 0.92 * pulse)))
            }
        }
    }

    private static func drawInteractSparkle(_ kind: UnpackingItemKind,
                                            in ctx: GraphicsContext,
                                            phase: Double) {
        let s = kind.size
        let r = max(s.width, s.height) * CGFloat(0.32 + 0.3 * min(1, phase))
        let alpha = max(0, 1 - phase)
        for i in 0..<4 {
            let a = Double(i) * .pi / 2 + phase * 2.2
            let p = CGPoint(x: cos(a) * Double(r), y: sin(a) * Double(r) * 0.8)
            let star = CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)
            ctx.fill(Twinkle().path(in: star),
                     with: .color(Color(hex: 0xFFE38A, alpha: 0.85 * alpha)))
        }
    }

    private static func drawLegacy(
        _ kind: UnpackingItemKind,
        color ci: Int,
        in ctx: GraphicsContext,
        isLit: Bool = false,
        interactPhase: Double = 0,
        time: Double = 0
    ) {
        if let tidyKind = kind.tidyKind {
            let target = kind.size
            let natural = tidyKind.size
            let scale = min(target.width / max(1, natural.width), target.height / max(1, natural.height))
            var c = ctx
            c.scaleBy(x: scale, y: scale)
            TidyArt.drawLegacy(tidyKind, color: ci, in: c)
            return
        }

        let c = TidyPalette.c(ci)
        let s = kind.size
        let r = CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height)

        switch kind {
        case .deskLamp:
            drawDeskLamp(ctx, r, c, isLit: isLit, time: time)
        case .hanbokDoll:
            drawHanbokDoll(ctx, r, c, interactPhase: interactPhase)
        case .jewelCompact:
            drawJewelCompact(ctx, r, c, interactPhase: interactPhase, time: time)
        case .familyPhoto:
            drawFamilyPhoto(ctx, r, c)
        case .piggyBank:
            drawPiggyBank(ctx, r, c)
        case .succulentPot:
            drawSucculentPot(ctx, r, c)
        case .alarmClock:
            drawAlarmClock(ctx, r, c, interactPhase: interactPhase, time: time)
        case .diaryBook:
            drawDiaryBook(ctx, r, c)
        case .plushBunny:
            drawPlushBunny(ctx, r, c, interactPhase: interactPhase)
        case .fairyLights:
            drawFairyLights(ctx, r, isLit: isLit, time: time)
        case .riceCooker:
            drawRiceCooker(ctx, r, c, interactPhase: interactPhase, time: time)
        case .kettle:
            drawKettle(ctx, r, c)
        case .teapot:
            drawTeapot(ctx, r, c)
        case .slippers:
            drawSlippers(ctx, r, c)
        case .artPoster:
            drawArtPoster(ctx, r, c, colorIndex: ci)
        case .flowerVase:
            drawFlowerVase(ctx, r, c)
        case .plushCat:
            drawPlushCat(ctx, r, c, interactPhase: interactPhase, time: time)
        case .musicBox:
            drawMusicBox(ctx, r, c, interactPhase: interactPhase, time: time)
        case .foldedTowel, .soapPump, .bathSponge, .wateringCan, .seedPacket, .handTrowel,
             .dressHanger, .coatHanger, .foldedSweater, .sunHat, .rainBoots,
             .storyGlobe, .nightLight, .teaCaddy, .wallClock, .paintCup:
            if isLit { drawLitGlow(kind, in: ctx, time: time) }
            drawAuthoredItem(kind, color: c, in: ctx, rect: r, isLit: isLit, interactPhase: interactPhase, time: time)
        default:
            break
        }
    }

    private static func drawAuthoredItem(
        _ kind: UnpackingItemKind,
        color c: TRGB,
        in ctx: GraphicsContext,
        rect: CGRect,
        isLit: Bool,
        interactPhase: Double,
        time: Double
    ) {
        var g = ctx
        if interactPhase > 0.01 && (kind == .wallClock || kind == .wateringCan) {
            let tilt = sin(interactPhase * .pi * 3) * (kind == .wateringCan ? 0.22 : 0.14) * interactPhase
            g.rotate(by: .radians(tilt))
        }
        g.translateBy(x: rect.minX, y: rect.minY)
        g.scaleBy(x: rect.width / 100, y: rect.height / 100)
        let outline = Color(hex: 0x7A5944)
        func panel(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat, _ ink: UInt32) {
            let p = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: radius)
            g.fill(p, with: .color(Color(hex: ink)))
            g.stroke(p, with: .color(outline), lineWidth: 2.5)
        }
        func panelColor(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat, _ col: Color) {
            let p = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: radius)
            g.fill(p, with: .color(col))
            g.stroke(p, with: .color(outline), lineWidth: 2.5)
        }
        func dot(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: UInt32) {
            TPaint.dot(g, x, y, radius, Color(hex: color))
        }
        switch kind {
        case .foldedTowel:
            panel(4, 10, 92, 42, 13, 0xE2857E)
            panel(2, 46, 96, 53, 14, 0xF3B397)
            panel(13, 63, 60, 8, 3, 0xFDF8EE)
            panel(13, 78, 60, 8, 3, 0xFDF8EE)
        case .soapPump:
            panel(35, 4, 42, 11, 4, 0xC9A47A)
            panel(40, 14, 22, 22, 3, 0xF4EBD9)
            panel(12, 33, 76, 66, 17, 0x8EC7BA)
            panel(25, 51, 50, 28, 6, 0xFDF8EE)
            dot(49, 65, 7, 0x66A395)
        case .bathSponge:
            panel(3, 13, 94, 86, 25, 0xF4CF65)
            for (x, y) in [(22, 36), (48, 57), (72, 34), (29, 78), (70, 78)] {
                dot(CGFloat(x), CGFloat(y), 4.5, 0xD6833A)
            }
        case .wateringCan:
            panel(6, 8, 40, 58, 19, 0x66A395)
            panel(14, 16, 25, 44, 11, 0xFDF8EE)
            let spout = TPaint.poly([CGPoint(x: 65, y: 80), CGPoint(x: 92, y: 28),
                                    CGPoint(x: 98, y: 41), CGPoint(x: 82, y: 86)])
            g.fill(spout, with: .color(Color(hex: 0x66A395)))
            g.stroke(spout, with: .color(outline), lineWidth: 2.5)
            panel(21, 37, 60, 62, 17, 0x8EC7BA)
            panel(30, 31, 43, 12, 5, 0xDCF2EC)
            dot(48, 69, 9, 0xFDF2CC)
        case .seedPacket:
            panel(4, 4, 92, 95, 9, 0xF4CF65)
            panel(13, 24, 74, 58, 6, 0xFDF8EE)
            let stem = TPaint.poly([CGPoint(x: 47, y: 72), CGPoint(x: 47, y: 51), CGPoint(x: 55, y: 51), CGPoint(x: 55, y: 72)])
            g.fill(stem, with: .color(Color(hex: 0x67946A)))
            for x in [38, 62] as [CGFloat] { dot(x, 48, 11, 0x8CB88E) }
        case .handTrowel:
            panel(28, 4, 44, 41, 16, 0xD78F71)
            dot(50, 16, 6, 0xFDF8EE)
            panel(41, 43, 18, 21, 4, 0x8E9ED6)
            let blade = TPaint.poly([CGPoint(x: 11, y: 61), CGPoint(x: 89, y: 61), CGPoint(x: 71, y: 85),
                                    CGPoint(x: 50, y: 99), CGPoint(x: 29, y: 85)])
            g.fill(blade, with: .color(Color(hex: 0xDCEEFB)))
            g.stroke(blade, with: .color(outline), lineWidth: 2.5)

        // MARK: 10 New Sunlit Storybook Treasures

        case .dressHanger:
            // Brass hanger hook & honey-oak shoulders
            var hook = Path()
            hook.move(to: CGPoint(x: 50, y: 18))
            hook.addLine(to: CGPoint(x: 50, y: 10))
            hook.addCurve(to: CGPoint(x: 41, y: 4), control1: CGPoint(x: 50, y: 4), control2: CGPoint(x: 43, y: 2))
            g.stroke(hook, with: .color(Color(hex: 0xD9AE3B)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            let shoulders = TPaint.poly([CGPoint(x: 50, y: 17), CGPoint(x: 84, y: 30), CGPoint(x: 16, y: 30)])
            g.stroke(shoulders, with: .color(Color(hex: 0xC9A47A)), style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            // Puffy sleeves & flared storybook pinafore dress
            panelColor(10, 29, 24, 22, 10, c.light.color)
            panelColor(66, 29, 24, 22, 10, c.light.color)
            let dress = TPaint.poly([
                CGPoint(x: 28, y: 27), CGPoint(x: 72, y: 27),
                CGPoint(x: 88, y: 96), CGPoint(x: 12, y: 96),
            ])
            g.fill(dress, with: .color(c.color))
            g.stroke(dress, with: .color(outline), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
            // Crisp cream Peter Pan collar & waist sash
            panel(36, 26, 28, 10, 5, 0xFDF8EE)
            panel(23, 52, 54, 10, 4, 0xFDF2CC)
            dot(50, 57, 4.5, 0xF4CF65)
            // Cute polka hem dots
            for dx in [26, 42, 58, 74] as [CGFloat] { dot(dx, 84, 3.8, 0xFDF8EE) }

        case .coatHanger:
            // Brass hanger hook & timber bar
            var hook = Path()
            hook.move(to: CGPoint(x: 50, y: 17))
            hook.addLine(to: CGPoint(x: 50, y: 9))
            hook.addCurve(to: CGPoint(x: 41, y: 4), control1: CGPoint(x: 50, y: 4), control2: CGPoint(x: 43, y: 2))
            g.stroke(hook, with: .color(Color(hex: 0xD9AE3B)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
            // Cozy buttercup raincoat with sleeves, hood collar & wooden toggle buttons!
            let coatCol = Color(hex: 0xF4CF65)
            let coatShade = Color(hex: 0xD9AE3B)
            let lSleeve = TPaint.poly([CGPoint(x: 24, y: 28), CGPoint(x: 8, y: 68), CGPoint(x: 22, y: 72), CGPoint(x: 34, y: 42)])
            let rSleeve = TPaint.poly([CGPoint(x: 76, y: 28), CGPoint(x: 92, y: 68), CGPoint(x: 78, y: 72), CGPoint(x: 66, y: 42)])
            for sl in [lSleeve, rSleeve] {
                g.fill(sl, with: .color(coatShade))
                g.stroke(sl, with: .color(outline), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
            }
            let body = TPaint.poly([CGPoint(x: 24, y: 25), CGPoint(x: 76, y: 25), CGPoint(x: 82, y: 95), CGPoint(x: 18, y: 95)])
            g.fill(body, with: .color(coatCol))
            g.stroke(body, with: .color(outline), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
            panel(32, 22, 36, 13, 6, 0xFDF2CC)
            // Center placket + wooden buttons + patch pockets
            g.stroke(Path { p in p.move(to: CGPoint(x: 50, y: 35)); p.addLine(to: CGPoint(x: 50, y: 95)) }, with: .color(outline), lineWidth: 2.0)
            for by in [45, 62, 79] as [CGFloat] { dot(50, by, 3.6, 0x7A5944) }
            panel(25, 68, 18, 17, 5, 0xFDF2CC)
            panel(57, 68, 18, 17, 5, 0xFDF2CC)

        case .foldedSweater:
            // Stacked cozy knitted sweater with cable stripe & collar fold
            panelColor(6, 48, 88, 48, 14, c.shade.color)
            panelColor(4, 12, 92, 46, 14, c.color)
            // Cream knitted chest band + tiny stitched diamond dots
            panel(12, 27, 76, 15, 5, 0xFDF8EE)
            for sx in [24, 38, 52, 66, 78] as [CGFloat] { dot(sx, 34.5, 3.2, 0xE2857E) }
            panel(34, 8, 32, 11, 5, 0xF4EBD9)

        case .sunHat:
            // Wide woven straw brim + buttercup crown + berry ribbon bow
            let brim = Path(ellipseIn: CGRect(x: 3, y: 54, width: 94, height: 38))
            g.fill(brim, with: .color(Color(hex: 0xF4CF65)))
            g.stroke(brim, with: .color(outline), lineWidth: 2.6)
            g.stroke(Path(ellipseIn: CGRect(x: 11, y: 60, width: 78, height: 26)),
                     with: .color(Color(hex: 0xD9AE3B)), style: StrokeStyle(lineWidth: 2.0, dash: [6, 5]))
            panel(22, 14, 56, 52, 24, 0xF7DA84)
            // Terracotta ribbon band & bow
            panel(21, 50, 58, 13, 5, 0xE2857E)
            dot(74, 57, 7.5, 0xE2857E)
            dot(74, 57, 3.2, 0xFDF8EE)

        case .rainBoots:
            // Pair of adorable buttercup puddle boots with white soles!
            for dx in [0, 44] as [CGFloat] {
                panel(dx + 12, 10, 30, 68, 9, 0xF4CF65)
                panel(dx + 10, 62, 42, 28, 12, 0xF4CF65)
                panel(dx + 8, 84, 46, 12, 5, 0xFDF8EE)
                // Little cream cuff & shiny splash dot
                panel(dx + 10, 10, 34, 11, 4, 0xFDF2CC)
                dot(dx + 22, 36, 4.0, 0xFFFFFF)
            }

        case .storyGlobe:
            // Wooden storybook base + glass snow/star globe with cozy cottage & swirling snow!
            panel(18, 72, 64, 24, 9, 0xC9A47A)
            panel(26, 78, 48, 10, 4, 0xF4CF65)
            let glass = Path(ellipseIn: CGRect(x: 10, y: 4, width: 80, height: 74))
            g.fill(glass, with: .color(Color(hex: 0xDCEEFB)))
            // Tiny sage hill & storybook house inside globe
            var clip = g
            clip.clip(to: glass)
            clip.fill(Path(ellipseIn: CGRect(x: 12, y: 50, width: 76, height: 34)), with: .color(Color(hex: 0x8CB88E)))
            clip.fill(Path(roundedRect: CGRect(x: 38, y: 36, width: 24, height: 22), cornerRadius: 3), with: .color(Color(hex: 0xFDF8EE)))
            let roof = TPaint.poly([CGPoint(x: 33, y: 38), CGPoint(x: 50, y: 22), CGPoint(x: 67, y: 38)])
            clip.fill(roof, with: .color(Color(hex: 0xE2857E)))
            // Snowflakes (swirl gently when tapped!)
            let swirl = CGFloat(interactPhase > 0.01 ? sin(time * 9) * 8 * interactPhase : 0)
            for (sx, sy) in [(28, 24), (66, 20), (48, 15), (72, 40), (26, 44)] as [(CGFloat, CGFloat)] {
                TPaint.dot(clip, sx + swirl, sy - abs(swirl) * 0.4, 3.0, .white)
            }
            g.stroke(glass, with: .color(outline), lineWidth: 2.6)
            // Crisp glass crescent sheen
            g.stroke(Path { p in p.addArc(center: CGPoint(x: 50, y: 41), radius: 31, startAngle: .degrees(205), endAngle: .degrees(255), clockwise: false) },
                     with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))

        case .nightLight:
            // Adorable smiling buttercup crescent moon lamp on cream cloud base!
            panel(14, 72, 72, 24, 12, 0xFDF8EE)
            let moonColor = isLit ? Color(hex: 0xFFF2AE) : Color(hex: 0xF4CF65)
            var moon = Path()
            moon.addArc(center: CGPoint(x: 50, y: 42), radius: 34, startAngle: .degrees(25), endAngle: .degrees(305), clockwise: false)
            moon.addArc(center: CGPoint(x: 62, y: 38), radius: 26, startAngle: .degrees(290), endAngle: .degrees(45), clockwise: true)
            moon.closeSubpath()
            g.fill(moon, with: .color(moonColor))
            g.stroke(moon, with: .color(outline), style: StrokeStyle(lineWidth: 2.6, lineJoin: .round))
            // Sleepy cute Bluey face on moon!
            dot(31, 42, 3.0, 0x2E4057)
            dot(25, 48, 3.8, 0xF3B397)
            var smile = Path()
            smile.move(to: CGPoint(x: 34, y: 48))
            smile.addQuadCurve(to: CGPoint(x: 42, y: 48), control: CGPoint(x: 38, y: 52))
            g.stroke(smile, with: .color(Color(hex: 0x2E4057)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))

        case .teaCaddy:
            // Cozy veranda-mint ceramic tea tin with honey-oak knob lid & botanical leaf label
            panel(14, 24, 72, 72, 12, 0x8EC7BA)
            panel(10, 14, 80, 14, 6, 0xFDF8EE)
            panel(40, 4, 20, 12, 6, 0xC9A47A)
            panel(26, 44, 48, 34, 7, 0xFDF8EE)
            // Little eucalyptus sprig emblem
            let leaf1 = Path(ellipseIn: CGRect(x: 36, y: 54, width: 15, height: 9))
            let leaf2 = Path(ellipseIn: CGRect(x: 49, y: 54, width: 15, height: 9))
            g.fill(leaf1, with: .color(Color(hex: 0x8CB88E)))
            g.fill(leaf2, with: .color(Color(hex: 0x67946A)))

        case .wallClock:
            // Charming round honey-oak & cream wall clock with friendly dial
            let outer = Path(ellipseIn: CGRect(x: 6, y: 6, width: 88, height: 88))
            g.fill(outer, with: .color(Color(hex: 0xF4CF65)))
            g.stroke(outer, with: .color(outline), lineWidth: 2.8)
            let dial = Path(ellipseIn: CGRect(x: 16, y: 16, width: 68, height: 68))
            g.fill(dial, with: .color(Color(hex: 0xFDF8EE)))
            g.stroke(dial, with: .color(Color(hex: 0xD8C5A3)), lineWidth: 2.0)
            for k in 0..<4 {
                let a = Double(k) * .pi / 2
                dot(50 + CGFloat(cos(a)) * 25, 50 + CGFloat(sin(a)) * 25, 3.2, 0x2E4057)
            }
            g.stroke(Path { p in p.move(to: CGPoint(x: 50, y: 50)); p.addLine(to: CGPoint(x: 50, y: 31)) },
                     with: .color(Color(hex: 0x2E4057)), style: StrokeStyle(lineWidth: 4.0, lineCap: .round))
            g.stroke(Path { p in p.move(to: CGPoint(x: 50, y: 50)); p.addLine(to: CGPoint(x: 67, y: 45)) },
                     with: .color(Color(hex: 0xE2857E)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            dot(50, 50, 4.5, 0xC9A47A)

        case .paintCup:
            // Colorful storybook paintbrushes tucked into a cream ceramic studio crock
            let brushes: [(CGFloat, CGFloat, UInt32, UInt32)] = [
                (28, 10, 0xE2857E, 0xC9A47A),
                (50, 4, 0x74B3E0, 0xDFBA8E),
                (70, 12, 0xF4CF65, 0xA8825A),
            ]
            for (bx, topY, tipHex, handleHex) in brushes {
                panel(bx - 5, topY + 14, 10, 46, 4, handleHex)
                let tip = Path(ellipseIn: CGRect(x: bx - 7, y: topY, width: 14, height: 18))
                g.fill(tip, with: .color(Color(hex: tipHex)))
                g.stroke(tip, with: .color(outline), lineWidth: 2.2)
            }
            panel(14, 48, 72, 50, 12, 0xFDF8EE)
            panel(18, 66, 64, 14, 4, 0x8EC7BA)
            dot(50, 73, 4.0, 0xFDF8EE)
        default: break
        }
    }

    // MARK: - 1. Desk Lamp (toggles warm glowing cone!)

    private static func drawDeskLamp(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, isLit: Bool, time: Double) {
        if isLit {
            let pulse = 0.92 + 0.08 * sin(time * 3.2)
            var cone = Path()
            cone.move(to: CGPoint(x: -16, y: r.minY + 34))
            cone.addLine(to: CGPoint(x: 24, y: r.minY + 34))
            cone.addLine(to: CGPoint(x: 54, y: r.maxY + 8))
            cone.addLine(to: CGPoint(x: -44, y: r.maxY + 8))
            cone.closeSubpath()
            ctx.fill(
                cone,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0xFFF3B0, alpha: 0.56 * pulse),
                        Color(hex: 0xFFE38A, alpha: 0.14 * pulse),
                        Color(hex: 0xFFE38A, alpha: 0)
                    ]),
                    startPoint: CGPoint(x: 4, y: r.minY + 34),
                    endPoint: CGPoint(x: 4, y: r.maxY + 8)
                )
            )
            let halo = Path(ellipseIn: CGRect(x: -36, y: r.minY - 6, width: 82, height: 76))
            ctx.fill(
                halo,
                with: .radialGradient(
                    Gradient(colors: [Color(hex: 0xFFF8CC, alpha: 0.52 * pulse), .clear]),
                    center: CGPoint(x: 5, y: r.minY + 30),
                    startRadius: 4,
                    endRadius: 46
                )
            )
        }

        // Curved brass neck
        var arm = Path()
        arm.move(to: CGPoint(x: -8, y: r.maxY - 12))
        arm.addQuadCurve(to: CGPoint(x: -14, y: r.minY + 26), control: CGPoint(x: -24, y: r.midY + 6))
        arm.addQuadCurve(to: CGPoint(x: 4, y: r.minY + 12), control: CGPoint(x: -10, y: r.minY + 6))
        ctx.stroke(arm, with: .color(StorybookArt.outline(for: 0xDDA63B)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
        ctx.stroke(arm, with: .color(Color(hex: 0xF5D06B)), style: StrokeStyle(lineWidth: 5, lineCap: .round))

        // Rounded weighted base
        let baseRect = CGRect(x: -24, y: r.maxY - 16, width: 42, height: 16)
        let base = Path(roundedRect: baseRect, cornerRadius: 8)
        TPaint.body(ctx, base, c, baseRect, line: 2.2)
        TPaint.dot(ctx, 4, r.maxY - 8, 3.2, isLit ? Color(hex: 0xFFE36E) : c.light.color)

        // Glowing bulb peeking underneath shade
        let bulbRect = CGRect(x: -2, y: r.minY + 29, width: 15, height: 12)
        ctx.fill(Path(ellipseIn: bulbRect), with: .color(isLit ? Color(hex: 0xFFFBE0) : Color(hex: 0xE7E1D4)))
        ctx.stroke(Path(ellipseIn: bulbRect), with: .color(Color(hex: 0xD8B464)), lineWidth: 1.5)

        // Dome shade tilted slightly forward
        var shade = Path()
        shade.move(to: CGPoint(x: -6, y: r.minY + 12))
        shade.addCurve(to: CGPoint(x: 26, y: r.minY + 35), control1: CGPoint(x: 16, y: r.minY + 8), control2: CGPoint(x: 26, y: r.minY + 22))
        shade.addLine(to: CGPoint(x: -16, y: r.minY + 35))
        shade.addCurve(to: CGPoint(x: -6, y: r.minY + 12), control1: CGPoint(x: -18, y: r.minY + 22), control2: CGPoint(x: -14, y: r.minY + 14))
        shade.closeSubpath()
        TPaint.body(ctx, shade, c, CGRect(x: -18, y: r.minY + 10, width: 46, height: 28), line: 2.3)
        TPaint.gloss(ctx, CGRect(x: -7, y: r.minY + 16, width: 13, height: 6), 0.55)
    }

    // MARK: - 2. Pastel Korean Hanbok Doll

    private static func drawHanbokDoll(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double) {
        var g = ctx
        if interactPhase > 0.01 {
            let sway = sin(interactPhase * .pi * 3) * 0.14 * interactPhase
            g.translateBy(x: 0, y: -CGFloat(sin(interactPhase * .pi)) * 8)
            g.rotate(by: .radians(sway))
        }
        if TidyCharacterArt.draw("hanbok-doll", fitting: r.insetBy(dx: 3, dy: 4), in: g, tints: ["skirt": c.color]) { return }

        let skirtColor = c
        let jacketColor = TRGB(0xFFF1B8)
        let hairOutline = StorybookArt.outline(for: 0x4A3348)

        // Bell-shaped chima skirt
        var chima = Path()
        chima.move(to: CGPoint(x: -12, y: r.minY + 46))
        chima.addCurve(to: CGPoint(x: -28, y: r.maxY - 4), control1: CGPoint(x: -24, y: r.minY + 60), control2: CGPoint(x: -28, y: r.maxY - 16))
        chima.addQuadCurve(to: CGPoint(x: 28, y: r.maxY - 4), control: CGPoint(x: 0, y: r.maxY + 2))
        chima.addCurve(to: CGPoint(x: 12, y: r.minY + 46), control1: CGPoint(x: 28, y: r.maxY - 16), control2: CGPoint(x: 24, y: r.minY + 60))
        chima.closeSubpath()
        TPaint.body(g, chima, skirtColor, CGRect(x: -28, y: r.minY + 44, width: 56, height: 48), line: 2.2)

        // Golden embroidered skirt hem
        var hem = Path()
        hem.move(to: CGPoint(x: -24, y: r.maxY - 10))
        hem.addQuadCurve(to: CGPoint(x: 24, y: r.maxY - 10), control: CGPoint(x: 0, y: r.maxY - 5))
        g.stroke(hem, with: .color(Color(hex: 0xFFE07D)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

        // Curved sleeves & jeogori jacket
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            let sleeve = Path(ellipseIn: CGRect(x: s < 0 ? -24 : 8, y: r.minY + 37, width: 16, height: 15))
            TPaint.body(g, sleeve, jacketColor, sleeve.boundingRect, line: 1.8)
            TPaint.dot(g, s * 22, r.minY + 46, 4, Color(hex: 0xFFE0CC))
        }
        let jeogoriRect = CGRect(x: -14, y: r.minY + 36, width: 28, height: 16)
        TPaint.body(g, Path(roundedRect: jeogoriRect, cornerRadius: 7), jacketColor, jeogoriRect, line: 2)

        // White dongjeong collar & pink goreum ribbon
        var collar = Path()
        collar.move(to: CGPoint(x: -7, y: r.minY + 37))
        collar.addLine(to: CGPoint(x: 0, y: r.minY + 45))
        collar.addLine(to: CGPoint(x: 7, y: r.minY + 37))
        g.stroke(collar, with: .color(.white), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
        TPaint.stroke(g, [CGPoint(x: 3, y: r.minY + 46), CGPoint(x: 8, y: r.minY + 61)], Color(hex: 0xFF6BA6), 3)
        TPaint.stroke(g, [CGPoint(x: 2, y: r.minY + 46), CGPoint(x: -1, y: r.minY + 62)], Color(hex: 0xFF6BA6), 3)

        // Hair buns + daenggi ribbon
        for side in [-1.0, 1.0] {
            let bx = CGFloat(side) * 16
            let bun = Path(ellipseIn: CGRect(x: bx - 7, y: r.minY + 7, width: 14, height: 14))
            g.fill(bun, with: .color(Color(hex: 0x4E364D)))
            g.stroke(bun, with: .color(hairOutline), lineWidth: 1.8)
            TPaint.dot(g, bx, r.minY + 11, 3, Color(hex: 0xFF77B0))
        }

        // Cute head & smiling face
        let headRect = CGRect(x: -17, y: r.minY + 8, width: 34, height: 31)
        let head = Path(ellipseIn: headRect)
        g.fill(head, with: .radialGradient(
            Gradient(colors: [Color(hex: 0xFFF0E4), Color(hex: 0xFFDFC8)]),
            center: CGPoint(x: -4, y: r.minY + 18), startRadius: 2, endRadius: 20
        ))
        g.stroke(head, with: .color(StorybookArt.outline(for: 0xE6B594)), lineWidth: 2)

        // Glossy bangs
        var bangs = Path()
        bangs.move(to: CGPoint(x: -17, y: r.minY + 21))
        bangs.addCurve(to: CGPoint(x: 17, y: r.minY + 21), control1: CGPoint(x: -14, y: r.minY + 4), control2: CGPoint(x: 14, y: r.minY + 4))
        bangs.addQuadCurve(to: CGPoint(x: 0, y: r.minY + 17), control: CGPoint(x: 8, y: r.minY + 15))
        bangs.addQuadCurve(to: CGPoint(x: -17, y: r.minY + 21), control: CGPoint(x: -8, y: r.minY + 15))
        bangs.closeSubpath()
        g.fill(bangs, with: .color(Color(hex: 0x4E364D)))

        // Eyes, blush & smile
        TPaint.dot(g, -6.5, r.minY + 25, 2.3, Color(hex: 0x452A3E))
        TPaint.dot(g, 6.5, r.minY + 25, 2.3, Color(hex: 0x452A3E))
        TPaint.dot(g, -11, r.minY + 29, 3.2, Color(hex: 0xFF9EC2).opacity(0.6))
        TPaint.dot(g, 11, r.minY + 29, 3.2, Color(hex: 0xFF9EC2).opacity(0.6))
        var smile = Path()
        smile.move(to: CGPoint(x: -3.5, y: r.minY + 30))
        smile.addQuadCurve(to: CGPoint(x: 3.5, y: r.minY + 30), control: CGPoint(x: 0, y: r.minY + 33.5))
        g.stroke(smile, with: .color(Color(hex: 0x7A475C)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
    }

    // MARK: - 3. Sparkly Heart Jewel Compact

    private static func drawJewelCompact(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double, time: Double) {
        let baseRect = CGRect(x: r.minX + 3, y: r.minY + 6, width: r.width - 6, height: r.height - 6)
        let shell = TidyHeart().path(in: baseRect)
        let goldRim = CGRect(x: r.minX, y: r.minY + 3, width: r.width, height: r.height - 2)
        ctx.fill(TidyHeart().path(in: goldRim), with: .color(Color(hex: 0xFFE382)))
        ctx.stroke(TidyHeart().path(in: goldRim), with: .color(StorybookArt.outline(for: 0xDDA63B)), lineWidth: 2.2)
        TPaint.ball(ctx, shell, c, baseRect, line: 2)

        // Sparkling center gem
        let gemRect = CGRect(x: -11, y: -6, width: 22, height: 20)
        let gem = TidyHeart().path(in: gemRect)
        TPaint.ball(ctx, gem, TRGB(0x9CE8FF), gemRect, line: 1.6)
        TPaint.gloss(ctx, CGRect(x: -6, y: -2, width: 6, height: 4), 0.85)

        // Gold crown clasp at top
        let crown = Path(roundedRect: CGRect(x: -8, y: r.minY + 2, width: 16, height: 7), cornerRadius: 3)
        ctx.fill(crown, with: .color(Color(hex: 0xFFD45A)))
        ctx.stroke(crown, with: .color(StorybookArt.outline(for: 0xDDA63B)), lineWidth: 1.6)

        let twinkleAlpha = interactPhase > 0.05 ? 1.0 : (0.55 + 0.45 * sin(time * 3.5))
        StorybookArt.sparkle(ctx, at: CGPoint(x: 18, y: -12), radius: 7, color: Theme.lemon, opacity: twinkleAlpha)
        if interactPhase > 0.05 {
            StorybookArt.sparkle(ctx, at: CGPoint(x: -19, y: -10), radius: 8, color: .white, opacity: interactPhase)
        }
    }

    // MARK: - 4. Framed Family Portrait

    private static func drawFamilyPhoto(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        let framePath = Path(roundedRect: r, cornerRadius: 8)
        TPaint.body(ctx, framePath, TRGB(0xDDA36B), r, line: 2.4)

        let inner = r.insetBy(dx: 8, dy: 8)
        ctx.fill(
            Path(roundedRect: inner, cornerRadius: 4),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFF5E6), Color(hex: 0xFFE3EC)]),
                startPoint: CGPoint(x: 0, y: inner.minY),
                endPoint: CGPoint(x: 0, y: inner.maxY)
            )
        )

        var photo = ctx
        photo.clip(to: Path(roundedRect: inner, cornerRadius: 4))
        let portraitBounds = CGRect(x: inner.minX + 3, y: inner.minY + 13, width: inner.width - 6, height: inner.height - 9)
        if !TidyCharacterArt.draw("portrait", fitting: portraitBounds, in: photo) {
            drawFamilyTrio(ctx)
        }
        StorybookArt.heart(ctx, at: CGPoint(x: 0, y: inner.minY + 11), size: 11, color: Theme.pink)
        ctx.stroke(Path(roundedRect: inner, cornerRadius: 4), with: .color(Color(hex: 0xB87E49)), lineWidth: 1.8)
    }

    private static func drawFamilyTrio(_ ctx: GraphicsContext) {
        let people: [(CGFloat, CGFloat, CGFloat, UInt32, UInt32)] = [
            (-17, 3, 9.5, 0x8AC7FF, 0x5B3F4C),
            (17, 2, 10, 0xFFA2C4, 0x5B3F4C),
            (0, 10, 7.5, 0xFFE07D, 0x4E364D),
        ]
        for (px, py, hr, shirtHex, hairHex) in people {
            let torso = Path(ellipseIn: CGRect(x: px - hr * 1.15, y: py + hr * 0.65, width: hr * 2.3, height: hr * 1.7))
            ctx.fill(torso, with: .color(Color(hex: shirtHex)))
            let head = Path(ellipseIn: CGRect(x: px - hr, y: py - hr, width: hr * 2, height: hr * 2))
            ctx.fill(head, with: .color(Color(hex: 0xFFE5D2)))
            ctx.stroke(head, with: .color(StorybookArt.outline(for: 0xE6B594)), lineWidth: 1.4)
            let cap = Path(ellipseIn: CGRect(x: px - hr, y: py - hr - 1.5, width: hr * 2, height: hr * 1.05))
            ctx.fill(cap, with: .color(Color(hex: hairHex)))
            TPaint.dot(ctx, px - hr * 0.35, py + 1, 1.3, Color(hex: 0x452A3E))
            TPaint.dot(ctx, px + hr * 0.35, py + 1, 1.3, Color(hex: 0x452A3E))
        }
    }

    // MARK: - 5. Pastel Piggy Bank

    private static func drawPiggyBank(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        if TidyCharacterArt.draw("piggy-bank", fitting: r, in: ctx) { return }
        let pig = TRGB(0xFFA6C8)
        // Little feet
        for fx: CGFloat in [-16, 10] {
            let leg = Path(roundedRect: CGRect(x: fx, y: r.maxY - 12, width: 10, height: 12), cornerRadius: 4)
            TPaint.body(ctx, leg, pig.shade, leg.boundingRect, line: 1.8)
        }
        // Curly tail
        var tail = Path()
        tail.move(to: CGPoint(x: 24, y: 2))
        tail.addCurve(to: CGPoint(x: 33, y: -6), control1: CGPoint(x: 34, y: 4), control2: CGPoint(x: 36, y: -3))
        ctx.stroke(tail, with: .color(pig.line.color), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))

        // Plump body
        let bodyRect = CGRect(x: -28, y: -18, width: 56, height: 38)
        TPaint.ball(ctx, Path(ellipseIn: bodyRect), pig, bodyRect, line: 2.3)

        // Ear
        let ear = TPaint.poly([CGPoint(x: -16, y: -15), CGPoint(x: -8, y: -27), CGPoint(x: -2, y: -16)])
        TPaint.body(ctx, ear, pig.light, ear.boundingRect, line: 2)

        // Snout
        let snoutRect = CGRect(x: -35, y: -6, width: 15, height: 16)
        TPaint.body(ctx, Path(ellipseIn: snoutRect), pig.light, snoutRect, line: 2)
        TPaint.dot(ctx, -30, 1, 1.8, pig.line.color)
        TPaint.dot(ctx, -25, 1, 1.8, pig.line.color)

        // Eye & blush
        TPaint.dot(ctx, -16, -5, 2.8, Color(hex: 0x4A2E57))
        TPaint.dot(ctx, -15, -6, 1, .white)
        TPaint.dot(ctx, -11, 2, 3.6, Color(hex: 0xFF77AB).opacity(0.55))

        // Coin slot on back
        let slot = Path(roundedRect: CGRect(x: -4, y: -14, width: 14, height: 4), cornerRadius: 2)
        ctx.fill(slot, with: .color(Color(hex: 0x7A425D)))
        TPaint.gloss(ctx, CGRect(x: -6, y: -9, width: 18, height: 6), 0.5)
    }

    // MARK: - 6. Cozy Succulent Pot

    private static func drawSucculentPot(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        if TidyCharacterArt.draw("succulent-pot", fitting: r.insetBy(dx: 4, dy: 0),
                                 in: ctx, tints: ["pot": c.color]) { return }
        let leafA = TRGB(0x7FD6A8)
        let leafB = TRGB(0x5AB88B)
        // Rosette petals radiating up
        let petals: [(CGFloat, CGFloat, Double, CGFloat, TRGB)] = [
            (-16, -6, -0.65, 22, leafB),
            (16, -6, 0.65, 22, leafB),
            (-10, -14, -0.32, 24, leafA),
            (10, -14, 0.32, 24, leafA),
            (0, -18, 0, 26, leafA.light),
        ]
        for (px, py, ang, len, col) in petals {
            var g = ctx
            g.translateBy(x: px, y: py)
            g.rotate(by: .radians(ang))
            let petal = Path(ellipseIn: CGRect(x: -8, y: -len * 0.6, width: 16, height: len))
            TPaint.ball(g, petal, col, petal.boundingRect, line: 1.8)
        }

        // Cute terracotta/pastel pot
        let potColor = c
        let body = TPaint.poly([
            CGPoint(x: -20, y: 2),
            CGPoint(x: 20, y: 2),
            CGPoint(x: 15, y: r.maxY),
            CGPoint(x: -15, y: r.maxY),
        ])
        TPaint.tube(ctx, body, potColor, CGRect(x: -20, y: 2, width: 40, height: r.maxY - 2), line: 2.2)
        let rim = Path(roundedRect: CGRect(x: -23, y: -4, width: 46, height: 10), cornerRadius: 4)
        TPaint.tube(ctx, rim, potColor.light, rim.boundingRect, line: 2)
        // Tiny smiling face on pot
        TPaint.dot(ctx, -6, 15, 1.8, potColor.line.color)
        TPaint.dot(ctx, 6, 15, 1.8, potColor.line.color)
        var smile = Path()
        smile.move(to: CGPoint(x: -3, y: 18))
        smile.addQuadCurve(to: CGPoint(x: 3, y: 18), control: CGPoint(x: 0, y: 21))
        ctx.stroke(smile, with: .color(potColor.line.color), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }

    // MARK: - 7. Twin-Bell Alarm Clock

    private static func drawAlarmClock(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double, time: Double) {
        var g = ctx
        if interactPhase > 0.01 {
            let shake = sin(time * 42) * 0.14 * interactPhase
            g.rotate(by: .radians(shake))
        }

        // Little feet
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            TPaint.stroke(g, [CGPoint(x: s * 14, y: 20), CGPoint(x: s * 19, y: r.maxY - 2)], Color(hex: 0xDDA63B), 5)
        }

        // Twin golden bells
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            var b = g
            b.translateBy(x: s * 17, y: -21)
            b.rotate(by: .radians(side * 0.52))
            let bell = Path(roundedRect: CGRect(x: -10, y: -7, width: 20, height: 14), cornerRadius: 7)
            TPaint.body(b, bell, TRGB(0xFFE074), bell.boundingRect, line: 2)
        }
        TPaint.stroke(g, [CGPoint(x: 0, y: -20), CGPoint(x: 0, y: -28)], Color(hex: 0xDDA63B), 3.5)
        TPaint.dot(g, 0, -29, 3.5, Color(hex: 0xFFE074))

        // Clock body & cream dial
        let bodyRect = CGRect(x: -24, y: -20, width: 48, height: 48)
        TPaint.ball(g, Path(ellipseIn: bodyRect), c, bodyRect, line: 2.4)
        let faceRect = bodyRect.insetBy(dx: 6.5, dy: 6.5)
        g.fill(Path(ellipseIn: faceRect), with: .color(Color(hex: 0xFFFDF8)))
        g.stroke(Path(ellipseIn: faceRect), with: .color(c.line.color(0.55)), lineWidth: 1.5)

        // Hour dots & cute hands
        for k in 0..<4 {
            let a = Double(k) * .pi / 2
            TPaint.dot(g, CGFloat(cos(a)) * 13, 4 + CGFloat(sin(a)) * 13, 1.6, c.line.color)
        }
        TPaint.stroke(g, [CGPoint(x: 0, y: 4), CGPoint(x: 0, y: -5)], Color(hex: 0x5B3A68), 2.6)
        TPaint.stroke(g, [CGPoint(x: 0, y: 4), CGPoint(x: 9, y: 1)], Theme.pink, 2.2)
        TPaint.dot(g, 0, 4, 2.5, Color(hex: 0xDDA63B))
    }

    // MARK: - 8. Ribbon Diary Book

    private static func drawDiaryBook(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        // Satin bookmark ribbon dangling slightly below
        var ribbon = Path()
        ribbon.move(to: CGPoint(x: 8, y: r.maxY - 8))
        ribbon.addLine(to: CGPoint(x: 14, y: r.maxY - 8))
        ribbon.addLine(to: CGPoint(x: 14, y: r.maxY + 4))
        ribbon.addLine(to: CGPoint(x: 11, y: r.maxY + 1))
        ribbon.addLine(to: CGPoint(x: 8, y: r.maxY + 4))
        ribbon.closeSubpath()
        ctx.fill(ribbon, with: .color(Theme.pink))

        // Cream page edge
        let pages = Path(roundedRect: CGRect(x: r.minX + 6, y: r.minY + 3, width: r.width - 7, height: r.height - 6), cornerRadius: 5)
        ctx.fill(pages, with: .color(Color(hex: 0xFFF7E8)))
        ctx.stroke(pages, with: .color(Color(hex: 0xD8C6A8)), lineWidth: 1.6)

        // Cover & spine
        let coverRect = CGRect(x: r.minX, y: r.minY, width: r.width - 5, height: r.height - 4)
        let cover = Path(roundedRect: coverRect, cornerRadius: 7)
        TPaint.body(ctx, cover, c, coverRect, line: 2.3)
        ctx.fill(Path(roundedRect: CGRect(x: r.minX, y: r.minY, width: 10, height: r.height - 4), cornerRadius: 4), with: .color(c.shade.color))

        // Heart padlock emblem
        let clasp = Path(roundedRect: CGRect(x: coverRect.maxX - 8, y: -7, width: 13, height: 14), cornerRadius: 4)
        TPaint.body(ctx, clasp, TRGB(0xFFE074), clasp.boundingRect, line: 1.6)
        StorybookArt.heart(ctx, at: CGPoint(x: -1, y: -2), size: 22, color: .white.opacity(0.92))
        StorybookArt.sparkle(ctx, at: CGPoint(x: -1, y: -2), radius: 5, color: Theme.lemon)
    }

    // MARK: - 9. Floppy-Eared Plush Bunny

    private static func drawPlushBunny(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double) {
        var g = ctx
        let earBounce = CGFloat(sin(interactPhase * .pi * 2)) * 0.22 * CGFloat(interactPhase)
        let earMotions: [String: TidyCharacterArt.Motion] = [
            "left-ear": .init(pivot: CGPoint(x: -11, y: -20), radians: -Double(earBounce)),
            "right-ear": .init(pivot: CGPoint(x: 11, y: -20), radians: Double(earBounce)),
        ]
        let bounds = CGRect(x: -26, y: -49, width: 52, height: 91)
        if TidyCharacterArt.draw("plush-bunny", fitting: bounds, in: g, tints: ["bow": c.color], motions: earMotions) { return }
        let fur = TRGB(0xFFF6F0)
        let innerEar = TRGB(0xFFB3CF)

        // Tall bunny ears
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            var e = g
            e.translateBy(x: s * 11, y: -20)
            e.rotate(by: .radians(side * 0.18 + Double(s * earBounce)))
            let earRect = CGRect(x: -8, y: -28, width: 16, height: 30)
            TPaint.ball(e, Path(ellipseIn: earRect), fur, earRect, line: 2.1)
            e.fill(Path(ellipseIn: earRect.insetBy(dx: 4, dy: 5)), with: .color(innerEar.color))
        }

        // Plump body & paws
        let bodyRect = CGRect(x: -22, y: 2, width: 44, height: 38)
        TPaint.ball(g, Path(ellipseIn: bodyRect), fur, bodyRect, line: 2.2)
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            let foot = Path(ellipseIn: CGRect(x: s * 15 - 9, y: 28, width: 18, height: 13))
            TPaint.ball(g, foot, fur, foot.boundingRect, line: 2)
            g.fill(Path(ellipseIn: CGRect(x: s * 15 - 4.5, y: 31, width: 9, height: 6.5)), with: .color(innerEar.color))
        }

        // Head
        let headRect = CGRect(x: -22, y: -26, width: 44, height: 36)
        TPaint.ball(g, Path(ellipseIn: headRect), fur, headRect, line: 2.2)

        // Ribbon bow
        let lb = TPaint.poly([CGPoint(x: 0, y: 9), CGPoint(x: -11, y: 3), CGPoint(x: -11, y: 15)])
        let rb = TPaint.poly([CGPoint(x: 0, y: 9), CGPoint(x: 11, y: 3), CGPoint(x: 11, y: 15)])
        TPaint.body(g, lb, c, lb.boundingRect, line: 1.5)
        TPaint.body(g, rb, c, rb.boundingRect, line: 1.5)
        TPaint.dot(g, 0, 9, 3.2, c.shade.color)

        // Sweet face
        TPaint.dot(g, -8, -10, 2.7, Color(hex: 0x4A2E57))
        TPaint.dot(g, 8, -10, 2.7, Color(hex: 0x4A2E57))
        TPaint.dot(g, -7.2, -11, 1, .white)
        TPaint.dot(g, 8.8, -11, 1, .white)
        TPaint.dot(g, -13.5, -4, 3.5, Color(hex: 0xFF9AC2).opacity(0.6))
        TPaint.dot(g, 13.5, -4, 3.5, Color(hex: 0xFF9AC2).opacity(0.6))
        g.fill(Path(ellipseIn: CGRect(x: -3, y: -6.5, width: 6, height: 4.5)), with: .color(Color(hex: 0xFF8FB8)))
    }

    // MARK: - 10. Twinkling Fairy Lights Garland

    private static func drawFairyLights(_ ctx: GraphicsContext, _ r: CGRect, isLit: Bool, time: Double) {
        var cord = Path()
        cord.move(to: CGPoint(x: r.minX + 6, y: r.minY + 10))
        cord.addQuadCurve(to: CGPoint(x: 0, y: r.minY + 24), control: CGPoint(x: r.minX * 0.5, y: r.minY + 28))
        cord.addQuadCurve(to: CGPoint(x: r.maxX - 6, y: r.minY + 10), control: CGPoint(x: r.maxX * 0.5, y: r.minY + 28))
        ctx.stroke(cord, with: .color(Color(hex: 0xC49F6E)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

        let bulbColors: [UInt32] = [0xFFE38A, 0xFFB3D1, 0xFFF5B8, 0xA8E8D8, 0xFFE38A, 0xD2BEFF, 0xFFF5B8]
        let count = bulbColors.count
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            let bx = r.minX + 14 + t * (r.width - 28)
            let sag = sin(Double(t) * .pi) * 14
            let by = r.minY + 14 + CGFloat(sag)
            let twinkle = isLit ? (0.72 + 0.28 * sin(time * 4.2 + Double(i) * 1.15)) : 0.35

            if isLit {
                let glowRect = CGRect(x: bx - 17, y: by - 12, width: 34, height: 34)
                ctx.fill(
                    Path(ellipseIn: glowRect),
                    with: .radialGradient(
                        Gradient(colors: [Color(hex: bulbColors[i], alpha: 0.55 * twinkle), .clear]),
                        center: CGPoint(x: bx, y: by + 5),
                        startRadius: 2,
                        endRadius: 17
                    )
                )
            }

            // Little brass socket & glowing star bulb
            ctx.fill(Path(roundedRect: CGRect(x: bx - 2.5, y: by - 4, width: 5, height: 5), cornerRadius: 1.5), with: .color(Color(hex: 0xC49F6E)))
            if i.isMultiple(of: 2) {
                let starRect = CGRect(x: bx - 8, y: by, width: 16, height: 16)
                let star = TidyStar5(inner: 0.5).path(in: starRect)
                ctx.fill(star, with: .color(Color(hex: bulbColors[i], alpha: isLit ? 1 : 0.7)))
                ctx.stroke(star, with: .color(StorybookArt.outline(for: bulbColors[i])), lineWidth: 1.4)
            } else {
                let bulb = Path(ellipseIn: CGRect(x: bx - 5.5, y: by + 1, width: 11, height: 13))
                ctx.fill(bulb, with: .color(Color(hex: bulbColors[i], alpha: isLit ? 1 : 0.72)))
                ctx.stroke(bulb, with: .color(StorybookArt.outline(for: bulbColors[i])), lineWidth: 1.4)
            }
            if isLit {
                TPaint.dot(ctx, bx - 1.5, by + 5, 2.2, .white.opacity(0.9 * twinkle))
            }
        }
    }

    // MARK: - 11. Cute Pastel Korean Rice Cooker

    private static func drawRiceCooker(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double, time: Double) {
        let bounds = CGRect(x: -38, y: -35, width: 76, height: 71)
        let layered = TidyCharacterArt.draw("rice-cooker", fitting: bounds, in: ctx, tints: ["body": c.color])
        if !layered {
            drawRiceCookerShell(ctx, r, c)
        }
        let indicator = Color(hex: interactPhase > 0.05 ? 0xFF77AB : 0x9FE3CF)
        if layered {
            TPaint.dot(ctx, 8.4, 20.5, 1.3, indicator)
        } else {
            TPaint.dot(ctx, 0, 15, 3, indicator)
        }

        if interactPhase > 0.05 {
            // Cozy steam puffs rising above the vent
            for i in 0..<3 {
                let rise = CGFloat(1 - interactPhase) * 26 + CGFloat(i) * 8
                let ox = CGFloat(sin(time * 8 + Double(i) * 1.6)) * 6
                let rad = 5 + CGFloat(i) * 2.5
                ctx.fill(
                    Path(ellipseIn: CGRect(x: ox - rad, y: -34 - rise - rad, width: rad * 2, height: rad * 2)),
                    with: .color(.white.opacity(0.65 * interactPhase))
                )
            }
        }
    }

    private static func drawRiceCookerShell(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        // Carry handle arch behind lid
        var handle = Path()
        handle.move(to: CGPoint(x: -28, y: -12))
        handle.addQuadCurve(to: CGPoint(x: 28, y: -12), control: CGPoint(x: 0, y: r.minY - 8))
        ctx.stroke(handle, with: .color(Color(hex: 0x9AA5B8)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        ctx.stroke(handle, with: .color(Color(hex: 0xEDF2F8)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

        // Little rubber feet
        for fx: CGFloat in [-24, 16] {
            ctx.fill(Path(roundedRect: CGRect(x: fx, y: r.maxY - 6, width: 9, height: 6), cornerRadius: 3), with: .color(Color(hex: 0x9B889E)))
        }

        // Round pastel cooker body
        let bodyRect = CGRect(x: -36, y: -18, width: 72, height: 50)
        TPaint.ball(ctx, Path(roundedRect: bodyRect, cornerRadius: 22), c, bodyRect, line: 2.4)

        // Cream domed lid + steam vent button
        let lidRect = CGRect(x: -33, y: -27, width: 66, height: 22)
        TPaint.body(ctx, Path(roundedRect: lidRect, cornerRadius: 11), TRGB(0xFFFDF8), lidRect, line: 2.2)
        let vent = Path(ellipseIn: CGRect(x: -7, y: -29, width: 14, height: 8))
        TPaint.metal(ctx, vent, vent.boundingRect)

        // Friendly digital control panel with smiling LED face
        let panelRect = CGRect(x: -22, y: -4, width: 44, height: 24)
        ctx.fill(Path(roundedRect: panelRect, cornerRadius: 8), with: .color(Color(hex: 0xFFFDF9)))
        ctx.stroke(Path(roundedRect: panelRect, cornerRadius: 8), with: .color(c.line.color(0.7)), lineWidth: 1.8)

        let ledRect = CGRect(x: -14, y: 0, width: 28, height: 10)
        ctx.fill(Path(roundedRect: ledRect, cornerRadius: 4), with: .color(Color(hex: 0x4C3D5E)))
        TPaint.dot(ctx, -5, 5, 1.5, Color(hex: 0x9FF2C8))
        TPaint.dot(ctx, 5, 5, 1.5, Color(hex: 0x9FF2C8))
        var ledSmile = Path()
        ledSmile.move(to: CGPoint(x: -3, y: 6.8))
        ledSmile.addQuadCurve(to: CGPoint(x: 3, y: 6.8), control: CGPoint(x: 0, y: 9.2))
        ctx.stroke(ledSmile, with: .color(Color(hex: 0xFFE38A)), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))

        TPaint.gloss(ctx, CGRect(x: -27, y: -12, width: 12, height: 6), 0.55)
    }

    // MARK: - 12. Pastel Enamel Kettle

    private static func drawKettle(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        // Curved spout on right
        var spout = Path()
        spout.move(to: CGPoint(x: 16, y: 4))
        spout.addCurve(to: CGPoint(x: 34, y: -14), control1: CGPoint(x: 28, y: 2), control2: CGPoint(x: 34, y: -6))
        spout.addLine(to: CGPoint(x: 26, y: -17))
        spout.addCurve(to: CGPoint(x: 13, y: -4), control1: CGPoint(x: 23, y: -10), control2: CGPoint(x: 18, y: -6))
        spout.closeSubpath()
        TPaint.body(ctx, spout, c, spout.boundingRect, line: 2)

        // Arch handle over top
        var handle = Path()
        handle.move(to: CGPoint(x: -22, y: 0))
        handle.addCurve(to: CGPoint(x: 12, y: -24), control1: CGPoint(x: -26, y: -28), control2: CGPoint(x: -6, y: -32))
        ctx.stroke(handle, with: .color(StorybookArt.outline(for: 0xC88F59)), style: StrokeStyle(lineWidth: 7.5, lineCap: .round))
        ctx.stroke(handle, with: .color(Color(hex: 0xE6B682)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

        // Rounded kettle body
        var body = Path()
        body.move(to: CGPoint(x: -18, y: -12))
        body.addLine(to: CGPoint(x: 14, y: -12))
        body.addCurve(to: CGPoint(x: 24, y: r.maxY - 4), control1: CGPoint(x: 24, y: -4), control2: CGPoint(x: 26, y: r.maxY - 10))
        body.addQuadCurve(to: CGPoint(x: -28, y: r.maxY - 4), control: CGPoint(x: -2, y: r.maxY + 2))
        body.addCurve(to: CGPoint(x: -18, y: -12), control1: CGPoint(x: -30, y: r.maxY - 10), control2: CGPoint(x: -28, y: -4))
        body.closeSubpath()
        TPaint.ball(ctx, body, c, CGRect(x: -28, y: -12, width: 52, height: 46), line: 2.3)

        // Lid + wooden knob
        let lid = Path(ellipseIn: CGRect(x: -15, y: -17, width: 26, height: 10))
        TPaint.body(ctx, lid, TRGB(0xFFFDF8), lid.boundingRect, line: 1.8)
        TPaint.ball(ctx, Path(ellipseIn: CGRect(x: -6, y: -24, width: 8, height: 8)), TRGB(0xD9A26C), CGRect(x: -6, y: -24, width: 8, height: 8), line: 1.5)
        TPaint.gloss(ctx, CGRect(x: -18, y: -2, width: 12, height: 16), 0.5)
    }

    // MARK: - 13. Floral Porcelain Teapot

    private static func drawTeapot(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        let cream = TRGB(0xFFF9F2)
        // Curved porcelain handle (left)
        let handle = Path(ellipseIn: CGRect(x: -36, y: -10, width: 22, height: 26))
        ctx.stroke(handle, with: .color(c.line.color), lineWidth: 8)
        ctx.stroke(handle, with: .color(c.color), lineWidth: 4)

        // S-curved spout (right)
        var spout = Path()
        spout.move(to: CGPoint(x: 16, y: 12))
        spout.addCurve(to: CGPoint(x: 34, y: -12), control1: CGPoint(x: 30, y: 12), control2: CGPoint(x: 26, y: -10))
        ctx.stroke(spout, with: .color(c.line.color), style: StrokeStyle(lineWidth: 9.5, lineCap: .round))
        ctx.stroke(spout, with: .color(cream.color), style: StrokeStyle(lineWidth: 5, lineCap: .round))

        // Plump teapot belly
        let bellyRect = CGRect(x: -23, y: -14, width: 46, height: 42)
        TPaint.ball(ctx, Path(ellipseIn: bellyRect), cream, bellyRect, line: 2.3)

        // Lid with finial
        let lid = Path(ellipseIn: CGRect(x: -15, y: -20, width: 30, height: 12))
        TPaint.body(ctx, lid, c, lid.boundingRect, line: 2)
        TPaint.ball(ctx, Path(ellipseIn: CGRect(x: -5, y: -28, width: 10, height: 9)), c.light, CGRect(x: -5, y: -28, width: 10, height: 9), line: 1.6)

        // Cute blossom decal in center
        for i in 0..<5 {
            let a = Double(i) * (2 * .pi / 5)
            TPaint.dot(ctx, CGFloat(cos(a)) * 6, 7 + CGFloat(sin(a)) * 6, 3.6, c.color)
        }
        TPaint.dot(ctx, 0, 7, 3.2, Color(hex: 0xFFE38A))
        TPaint.gloss(ctx, CGRect(x: -16, y: -6, width: 10, height: 14), 0.65)
    }

    // MARK: - 14. Cozy Bunny Slippers

    private static func drawSlippers(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        for side in [-1.0, 1.0] {
            let ox = CGFloat(side) * 21
            var g = ctx
            g.translateBy(x: ox, y: 4)
            let bounds = CGRect(x: -19, y: -23, width: 38, height: 40)
            if TidyCharacterArt.draw("bunny-slippers", fitting: bounds, in: g, tints: ["fabric": c.color]) { continue }

            // Tiny bunny ears sticking up
            for earSide in [-1.0, 1.0] {
                let ex = CGFloat(earSide) * 6
                let ear = Path(ellipseIn: CGRect(x: ex - 4, y: -22, width: 8, height: 15))
                TPaint.ball(g, ear, c.light, ear.boundingRect, line: 1.7)
                g.fill(Path(ellipseIn: CGRect(x: ex - 2, y: -19, width: 4, height: 9)), with: .color(Color(hex: 0xFFBCD4)))
            }

            // Soft slipper sole & toe dome
            let sole = Path(roundedRect: CGRect(x: -18, y: 6, width: 36, height: 10), cornerRadius: 5)
            TPaint.body(g, sole, TRGB(0xF5EFE8), sole.boundingRect, line: 1.8)
            let dome = Path(roundedRect: CGRect(x: -16, y: -10, width: 32, height: 20), cornerRadius: 10)
            TPaint.ball(g, dome, c, dome.boundingRect, line: 2)
            // Tiny face on toe
            TPaint.dot(g, -5, -1, 1.6, Color(hex: 0x4A2E57))
            TPaint.dot(g, 5, -1, 1.6, Color(hex: 0x4A2E57))
            TPaint.dot(g, 0, 2, 1.8, Color(hex: 0xFF8FB8))
        }
    }

    // MARK: - 15. Framed Art Poster (3 adorable variants by color index!)

    private static func drawArtPoster(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, colorIndex: Int) {
        let framePath = Path(roundedRect: r, cornerRadius: 8)
        TPaint.body(ctx, framePath, TRGB(0xE8C08E), r, line: 2.5)

        let inner = r.insetBy(dx: 8, dy: 8)
        let innerPath = Path(roundedRect: inner, cornerRadius: 4)
        ctx.fill(
            innerPath,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xFFFDF8), c.mix(.white, 0.72).color]),
                startPoint: CGPoint(x: 0, y: inner.minY),
                endPoint: CGPoint(x: 0, y: inner.maxY)
            )
        )

        var clipped = ctx
        clipped.clip(to: innerPath)

        switch colorIndex % 3 {
        case 0:
            // Pastel rainbow + fluffy clouds
            let bands: [UInt32] = [0xFF8FB8, 0xFFC08A, 0xFFE38A, 0x9FE3CF, 0x9CCBFF]
            for (idx, hex) in bands.enumerated() {
                let rad = 34 - CGFloat(idx) * 4.5
                let arcRect = CGRect(x: -rad, y: 12 - rad, width: rad * 2, height: rad * 2)
                clipped.stroke(Path(ellipseIn: arcRect), with: .color(Color(hex: hex)), lineWidth: 4.8)
            }
            for cx: CGFloat in [-20, 0, 20] {
                clipped.fill(Path(ellipseIn: CGRect(x: cx - 14, y: 12, width: 28, height: 18)), with: .color(.white))
            }
            StorybookArt.sparkle(clipped, at: CGPoint(x: -20, y: -26), radius: 6, color: Theme.lemon)
            StorybookArt.sparkle(clipped, at: CGPoint(x: 20, y: -22), radius: 5, color: Theme.pink)
        case 1:
            // Dreamy crescent moon & stars
            clipped.fill(innerPath, with: .color(Color(hex: 0x5B4B8A)))
            let moon = Path(ellipseIn: CGRect(x: -16, y: -24, width: 32, height: 32))
            clipped.fill(moon, with: .color(Color(hex: 0xFFE88C)))
            clipped.fill(Path(ellipseIn: CGRect(x: -6, y: -28, width: 28, height: 28)), with: .color(Color(hex: 0x5B4B8A)))
            StorybookArt.sparkle(clipped, at: CGPoint(x: 16, y: -22), radius: 6.5, color: .white)
            StorybookArt.sparkle(clipped, at: CGPoint(x: -18, y: 18), radius: 5.5, color: Theme.lemon)
            StorybookArt.sparkle(clipped, at: CGPoint(x: 15, y: 20), radius: 7, color: Theme.pink)
        default:
            // Smiling daisy bouquet
            let bounds = CGRect(x: -22, y: -31, width: 44, height: 69)
            if TidyCharacterArt.draw("daisy-portrait", fitting: bounds, in: clipped) { break }
            TPaint.stroke(clipped, [CGPoint(x: 0, y: 6), CGPoint(x: 0, y: 36)], Color(hex: 0x6EC47E), 3.5)
            for i in 0..<8 {
                let a = Double(i) * (.pi / 4)
                let px = CGFloat(cos(a)) * 14
                let py = -10 + CGFloat(sin(a)) * 14
                clipped.fill(Path(ellipseIn: CGRect(x: px - 7, y: py - 7, width: 14, height: 14)), with: .color(.white))
                clipped.stroke(Path(ellipseIn: CGRect(x: px - 7, y: py - 7, width: 14, height: 14)), with: .color(Theme.blush), lineWidth: 1.5)
            }
            clipped.fill(Path(ellipseIn: CGRect(x: -10, y: -20, width: 20, height: 20)), with: .color(Theme.lemon))
            TPaint.dot(clipped, -3.5, -11, 1.5, Color(hex: 0x5B3A68))
            TPaint.dot(clipped, 3.5, -11, 1.5, Color(hex: 0x5B3A68))
        }

        ctx.stroke(innerPath, with: .color(Color(hex: 0xBE915E)), lineWidth: 1.8)
    }

    // MARK: - 16. Flower Vase

    private static func drawFlowerVase(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB) {
        // Stems & leaves
        let stems: [(CGFloat, CGFloat, UInt32)] = [
            (-14, -26, 0xFF8FB8),
            (0, -34, 0xFFE074),
            (15, -24, 0xC9B6FF),
        ]
        for (fx, fy, _) in stems {
            var st = Path()
            st.move(to: CGPoint(x: fx * 0.25, y: 4))
            st.addQuadCurve(to: CGPoint(x: fx, y: fy), control: CGPoint(x: fx * 0.7, y: -12))
            ctx.stroke(st, with: .color(Color(hex: 0x62B870)), style: StrokeStyle(lineWidth: 3.2, lineCap: .round))
        }
        TidyArt.leaf(ctx, at: CGPoint(x: -4, y: -6), angle: -2.4, len: 18)
        TidyArt.leaf(ctx, at: CGPoint(x: 4, y: -8), angle: -0.7, len: 18)

        // Tulip/daisy blossoms
        for (fx, fy, hex) in stems {
            let col = TRGB(hex)
            let cup = Path(ellipseIn: CGRect(x: fx - 9, y: fy - 9, width: 18, height: 17))
            TPaint.ball(ctx, cup, col, cup.boundingRect, line: 1.8)
            TPaint.dot(ctx, fx, fy - 2, 3.2, Color(hex: 0xFFF7D1))
        }

        // Ceramic bud vase
        var vase = Path()
        vase.move(to: CGPoint(x: -10, y: 2))
        vase.addLine(to: CGPoint(x: 10, y: 2))
        vase.addCurve(to: CGPoint(x: 19, y: 24), control1: CGPoint(x: 11, y: 12), control2: CGPoint(x: 21, y: 16))
        vase.addQuadCurve(to: CGPoint(x: 12, y: r.maxY), control: CGPoint(x: 18, y: r.maxY))
        vase.addLine(to: CGPoint(x: -12, y: r.maxY))
        vase.addQuadCurve(to: CGPoint(x: -19, y: 24), control: CGPoint(x: -18, y: r.maxY))
        vase.addCurve(to: CGPoint(x: -10, y: 2), control1: CGPoint(x: -21, y: 16), control2: CGPoint(x: -11, y: 12))
        vase.closeSubpath()
        TPaint.ball(ctx, vase, c, CGRect(x: -19, y: 2, width: 38, height: 42), line: 2.2)
        let rim = Path(roundedRect: CGRect(x: -12, y: -1, width: 24, height: 6), cornerRadius: 3)
        TPaint.body(ctx, rim, c.light, rim.boundingRect, line: 1.8)
        TPaint.gloss(ctx, CGRect(x: -12, y: 14, width: 7, height: 14), 0.65)
    }

    // MARK: - 17. Cozy Plush Cat

    private static func drawPlushCat(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double, time: Double) {
        let wag = CGFloat(sin(time * 7) * 5 * max(0.2, interactPhase))
        let tailMotion = TidyCharacterArt.Motion(pivot: CGPoint(x: 25, y: 15), radians: Double(wag / 24))
        let bounds = CGRect(x: -29, y: -34, width: 68, height: 66)
        if TidyCharacterArt.draw("plush-cat", fitting: bounds, in: ctx, motions: ["tail": tailMotion],
                                 expression: interactPhase > 0.1 ? "happy" : nil) {
            drawPlushCatCollar(ctx, c)
            return
        }
        let fur = TRGB(0xFFE5C4)
        let stripe = TRGB(0xE8AA6F)

        // Curled wagging tail
        var tail = Path()
        tail.move(to: CGPoint(x: 20, y: 20))
        tail.addCurve(to: CGPoint(x: 34, y: -4 + wag), control1: CGPoint(x: 34, y: 18), control2: CGPoint(x: 36, y: 6 + wag))
        ctx.stroke(tail, with: .color(fur.line.color), style: StrokeStyle(lineWidth: 10, lineCap: .round))
        ctx.stroke(tail, with: .color(fur.color), style: StrokeStyle(lineWidth: 6, lineCap: .round))

        // Cozy loaf body
        let bodyRect = CGRect(x: -26, y: -4, width: 52, height: 34)
        TPaint.ball(ctx, Path(ellipseIn: bodyRect), fur, bodyRect, line: 2.2)

        // Cute pointy ears
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            let ear = TPaint.poly([
                CGPoint(x: s * 17, y: -16),
                CGPoint(x: s * 14, y: -32),
                CGPoint(x: s * 3, y: -22),
            ])
            TPaint.body(ctx, ear, fur, ear.boundingRect, line: 2)
        }

        // Round kitty head
        let headRect = CGRect(x: -22, y: -26, width: 42, height: 34)
        TPaint.ball(ctx, Path(ellipseIn: headRect), fur, headRect, line: 2.2)

        // Forehead tabby stripes
        for sx: CGFloat in [-5, 0, 5] {
            TPaint.stroke(ctx, [CGPoint(x: sx, y: -24), CGPoint(x: sx, y: -18)], stripe.color, 2.2)
        }

        // Collar & tiny bell
        drawPlushCatCollar(ctx, c)

        // Happy eyes, nose & whiskers
        if interactPhase > 0.1 {
            for side in [-1.0, 1.0] {
                let cx = CGFloat(side) * 8 - 1
                var arc = Path()
                arc.move(to: CGPoint(x: cx - 3.5, y: -10))
                arc.addQuadCurve(to: CGPoint(x: cx + 3.5, y: -10), control: CGPoint(x: cx, y: -15))
                ctx.stroke(arc, with: .color(Color(hex: 0x4A2E57)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }
        } else {
            TPaint.dot(ctx, -9, -11, 2.6, Color(hex: 0x4A2E57))
            TPaint.dot(ctx, 7, -11, 2.6, Color(hex: 0x4A2E57))
            TPaint.dot(ctx, -8.3, -12, 0.9, .white)
            TPaint.dot(ctx, 7.7, -12, 0.9, .white)
        }
        TPaint.dot(ctx, -1, -6.5, 2.2, Color(hex: 0xFF8FB8))
        for side in [-1.0, 1.0] {
            let s = CGFloat(side)
            TPaint.stroke(ctx, [CGPoint(x: s * 13 - 1, y: -7), CGPoint(x: s * 22 - 1, y: -9)], Color(hex: 0x7A5742), 1.3)
            TPaint.stroke(ctx, [CGPoint(x: s * 13 - 1, y: -4), CGPoint(x: s * 22 - 1, y: -3)], Color(hex: 0x7A5742), 1.3)
        }
    }

    private static func drawPlushCatCollar(_ ctx: GraphicsContext, _ color: TRGB) {
        var collar = Path()
        collar.move(to: CGPoint(x: -14, y: 5))
        collar.addQuadCurve(to: CGPoint(x: 12, y: 5), control: CGPoint(x: -1, y: 11))
        ctx.stroke(collar, with: .color(color.color), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        TPaint.dot(ctx, -1, 10, 4, Color(hex: 0xFFE074))
    }

    // MARK: - 18. Twirling Star Music Box

    private static func drawMusicBox(_ ctx: GraphicsContext, _ r: CGRect, _ c: TRGB, interactPhase: Double, time: Double) {
        // Golden wind-up key on side
        TPaint.stroke(ctx, [CGPoint(x: 24, y: 18), CGPoint(x: 31, y: 18)], Color(hex: 0xDDA63B), 3.5)
        let keyLoop = Path(ellipseIn: CGRect(x: 28, y: 12, width: 7, height: 12))
        ctx.stroke(keyLoop, with: .color(Color(hex: 0xDDA63B)), lineWidth: 2.2)

        // Open back lid tilted behind
        let lidRect = CGRect(x: -24, y: -26, width: 48, height: 24)
        TPaint.body(ctx, Path(roundedRect: lidRect, cornerRadius: 8), c.light, lidRect, line: 2.1)
        ctx.fill(Path(roundedRect: lidRect.insetBy(dx: 5, dy: 4), cornerRadius: 5), with: .color(Color(hex: 0xFFF3F8)))

        // Spinning star topper inside the box
        let spin = interactPhase > 0.01 ? (time * 9.0) : (sin(time * 1.5) * 0.15)
        var dancer = ctx
        dancer.translateBy(x: 0, y: -14 - CGFloat(interactPhase) * 5)
        dancer.scaleBy(x: max(0.28, CGFloat(abs(cos(spin)))), y: 1)
        let starPath = TidyStar5(inner: 0.48).path(in: CGRect(x: -11, y: -11, width: 22, height: 22))
        TPaint.body(dancer, starPath, TRGB(0xFFE074), CGRect(x: -11, y: -11, width: 22, height: 22), line: 1.8)

        // Wooden music box base with scalloped drawer
        let boxRect = CGRect(x: -26, y: -2, width: 52, height: 36)
        TPaint.body(ctx, Path(roundedRect: boxRect, cornerRadius: 8), c, boxRect, line: 2.3)
        let drawer = Path(roundedRect: CGRect(x: -18, y: 12, width: 36, height: 16), cornerRadius: 4)
        ctx.fill(drawer, with: .color(c.light.color(0.7)))
        ctx.stroke(drawer, with: .color(c.line.color(0.7)), lineWidth: 1.6)
        TPaint.dot(ctx, 0, 20, 3.2, Color(hex: 0xFFE074))
        TPaint.emblem(ctx, 1, at: CGPoint(x: 0, y: 5), size: 10, color: .white.opacity(0.9))

        if interactPhase > 0.08 {
            let rise = CGFloat(1 - interactPhase) * 18
            StorybookArt.sparkle(ctx, at: CGPoint(x: -22, y: -24 - rise), radius: 7, color: Theme.pink, opacity: interactPhase)
            StorybookArt.sparkle(ctx, at: CGPoint(x: 22, y: -28 - rise), radius: 6.5, color: Theme.lemon, opacity: interactPhase)
        }
    }
}
