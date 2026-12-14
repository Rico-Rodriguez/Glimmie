import XCTest
@testable import Glimmie

final class RevealContourTests: XCTestCase {
    func testConvexCornersRoundInwardButDoNotBleedOutsideTouchedCell() {
        let outline = RevealContour.trace([5], columns: 4, rows: 4)
        XCTAssertEqual(outline.count, 1)
        XCTAssertEqual(outline.first?.count, 4)
        for corner in outline.flatMap({ $0 }) {
            for p in [corner.enter, corner.vertex, corner.exit] {
                XCTAssertTrue((1...2).contains(p.x) && (1...2).contains(p.y))
            }
            let span = hypot(corner.enter.x - corner.vertex.x, corner.enter.y - corner.vertex.y)
            XCTAssertEqual(span, 0.50, accuracy: 0.001)
        }
    }

    func testDiagonalContactsAreNotBridgedAndDonutPreservesHoleWinding() {
        let diagonal = RevealContour.trace([5, 10], columns: 4, rows: 4)
        XCTAssertEqual(diagonal.count, 2)
        let ring = Set([6, 7, 8, 11, 13, 16, 17, 18])
        let loops = RevealContour.trace(ring, columns: 5, rows: 5)
        XCTAssertEqual(loops.count, 2)
        func windingArea(_ corners: [RevealContour.Corner]) -> CGFloat {
            let points = corners.map(\.vertex)
            return points.indices.reduce(0) { accum, i in
                let next = points[(i + 1) % points.count]
                return accum + points[i].x * next.y - next.x * points[i].y
            }
        }
        XCTAssertEqual(loops.map(windingArea).sorted(), [-2, 18])
        XCTAssertTrue(loops.first(where: { windingArea($0) < 0 })?.allSatisfy { $0.enter != $0.exit } == true)
    }

    func testSmoothContourPreservesEveryCenterForAllLocalMasks() {
        // Sample the actual quadratic segments, not just the input edge list.
        // Every possible 3×3 mask includes isolated contacts, holes, diagonals
        // and narrow gaps. Surround it with an empty margin to expose fringe.
        for bits in 0..<512 {
            let filled = Set((0..<9).compactMap { i in
                bits & (1 << i) == 0 ? nil : (i / 3 + 1) * 5 + i % 3 + 1
            })
            let outline = RevealContour.smooth(filled, columns: 5, rows: 5).map { loop in
                loop.flatMap { c in
                    (0...12).map { i -> CGPoint in
                        let t = CGFloat(i) / 12
                        let a = (1 - t) * (1 - t), b = 2 * (1 - t) * t, d = t * t
                        return CGPoint(x: a * c.enter.x + b * c.vertex.x + d * c.exit.x,
                                       y: a * c.enter.y + b * c.vertex.y + d * c.exit.y)
                    }
                }
            }
            for y in 0..<5 {
                for x in 0..<5 {
                    let target = CGPoint(x: CGFloat(x) + 0.5, y: CGFloat(y) + 0.5)
                    var inside = false
                    for points in outline where !points.isEmpty {
                        for i in points.indices {
                            let a = points[i], b = points[(i + 1) % points.count]
                            if (a.y > target.y) != (b.y > target.y),
                               target.x < a.x + (target.y - a.y) * (b.x - a.x) / (b.y - a.y) {
                                inside.toggle()
                            }
                        }
                    }
                    XCTAssertEqual(inside, filled.contains(y * 5 + x), "mask \(bits) at \(x),\(y)")
                }
            }
        }
    }

    func testUniformStairstepCollapsesIntoLongDiagonalBeforeRounding() {
        let cells = Set((1...6).flatMap { y in (1...y).map { x in y * 8 + x } })
        let curves = RevealContour.smooth(cells, columns: 8, rows: 8)[0]
        XCTAssertLessThan(curves.count, 8)
        let diagonal = curves.indices.contains { i in
            let a = curves[i].exit, b = curves[(i + 1) % curves.count].enter
            return abs(b.x - a.x) > 4 && abs(abs(b.x - a.x) - abs(b.y - a.y)) < 0.001
        }
        XCTAssertTrue(diagonal)
    }

    func testFullBoundaryRemainsExact() {
        let outline = RevealContour.trace(Set(0..<35), columns: 7, rows: 5)
        XCTAssertEqual(outline.count, 1)
        XCTAssertEqual(outline.first?.count, 4)
        XCTAssertTrue(outline.flatMap { $0 }.allSatisfy { $0.enter == $0.vertex && $0.exit == $0.vertex })
    }
}
