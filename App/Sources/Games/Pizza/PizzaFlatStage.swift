import SwiftUI

extension PizzaFlat {
    /// A full-width canopy. Only its right half has uninterrupted panelling.
    /// Keep the view through the left pane for the actual customer window.
    func counter(_ ctx: GraphicsContext, visible v: CGRect) -> Bool {
        guard let plate else { return false }
        let scale = max(1, v.width / 1024, v.height / 834)
        let w = 1024 * scale, h = 834 * scale
        let top = min(v.minY, 105 - 143 * scale)
        for side: CGFloat in [-1, 1] {
            var b = ctx
            b.translateBy(x: v.midX, y: top)
            b.scaleBy(x: side, y: 1)
            b.clip(to: Path(CGRect(x: 0, y: 0, width: w/2, height: h)))
            b.draw(Image(uiImage: plate), in: CGRect(x: -w/2, y: 0, width: w, height: h))
        }
        // Repeat only the 293pt plank run beyond the baked-in board.
        let edge: CGFloat = 158
        ctx.fill(Path(CGRect(x: v.minX, y: edge-5, width: v.width, height: v.maxY-edge+5)), with: .color(Self.shade))
        var left = floor(v.minX/293) * 293
        while left < v.maxX {
            var b = ctx
            b.clip(to: Path(CGRect(x: left, y: edge, width: 293, height: v.maxY-edge)))
            draw("counter", b, in: CGRect(x: left-685, y: edge, width: 1024, height: v.maxY-edge))
            left += 293
        }
        let center = PGeo.center, radius: CGFloat = 246
        let board = Path(ellipseIn: CGRect(x: center.x-radius, y: center.y-radius, width: 2*radius, height: 2*radius))
        ctx.fill(board.offsetBy(dx: 0, dy: 9), with: .color(Self.cocoa.color.opacity(0.42)))
        var b = ctx
        b.clip(to: board)
        b.translateBy(x: center.x, y: center.y)
        b.scaleBy(x: radius/220, y: radius/220)
        b.translateBy(x: -390, y: -411)
        draw("counter", b)
        ctx.stroke(board, with: .color(Self.shade), lineWidth: 5)
        return true
    }

    func window(_ ctx: GraphicsContext, outer: Path, opening: Path) {
        ctx.fill(outer, with: .color(Color(hex: 0xC2655E)))
        var b = ctx
        b.clip(to: opening)
        b.fill(opening, with: .color(Color(hex: 0xDCEEFB)))
        if let plate {
            let k: CGFloat = 190/434
            b.draw(Image(uiImage: plate), in: CGRect(x: 787-467*k, y: 119-635*k, width: 2048*k, height: 1668*k))
        }
    }

    func sill(_ ctx: GraphicsContext, opening: Path) {
        ctx.stroke(opening, with: .color(Self.paper), lineWidth: 5)
        let ledge = Path(roundedRect: CGRect(x: PGeo.customer.x-113, y: 300, width: 226, height: 22), cornerRadius: 9)
        ctx.fill(ledge.offsetBy(dx: 0, dy: 5), with: .color(Self.shade))
        ctx.fill(ledge, with: .color(Color(hex: 0xC9A47A)))
        ctx.stroke(ledge, with: .color(Self.shade), lineWidth: 3)
    }

