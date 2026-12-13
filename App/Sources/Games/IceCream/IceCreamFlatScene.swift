import SwiftUI

extension IceCreamFlat {
    func backdrop(_ g: GraphicsContext, visible r: CGRect) {
        let k = max(r.width/plate.size.width, r.height/plate.size.height)
        let width = plate.size.width*k
        // Crop from the floor (not the awning) on wide screens.
        g.draw(Image(uiImage: plate), in: CGRect(x: r.midX-width/2, y: r.minY, width: width, height: plate.size.height*k))
        let w = ICGeo.window
        let window = Path(roundedRect: w, cornerRadius: 24)
        g.stroke(window, with: .color(Theme.timber), lineWidth: 20)
        g.fill(window, with: .color(Theme.skyWash))
        var outside = g
        outside.clip(to: window)
        outside.fill(ICArt.ellipse(CGPoint(x: w.minX, y: w.maxY), 218, 142), with: .color(Theme.mint))
        outside.fill(ICArt.ellipse(CGPoint(x: w.maxX, y: w.maxY), 188, 106), with: .color(Theme.mintShade))
        g.stroke(window, with: .color(Theme.cream), lineWidth: 7)
    }

    func station(_ g: GraphicsContext, _ sim: IceSim, _ t: CGFloat) {
        let window = ICGeo.window
        let sill = CGRect(x: window.minX-14, y: window.maxY-22, width: window.width+28, height: 30)
        g.fill(Path(roundedRect: sill.offsetBy(dx: 0, dy: 6), cornerRadius: 10), with: .color(Theme.timberShade))
        g.fill(Path(roundedRect: sill, cornerRadius: 10), with: .color(Theme.timber))
        switch sim.station {
        case .scoop: cabinet(g, sim, t)
        case .soft: dispenser(g, sim, t)
        case .smoothie: blender(g, sim, t)
        case .bingsu: shaver(g, sim, t)
        }
    }

