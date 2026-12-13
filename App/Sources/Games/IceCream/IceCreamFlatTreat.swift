import SwiftUI

extension IceCreamFlat {
    // MARK: Treat registration

    func base(_ base: ICBase, _ g: GraphicsContext, at p: CGPoint, front: Bool) {
        // Two hard contacts: the top of the rim and the base of the foot.
        // A uniform contain would shorten the cone by 27pt and pinch the cup.
        let rect = CGRect(x: p.x-base.rim, y: p.y, width: base.rim*2, height: base.depth)
        var layer = g
        if front {
            let cut: CGFloat = base.isCone ? 14 : (base == .bowl ? 12 : 8)
            layer.clip(to: Path(rect.insetBy(dx: -1, dy: 0).offsetBy(dx: 0, dy: cut)))
        }
        draw("base_" + base.rawValue, layer, rect, stretch: true)
    }

    func scoop(_ g: GraphicsContext, _ p: CGPoint, _ rx: CGFloat, _ ry: CGFloat,
               _ flavor: ICFlavor, _ swirl: ICFlavor?) {
        let rect = CGRect(x: p.x-rx, y: p.y-ry, width: rx*2, height: ry*2)
        draw("shape_scoop", g, rect, tint: flavor.color, stretch: true)
        if let swirl {
            var second = g
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: rect.minX, y: p.y + ry*0.55))
            ribbon.addCurve(to: CGPoint(x: rect.maxX, y: p.y - ry*0.5),
                            control1: CGPoint(x: p.x-rx*0.4, y: p.y-ry*0.4),
                            control2: CGPoint(x: p.x+rx*0.4, y: p.y+ry*0.4))
            second.clip(to: ribbon.strokedPath(StrokeStyle(lineWidth: ry*0.55)))
            draw("shape_scoop", second, rect, tint: swirl.color, stretch: true)
        }
    }

    func snow(_ g: GraphicsContext, _ b: ICBuild, at p: CGPoint, rainbow: Bool, time t: CGFloat) {
        let level = b.snowLevel, r = ICBuild.snowRadius(level: level)
        let peak = ICBuild.snowPeak(level: level)
        if level >= 0.35 {
            var spoon = g
            spoon.translateBy(x: p.x+26, y: p.y-18)
            spoon.rotate(by: .radians(0.48))
            let stem = CGRect(x: -6, y: -118, width: 12, height: 130)
            spoon.fill(Path(roundedRect: stem, cornerRadius: 6), with: .color(rainbow ? Theme.lemon : Theme.pink))
            spoon.fill(ICArt.ellipse(CGPoint(x: 0, y: -118), 10, 9), with: .color(rainbow ? Theme.sky : Theme.pink))
            if rainbow {
                StorybookArt.sparkle(spoon, at: CGPoint(x: 5, y: -123), radius: 6,
                                     color: .white, opacity: 0.65 + 0.35 * sin(Double(t)*4.5))
            }
        }
        // The trace is a pointed pile, but the collision profile is a round dome.
        // Back the pile to the exact snow profile so even edge fruit rests on snow.
        var dome = Path()
        dome.move(to: CGPoint(x: p.x-r, y: p.y+10))
        for i in 0...48 {
            let dx = r * (CGFloat(i)/24-1)
            let h = ICBuild.snowHeight(at: dx, level: level) ?? -6
            dome.addLine(to: CGPoint(x: p.x+dx, y: p.y-h))
        }
        dome.addLine(to: CGPoint(x: p.x+r, y: p.y+10))
        dome.closeSubpath()
        g.fill(dome, with: .color(Color(hex: 0xDCEEFB)))
        var clipped = g
        clipped.clip(to: dome)
        draw("shape_snowMound", clipped, CGRect(x: p.x-r, y: p.y-peak, width: r*2, height: peak+10),
             tint: ICColor(0xFDF8EE), stretch: true)
        if rainbow {
            let colors: [Color] = [Theme.pink, Theme.lemon, Theme.mint, Theme.sky, Theme.lilac]
            for (k, color) in colors.enumerated() {
                let x = p.x + CGFloat(k-2)*r*0.35
                clipped.fill(Path(CGRect(x: x-r*0.18, y: p.y-peak, width: r*0.36, height: peak+10)),
                             with: .color(color.opacity(0.35)))
            }
        }
    }

    /// The glass trace has an opaque bowl, stem and foot. Only the bowl holds
    /// liquid. Map the live fill height into its inner wall, never over the stem.
    func glass(_ g: GraphicsContext, _ b: ICBuild, _ p: CGPoint) {
        var local = g
        local.translateBy(x: p.x, y: p.y)
        var inside = Path()
        inside.move(to: CGPoint(x: -43, y: 10))
        inside.addLine(to: CGPoint(x: 43, y: 10))
        inside.addLine(to: CGPoint(x: 29, y: 98))
        inside.addCurve(to: CGPoint(x: -29, y: 98), control1: CGPoint(x: 24, y: 128),
                        control2: CGPoint(x: -24, y: 128))
        inside.closeSubpath()
        var liquid = local
        liquid.clip(to: inside)
        var bottom: CGFloat = 123
        for layer in b.layers {
            let y = 123 - 115*icClamp(layer.top)
            liquid.fill(Path(CGRect(x: -50, y: y, width: 100, height: max(0, bottom-y)+1)),
                        with: .color(layer.color.color))
            liquid.fill(ICArt.ellipse(CGPoint(x: 0, y: y), 45, 6), with: .color(layer.color.shade(0.16).color))
            bottom = y
        }
        if let stick = b.straw {
            var straw = local
            var mask = inside
            mask.addRect(CGRect(x: -170, y: -240, width: 340, height: 250))
            straw.clip(to: mask)
            ICArt.straw(straw, at: CGPoint(x: stick.dx, y: -stick.h), angle: stick.angle, length: 210)
        }
    }

    /// The trace is diagonal. Move its socket to local zero and turn the
    /// handle down; FingerLift.turn supplies the final direction to the finger.
    func dipper(_ g: GraphicsContext, ball: CGFloat, flavor: ICFlavor?, swirl: ICFlavor?) {
        var tool = g
        tool.rotate(by: .degrees(-45))
        draw("tool_dipper", tool, CGRect(x: -116, y: -37, width: 152, height: 152))
        if ball > 0.02, let f = flavor {
            let r = (26 + 22*sqrt(icClamp(ball))) * (0.55 + 0.45*ball)
            scoop(g, CGPoint(x: 0, y: -r*0.45), r, r*(0.75+0.25*ball), f, swirl)
        }
    }

    func heldTopping(_ g: GraphicsContext, _ topping: ICTopping) {
        let id = "top_" + topping.rawValue
        // Toppings are plated samples, not bottles. Put a sample on a flat
        // dispenser when the sim emits from the tip; the nozzle ends at (0,0).
        if topping.sauceColor != nil || topping == .sprinkles || topping == .whip {
            let tint = topping.sauceColor ?? ICColor(topping == .whip ? 0xFDF8EE : 0xDCEEFB)
            let bottle = Path(roundedRect: CGRect(x: -31, y: -120, width: 62, height: 96), cornerRadius: 18)
            g.fill(bottle, with: .color(tint.color))
            g.stroke(bottle, with: .color(Color(hex: 0x2E4057).opacity(0.6)), lineWidth: 3)
            g.fill(ICArt.circle(CGPoint(x: 0, y: -72), 27), with: .color(Color(hex: 0xDCEEFB)))
            draw(id, g, CGRect(x: -23, y: -94, width: 46, height: 44))
            g.fill(Path(roundedRect: CGRect(x: -19, y: -31, width: 38, height: 16), cornerRadius: 6),
                   with: .color(Color(hex: 0x4E8EC0)))
            let w: CGFloat = topping == .sprinkles ? 34 : 13
            g.fill(Path(roundedRect: CGRect(x: -w/2, y: -18, width: w, height: 20), cornerRadius: 4),
                   with: .color(Color(hex: 0x74B3E0)))
        } else {
            let size: CGFloat = topping == .straw ? 140 : (topping == .wafer ? 90 : 56)
            draw(id, g, CGRect(x: -size/2, y: -size/2, width: size, height: size))
        }
    }

    // Keep the exact handed-off milk spout at local (30,-54).
    func milk(_ g: GraphicsContext) {
        var handle = Path()
        handle.move(to: CGPoint(x: -25, y: -26))
        handle.addCurve(to: CGPoint(x: -25, y: 24), control1: CGPoint(x: -59, y: -26),
                        control2: CGPoint(x: -59, y: 24))
        g.stroke(handle, with: .color(Color(hex: 0x4E8EC0)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
        var jug = Path(roundedRect: CGRect(x: -30, y: -44, width: 60, height: 88), cornerRadius: 14)
        jug.move(to: CGPoint(x: 10, y: -40))
        jug.addLine(to: CGPoint(x: 31, y: -55))
        jug.addLine(to: CGPoint(x: 29, y: -27))
        jug.closeSubpath()
        g.fill(jug, with: .color(Color(hex: 0xFDF8EE)))
        g.fill(Path(CGRect(x: -30, y: -6, width: 60, height: 30)), with: .color(Color(hex: 0x74B3E0)))
        g.fill(ICArt.circle(CGPoint(x: 0, y: 9), 9), with: .color(Color(hex: 0xFDF8EE)))
    }
}
