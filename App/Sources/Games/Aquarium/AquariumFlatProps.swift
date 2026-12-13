import SwiftUI

/// Only the two unstaged dock icons and interactive props use code shapes.
/// Game coordinates, gestures, animation clocks and sound stay with their owners.
extension AquariumFlat {
    func tile(_ g: GraphicsContext, time t: CGFloat) {
        var sand = Path()
        sand.move(to: CGPoint(x: -10, y: 310))
        sand.addQuadCurve(to: CGPoint(x: 310, y: 310), control: CGPoint(x: 150, y: 214))
        sand.closeSubpath()
        g.fill(sand, with: .color(Color(hex: 0xE6D7BC)))
        sprite("decor/seaweed", g, 50.4, 140, at: CGPoint(x: 64, y: 294))
        sprite("decor/shell", g, 30.24, 24.64, at: CGPoint(x: 234, y: 288))
        var swimmer = g
        swimmer.translateBy(x: 156, y: 140 + sin(t * 1.3) * 6)
        swimmer.scaleBy(x: 1.88, y: 1.88)
        sprite("fish/goldfish", swimmer)
        for i in 0..<4 {
            let y = 200 - (t * 40 + CGFloat(i) * 50).truncatingRemainder(dividingBy: 185)
            let x = 244 + sin(t * 3 + CGFloat(i) * 1.4) * 6 - CGFloat(i % 2) * 12
            let d: CGFloat = i.isMultiple(of: 2) ? 16 : 25
            sprite("code/bubble", g, d, d, at: CGPoint(x: x, y: y))
        }
        sprite("code/sparkle", g, 26, 26, at: CGPoint(x: 68, y: 82))
    }

    func dock(_ g: GraphicsContext, slot: AquaSlot, mode: AquaTreatMode) {
        switch slot {
        case .food: shaker(g, mode: mode, height: 58, centerY: 0)
        case .wiper, .hoop, .net: sprite("tools/" + slot.rawValue, g, 58, 58)
        case .sub: sub(g, phase: .pi / 2, beam: nil, night: 0)
        case .drawer:
            g.fill(Path(roundedRect: CGRect(x: -26, y: -21, width: 52, height: 43), cornerRadius: 7),
                   with: .color(Color(hex: 0xA8825A)))
            for dy: CGFloat in [-18, 2] {
                g.fill(Path(roundedRect: CGRect(x: -23, y: dy, width: 46, height: 17), cornerRadius: 4),
                       with: .color(Color(hex: 0xC9A47A)))
                g.fill(AquaShape.circle(CGPoint(x: 0, y: dy + 8), 4), with: .color(Color(hex: 0x5B534C)))
            }
        }
    }

    func shaker(_ g: GraphicsContext, mode: AquaTreatMode, height: CGFloat, centerY: CGFloat) {
        let center = CGPoint(x: 0, y: centerY)
        sprite("tools/food", g, height, height, at: center)
        var label = g
        label.translateBy(x: 0, y: centerY)
        let scale = height / 86
        label.scaleBy(x: scale, y: scale)
        // Cover the three baked-in flake marks before showing either snack.
        label.fill(Path(roundedRect: CGRect(x: -21, y: -10, width: 42, height: 20), cornerRadius: 8),
                   with: .color(Theme.oat))
        if mode == .flakes { label.fill(AquaShape.circle(.zero, 17), with: .color(Theme.apricotWash)) }
        treat(label, mode)
    }

    func treat(_ g: GraphicsContext, _ mode: AquaTreatMode) {
        if mode == .pearls {
            g.fill(AquaShape.circle(.zero, 16), with: .color(Color(hex: 0x6B7BB5)))
            sprite("code/pearlPellet", g, 27, 27)
        } else {
            for p in [CGPoint(x: -9, y: -4), CGPoint(x: 8, y: -6), CGPoint(x: 0, y: 8)] {
                sprite("code/flake", g, 14, 10, at: p)
            }
        }
    }

