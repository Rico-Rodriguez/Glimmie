import SwiftUI

extension PotionLabFlat {
    /// Draw in traced coordinates. Both the moving eyes and the expression
    /// swap inherit the same projection, tilt and squeeze as the head.
    func creature(_ g: GraphicsContext, kind: LabCreature, at feet: CGPoint, scale: CGFloat,
                  pose: PetPose, effect: TransformationEffect? = nil, tint: Color? = nil) {
        let key = "creatures/" + kind.rawValue
        let face = manifest.faces[kind.rawValue]!
        var body = g
        body.translateBy(x: feet.x, y: feet.y)
        body.scaleBy(x: scale, y: scale*pose.squash)
        body.rotate(by: .degrees(pose.tilt*0.42))
        let t = CGFloat(pose.time)
        let bob = sin(t*2.4)*8
        let center = CGPoint(x: 0, y: -330)
        let radius: CGFloat = kind == .frog ? 446 : (kind == .kitty ? 410 : 378)
        let halo = CGRect(x: -radius, y: -330-radius, width: 2*radius, height: 2*radius)
        switch effect {
        case .rainbow?, .wild?:
            sprite("code/rainbowArc", body, CGPoint(x: 0, y: -476), 868)
        case .sleepyCloud?:
            sprite("code/cloud", body, CGPoint(x: 0, y: -110), 760)
        case .moonlight?:
            sprite("code/moon", body, CGPoint(x: -205, y: -624+bob), 244)
        case .bubbleFloat?, .mermaid?:
            body.fill(Path(ellipseIn: halo), with: .color(Color(hex: 0xDCEEFB).opacity(0.56)))
        case .golden?, .galaxy?, .love?:
            let color = Color(hex: effect == .golden ? 0xF4CF65 : (effect == .love ? 0xD4829C : 0x8E9ED6))
            body.fill(Path(ellipseIn: halo), with: .color(color.opacity(0.34)))
        default: break
        }
        if let tint {
            body.fill(Path(ellipseIn: halo), with: .color(tint.opacity(0.18)))
        }
        draw(key, body)
        var head = body
        head.concatenate(manifest.items[key]!.projection())
        let eye = pose.eyes == "blink" ? "closed" : pose.eyes
        for x in face.prefix(2) {
            sprite("code/eye_"+eye, head, CGPoint(x: x+pose.look.width, y: face[2]+pose.look.height), 120*face[5])
        }
        let mouth = CGPoint(x: face[3], y: face[4])
        sprite("code/mouth_"+pose.mouth, head, mouth, 120*face[6])

        switch effect {
        case .frostCrown?:
            for i in -1...1 {
                let y = face[2] - (kind == .frog ? 88 : 126) + CGFloat(abs(i))*22
                faceEffect("code/snowflake", head, CGPoint(x: face[3]+CGFloat(i)*63, y: y), i == 0 ? 92 : 68)
            }
        case .dragonFire?:
            faceEffect("code/flame", head, CGPoint(x: mouth.x+42, y: mouth.y+32), 96+bob)
        case .bubbleFloat?, .mermaid?:
            let edge = Color(hex: effect == .mermaid ? 0x66A395 : 0x74B3E0)
            body.stroke(Path(ellipseIn: halo), with: .color(edge), lineWidth: 9)
            sprite(effect == .mermaid ? "ingredients/mermaidWave" : "code/bubble",
                   body, CGPoint(x: radius*0.68, y: -330+radius*0.73+bob), 144)
        case .love?, .galaxy?, .golden?, .rainbow?, .wild?:
            for i in 0..<5 {
                let phase = t*1.3 + CGFloat(i)*2 * .pi/5
                let p = CGPoint(x: center.x+cos(phase)*328, y: center.y+sin(phase)*318)
                sprite(effect == .love ? "code/heart" : "code/sparkle", body, p, 78)
            }
        default: break
        }
    }

    func lights(_ context: GraphicsContext, rect: CGRect, sim: PotionSim) {
        // Windows, cords and unlit bulbs are baked into the matched pair.
        // The light follows that crop, not the fixed gameplay stage. This
        // also crops the pulses away when an ultra-wide view loses the wire.
        if sim.night > 0.05 {
            let frame = Self.roomFrame(in: rect)
            var g = context
            g.translateBy(x: frame.minX, y: frame.minY)
            g.scaleBy(x: frame.width/1024, y: frame.height/834)
            let spans: [(CGFloat, CGFloat)] = [(20, 345), (695, 1004)]
            for (a, b) in spans {
                for i in 1...5 {
                    let u = CGFloat(i)/6
                    let x = a + (b-a)*u, y = 104+68*u*(1-u)
                    let pulse = 0.72+0.28*sin(Double(sim.time)*2.5+Double(i)*1.4)
                    let spot = CGRect(x: x-14, y: y-14, width: 28, height: 28)
                    g.fill(Path(ellipseIn: spot), with: .color(Color(hex: 0xFDF2CC).opacity(Double(sim.night)*pulse*0.25)))
                }
            }
        }
    }

