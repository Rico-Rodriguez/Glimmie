import SwiftUI

enum BubbleGardenVignette {
    static func draw(_ ctx: GraphicsContext, size: CGSize, scene: BubbleGardenScene) {
        guard size.width > 1, size.height > 1 else { return }
        var c = ctx
        c.scaleBy(x: size.width / 1000, y: size.height / 600)
        let lake = CGRect(x: 550, y: 394, width: 540, height: 265)
        let water: UInt32 = scene == .twilight ? 0x6083A0 : 0x83C5C6
        c.fill(Path(ellipseIn: lake.insetBy(dx: -9, dy: -8)), with: .color(Color(hex: 0x618B76)))
        c.fill(Path(ellipseIn: lake), with: .color(Color(hex: water)))
        c.stroke(Path(ellipseIn: lake.insetBy(dx: 22, dy: 17)), with: .color(Color(hex: 0xAFDDCF)), lineWidth: 4)
        let pads = [CGPoint(x: 679, y: 498), CGPoint(x: 847, y: 471), CGPoint(x: 910, y: 540)]
        for (i, p) in pads.enumerated() {
            var pad = Path()
            pad.move(to: CGPoint(x: p.x + 13, y: p.y))
            pad.addQuadCurve(to: CGPoint(x: p.x - 37, y: p.y), control: CGPoint(x: p.x - 26, y: p.y - 35))
            pad.addQuadCurve(to: CGPoint(x: p.x + 38, y: p.y + 6), control: CGPoint(x: p.x - 21, y: p.y + 31))
            pad.addQuadCurve(to: CGPoint(x: p.x + 28, y: p.y - 10), control: CGPoint(x: p.x + 47, y: p.y - 9))
            pad.closeSubpath()
            c.fill(pad, with: .color(Color(hex: 0x729C78)))
            c.stroke(pad, with: .color(Color(hex: 0x50765B)), lineWidth: 3)
            guard i != 1 else { continue }
            for dx in [-17.0, 0, 17] {
                let leaf = CGRect(x: p.x - 13 + dx, y: p.y - 24 + abs(dx) * 0.45, width: 26, height: 27)
                c.fill(Path(ellipseIn: leaf), with: .color(Color(hex: 0xF4A69C)))
                c.stroke(Path(ellipseIn: leaf), with: .color(Color(hex: 0xBA756C)), lineWidth: 2)
            }
            c.fill(Path(ellipseIn: CGRect(x: p.x - 6, y: p.y - 13, width: 12, height: 12)),
                   with: .color(Color(hex: 0xFFE296)))
        }
        for (i, x) in [174.0, 259, 347, 430, 503].enumerated() {
            let stone = CGRect(x: x, y: 548 - Double(i) * 16, width: 72 - Double(i) * 3, height: 28)
            c.fill(Path(ellipseIn: stone.offsetBy(dx: 0, dy: 5)), with: .color(Color(hex: 0x8B8C74)))
            c.fill(Path(ellipseIn: stone), with: .color(Color(hex: 0xCBBF9D)))
            c.stroke(Path(ellipseIn: stone), with: .color(Color(hex: 0x897F66)), lineWidth: 2)
        }
    }

    static func wand(_ ctx: GraphicsContext, size: CGSize) {
        var c = ctx
        c.scaleBy(x: size.width / 48, y: size.height / 48)
        let outline = Color(hex: 0x653D36)
        var handle = Path()
        handle.move(to: CGPoint(x: 23, y: 26))
        handle.addLine(to: CGPoint(x: 30, y: 43))
        c.stroke(handle, with: .color(outline), style: StrokeStyle(lineWidth: 8, lineCap: .round))
        c.stroke(handle, with: .color(Color(hex: 0xFFBF79)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        let loop = Path(ellipseIn: CGRect(x: 9, y: 7, width: 22, height: 22))
        c.stroke(loop, with: .color(outline), lineWidth: 5)
        c.stroke(loop, with: .color(Color(hex: 0x73BD9A)), lineWidth: 2.5)
        for (center, radius) in [(CGPoint(x: 33, y: 9), CGFloat(5)), (CGPoint(x: 40, y: 16), CGFloat(3))] {
            let path = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            c.fill(path, with: .color(Color(hex: 0xD4F0F0)))
            c.stroke(path, with: .color(Color(hex: 0x6FAEB9)), lineWidth: 1.5)
        }
    }
}
