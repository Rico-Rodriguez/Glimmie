import Foundation

/// Display-only geometry. Saves, contact masks, and undo retain their exact cells.
enum RevealContour {
    struct Vertex: Hashable {
        let x: Int
        let y: Int
    }

    private struct Edge: Hashable {
        let at: Vertex
        let heading: Int

        var end: Vertex {
            switch heading {
            case 0: return Vertex(x: at.x + 1, y: at.y)
            case 1: return Vertex(x: at.x, y: at.y + 1)
            case 2: return Vertex(x: at.x - 1, y: at.y)
            default: return Vertex(x: at.x, y: at.y - 1)
            }
        }
    }

    struct Corner: Equatable {
        let enter: CGPoint
        let vertex: CGPoint
        let exit: CGPoint
    }

    /// Turn the half-cell isocontour into a continuous stroke. Collinear
    /// points disappear, then each remaining bend gets a short tangent arc.
    static func smooth(_ cells: Set<Int>, columns: Int, rows: Int) -> [[Corner]] {
        trace(cells, columns: columns, rows: rows).map { loop in
            var points: [CGPoint] = []
            for segment in loop {
                if points.last != segment.enter { points.append(segment.enter) }
                if points.last != segment.exit { points.append(segment.exit) }
            }
            if points.count > 1, points.first == points.last { points.removeLast() }
            guard points.count >= 3 else { return [] }
            let anchors = points.indices.compactMap { i -> CGPoint? in
                let p = points[i], a = points[(i + points.count - 1) % points.count]
                let b = points[(i + 1) % points.count]
                let cross = (p.x - a.x) * (b.y - p.y) - (p.y - a.y) * (b.x - p.x)
                return abs(cross) > 0.000_01 ? p : nil
            }
            guard anchors.count >= 3 else { return [] }
            return anchors.indices.map { i in
                let p = anchors[i], a = anchors[(i + anchors.count - 1) % anchors.count]
                let b = anchors[(i + 1) % anchors.count]
                let edge = p.x <= 0 || p.y <= 0 || p.x >= CGFloat(columns) || p.y >= CGFloat(rows)
                guard !edge else { return Corner(enter: p, vertex: p, exit: p) }
                func toward(_ q: CGPoint) -> CGPoint {
                    let d = hypot(q.x - p.x, q.y - p.y)
                    let fraction = min(0.45, 0.32 / max(d, 0.000_01))
                    return CGPoint(x: p.x + (q.x - p.x) * fraction,
                                   y: p.y + (q.y - p.y) * fraction)
                }
                return Corner(enter: toward(a), vertex: p, exit: toward(b))
            }
        }
    }

    static func trace(_ cells: Set<Int>, columns: Int, rows: Int) -> [[Corner]] {
        guard columns > 0, rows > 0, !cells.isEmpty else { return [] }
        var starts: [Edge] = []
        func add(_ x: Int, _ y: Int, _ direction: Int) {
            starts.append(Edge(at: Vertex(x: x, y: y), heading: direction))
        }

        for index in cells.sorted() where index >= 0 && index < columns * rows {
            let x = index % columns, y = index / columns
            if y == 0 || !cells.contains(index - columns) { add(x, y, 0) }
            if x == columns - 1 || !cells.contains(index + 1) { add(x + 1, y, 1) }
            if y == rows - 1 || !cells.contains(index + columns) { add(x + 1, y + 1, 2) }
            if x == 0 || !cells.contains(index - 1) { add(x, y + 1, 3) }
        }

        var unused = Set(starts)
        var loops: [[Corner]] = []
        for first in starts where unused.contains(first) {
            var cursor = first
            var edges: [Edge] = []
            repeat {
                unused.remove(cursor)
                edges.append(cursor)
                if cursor.end == first.at { break }
                // Right first preserves separate islands that touch only at a
                // corner. The colored cell is always on the directed edge's right.
                guard let next = [1, 0, 3, 2].lazy.map({
                    Edge(at: cursor.end, heading: (cursor.heading + $0) % 4)
                }).first(where: { unused.contains($0) }) else { break }
                cursor = next
            } while true
            guard edges.count >= 4, edges.last?.end == first.at else { continue }

            var corners: [Corner] = []
            for i in edges.indices {
                let incoming = edges[(i + edges.count - 1) % edges.count]
                let outgoing = edges[i]
                guard incoming.heading != outgoing.heading else { continue }
                let v = outgoing.at
                let middle = CGPoint(x: v.x, y: v.y)
                // Half-cell chords at both turns connect consecutive one-cell
                // steps into straight diagonals. An outward turn only changes
                // a corner triangle, not a neighboring cell center or save bit.
                // Keep every vertex on the viewport perimeter exact.
                let margin: CGFloat = v.x > 0 && v.y > 0 && v.x < columns && v.y < rows ? 0.5 : 0
                let before = CGPoint(x: incoming.at.x, y: incoming.at.y)
                let after = CGPoint(x: outgoing.end.x, y: outgoing.end.y)
                corners.append(Corner(
                    enter: CGPoint(x: middle.x + (before.x - middle.x) * margin,
                                   y: middle.y + (before.y - middle.y) * margin),
                    vertex: middle,
                    exit: CGPoint(x: middle.x + (after.x - middle.x) * margin,
                                  y: middle.y + (after.y - middle.y) * margin)
                ))
            }
            if !corners.isEmpty { loops.append(corners) }
        }
        return loops
    }
}
