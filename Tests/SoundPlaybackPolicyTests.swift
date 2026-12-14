import XCTest
@testable import Glimmie

final class SoundPlaybackPolicyTests: XCTestCase {
    func testSimultaneousRoomAndStickerCelebrationsShareOneCue() {
        var gate = SuccessCueGate()
        XCTAssertTrue(gate.admit(.cheer, at: 1))
        XCTAssertFalse(gate.admit(.fanfare, at: 1.01))
        XCTAssertTrue(gate.admit(.tap, at: 1.01))
        XCTAssertTrue(gate.admit(.note1, at: 1.02))
        XCTAssertTrue(gate.admit(.note1, at: 1.03))
        XCTAssertFalse(gate.admit(.cheer, at: 1.32))
        XCTAssertTrue(gate.admit(.fanfare, at: 1.41))
    }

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
