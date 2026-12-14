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
            XCTAssertEqual(span, 0.46, accuracy: 0.001)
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
        XCTAssertTrue(loops.first(where: { windingArea($0) < 0 })?.allSatisfy { $0.enter == $0.exit } == true)
    }

    func testFullBoundaryRemainsExact() {
        let outline = RevealContour.trace(Set(0..<35), columns: 7, rows: 5)
        XCTAssertEqual(outline.count, 1)
        XCTAssertEqual(outline.first?.count, 4)
        XCTAssertTrue(outline.flatMap { $0 }.allSatisfy { $0.enter == $0.vertex && $0.exit == $0.vertex })
    }
}
