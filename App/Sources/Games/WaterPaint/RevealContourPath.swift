import SwiftUI

/// A stable cache for body redraws caused by reflections, wet edges, and
/// particles. The room owns one instance with fixed mask dimensions.
final class RevealContourPath {
    private let lock = NSLock()
    private var previous: Set<Int>?
    private var cached: [[RevealContour.Corner]] = []

    func path(_ mask: Set<Int>, columns: Int, rows: Int, in rect: CGRect) -> Path {
        guard !mask.isEmpty, columns > 0, rows > 0 else { return Path() }
        if mask.count == columns * rows { return Path(rect) }
        lock.lock()
        if previous != mask {
            cached = RevealContour.smooth(mask, columns: columns, rows: rows)
            previous = mask
        }
        let loops = cached
        lock.unlock()
        let dx = rect.width / CGFloat(columns), dy = rect.height / CGFloat(rows)
        func project(_ p: CGPoint) -> CGPoint {
            CGPoint(x: rect.minX + p.x * dx, y: rect.minY + p.y * dy)
        }
        return Path { path in
            for loop in loops {
                guard let first = loop.first else { continue }
                path.move(to: project(first.enter))
                for corner in loop {
                    path.addLine(to: project(corner.enter))
                    if corner.enter != corner.exit {
                        path.addQuadCurve(to: project(corner.exit), control: project(corner.vertex))
                    }
                }
                path.closeSubpath()
            }
        }
    }
}
