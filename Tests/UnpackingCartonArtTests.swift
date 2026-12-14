import Foundation
import XCTest
@testable import Glimmie

final class UnpackingCartonArtTests: XCTestCase {
    func testHingesKeepTheirContactWhileFlapsClearTheOpening() {
        let closedBack = UnpackingCartonArt.panels(progress: 0, front: false)
        let openBack = UnpackingCartonArt.panels(progress: 1, front: false)
        let closedFront = UnpackingCartonArt.panels(progress: 0, front: true)
        let openFront = UnpackingCartonArt.panels(progress: 1, front: true)
        XCTAssertEqual(closedBack[3].vertices.prefix(2), openBack[3].vertices.prefix(2))
        XCTAssertGreaterThan(closedBack[3].vertices[2].y, 0.35)
        XCTAssertLessThan(openBack[3].vertices[2].y, -0.25)
        XCTAssertEqual(closedFront.last?.vertices.prefix(2), openFront.last?.vertices.prefix(2))
        XCTAssertEqual(openFront.last!.vertices[0].y, 0.36, accuracy: 0.001)
        XCTAssertEqual(openFront.last!.vertices[2].y, 0.64, accuracy: 0.001)
        XCTAssertEqual(openFront[0].vertices.map(\.y).max(), 1)
        XCTAssertEqual(closedFront[0].vertices, openFront[0].vertices)
    }

    func testBadProgressClampsAndDoesNotCreateInvalidPanels() {
        let parked = UnpackingCartonArt.panels(progress: 0, front: false).map(\.vertices)
        XCTAssertEqual(UnpackingCartonArt.panels(progress: .nan, front: false).map(\.vertices), parked)
        XCTAssertEqual(UnpackingCartonArt.panels(progress: -1, front: false).map(\.vertices), parked)
        for i in 0...100 {
            let p = CGFloat(i) / 100
            for front in [false, true] {
                let panels = UnpackingCartonArt.panels(progress: p, front: front)
                XCTAssertTrue(panels.flatMap(\.vertices).allSatisfy { $0.x.isFinite && $0.y.isFinite })
            }
        }
    }
}
