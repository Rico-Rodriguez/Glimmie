import XCTest
@testable import Glimmie

final class SoundPlaybackPolicyTests: XCTestCase {
    func testMuteSurvivesInterruptionAndForegroundChanges() {
        var policy = SoundPlaybackPolicy(muted: true)
        policy.interrupted = true
        policy.foreground = false
        XCTAssertFalse(policy.allowsSound)
        policy.interrupted = false
        policy.foreground = true
        XCTAssertFalse(policy.allowsSound)
        policy.muted = false
        XCTAssertTrue(policy.allowsSound)
    }

    func testBackgroundAndInterruptionEachSilenceAnUnmutedRoom() {
        var policy = SoundPlaybackPolicy(muted: false)
        policy.interrupted = true
        XCTAssertFalse(policy.allowsSound)
        policy.foreground = false
        policy.interrupted = false
        XCTAssertFalse(policy.allowsSound)
        policy.foreground = true
        XCTAssertTrue(policy.allowsSound)
    }
}
