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
        let side = min(12, max(6, size.width * 0.014), size.width / 4)
        let top = min(7, size.height / 4)
        let sill = min(17, size.height / 4)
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
}
