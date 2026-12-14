import Foundation
import XCTest
@testable import Glimmie

final class WindowFogDetailsTests: XCTestCase {
    func testDownsamplesLongTraceAndKeepsExactEnd() {
        let points = (0...1_200).map { CGPoint(x: CGFloat($0) / 1_200, y: 0.5) }
        let marks = WindowFogDetails.samples(points)
        XCTAssertEqual(marks.count, WindowFogDetails.maxMarks)
        XCTAssertEqual(marks.first, points.first)
        XCTAssertEqual(marks.last, points.last)
    }

    func testInvalidBoundsAndCosmeticMistRemainSafe() {
        XCTAssertEqual(WindowFogDetails.samples([CGPoint(x: CGFloat.nan, y: 0)]), [])
        XCTAssertEqual(WindowFogDetails.samples([CGPoint(x: -1, y: 3)]), [CGPoint(x: 0, y: 1)])
        XCTAssertEqual(WindowFogDetails.remist(elapsed: .infinity, reduceMotion: false), 0)
        XCTAssertEqual(WindowFogDetails.remist(elapsed: 12, reduceMotion: false), 0)
        XCTAssertEqual(WindowFogDetails.remist(elapsed: 26, reduceMotion: false), 0.075, accuracy: 0.0001)
        XCTAssertEqual(WindowFogDetails.remist(elapsed: 40, reduceMotion: false), 0.15, accuracy: 0.0001)
        XCTAssertEqual(WindowFogDetails.remist(elapsed: 40, reduceMotion: true), 0)
    }
}