    func sub(_ ctx: GraphicsContext, phase: CGFloat, beam: CGFloat?, night: CGFloat) {
        var g = ctx
        // The same silhouette serves the live submarine and its dock icon.
        if let angle = beam {
            let lamp = CGPoint(x: 47, y: 4)
            var cone = Path()
            cone.move(to: lamp)
            for a in [angle - 0.36, angle + 0.36] {
                cone.addLine(to: CGPoint(x: lamp.x + 175 * cos(a), y: lamp.y + 175 * sin(a)))
            }
            cone.closeSubpath()
            g.fill(cone, with: .color(Color(hex: 0xFDF2CC).opacity(0.22 + 0.22 * Double(night))))
            g.scaleBy(x: 1.8, y: 1.8)
        }
        var pipe = Path()
        pipe.move(to: CGPoint(x: -5, y: -12))
        pipe.addLine(to: CGPoint(x: -5, y: -23))
        pipe.addLine(to: CGPoint(x: 6, y: -23))
        g.stroke(pipe, with: .color(Color(hex: 0x66A395)), style: StrokeStyle(lineWidth: 7, lineJoin: .round))
        let blade = max(2, 9 * abs(sin(phase)))
        g.fill(Path(roundedRect: CGRect(x: -30, y: -blade, width: 11, height: 2 * blade), cornerRadius: 4),
               with: .color(Color(hex: 0xE2857E)))
        let hull = Path(roundedRect: CGRect(x: -23, y: -16, width: 50, height: 35), cornerRadius: 17)
        g.fill(hull, with: .color(Color(hex: 0xF4CF65)))
        var shade = g
        shade.clip(to: hull)
        shade.fill(Path(CGRect(x: -23, y: 10, width: 50, height: 10)), with: .color(Color(hex: 0xF2A45A)))
        let window = CGPoint(x: 7, y: 0)
        g.fill(AquaShape.circle(window, 11), with: .color(Color(hex: 0x2E4057)))
        g.fill(AquaShape.circle(window, 8), with: .color(Color(hex: 0xDCEEFB)))
    }

    func clam(_ g: GraphicsContext, shellHex: UInt32, open: CGFloat) {
        // Preserve the four notes' pink/yellow/mint/lilac identity, not the old hexes.
        let color: Color
        switch shellHex {
        case 0xFFE48F: color = Color(hex: 0xF4CF65)
        case 0x9BE8CE: color = Color(hex: 0x8EC7BA)
        case 0xC7B4FF: color = Color(hex: 0x8E9ED6)
        default: color = Color(hex: 0xD4829C)
        }
        // The simulated clam's center is eight points above the sand.
        g.fill(Path(ellipseIn: CGRect(x: -21, y: -8, width: 42, height: 16)), with: .color(color))
        let lift = 11 * aqClamp(open)
        g.fill(Path(ellipseIn: CGRect(x: -19, y: -9 - lift, width: 38, height: 11 + lift)),
               with: .color(Color(hex: 0x5B534C)))
        if lift > 2 {
            sprite("code/pearlPellet", g, 14, 14, at: CGPoint(x: 0, y: -6))
        }
        var lid = g
        lid.translateBy(x: 0, y: -lift)
        for i in -2...2 {
            lid.fill(AquaShape.circle(CGPoint(x: CGFloat(i) * 7, y: -13 + CGFloat(i * i)), 8),
                     with: .color(color))
        }
        lid.fill(Path(ellipseIn: CGRect(x: -20, y: -16, width: 40, height: 14)), with: .color(color))
        for x: CGFloat in [-7, 7] {
            sprite(lift < 2 ? "code/eye_closed" : "code/eye_happy", lid, 6, 5, at: CGPoint(x: x, y: -10))
        }
    }

    func clue(_ ctx: GraphicsContext, _ kind: AquaHiddenSpotKind, pop: CGFloat, seed: Int, time t: CGFloat) {
        // A seahorse's tap target is elevated; extend its artwork to the sand.
        var g = ctx
        if kind == .glowSeahorse { g.translateBy(x: 0, y: 18) }
        g.fill(Path(ellipseIn: CGRect(x: -16, y: -5, width: 32, height: 10)),
               with: .color(Color(hex: 0xA8825A).opacity(0.58)))
        g.opacity *= Double(1 - aqEase(pop))
        for x: CGFloat in [-5, 5] {
            sprite("code/eye_closed", g, 7, 6, at: CGPoint(x: x, y: -3))
        }
        let d = 8 + 2 * sin(t * 3 + CGFloat(seed))
        sprite("code/sparkle", g, d, d, at: CGPoint(x: 9, y: -12))
    }

    func gift(_ g: GraphicsContext, _ kind: AquaFloatingGiftKind) {
        g.fill(AquaShape.circle(.zero, 20), with: .color(Color(hex: 0xDCEEFB).opacity(0.76)))
        g.stroke(AquaShape.circle(.zero, 20), with: .color(Color(hex: 0xFDF8EE)), lineWidth: 2)
        switch kind {
        case .pearl: sprite("code/pearlPellet", g, 26, 26)
        case .starShell:
            sprite("decor/shell", g, 26, 26, bottom: false)
            sprite("code/sparkle", g, 12, 12, at: CGPoint(x: 9, y: -10))
        case .bubbleGift:
            g.fill(Path(roundedRect: CGRect(x: -11, y: -8, width: 22, height: 18), cornerRadius: 4),
                   with: .color(Color(hex: 0xE2857E)))
            g.fill(Path(CGRect(x: -2, y: -8, width: 4, height: 18)), with: .color(Color(hex: 0xF4CF65)))
            g.fill(Path(CGRect(x: -11, y: -3, width: 22, height: 4)), with: .color(Color(hex: 0xF4CF65)))
        }
    }
}
