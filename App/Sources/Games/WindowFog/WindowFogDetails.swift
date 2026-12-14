import SwiftUI

/// Cosmetic foreground marks only: no elapsed time or water detail is persisted.
enum WindowFogDetails {
    static let maxMarks = 16
    static let breathDuration = 0.64

    static func breathCloud(in pane: CGRect, elapsed: Double) -> CGRect {
        guard elapsed.isFinite, elapsed > 0.08, pane.width > 0, pane.height > 0 else { return .null }
        let t = min(1, (elapsed - 0.08) / (breathDuration - 0.08))
        let grow = CGFloat(t * t * (3 - 2 * t))
        let rx = 0.85 * pane.width * grow, ry = 1.07 * pane.height * grow
        return CGRect(x: pane.midX - rx, y: pane.minY + pane.height * 0.72 - ry,
                      width: 2 * rx, height: 2 * ry)
    }

    /// The touch canvas uses this same opening, so wiping the wood cannot
    /// modify a saved pane. Keep the sill distinct without losing play space.
    static func pane(in size: CGSize) -> CGRect {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return .zero }
        let side = min(24, max(12, size.width * 0.023), size.width / 4)
        let top = min(14, max(8, size.height * 0.023), size.height / 4)
        let sill = min(46, max(26, size.height * 0.072), size.height / 4)
        return CGRect(x: side, y: top, width: size.width - 2 * side, height: size.height - top - sill)
    }

    /// Downsample committed or live touch coordinates uniformly. Endpoints are preserved.
    static func samples(_ points: [CGPoint]) -> [CGPoint] {
        guard !points.isEmpty else { return [] }
        let count = min(points.count, maxMarks)
        return (0..<count).compactMap { i in
            let index = count == 1 ? 0 : i * (points.count - 1) / (count - 1)
            let p = points[index]
            guard p.x.isFinite, p.y.isFinite else { return nil }
            return CGPoint(x: min(1, max(0, p.x)), y: min(1, max(0, p.y)))
        }
    }

    /// Small, optional live haze only; never hides a drawing on restore.
    static func remist(elapsed: Double, reduceMotion: Bool) -> Double {
        guard elapsed.isFinite, !reduceMotion else { return 0 }
        let time = min(1, max(0, (elapsed - 12) / 28))
        return 0.15 * time * time * (3 - 2 * time)
    }

    static func draw(in ctx: GraphicsContext, board: CGRect, points: [CGPoint], elapsed: Double, reduceMotion: Bool) {
        guard board.width.isFinite, board.height.isFinite, board.width > 0, board.height > 0 else { return }
        let scale = min(board.width, board.height)
        let age = elapsed.isFinite ? max(0, elapsed) : 0
        let shrink = reduceMotion ? 1 : max(0, 1 - age / 1.7)
        guard shrink > 0 else { return }
        var g = ctx
        g.clip(to: Path(board))
        for (i, p) in points.prefix(maxMarks).enumerated() {
            guard p.x.isFinite, p.y.isFinite else { continue }
            let x = board.minX + p.x * board.width
            let y = board.minY + p.y * board.height
            let radius = min(3.5, max(1.1, scale * 0.0045)) * shrink
            let edge = CGFloat(i % 3 + 2) * radius * (i.isMultiple(of: 2) ? 1 : -1)
            let cx = x + edge
            let cy = y + (reduceMotion ? 0 : min(age, 0.65) * radius * 3)
            let drop = Path(ellipseIn: CGRect(x: cx - radius, y: cy - radius,
                                            width: 2 * radius, height: radius * (i.isMultiple(of: 3) ? 3 : 2)))
            g.fill(drop, with: .color(Color(red: 0.52, green: 0.76, blue: 0.87)))
            if i.isMultiple(of: 4) {
                let center = CGPoint(x: cx - radius * 0.3, y: cy - radius * 0.45)
                g.fill(Path(ellipseIn: CGRect(x: center.x, y: center.y, width: radius, height: radius)),
                       with: .color(.white))
            }
        }
    }

    /// Opaque casing behind the pane. The central brass latch stays entirely
    /// below the gesture surface and is decoration, not a second control.
    static func drawCasing(_ ctx: GraphicsContext, bounds: CGRect, pane: CGRect) {
        func rounded(_ box: CGRect, _ radius: CGFloat, _ pigment: UInt32) {
            guard box.width > 0, box.height > 0 else { return }
            ctx.fill(Path(roundedRect: box, cornerRadius: radius), with: .color(Color(hex: pigment)))
        }
        rounded(bounds, 0, 0x98716A)
        rounded(bounds.insetBy(dx: 3, dy: 3), 5, 0xC6A284)
        rounded(pane.insetBy(dx: 5, dy: 5), 4, 0x826768)
        rounded(pane.insetBy(dx: 2, dy: 2), 1, 0x5D5665)
        let bottom = bounds.maxY - pane.maxY
        let ledge = CGRect(x: 0, y: pane.maxY + 2, width: bounds.width, height: bottom * 0.57)
        rounded(ledge, 0, 0xE9BD91)
        rounded(CGRect(x: 0, y: ledge.maxY, width: bounds.width, height: bottom * 0.28), 0, 0xA97D6D)
        rounded(CGRect(x: bounds.midX - 31, y: pane.maxY + 5, width: 62, height: min(12, bottom * 0.39)), 4, 0x997362)
        rounded(CGRect(x: bounds.midX - 16, y: pane.maxY + 3, width: 32, height: min(9, bottom * 0.30)), 4, 0xF6D395)
    }
}