    func cauldronLight(_ g: GraphicsContext, sim: PotionSim) {
        if sim.cauldronGlow > 0.04 && sim.volume > 200 {
            let aura = CGRect(x: 368, y: 223, width: 344, height: 380)
            g.fill(Path(ellipseIn: aura), with: .color(sim.meanColor().0.c(Double(sim.cauldronGlow)*0.16)))
        }
    }

    func worktop(_ g: GraphicsContext, sim: PotionSim, time: CGFloat) {
        draw("tools/tripod", g)
        draw("tools/burner", g, piece: "base")
        let c = Geo.dialCenter
        var dial = g
        dial.translateBy(x: c.x, y: c.y)
        dial.rotate(by: .degrees(Double(sim.burner.rawValue-1)*56))
        dial.translateBy(x: -c.x, y: -c.y)
        draw("tools/flameDial", dial)
        for side in [-1, 1] {
            let x = c.x+CGFloat(side)*31
            let hot = side > 0 && sim.burner != .off
            let dot = CGRect(x: x-5, y: c.y-26, width: 10, height: 10)
            g.fill(Path(ellipseIn: dot), with: .color(Color(hex: hot ? 0xF4CF65 : 0xFDF8EE)))
        }

        var pipe = Path()
        pipe.addLines([CGPoint(x: 602, y: 539), Geo.valveCenter, CGPoint(x: 718, y: 570), Geo.drainMouth])
        g.stroke(pipe, with: .color(Color(hex: 0xC9A47A)), style: StrokeStyle(lineWidth: 11, lineJoin: .round))
        if sim.draining && sim.volume > 10 {
            g.stroke(pipe, with: .color(sim.basinColor.c()), lineWidth: 6)
        }
        var valve = g
        let v = Geo.valveCenter
        valve.translateBy(x: v.x, y: v.y)
        valve.rotate(by: .radians(Double(sim.valveAngle)))
        valve.translateBy(x: -v.x, y: -v.y)
        draw("tools/drainValve", valve)
        draw("tools/basin", g)
        if sim.basinFill > 0.02 {
            let surface = CGRect(x: 700, y: 596, width: 36, height: 6)
            g.fill(Path(ellipseIn: surface), with: .color(sim.basinColor.c(Double(min(1, sim.basinFill*4)))))
        }
        draw("tools/tastingStand", g)
        let hidden = sim.hiddenStandIndices
        for (i, b) in sim.stand.prefix(Geo.standCapacity).enumerated() where !hidden.contains(i) {
            let slot = Geo.standSlots[i]
            let shelf = i < 2 ? Geo.standShelfTopY : Geo.standShelfBottomY
            g.fill(Path(ellipseIn: CGRect(x: slot.x-24, y: shelf-3, width: 48, height: 6)),
                   with: .color(Color(hex: 0x5B534C).opacity(0.25)))
            bottle(g, b, center: slot, angle: 0, scale: Geo.standBottleScale, time: time, cork: true)
        }
    }

    func flame(_ g: GraphicsContext, sim: PotionSim, time: CGFloat) {
        guard sim.burner != .off else { return }
        let h: CGFloat = (sim.burner == .boil ? 96 : 70)+2*sin(time*14)
        // The flame ends 105.4 units into the 195.7-unit burner trace.
        // Keep its foot just inside the wick even at the lowest flicker.
        draw("tools/burner", g, CGRect(x: 498, y: 585-h*(105.4/195.7), width: 84, height: h), piece: "flame")
    }

    // A short scoop uses the same painted paddle as the stirrer. FingerLift
    // changes direction at the edges, so use the actual touch for the grip.
    static func gripPose(center: CGPoint, finger: CGPoint) -> CGAffineTransform {
        let dx = finger.x - center.x, dy = finger.y - center.y
        // Projected paddle knob is 265 points above the blade.
        return CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: atan2(dx, -dy))
            .scaledBy(x: 0.94, y: hypot(dx, dy) / 265)
    }

    func ingredientGrip(_ context: GraphicsContext, center: CGPoint, finger: CGPoint) {
        guard hypot(finger.x-center.x, finger.y-center.y) > 30 else { return }
        var g = context
        g.concatenate(Self.gripPose(center: center, finger: finger))
        draw("tools/paddle", g)
    }

    func paddle(_ g: GraphicsContext, sim: PotionSim, blade: CGPoint, end: CGPoint, time: CGFloat) {
        let d = hypot(end.x-blade.x, end.y-blade.y)
        var tool = g
        tool.translateBy(x: blade.x, y: blade.y)
        tool.rotate(by: .radians(Double(atan2(end.x-blade.x, blade.y-end.y))))
        tool.scaleBy(x: 1, y: d/275)
        draw("tools/paddle", tool)
        if sim.hasFairyLadle {
            let pulse = 0.88+0.12*sin(time*5)+min(0.22, sim.stirSpeed/900)
            sprite("code/sparkle", tool, CGPoint(x: 0, y: -262), 48*pulse)
            sprite("code/heart", tool, .zero, 28)
        }
    }
}
