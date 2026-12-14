import SwiftUI

extension SpaFlat {
    private static let wash = Color(hex: 0xDCEEFB)
    private static let sky = Color(hex: 0x74B3E0)
    private static let shade = Color(hex: 0x4E8EC0)

    private func box(_ p: CGPoint, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: p.x-w/2, y: p.y-h/2, width: w, height: h)
    }

    func scene(_ g: GraphicsContext, _ sim: SpaSim) {
        draw("wall-shelf", g)
        mirror(g, sim)
        for s in sim.steam {
            var curl = g
            curl.opacity *= Double(sin(.pi * min(1, s.age/s.life))) * 0.7
            draw("steam-curl", curl, box(s.p, s.r, s.r*2))
        }
        g.fill(Path(ellipseIn: CGRect(x: 122, y: 658, width: 740, height: 38)),
               with: .color(Color(hex: 0xA8825A).opacity(0.32)))
        draw("tub-back", g)
        g.fill(SpaPainter.tubInner(), with: .color(Self.wash))
        girl(g, sim)
        water(g, sim)
        for t in sim.things where !t.held {
            ThingPainter.draw(g, t, time: sim.time)
        }
        if sim.hasWater {
            // Submerge only the portion below the actual wave, never the
            // whole sprite or a toy already lifted in front of the apron.
            var light = g
            light.clip(to: SpaPainter.tubInner())
            light.fill(pool(sim), with: .color(Self.sky.opacity(0.22)))
        }
        var foam = g
        for t in sim.things where !t.held {
            let radius = t.half
            let centre = CGPoint(x: t.p.x, y: t.p.y-radius.height*0.23)
            foam.clip(to: Path(ellipseIn: box(centre, radius.width*1.84, radius.height*1.54)), options: .inverse)
        }
        SpaPainter.drawFoam(foam, sim: sim)
        SpaPainter.drawYuzuCitrus(g, sim: sim)
        SpaPainter.drawStream(g, sim: sim)
        front(g, sim)
        faucet(g, sim)
        for t in sim.things where t.held { ThingPainter.draw(g, t, time: sim.time) }
        SpaPainter.drawDrops(g, sim: sim)
        bubbles(g, sim)
        SpaPainter.drawHearts(g, sim: sim)
        SpaPainter.drawPops(g, sim: sim)
        SpaPainter.drawHints(g, sim: sim)
        if let tool = sim.tool { ToolPainter.drawHeld(g, tool, sim: sim) }
    }

    private func mirror(_ g: GraphicsContext, _ sim: SpaSim) {
        draw("mirror", g)
        let m = SGeo.mirror
        // Identical contain fit to the authored 300 x 340 mirror. Clip to
        // the actual arched glass, not the larger fog hit rectangle.
        guard let glass = mirrorGlass else { return }
        let k = m.height / 340
        let pose = CGAffineTransform(translationX: m.midX-160*k, y: m.minY-20*k).scaledBy(x: k, y: k)
        var mg = g
        mg.clip(to: glass.applying(pose))
        var reflected = mg
        reflected.opacity *= 0.78
        reflected.translateBy(x: m.midX, y: m.midY+12)
        reflected.scaleBy(x: -0.52, y: 0.52)
        let centre = SGeo.fromDoll(SGeo.headC)
        reflected.translateBy(x: -centre.x, y: -centre.y)
        girl(reflected, sim)
        let w = m.width/CGFloat(SGeo.fogCols), h = m.height/CGFloat(SGeo.fogRows)
        var fog = [Path(), Path(), Path(), Path()]
        for i in sim.fog.indices where sim.fog[i] > 0.08 {
            let p = CGPoint(x: m.minX+(CGFloat(i % SGeo.fogCols)+0.5)*w,
                            y: m.minY+(CGFloat(i / SGeo.fogCols)+0.5)*h)
            fog[min(3, Int(sim.fog[i]*4))].addEllipse(in: box(p, w*1.92, h*1.92))
        }
        for (i, path) in fog.enumerated() {
            mg.fill(path, with: .color(Theme.cream.opacity(0.2+Double(i)*0.17)))
        }
    }

    private func faucet(_ g: GraphicsContext, _ sim: SpaSim) {
        // The staged handle is *below* its spout. Register the authored
        // pieces separately, preserving the original turn and both hit points.
        var pipe = g
        pipe.translateBy(x: SGeo.handle.x, y: 295)
        pipe.scaleBy(x: 0.57, y: 0.52)
        pipe.translateBy(x: -172, y: -90)
        draw("faucet", pipe, native: true) { $0.piece == "pipe" || $0.piece == "shade" }
        var spout = g
        spout.translateBy(x: SGeo.spout.x, y: SGeo.spout.y)
        spout.scaleBy(x: 0.30, y: 0.56)
        spout.translateBy(x: -68, y: -138)
        draw("faucet", spout, native: true) { $0.piece == "spout" || $0.piece == "mouth" }
        var handle = g
        handle.translateBy(x: SGeo.handle.x, y: SGeo.handle.y)
        handle.rotate(by: .radians(Double(sim.handleTurn) * .pi / 2))
        handle.scaleBy(x: 0.75, y: 0.75)
        handle.translateBy(x: -172, y: -150)
        draw("faucet", handle, native: true) { $0.piece == "handle" }
        handle.fill(Path(roundedRect: CGRect(x: 168, y: 120, width: 8, height: 13), cornerRadius: 4),
                    with: .color(Theme.cream))
    }

    private func front(_ g: GraphicsContext, _ sim: SpaSim) {
        let window = SpaPainter.tubWindowPath
        var shell = g
        shell.clip(to: window, options: .inverse)
        // A continuous lip across the pool would bisect a floating toy at
        // full volume. Leave an open top above the viewing window.
        shell.clip(to: Path(CGRect(x: 378, y: 430, width: 472, height: 75)), options: .inverse)
        let shape = SpaPainter.tubShape(CGRect(x: 104, y: 446, width: 776, height: 198), top: 10, bottom: 70)
        shell.fill(shape, with: .color(Theme.cream))
        draw("tub-front", shell)
        var trim = g
        trim.clip(to: Path(CGRect(x: 365, y: 504, width: 512, height: 120)))
        trim.stroke(window, with: .color(Self.shade.opacity(0.6)), lineWidth: 3)
        for x in [SGeo.tubL+58, SGeo.tubR-58] {
            var foot = g
            foot.translateBy(x: x, y: 0)
            if x > 512 { foot.scaleBy(x: -1, y: 1) }
            draw("claw-foot", foot)
        }
        SpaPainter.stopper(g, sim: sim, goldOutline: Theme.lemonShade)
    }

    func girl(_ ctx: GraphicsContext, _ sim: SpaSim) {
        let expr = sim.spaExpression()
        let id = "girl-spa-\(expr)"
        let blink = expr == .happy && sim.expression() == .blink
        guard let layers = sim.layers[sim.expression()] else { return }
        var g = ctx
        g.clip(to: Path(CGRect(x: 0, y: 0, width: 1024, height: SGeo.lipY+4)))
        g.translateBy(x: SGeo.dollOrigin.x, y: SGeo.dollOrigin.y+sim.bob)
        g.scaleBy(x: SGeo.dollScale, y: SGeo.dollScale)

        // SpaSim retains the saved DressUp look and the existing 600x900
        // layer stack, not the standing sample's body, hair or skin.
        var prev = -Double.infinity
        var swapped = false
        for (layer, paints, item) in layers {
            let z = Double(layer.z)
            if !swapped && z >= 40 {
                BeautyPainter.passes(sim.look, from: prev, to: 39.5, t: sim.time, in: g)
                prev = 39.5
                mask(g, sim)
                if blink { draw("girl-spa-zen", g) { $0.feature == "eyes" } }
                draw(id, g) { !blink || $0.feature != "eyes" }
                swapped = true
            }
            BeautyPainter.passes(sim.look, from: prev, to: z, t: sim.time, in: g)
            prev = z
            if ["eyes", "mouth", "special"].contains(item.category) { continue }
            if expr == .surprised && item.category == "brows" { continue }
            ArtPainter.draw(layer.shapes, paints, in: g)
        }
        BeautyPainter.passes(sim.look, from: prev, to: .infinity, t: sim.time, in: g)
        if sim.cozyActive {
            // Use the garment part of the supplied wrap, not its baked head.
            var wrap = g
            wrap.clip(to: Path(CGRect(x: 180, y: 422, width: 240, height: 98)))
            draw("find-cozyWrap", wrap, CGRect(x: 201, y: 354, width: 198, height: 268))
            var fold = Path()
            fold.move(to: CGPoint(x: 230, y: 472))
            fold.addQuadCurve(to: CGPoint(x: 371, y: 473), control: CGPoint(x: 300, y: 492))
            fold.addQuadCurve(to: CGPoint(x: 369, y: 482), control: CGPoint(x: 370, y: 478))
            fold.addQuadCurve(to: CGPoint(x: 232, y: 482), control: CGPoint(x: 300, y: 503))
            fold.closeSubpath()
            wrap.fill(fold, with: .color(Color(hex: 0x66A395)))
        }
        if sim.cucumbersOn {
            for eye in SGeo.eyes { cucumber(in: g, center: eye, radius: SGeo.cucumberRadius) }
        }
        for puff in sim.foamPuffs {
            var pg = g
            let scale = puff.flung ? CGFloat(max(0, 1 - puff.age / 0.9)) : 1
            guard scale > 0.02 else { continue }
            for eye in SGeo.eyes { pg.clip(to: Path(ellipseIn: box(eye, 92, 82)), options: .inverse) }
            draw("foam-cluster", pg, box(puff.position, puff.radius * 3 * scale, puff.radius * 2.4 * scale), tint: puff.tint.color)
        }
        if sim.sheepTowelOn {
            draw("tool-sheepTowel", g, CGRect(x: 103, y: 85, width: 394, height: 214),
                 tint: sim.sheepTowelTint.color.color)
        }
        for s in sim.suds {
            let wobble = CGFloat(sin(sim.time*2+Double(s.phase)))*1.2
            draw("foam-cluster", g, box(CGPoint(x: s.d.x, y: s.d.y+wobble), s.r*2.4, s.r*2))
        }
        for b in sim.beads {
            g.fill(Path(ellipseIn: box(b.d, b.r*2, b.r*2.3)), with: .color(Self.wash.opacity(0.78)))
        }
    }

    func mask(_ g: GraphicsContext, _ sim: SpaSim) {
        guard sim.maskCov.contains(where: { $0 > 0.05 }) else { return }
        var face = g
        face.clip(to: BeautyPainter.faceClip(sim.look))
        for eye in SGeo.eyes { face.clip(to: Path(ellipseIn: box(eye, 90, 76)), options: .inverse) }
        face.clip(to: Path(ellipseIn: box(SGeo.mouth, 72, 45)), options: .inverse)
        let rect = SGeo.maskRect
        let w = rect.width/CGFloat(SGeo.maskCols), h = rect.height/CGFloat(SGeo.maskRows)
        // The centred 20×16 tap grid leaves steps on the jaw. Inscribe a
        // continuous contour just inside those steps, then intersect it
        // with the actual painted cells (never bridge an unpainted gap).
        let oval = box(SGeo.headC, (SGeo.headRX-20)*2, (SGeo.headRY-19)*2)
        for k in MaskKind.allCases {
            var cells = Path()
            var contour = Path(ellipseIn: oval)
            var count: CGFloat = 0, dry: CGFloat = 0
            for i in sim.maskCov.indices where sim.maskKind[i] == k.rawValue && sim.maskCov[i] > 0.05 {
                let f = min(1, sqrt(sim.maskCov[i])*1.5)
                let c = sim.maskCellCenter(i)
                let cell = box(c, w*f, h*f)
                cells.addRect(cell)
                // Finger strokes can reach a further ring than a one-tap
                // mask. Retain those dabs without exposing square corners.
                if !SGeo.inHead(c, pad: -10) { contour.addEllipse(in: cell) }
                dry += sim.maskDry[i]
                count += 1
            }
            guard count > 0 else { continue }
            var local = face
            local.clip(to: contour)
            local.clip(to: cells)
            local.opacity *= 0.96-Double(dry/count)*0.20
            let tint = maskColor(k)
            // The art has a tapered silhouette; every covered edge cell
            // must still give feedback when the brush is over skin.
            local.fill(Path(rect), with: .color(tint))
            draw("mask-" + Self.masks[k.rawValue], local, tint: tint)
        }
    }

    private func pool(_ sim: SpaSim) -> Path {
        var p = SpaPainter.surfacePath(sim)
        p.addLine(to: CGPoint(x: SGeo.tubR, y: SGeo.tubBottom))
        p.addLine(to: CGPoint(x: SGeo.tubL, y: SGeo.tubBottom))
        p.closeSubpath()
        return p
    }

    private func water(_ ctx: GraphicsContext, _ sim: SpaSim) {
        for gl in sim.glitter where gl.settled { draw("sparkle", ctx, box(gl.p, 8, 8)) }
        guard sim.vol > 0.3 else { return }
        var g = ctx
        g.clip(to: SpaPainter.tubInner())
        let body = pool(sim)
        g.clip(to: body)
        let color = RGB(hex: "#74B3E0").mix(RGB(hex: "#8EC7BA"), Double(sim.warm)*0.32)
        g.fill(body, with: .color(color.color))
        draw("water-surface", g, CGRect(x: SGeo.tubL, y: sim.level-8, width: 740, height: sim.vol+10),
             tint: color.color)
        if sim.soapiness > 0.02 { g.fill(body, with: .color(Theme.cream.opacity(Double(sim.soapiness)*0.24))) }
        for i in 0..<SGeo.columns where sim.tintA[i] > 0.02 {
            let r = CGRect(x: SGeo.tubL+CGFloat(i)*SGeo.colW, y: SGeo.lipY-12, width: SGeo.colW, height: 190)
            g.fill(Path(r), with: .color(sim.tint[i].color.opacity(Double(sim.tintA[i]))))
        }
        for p in sim.puffs {
            g.fill(Path(ellipseIn: box(p.p, p.r*2, p.r*2)), with: .color(p.color.color.opacity(Double(p.a))))
        }
        for gl in sim.glitter where !gl.settled { draw("sparkle", g, box(gl.p, 8, 8)) }
        for b in sim.air {
            g.stroke(Path(ellipseIn: box(b.p, b.r*2, b.r*2)), with: .color(Theme.cream.opacity(0.8)), lineWidth: 1.2)
        }
        let rim = SpaPainter.surfacePath(sim)
        g.stroke(rim, with: .color(Self.shade), lineWidth: 7)
        g.stroke(rim, with: .color(Self.wash), lineWidth: 2)
        SpaPainter.drainSwirl(g, sim: sim, t: sim.time)
    }

    private func bubbles(_ g: GraphicsContext, _ sim: SpaSim) {
        for b in sim.bubbles {
            let wobble = 1+0.045*sin(Double(b.phase)*5+sim.time*7)
            let r = box(b.p, 2*b.r*CGFloat(wobble), 2*b.r/CGFloat(wobble))
            var bg = g
            bg.opacity *= Double(min(1, (b.life-b.age)/0.6+0.3))
            bg.fill(Path(ellipseIn: r), with: .color(Self.wash.opacity(0.58)))
            bg.stroke(Path(ellipseIn: r), with: .color(Self.shade), lineWidth: max(1.8, b.r*0.10))
            if b.star { draw("sparkle", bg, box(b.p, b.r*1.35, b.r*1.35)) }
        }
    }
}
