import SwiftUI

/// Hinged cardboard in normalized box coordinates. Back and front are
/// deliberately separate: the real emerging prop is painted between them.
enum UnpackingCartonArt {
    struct Panel {
        let pigment: UInt32
        let vertices: [CGPoint]

        init(_ pigment: UInt32, _ coords: [CGFloat]) {
            self.pigment = pigment
            vertices = stride(from: 0, to: coords.count, by: 2).map {
                CGPoint(x: coords[$0], y: coords[$0 + 1])
            }
        }
    }

    static func panels(progress: CGFloat, front: Bool) -> [Panel] {
        let p = progress.isFinite ? min(1, max(0, progress)) : 0
        let hinge = p * .pi / 2
        let rearY = 0.105 + 0.255 * cos(hinge) - 0.36 * sin(hinge)
        let wing = 0.16 * sin(hinge)
        let wingY = 0.13 * sin(hinge)
        if !front {
            return [
                Panel(0xAA7860, [0.155,0.105, 0.865,0.105, 0.995,0.36, 0.02,0.36]),
                Panel(0x896258, [0.17,0.13, 0.85,0.13, 0.952,0.35, 0.058,0.35]),
                Panel(0x92746B, [0.058,0.35, 0.952,0.35, 0.848,0.25, 0.17,0.25]),
                Panel(0xC69273, [0.155,0.105, 0.865,0.105, 0.826,rearY, 0.198,rearY]),
                Panel(0xE5B488, [0.173,0.105, 0.845,0.105, 0.817,rearY+0.013, 0.207,rearY+0.013]),
                Panel(0xFCDAA2, [0.466,0.105, 0.562,0.105, 0.553,rearY+0.019, 0.477,rearY+0.019]),
                Panel(0xE7BA93, [0.155,0.105, 0.038,0.36, 0.038-wing,0.36-wingY, 0.155-wing,0.105-wingY]),
                Panel(0xD9AA83, [0.865,0.105, 0.978,0.36, 0.978+wing,0.36-wingY, 0.865+wing,0.105-wingY]),
            ]
        }
        let flapY = 0.36 + 0.28 * sin(hinge)
        let flapX = 0.035 * sin(hinge)
        return [
            Panel(0xBA8668, [0.02,0.36, 0.995,0.36, 0.947,0.95, 0.90,1, 0.09,1, 0.055,0.961]),
            Panel(0xD8A37D, [0.041,0.388, 0.802,0.388, 0.809,0.961, 0.092,0.961]),
            Panel(0xC58F71, [0.801,0.386, 0.973,0.386, 0.925,0.93, 0.809,0.961]),
            Panel(0xF7D5A5, [0.20,0.724, 0.45,0.724, 0.45,0.89, 0.20,0.89]),
            Panel(0xAC776A, [0.246,0.823, 0.307,0.761, 0.345,0.80, 0.382,0.764, 0.414,0.823, 0.414,0.855, 0.246,0.855]),
            Panel(0xAD7C65, [0.02,0.36, 0.995,0.36, 0.974+flapX,flapY+0.021, 0.042-flapX,flapY+0.021]),
            Panel(0xEDBD91, [0.036,0.36, 0.978,0.36, 0.957+flapX,flapY, 0.053-flapX,flapY]),
        ]
    }

    static func back(_ ctx: GraphicsContext, rect: CGRect, progress: CGFloat) {
        paint(panels(progress: progress, front: false), in: ctx, rect: rect)
    }

    static func front(_ ctx: GraphicsContext, rect: CGRect, progress: CGFloat) {
        paint(panels(progress: progress, front: true), in: ctx, rect: rect)
    }

    private static func paint(_ panels: [Panel], in ctx: GraphicsContext, rect: CGRect) {
        guard rect.width > 0, rect.height > 0 else { return }
        var g = ctx
        g.translateBy(x: rect.minX, y: rect.minY)
        g.scaleBy(x: rect.width, y: rect.height)
        for panel in panels {
            guard let start = panel.vertices.first else { continue }
            let path = Path { p in
                p.move(to: start)
                for point in panel.vertices.dropFirst() { p.addLine(to: point) }
                p.closeSubpath()
            }
            g.fill(path, with: .color(Color(hex: panel.pigment)))
        }
    }
}
