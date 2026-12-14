import SwiftUI
import UIKit

/// Coordinates in the 1024-unit full-length dressing canvas.
struct DressUpPair {
    static let scale: CGFloat = 0.34
    static let feetY: CGFloat = 875
    let hasPet: Bool
    let holding: Bool
    var offset: CGFloat { hasPet ? (holding ? 34 : -54) : 0 }
    var petX: CGFloat { holding ? 268 : 756 }
}

/// Flat silhouettes have different head/ear proportions. The old box fractions
/// put the bunny's glasses at 292 (on its forehead), instead of 377. Landmarks
/// are measured in the 600-unit pet drawings; no changes to the pet save data.
struct FlatPetFit {
    let x, eyeY, halfEyeSpacing, crown, neck, torso: CGFloat

    private init(_ x: CGFloat, _ eyeY: CGFloat, _ halfEyeSpacing: CGFloat,
                 _ crown: CGFloat, _ neck: CGFloat, _ torso: CGFloat) {
        self.x = x
        self.eyeY = eyeY
        self.halfEyeSpacing = halfEyeSpacing
        self.crown = crown
        self.neck = neck
        self.torso = torso
    }

    static let all: [String: FlatPetFit] = [
        "kitty": .init(299, 325, 84, 153, 455, 210),
        "puppy": .init(300, 349, 74, 188, 464, 213),
        "bunny": .init(300, 377, 66, 265, 479, 177),
        "unicorn": .init(300, 388, 91, 210, 505, 167),
        "duckling": .init(300, 320, 84, 135, 436, 242),
        "bear": .init(300, 320, 80, 150, 451, 218),
        "dragon": .init(264, 307, 82, 177, 458, 203),
        "fox": .init(268, 349, 69, 219, 470, 195),
        "panda": .init(300, 313, 80, 148, 448, 231),
        "hamster": .init(300, 302, 82, 160, 451, 226),
        "redpanda": .init(263, 346, 70, 200, 461, 195),
        "owl": .init(300, 291, 73, 137, 434, 214),
        "axolotl": .init(300, 317, 85, 204, 426, 207),
        "piglet": .init(301, 276, 90, 136, 435, 219),
        "lamb": .init(300, 329, 74, 138, 455, 189),
        "frog": .init(300, 183, 113, 121, 418, 215),
        "mouse": .init(300, 317, 72, 214, 446, 168),
        "koala": .init(307, 337, 73, 197, 467, 179),
        "penguin": .init(301, 295, 75, 138, 422, 226),
        "fawn": .init(300, 380, 66, 219, 493, 168)
    ]

    static func baseline(_ pet: FlatPet) -> CGFloat {
        guard pet.bbox.count == 4 else { return PetArt.feetY }
        return CGFloat(pet.bbox[1] + pet.bbox[3])
    }

    static func groundedOriginY(baseline: CGFloat, scale: CGFloat, floor: CGFloat) -> CGFloat {
        floor - baseline * scale
    }

    func place(_ slot: String, baseline: CGFloat, flap: CGFloat, in w: inout GraphicsContext) {
        switch slot {
        case "hat":
            w.translateBy(x: x, y: crown)
            w.scaleBy(x: 0.68, y: 0.68)
            w.translateBy(x: -300, y: -134)
        case "glasses":
            w.translateBy(x: x, y: eyeY)
            w.scaleBy(x: halfEyeSpacing / 62, y: 0.90)
            w.translateBy(x: -300, y: -270)
        case "neck":
            w.translateBy(x: x, y: neck)
            w.scaleBy(x: torso / 288, y: 0.62)
            w.translateBy(x: -300, y: -398)
        case "body":
            w.translateBy(x: x, y: neck)
            w.scaleBy(x: torso / 340, y: (baseline - neck - 30) / 258)
            w.translateBy(x: -300, y: -358)
        case "back":
            w.translateBy(x: x, y: neck)
            w.scaleBy(x: 0.84 * (1 + 0.07 * flap),
                      y: min(0.72, (baseline - neck) / 226) * (1 - 0.02 * flap))
            w.translateBy(x: -300, y: -430)
        default: break
        }
    }
}