    // Replace both baked rows. A depleted tub exposes its inner wall,
    // and the dipper grooves follow the lowered surface.
    private func cabinet(_ g: GraphicsContext, _ sim: IceSim, _ t: CGFloat) {
        draw("station_scoop", g, CGRect(x: 24, y: 378, width: 432, height: 284))
        let inset = CGRect(x: 54, y: 412, width: 372, height: 195)
        g.fill(Path(roundedRect: inset, cornerRadius: 7), with: .color(Theme.skyWash))
        for row in [0, 1] {
            let y = CGFloat(488 + 116*row)
            g.fill(Path(CGRect(x: 48, y: y, width: 384, height: 10)), with: .color(Theme.cream))
        }
        let rx = ICGeo.tubRX, ry = ICGeo.tubRY
        for (i,c) in ICGeo.tubs.enumerated() {
            let tub = sim.tubs[i], col = tub.flavor.color
            let side = CGRect(x: c.x-rx, y: c.y, width: rx*2, height: 58)
            g.fill(Path(roundedRect: side, cornerRadius: 18), with: .color(col.shade(-0.15).color))
            g.fill(ICArt.ellipse(c, rx+2, ry+3), with: .color(Theme.cream))
            let rim = ICArt.ellipse(c, rx-3, ry)
            g.fill(rim, with: .color(Theme.ledge))
            let lv = (1-tub.level)*16
            var inside = g
            inside.clip(to: rim)
            inside.fill(ICArt.ellipse(CGPoint(x: c.x, y: c.y+lv), rx-3, ry), with: .color(col.color))
            // grooves the dipper dug
            for m in tub.marks where m.count > 1 {
                var p = Path()
                p.move(to: CGPoint(x: c.x + m[0].x, y: c.y + m[0].y * 0.5 + lv))
                for q in m.dropFirst() { p.addLine(to: CGPoint(x: c.x + q.x, y: c.y + q.y * 0.5 + lv)) }
                inside.stroke(p, with: .color(col.shade(-0.22).color(0.7)), style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
                inside.stroke(p.offsetBy(dx: 0, dy: -3), with: .color(col.shade(0.45).color(0.7)),
                              style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            if sim.wanted(flavor: tub.flavor) {
                ICScene.heart(g, at: CGPoint(x: c.x+rx-2, y: c.y-ry-8), t: t)
            }
        }
        let w = ICGeo.well
        g.fill(Path(roundedRect: CGRect(x: w.x-28, y: w.y-10, width: 56, height: 74), cornerRadius: 13),
               with: .color(Theme.skyShade))
        g.fill(ICArt.ellipse(w, 28, 11), with: .color(Theme.skyWash))
        g.fill(ICArt.ellipse(w, 23, 8), with: .color(Theme.sky))
        if sim.held != .scoop && !sim.returning.contains(where: { $0.held == .scoop }) {
            var d = g
            d.translateBy(x: w.x-6, y: w.y-90)
            d.rotate(by: .radians(-0.08))
            d.scaleBy(x: 0.66, y: 0.66)
            dipper(d, ball: sim.ball, flavor: sim.ballFlavor, swirl: sim.ballSwirl)
        }
        // cold mist drifting up
        for k in 0..<5 {
            let ph = (t * 0.25 + CGFloat(k) * 0.2).truncatingRemainder(dividingBy: 1)
            let x = 80 + CGFloat(k) * 76 + sin(t + CGFloat(k)) * 8
            let y = 520 - ph * 120
            g.fill(Path(ellipseIn: CGRect(x: x - 24, y: y - 8, width: 48, height: 16)), with: .color(.white.opacity(Double(0.22 * sin(ph * .pi)))))
        }
    }

    private func dispenser(_ g: GraphicsContext, _ sim: IceSim, _ t: CGFloat) {
        // Split above the tray so the lower cabinet reaches the counter,
        // while the actual spout is over the moving turntable, not the tray.
        draw("station_soft", g, CGRect(x: 92, y: 294, width: 440, height: 368),
             stretch: true, crop: CGRect(x: 0, y: 0.62, width: 1, height: 0.38))
        draw("station_soft", g, CGRect(x: 78, y: 112, width: 608, height: 192),
             stretch: true, crop: CGRect(x: 0, y: 0, width: 1, height: 0.62))
        g.fill(Path(roundedRect: CGRect(x: 101, y: 135, width: 558, height: 167), cornerRadius: 16),
               with: .color(Theme.oat))
        g.fill(Path(CGRect(x: 80, y: 161, width: 604, height: 45)), with: .color(Theme.sky))
        for (i,c) in ICGeo.softButtons.enumerated() {
            let f = ICSoft.allCases[i], y = c.y-4+30*sim.leverPull[i]
            let rail = CGRect(x: c.x-11, y: 158, width: 22, height: 106)
            g.fill(Path(roundedRect: rail, cornerRadius: 11), with: .color(Theme.timberShade))
            let lever = Path(roundedRect: CGRect(x: c.x-31, y: y-40, width: 62, height: 80), cornerRadius: 30)
            g.fill(lever, with: .color(f.colors.0.color))
            var stripe = g
            stripe.clip(to: lever)
            let second = f == .twist ? f.colors.1 : f.colors.0.shade(-0.12)
            stripe.fill(Path(CGRect(x: c.x+(f == .twist ? 0 : 16), y: y-42, width: 34, height: 84)),
                        with: .color(second.color))
            g.stroke(lever, with: .color(Theme.cocoa), lineWidth: 3)
            if sim.wanted(soft: f) { ICScene.heart(g, at: CGPoint(x: c.x+30, y: y-30), t: t) }
        }
        let n = ICGeo.nozzle
        draw("shape_softSwirl", g, CGRect(x: n.x-34, y: 165, width: 68, height: 80), tint: ICColor(0xFFF6DE))
        spout(g, n)
    }

    private func spout(_ g: GraphicsContext, _ n: CGPoint) {
        g.fill(Path(roundedRect: CGRect(x: n.x-26, y: n.y-42, width: 52, height: 42), cornerRadius: 10),
               with: .color(Theme.skyShade))
        g.fill(ICArt.ellipse(n, 22, 7), with: .color(Theme.ink))
    }

    private func blender(_ g: GraphicsContext, _ sim: IceSim, _ t: CGFloat) {
        // Exclude the static jar and both painted bins. The real jar and
        // its contents stay in ICScene, with tilt, lift, vortex and blade.
        draw("station_smoothie", g, CGRect(x: 72, y: 556, width: 164, height: 106),
             stretch: true, crop: CGRect(x: 0.264, y: 0.58, width: 0.370, height: 0.42))
        // Cover the baked yellow button, which sits above the live control.
        g.fill(ICArt.circle(CGPoint(x: 154, y: 609), 32), with: .color(Theme.pink))
        for row in [0, 1] {
            let shelf = CGRect(x: 252, y: 360+CGFloat(row)*120, width: 280, height: 14)
            g.fill(Path(roundedRect: shelf, cornerRadius: 6), with: .color(Theme.timber))
            g.fill(Path(roundedRect: shelf.offsetBy(dx: 0, dy: 8), cornerRadius: 6), with: .color(Theme.timberShade))
        }
        // fruit bins on the shelves
        for (i, c) in ICGeo.bins.enumerated() {
            let f = ICFruit.allCases[i]
            let crate = Path(roundedRect: CGRect(x: c.x - 34, y: c.y - 6, width: 68, height: 42), cornerRadius: 8)
            let wood = ICColor(0xC9A47A)
            // a heap of fruit sticking out of the top
            for k in 0..<6 {
                let px = c.x - 20 + CGFloat(k % 3) * 20
                let py = c.y - 4 - (k >= 3 ? 14 : 0)
                let r = f.radius * (f == .blueberry ? 1 : 0.8)
                ICArt.fruit(g, f, at: CGPoint(x: px, y: py), r: r, rot: icRand(k, i) * 2 - 1, seed: k + i * 10)
            }
            g.fill(crate, with: .color(wood.color))
            g.stroke(crate, with: .color(ICArt.outline(wood)), lineWidth: 2.5)
            g.stroke(Path(CGRect(x: c.x - 30, y: c.y + 14, width: 60, height: 0.1)), with: .color(wood.shade(-0.3).color), lineWidth: 2)
            if sim.wanted(fruit: f) { ICScene.heart(g, at: CGPoint(x: c.x + 30, y: c.y - 24), t: t, size: 11) }
        }
        let bt = ICGeo.blendButton
        let glow = sim.blending ? 1.0 : 0.0
        let readyToBlend = sim.jarOnBase && !sim.blending && (!sim.chunks.isEmpty || sim.jarVolume > 0.01) && sim.build.fill < 0.35
        let button = ICArt.circle(bt, 28)
        if sim.blendingToggle || readyToBlend {
            let pulse = 35 + sin(t * 7) * 3.8
            g.stroke(ICArt.circle(bt, pulse), with: .color(Theme.lemon.opacity(0.9)), lineWidth: 4.8)
        }
        g.fill(ICArt.circle(bt, 34), with: .color(.white.opacity(0.92)))
        g.fill(button, with: .color(ICColor(0x8CB88E).mix(ICColor(0xF4CF65), CGFloat(glow)).color))
        g.stroke(button, with: .color(ICColor(0x67946A).color), lineWidth: 3)
        // a whirl on the button
        var whirl = Path()
        let wa = Double(sim.bladeAngle) * 0.4
        whirl.addArc(center: bt, radius: 13, startAngle: .radians(wa), endAngle: .radians(wa + 4.5), clockwise: false)
        g.stroke(whirl, with: .color(.white), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        let plinth = CGRect(x: 380, y: 626, width: 128, height: ICGeo.counterY-626)
        g.fill(Path(roundedRect: plinth, cornerRadius: 12), with: .color(Theme.timber))
        g.fill(ICArt.ellipse(CGPoint(x: ICGeo.milkHome.x, y: 628), 42, 5), with: .color(Theme.timberShade))
        if sim.held != .milk && sim.autoPour != .milk && !sim.returning.contains(where: { $0.held == .milk }) {
            var m = g
            m.translateBy(x: ICGeo.milkHome.x, y: ICGeo.milkHome.y)
            ICArt.milkJug(m)
        }
    }

    private func shaver(_ g: GraphicsContext, _ sim: IceSim, _ t: CGFloat) {
        let n = ICGeo.snowNozzle
        g.fill(Path(roundedRect: CGRect(x: 394, y: 138, width: 122, height: 524), cornerRadius: 28),
               with: .color(Theme.skyShade))
        g.fill(Path(roundedRect: CGRect(x: 408, y: 144, width: 260, height: 154), cornerRadius: 30),
               with: .color(Theme.sky))
        g.fill(Path(roundedRect: CGRect(x: 380, y: 632, width: 300, height: 32), cornerRadius: 16),
               with: .color(Theme.sky))
        draw("station_bingsu", g, CGRect(x: 526, y: 108, width: 148, height: 166),
             stretch: true, crop: CGRect(x: 0, y: 0, width: 1, height: 0.44))
        let chamber = ICGeo.snowChamber.insetBy(dx: 7, dy: 17)
        let ice = max(0.24, 1-sim.build.snowLevel*0.62)*chamber.height
        g.fill(Path(roundedRect: chamber, cornerRadius: 15), with: .color(Theme.skyWash))
        let contents = CGRect(x: chamber.minX, y: chamber.maxY-ice, width: chamber.width, height: ice)
        g.fill(Path(roundedRect: contents, cornerRadius: 15), with: .color(Theme.cream))
        let blade = 28 + abs(cos(sim.shaveBladeAngle))*18
        g.fill(ICArt.ellipse(CGPoint(x: 600, y: 256), blade, 5), with: .color(Theme.skyShade))
        spout(g, n)
        let tray = CGRect(x: 50, y: 636, width: 276, height: 26)
        g.fill(Path(roundedRect: tray, cornerRadius: 10), with: .color(Theme.timber))
        draw("fruit_ice", g, CGRect(x: 82, y: 554, width: 100, height: 92))
        for y: CGFloat in [596, 577] { draw("base_bowl", g, CGRect(x: 214, y: y, width: 82, height: 50)) }
        // Drifting cold mist off the milk-ice blocks
        for k in 0..<4 {
            let ph = (t * 0.26 + CGFloat(k) * 0.25).truncatingRemainder(dividingBy: 1)
            let mx = 96 + CGFloat(k) * 34 + sin(t + CGFloat(k)) * 7
            let my = 576 - ph * 80
            g.fill(ICArt.ellipse(CGPoint(x: mx, y: my), 20, 7), with: .color(.white.opacity(Double(0.26 * sin(ph * .pi)))))
        }
        // Falling feathery milk-snow ribbon curtain while shaving
        if sim.isShavingSnow {
            let bowlTop = sim.S.y - (sim.build.top(0) ?? 0)
            let span = max(20, bowlTop - n.y)
            for k in -2...2 {
                let x0 = n.x + CGFloat(k) * 8
                let sway = sin(t * 14 + CGFloat(k) * 1.4) * 5
                var strand = Path()
                strand.move(to: CGPoint(x: x0, y: n.y))
                strand.addQuadCurve(
                    to: CGPoint(x: x0 + sway * 1.6, y: n.y + span),
                    control: CGPoint(x: x0 - sway, y: n.y + span * 0.52)
                )
                g.stroke(strand, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 7 - abs(CGFloat(k)), lineCap: .round))
            }
        }

        // Big tactile snowflake press button on the left face
        let bt = ICGeo.snowButton
        let r = ICGeo.snowButtonR
        let press = sim.shavePress
        if sim.build.snowLevel < 0.4 {
            let pulse = r + 10 + sin(t * 5.2) * 4.5
            g.stroke(ICArt.circle(bt, pulse), with: .color(Theme.lemon.opacity(0.8)), lineWidth: 5)
        }
        g.fill(ICArt.circle(bt, r+6), with: .color(Theme.cream))
        var bg = g
        bg.translateBy(x: bt.x, y: bt.y+5*press)
        bg.rotate(by: .radians(Double(sim.shaveBladeAngle*0.12)))
        bg.fill(ICArt.circle(.zero, r), with: .color(press > 0.5 ? Theme.mint : Theme.skyShade))
        ICScene.snowflake(bg, at: .zero, radius: r*0.56, color: Theme.cream, width: 4.5)
        if sim.order?.kind == .bingsu && sim.build.snowLevel < 0.4 {
            ICScene.heart(g, at: CGPoint(x: bt.x+r*0.85, y: bt.y-r*0.8), t: t, size: 12)
        }
    }
}
