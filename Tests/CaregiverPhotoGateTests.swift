import XCTest
import Photos
@testable import Glimmie

final class CaregiverPhotoGateTests: XCTestCase {
    func testPhotoFailuresKeepInGameOptionAndNeverClaimSuccess() {
        let failures: [(PHAuthorizationStatus, PhotoExportResult)] = [
            (.restricted, .restricted), (.denied, .denied), (.limited, .limited),
            (.authorized, .failed), (.notDetermined, .failed)
        ]
        for (permission, expected) in failures {
            let result = PhotoExportResult.resolve(saved: false, permission: permission)
            XCTAssertEqual(result, expected)
            XCTAssertTrue(result.message.contains("Glimmie"))
            XCTAssertNotEqual(result.title, PhotoExportResult.saved.title)
        }
        XCTAssertEqual(PhotoExportResult.resolve(saved: true, permission: .limited), .saved)
    }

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
