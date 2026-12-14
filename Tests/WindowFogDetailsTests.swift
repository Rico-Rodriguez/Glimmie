import Foundation
import XCTest
@testable import Glimmie

final class WindowFogDetailsTests: XCTestCase {
    func testBreathStartsLowAndCoversTheWholePaneBeforeSettling() {
        for pane in [CGRect(x: 0, y: 0, width: 700, height: 270),
                     CGRect(x: 12, y: 7, width: 1000, height: 665)] {
            XCTAssertTrue(WindowFogDetails.breathCloud(in: pane, elapsed: 0.08).isNull)
            let mid = WindowFogDetails.breathCloud(in: pane, elapsed: 0.36)
            let final = WindowFogDetails.breathCloud(in: pane, elapsed: WindowFogDetails.breathDuration)
            XCTAssertEqual(mid.midY, pane.minY + pane.height * 0.72, accuracy: 0.001)
            XCTAssertLessThan(mid.width, final.width)
            for x in [pane.minX, pane.maxX] {
                for y in [pane.minY, pane.maxY] {
                    let dx = (x - final.midX) / (final.width / 2)
                    let dy = (y - final.midY) / (final.height / 2)
                    XCTAssertLessThanOrEqual(dx * dx + dy * dy, 1)
                }
            }
        }
    }

    func testFrameKeepsMostOfThePhoneAndTabletSurfaceTouchWipeable() {
        let phone = WindowFogDetails.pane(in: CGSize(width: 724, height: 295))
        XCTAssertEqual(phone.minX, 10.136, accuracy: 0.001)
        XCTAssertEqual(phone.minY, 7)
        XCTAssertEqual(phone.height, 271)
        let pad = WindowFogDetails.pane(in: CGSize(width: 1024, height: 689))
        XCTAssertEqual(pad, CGRect(x: 12, y: 7, width: 1000, height: 665))
        XCTAssertEqual(WindowFogDetails.pane(in: .zero), .zero)
    }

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