    func oven(_ ctx: GraphicsContext, visible v: CGRect, sim: PizzaSim, grids: PizzaGrids, glow: Double) {
        // Register the source semicircle, then extend only the vertical jambs.
        // The live mouth continues below the viewport throughout the slide.
        let k: CGFloat = 402/346
        let facade = CGRect(x: 512-512*k, y: 430-582*k, width: 1024*k, height: 834*k)
        ctx.fill(Path(v), with: .color(Color(hex: 0xF4EBD9)))
        for lower in [false, true] {
            var g = ctx
            let band = lower ? CGRect(x: v.minX, y: 430, width: v.width, height: v.maxY-430)
                : CGRect(x: v.minX, y: v.minY, width: v.width, height: 430-v.minY)
            g.clip(to: Path(band))
            if lower {
                g.translateBy(x: 0, y: 430)
                g.scaleBy(x: 1, y: (v.maxY-430)/194)
                g.translateBy(x: 0, y: -430)
            }
            draw("oven", g, in: facade)
            // Edge strips are brickwork only. No second mouth on wider iPads.
            for sign: CGFloat in [-1, 1] {
                var side = g
                side.translateBy(x: 512 + sign*facade.width/2, y: 0)
                side.scaleBy(x: sign, y: 1)
                let width: CGFloat = 72*k
                var x: CGFloat = 0
                while x + facade.width/2 < v.width/2 {
                    var strip = side
                    strip.clip(to: Path(CGRect(x: x, y: facade.minY, width: width, height: facade.height)))
                    draw("oven", strip, in: CGRect(x: x, y: facade.minY, width: facade.width, height: facade.height))
                    x += width
                }
            }
        }
        var arch = Path()
        arch.move(to: CGPoint(x: 110, y: v.maxY+1))
        arch.addArc(center: CGPoint(x: 512, y: 430), radius: 402, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        arch.addLine(to: CGPoint(x: 914, y: v.maxY+1))
        let gold = PizzaPainter.hasGoldOven
        if gold {
            ctx.stroke(arch, with: .color(Color(hex: 0xD9AE3B)), lineWidth: 52)
            ctx.stroke(arch, with: .color(Self.gold), style: StrokeStyle(lineWidth: 44, dash: [51, 5]))
        }
        var inside = ctx
        inside.clip(to: arch)
        inside.fill(Path(v), with: .color(Self.navy))
        // Carry the stone under both ends of the log stack at (315,338).
        // The old 370pt horizon left the left-hand log hovering in navy.
        let floor = Path(ellipseIn: CGRect(x: -80, y: 282, width: 1184, height: 576))
        inside.fill(Path(CGRect(x: 110, y: 570, width: 804, height: v.maxY-570)), with: .color(Self.shade))
        inside.fill(floor, with: .color(Self.shade))
        let hearth = Path(ellipseIn: CGRect(x: 180, y: 342, width: 270, height: 60))
        inside.fill(hearth, with: .color(Self.cocoa.color))
        for (dx, h): (CGFloat, CGFloat) in [(-57, 190), (0, 260), (57, 150)] {
            let height = h * CGFloat(0.88+glow*0.12)
            draw("flame", inside, in: CGRect(x: 315+dx-height/2, y: 338-height*0.73, width: height, height: height))
        }
        for (x, y, a): (CGFloat, CGFloat, Double) in [(-40, 6, -0.25), (36, 8, 0.30), (0, -4, 0.04)] {
            var log = inside
            log.translateBy(x: 315+x, y: 338+y)
            log.rotate(by: .radians(a))
            let body = Path(roundedRect: CGRect(x: -70, y: -14, width: 140, height: 28), cornerRadius: 14)
            log.fill(body, with: .color(Self.shade))
            log.stroke(body, with: .color(Self.cocoa.color), lineWidth: 3)
            log.fill(Path(ellipseIn: CGRect(x: 51, y: -12, width: 20, height: 24)), with: .color(Color(hex: 0xD8C5A3)))
        }
        var pg = inside
        pg.translateBy(x: PGeo.ovenCenter.x, y: PGeo.ovenCenter.y + CGFloat(1 - sim.ovenSlide) * 260)
        pg.scaleBy(x: PGeo.ovenScale, y: PGeo.ovenScale * PGeo.ovenSquash)
        PizzaPainter.drawWholePizza(pg, sim: sim, grids: grids, onBoard: false)
        if sim.bake >= 0.98 {
            let pulse = 0.55 + 0.35 * sin(sim.time * 6.5)
            let halo = Path(ellipseIn: CGRect(x: 296, y: 490, width: 432, height: 220))
            inside.stroke(halo, with: .color(Self.gold.opacity(pulse)), lineWidth: 7)
        }
        for f in sim.flames {
            let u = f.age / f.life
            let r = f.size * CGFloat(1-u*0.65)
            var flame = inside
            flame.opacity *= f.spark ? 1-u : 0.55 * (u < 0.1 ? u/0.1 : 1-u)
            draw(f.spark ? "sparkle" : "flame", flame, in: CGRect(x: f.x-r, y: f.y-r, width: r*2, height: r*2))
        }
    }

    func miniature(_ g: GraphicsContext, radius r: CGFloat, toppings: [ToppingKind]) {
        for (scale, color): (CGFloat, Color) in [(1, Self.apricot), (0.86, Self.rose), (0.74, Self.gold)] {
            let d = r*scale
            let disc = Path(ellipseIn: CGRect(x: -d, y: -d, width: 2*d, height: 2*d))
            g.fill(disc, with: .color(color))
            if scale == 1 { g.stroke(disc, with: .color(Color(hex: 0xD6833A)), lineWidth: r/22) }
        }
        for (i, kind) in toppings.enumerated() {
            let angle = Double(i)*2*Double.pi/Double(toppings.count) + 0.3
            var tg = g
            tg.translateBy(x: CGFloat(cos(angle))*r*0.46, y: CGFloat(sin(angle))*r*0.46)
            tg.scaleBy(x: r/105, y: r/105)
            draw(kind.rawValue, tg, roast: 0.4)
        }
    }
}
