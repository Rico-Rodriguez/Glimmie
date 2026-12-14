import Foundation
import XCTest
@testable import Glimmie

final class FairyTeaDockContactTests: XCTestCase {
    func testCoalescedFlickAwayCannotBecomeATapOrFillTheCup() {
        let cup = CGPoint(x: 472, y: 472)
        for started in [false, true] {
            XCTAssertEqual(FairyTeaDockContact.resolve(started: started,
                translation: CGSize(width: 40, height: -80), finger: CGPoint(x: 230, y: 582),
                lifted: CGPoint(x: 212, y: 476), target: cup, reach: 92), .miss)
        }
    }

    func testTapAndEitherContactAtThePlateRemainForgiving() {
        let plate = CGPoint(x: 648, y: 486)
        XCTAssertEqual(FairyTeaDockContact.resolve(started: false, translation: .zero,
            finger: .zero, lifted: .zero, target: plate, reach: 100), .tap)
        let moved = CGSize(width: 40, height: -120)
        XCTAssertEqual(FairyTeaDockContact.resolve(started: false, translation: moved,
            finger: CGPoint(x: 750, y: 600), lifted: CGPoint(x: 660, y: 498),
            target: plate, reach: 100), .drop)
        XCTAssertEqual(FairyTeaDockContact.resolve(started: true, translation: moved,
            finger: plate, lifted: CGPoint(x: 614, y: 386),
            target: plate, reach: 100), .drop)
    }
}
