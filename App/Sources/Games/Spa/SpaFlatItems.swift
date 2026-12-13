import SwiftUI

extension SpaFlat {
    private func centred(_ size: CGFloat) -> CGRect {
        CGRect(x: -size/2, y: -size/2, width: size, height: size)
    }

    func maskColor(_ kind: MaskKind) -> Color {
        RGB(hex: Self.tints["mask"]![kind.rawValue]).color
    }

    private func foamColor(_ kind: FoamTint) -> Color {
        RGB(hex: Self.tints["foam"]![FoamTint.allCases.firstIndex(of: kind)!]).color
    }

    private func bombColor(_ kind: BombKind) -> Color {
        RGB(hex: Self.tints["bomb"]![BombKind.allCases.firstIndex(of: kind)!]).color
    }

    func thing(_ t: SThing, in g: GraphicsContext, time: Double) {
        switch t.kind {
        case .toy(let k):
            draw("toy-" + k.rawValue, g)
            if k == .goldenDuck {
                draw("sparkle", g, CGRect(x: 18, y: -32, width: 18, height: 18))
            }
        case .bomb(let k):
            let r = t.half.width
            draw("bomb-" + k.rawValue, g, centred(2*r), tint: bombColor(k))
            if t.wetFor > 0.28 {
                var fizz = g
                fizz.opacity *= 0.70+0.25*sin(time*8)
                draw("bubble-cluster", fizz, CGRect(x: -r, y: -r*1.55, width: 1.4*r, height: r))
            }
        }
    }

    func icon(_ item: SpaDockItem, in g: GraphicsContext) {
        switch item {
        case .toy(let k):
            var toy = g
            let s = min(0.76, 32/max(k.half.width, k.half.height))
            toy.scaleBy(x: s, y: s)
            thing(SThing(id: 0, kind: .toy(k), p: .zero), in: toy, time: 0)
        case .bomb(let k):
            draw("bomb-" + k.rawValue, g, centred(51.52), tint: bombColor(k))
        case .sponge(let tint):
            draw("tool-sponge", g, centred(55), tint: foamColor(tint))
        case .mask(let kind):
            draw("tool-mask", g, centred(56), tint: maskColor(kind))
        default:
            draw("tool-" + item.id, g, centred(56))
        }
    }

    func category(_ id: SpaCategory, in g: GraphicsContext) {
        switch id {
        case .fizz: draw("bomb-rainbow", g, centred(40))
        case .wash: draw("tool-sponge", g, centred(43))
        case .pamper: draw("tool-mask", g, centred(44))
        case .toys: draw("toy-duck", g, centred(44))
        }
    }

    func wish(_ wish: SpaWish, in g: GraphicsContext) {
        switch wish {
        case .bathBomb: draw("bomb-rainbow", g, centred(50))
        case .foamHair:
            draw("tool-sponge", g, CGRect(x: -22, y: -10, width: 44, height: 38))
            draw("bubble-cluster", g, CGRect(x: -25, y: -27, width: 50, height: 30))
        case .cucumbers: draw("tool-cucumbers", g, centred(54))
        case .whaleToy: draw("toy-whale", g, centred(55))
        case .cozyTowel: draw("tool-towel", g, centred(54))
        case .faceMask: draw("tool-mask", g, centred(52))
        }
    }

    func tile(_ g: GraphicsContext) {
        draw("bubble-cluster", g, CGRect(x: 38, y: 14, width: 118, height: 88))
        draw("tub-back", g, CGRect(x: 34, y: 120, width: 232, height: 80))
        draw("foam-cluster", g, CGRect(x: 47, y: 88, width: 130, height: 90))
        draw("toy-duck", g, CGRect(x: 122, y: 56, width: 130, height: 118))
        draw("tub-front", g, CGRect(x: 34, y: 152, width: 232, height: 104))
        for x in [CGFloat(78), 222] {
            draw("claw-foot", g, CGRect(x: x-20, y: 248, width: 40, height: 24))
        }
        StorybookArt.heart(g, at: CGPoint(x: 150, y: 208), size: 32, color: Theme.pink)
        draw("sparkle", g, CGRect(x: 236, y: 38, width: 32, height: 32))
    }

    /// Map two measured art contacts onto the live working point and
    /// finger. The vector turns sideways at the screen edges; offsets
    /// based only on the nominal lift fail for low targets.
    static func pose(tip: CGPoint, grip: CGPoint, target: CGPoint, finger: CGPoint) -> CGAffineTransform {
        let dx = grip.x-tip.x, dy = grip.y-tip.y
        let u = finger.x-target.x, v = finger.y-target.y
        let scale = max(0.32, min(1.45, hypot(u, v)/hypot(dx, dy)))
        let angle = atan2(v, u) - atan2(dy, dx)
        return CGAffineTransform(translationX: target.x, y: target.y)
            .rotated(by: angle).scaledBy(x: scale, y: scale).translatedBy(x: -tip.x, y: -tip.y)
    }

    func held(_ tool: SpaTool, sim: SpaSim, in ctx: GraphicsContext) {
        let p = sim.toolP, finger = sim.toolFinger
        var local = ctx
        local.translateBy(x: p.x, y: p.y)
        func grip(_ x: CGFloat, _ y: CGFloat, _ gx: CGFloat, _ gy: CGFloat) -> GraphicsContext {
            var g = ctx
            g.concatenate(Self.pose(tip: CGPoint(x: x, y: y), grip: CGPoint(x: gx, y: gy),
                                    target: p, finger: finger))
            return g
        }
        switch tool {
        case .wand:
            let g = grip(53, 89, 61, 217)
            draw("tool-wand", g, native: true)
            if sim.wandFilm > 0.01 {
                g.fill(Path(ellipseIn: CGRect(x: 38, y: 74, width: 30, height: 30)),
                       with: .color(Color(hex: 0xDCEEFB).opacity(0.7*Double(sim.wandFilm))))
            }
        case .mask(let kind):
            draw("tool-mask", grip(255, 55, 237, 238), tint: maskColor(kind), native: true) { $0.piece == "brush" }
        case .shower:
            // Remove the static drops hanging from the handle; sim.drops
            // already sprays from the head, at toolP + 16.
            draw("tool-shower", grip(54, 52, 82, 158), native: true) { $0.bbox[1] < 169 }
        case .sponge(let tint):
            draw("tool-sponge", grip(74, 44, 125, 150), tint: foamColor(tint), native: true)
            if sim.spongeFoam > 0.1 {
                local.opacity *= Double(min(1, sim.spongeFoam))
                draw("foam-cluster", local, CGRect(x: -34, y: -36, width: 70, height: 49), tint: tint.color.color)
            }
        case .towel:
            draw("tool-towel", grip(74, 53, 140, 141), native: true)
        case .cucumbers:
            draw("tool-cucumbers", grip(139, 30, 47, 122), native: true)
        case .sheepTowel:
            draw("tool-sheepTowel", grip(125, 23, 197, 120), tint: sim.sheepTowelTint.color.color, native: true)
        case .mist:
            draw("tool-mist", grip(94, 42, 56, 178), native: true)
        case .soap:
            // The sim already rotates the nozzle about toolP. Pin the end
            // of the pump to that moving emitter, not to the bottle centre.
            var bottle = ctx
            bottle.concatenate(Self.pose(tip: CGPoint(x: 121, y: 31), grip: CGPoint(x: 89, y: 196),
                                         target: sim.soapNozzle, finger: finger))
            draw("tool-soap", bottle, native: true)
        }
    }
}