/// Keep the horizon and floor in the stage rather than losing them to
/// aspect-fill on a landscape phone. Only extend the margins, never tile
/// a second focal motif (sun, window, rainbow) alongside the first.
enum DressUpScene {
    static func plate(in size: CGSize) -> CGRect {
        let w = max(size.height * 4 / 3, size.width * 0.84)
        let h = max(size.height, w * 0.66)
        return CGRect(x: (size.width - w) / 2, y: (size.height - h) / 2, width: w, height: h)
    }

    static func paint(_ bg: String, image: UIImage, in ctx: GraphicsContext, size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        var g = ctx
        g.clip(to: Path(CGRect(origin: .zero, size: size)))
        let frame = plate(in: size)
        // The old candy room has lollipop sticks baked into empty air.
        // Use the clean bedroom plate and mount sweets on a timber rail.
        let clean = bg == "bg_candy" ? DressUpFlatArt.shared?.backgroundImage("bg_bedroom") : nil
        let picture = Image(uiImage: clean ?? image)
        func drawPlate(in target: GraphicsContext, rect: CGRect) {
            target.draw(picture, in: rect)
            guard bg == "bg_park" else { return }
            // The bundled source has a second sun beside the center gum.
            // Seam in the adjacent sky strip, in the original plate coordinates,
            // so the genuine upper sun and the three wide crops stay intact.
            let sx = rect.width / 1536, sy = rect.height / 1152
            var sky = target
            sky.clip(to: Path(CGRect(x: rect.minX + 916*sx, y: rect.minY + 510*sy,
                                     width: 68*sx, height: 99*sy)))
            sky.draw(picture, in: rect.offsetBy(dx: -72*sx, dy: 0))
        }
        if frame.minX > 0 {
            for edge in [frame.minX, frame.maxX] {
                var margin = g
                margin.translateBy(x: 2 * edge, y: 0)
                margin.scaleBy(x: -1, y: 1)
                drawPlate(in: margin, rect: frame.insetBy(dx: -0.5, dy: 0))
            }
        }
        drawPlate(in: g, rect: frame)
        g.scaleBy(x: size.width / 1200, y: size.height / 834)
        let paper = Theme.cream
        func beam(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ reach: CGFloat, _ alpha: Double) {
            var p = Path()
            p.move(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + width, y: y))
            p.addLine(to: CGPoint(x: x + reach + width * 1.45, y: 834))
            p.addLine(to: CGPoint(x: x + reach, y: 834))
            p.closeSubpath()
            g.fill(p, with: .color(paper.opacity(alpha)))
        }
        func bank(_ y: CGFloat, _ rise: CGFloat, _ end: CGFloat, _ color: Color) {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: y))
            p.addCurve(to: CGPoint(x: 1200, y: end),
                       control1: CGPoint(x: 435, y: y - rise),
                       control2: CGPoint(x: 790, y: end + rise))
            p.addLine(to: CGPoint(x: 1200, y: 834))
            p.addLine(to: CGPoint(x: 0, y: 834))
            p.closeSubpath()
            g.fill(p, with: .color(color))
        }

        if clean != nil {
            // Give the sweet-shop display its own awning rather than
            // letting it read as the bedroom with different keepsakes.
            g.fill(Path(CGRect(x: 0, y: 0, width: 1200, height: 82)), with: .color(Theme.berryWash))
            for x in stride(from: CGFloat(0), to: 1200, by: 80) {
                g.fill(Path(roundedRect: CGRect(x: x, y: -18, width: 40, height: 106), cornerRadius: 10),
                       with: .color(Theme.berry))
            }
            g.fill(Path(CGRect(x: 0, y: 82, width: 1200, height: 5)), with: .color(Theme.cocoa.opacity(0.18)))
        }

        switch bg {
        case "bg_park", "bg_garden", "bg_forest", "bg_rainbow", "bg_sunset", "bg_snow", "bg_night":
            let snow = bg == "bg_snow", night = bg == "bg_night", dusk = bg == "bg_sunset"
            let shade = night ? Theme.ink : snow ? Theme.sky : Theme.eucalyptusShade
            let lawn = night ? Theme.lilacShade : snow ? Theme.skyWash : Theme.eucalyptus
            let ground = night ? Theme.ink : snow ? paper : dusk ? Theme.apricotWash : Theme.eucalyptusWash
            // Cross the two ridgelines, leaving a quiet shelf for the feet.
            bank(635, 106, 539, shade)
            let forest = bg == "bg_forest"
            gum(in: g, x: 116, y: 665, scale: forest ? 1.29 : 1, snow: snow, night: night)
            gum(in: g, x: 1120, y: 628, scale: forest ? 1.05 : 0.71, snow: snow, night: night)
            bank(607, -118, 591, lawn)
            bank(715, 104, 678, ground)
            bank(786, -72, 743, night ? Theme.lilac.opacity(0.13) : paper.opacity(0.33))
            if bg == "bg_park" || bg == "bg_garden" {
                for x in [CGFloat(224), 822] {
                    let y: CGFloat = x < 500 ? 112 : 178
                    for delta in [CGFloat(-38), 0, 38] {
                        g.fill(Path(ellipseIn: CGRect(x: x+delta, y: y+abs(delta)*0.42,
                                                     width: 91, height: 49)), with: .color(paper.opacity(0.69)))
                    }
                }
                flowers(in: g, x: 261, y: 747, color: Theme.peach)
                flowers(in: g, x: 864, y: 693, color: Theme.lemon)
            }
            if bg == "bg_garden" || bg == "bg_park" {
                flowers(in: g, x: 72, y: 709, color: bg == "bg_garden" ? Theme.pink : Theme.lemon)
                flowers(in: g, x: 1035, y: 678, color: Theme.apricot)
            }
            if !night {
                beam(dusk ? 566 : 876, 0, 176, -480, 0.18)
                beam(dusk ? 779 : 1089, 0, 43, -463, 0.13)
            }
        case "bg_beach":
            bank(682, 90, 658, Theme.lemonWash)
            bank(732, -57, 702, paper)
            beam(124, 0, 161, 364, 0.19)
        case "bg_sea":
            bank(685, -75, 610, Theme.skyShade)
            bank(730, 100, 709, Theme.skyWash)
            beam(782, 0, 165, -430, 0.23)
            beam(990, 0, 62, -394, 0.17)
        case "bg_space":
            bank(686, 106, 598, Theme.lilacShade)
            bank(691, -130, 706, Theme.ink)
        case "bg_dots", "bg_bedroom", "bg_bakery", "bg_candy", "bg_castle", "bg_stage":
            // Retain each room's own skirting, rug and window. Soften the
            // dotted wallpaper, then carry the window light onto the floor.
            let right = bg == "bg_dots"
            if right {
                g.fill(Path(CGRect(x: 0, y: 0, width: 1200, height: 834)),
                       with: .color(paper.opacity(0.40)))
            }
            if bg == "bg_bedroom" || bg == "bg_candy" {
                // The bottom action bar lifts the live doll above the original
                // plate's skirting. Carry the floor under her shoes and pet.
                g.fill(Path(CGRect(x: 0, y: 580, width: 1200, height: 254)), with: .color(Theme.timber))
                g.fill(Path(CGRect(x: 0, y: 566, width: 1200, height: 18)), with: .color(Theme.oat))
                for y in stride(from: CGFloat(590), to: 834, by: 56) {
                    g.fill(Path(CGRect(x: 0, y: y, width: 1200, height: 3)), with: .color(Theme.timberShade.opacity(0.54)))
                }
                let rug = CGRect(x: 54, y: 615, width: 854, height: 163)
                g.fill(Path(ellipseIn: rug), with: .color(Theme.peachWash))
                g.stroke(Path(ellipseIn: rug.insetBy(dx: 16, dy: 9)), with: .color(Theme.peach),
                         style: StrokeStyle(lineWidth: 5, dash: [12, 7]))
                if clean != nil {
                    g.fill(Path(roundedRect: CGRect(x: 14, y: 397, width: 202, height: 17), cornerRadius: 6),
                           with: .color(Theme.timberShade))
                    for (i, c) in [Theme.pink, Theme.lemon, Theme.mint].enumerated() {
                        let x = CGFloat(i)*60+55, y: CGFloat = i == 1 ? 269 : 303
                        g.fill(Path(CGRect(x: x-4, y: y, width: 8, height: 397-y)), with: .color(paper))
                        g.fill(Path(ellipseIn: CGRect(x: x-29, y: y-29, width: 58, height: 58)), with: .color(c))
                        StorybookArt.heart(g, at: CGPoint(x: x, y: y), size: 25, color: paper)
                    }
                    g.fill(Path(roundedRect: CGRect(x: 30, y: 361, width: 170, height: 36), cornerRadius: 8),
                           with: .color(Theme.skyShade))
                }
            }
            let x = (frame.minX + frame.width * (right ? 0.74 : 0.25)) * 1200 / size.width
            beam(x - 92, 329, 182, right ? -326 : 326, 0.28)
            beam(x + 112, 329, 36, right ? -326 : 326, 0.2)
        default: break
        }
    }

    private static func gum(in ctx: GraphicsContext, x: CGFloat, y: CGFloat, scale: CGFloat,
                            snow: Bool, night: Bool) {
        var g = ctx
        g.translateBy(x: x, y: y)
        g.scaleBy(x: scale, y: scale)
        var trunk = Path()
        trunk.move(to: CGPoint(x: -18, y: 0))
        trunk.addQuadCurve(to: CGPoint(x: 0, y: -211), control: CGPoint(x: 16, y: -89))
        trunk.addLine(to: CGPoint(x: -79, y: -307))
        trunk.move(to: CGPoint(x: 5, y: -184))
        trunk.addQuadCurve(to: CGPoint(x: 93, y: -264), control: CGPoint(x: 44, y: -206))
        let wood = night ? Theme.ink : Theme.timberShade
        g.stroke(trunk, with: .color(wood), style: StrokeStyle(lineWidth: 24, lineCap: .round, lineJoin: .round))
        g.translateBy(x: 6, y: 0)
        g.stroke(trunk, with: .color(night ? Theme.lilacShade : Theme.timber), lineWidth: 9)
        func crown(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat) {
            let rect = CGRect(x: x, y: y, width: width, height: width * 0.66)
            g.fill(Path(ellipseIn: rect), with: .color(night ? Theme.ink : Theme.eucalyptusShade))
            let upper = rect.insetBy(dx: width * 0.04, dy: width * 0.06).offsetBy(dx: 0, dy: -width * 0.09)
            g.fill(Path(ellipseIn: upper), with: .color(night ? Theme.lilacShade : snow ? Theme.cream : Theme.eucalyptus))
        }
        crown(-192, -394, 195)
        crown(-94, -432, 206)
        crown(36, -349, 162)
    }

    private static func flowers(in g: GraphicsContext, x: CGFloat, y: CGFloat, color: Color) {
        for i in 0..<3 {
            let cx = x + CGFloat(i) * 38
            let cy = y - (i == 1 ? 56 : 34)
            var stem = Path()
            stem.move(to: CGPoint(x: cx - 5, y: y))
            stem.addLine(to: CGPoint(x: cx, y: cy))
            g.stroke(stem, with: .color(Theme.eucalyptusShade), lineWidth: 5)
            for d in [(-9, 0), (0, -9), (9, 0), (0, 9)] {
                g.fill(Path(ellipseIn: CGRect(x: cx + CGFloat(d.0) - 8, y: cy + CGFloat(d.1) - 8,
                                               width: 16, height: 16)), with: .color(color))
            }
            g.fill(Path(ellipseIn: CGRect(x: cx - 6, y: cy - 6, width: 12, height: 12)),
                   with: .color(Theme.cream))
        }
    }
}
