import XCTest
@testable import Glimmie

final class CaregiverPhotoGateTests: XCTestCase {
    func testOnlyCorrectAnswerProducesSingleUseAuthorization() throws {
        let challenge = CaregiverPhotoGate.Challenge(left: 7, right: 8)
        XCTAssertNil(challenge.authorize(""))
        XCTAssertNil(challenge.authorize("8"))
        XCTAssertNil(challenge.authorize("57"))
        let token = try XCTUnwrap(challenge.authorize(" 56 "))
        XCTAssertTrue(token.consume())
        XCTAssertFalse(token.consume())
    }
}
