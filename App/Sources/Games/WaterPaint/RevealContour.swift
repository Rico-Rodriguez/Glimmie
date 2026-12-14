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
                let convex = (outgoing.heading + 4 - incoming.heading) % 4 == 1
                // Cut inward only. Never round a concave join or the viewport
                // perimeter; either could reveal an unmarked cell or soft border.
                let margin: CGFloat = convex && v.x > 0 && v.y > 0 && v.x < columns && v.y < rows ? 0.46 : 0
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
