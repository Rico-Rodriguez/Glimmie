import Foundation
import XCTest
@testable import Glimmie

final class PuffyStickerSoundTests: XCTestCase {
    func testShortBoundedContactsWithQuietBoundaries() {
        for phase in PuffyStickerFeedback.Phase.allCases {
            let pcm = PuffyStickerSound.samples(phase)
            XCTAssertEqual(pcm.first, 0)
            XCTAssertEqual(pcm.last, 0)
            XCTAssertLessThan(pcm.count, PuffyStickerSound.rate / 6)
            let peak = pcm.map { abs(Int($0)) }.max() ?? 0
            XCTAssertGreaterThan(peak, 400)
            XCTAssertLessThanOrEqual(peak, 7800)
        }
    }

    func testSeparateRepeatablePCMClipsHaveCompleteWAVHeaders() {
        var clips = Set<Data>()
        for phase in PuffyStickerFeedback.Phase.allCases {
            let wav = PuffyStickerSound.wave(phase)
            XCTAssertEqual(wav, PuffyStickerSound.wave(phase))
            XCTAssertEqual(wav.count, 44 + 2 * PuffyStickerSound.samples(phase).count)
            XCTAssertEqual(wav.prefix(4), Data("RIFF".utf8))
            XCTAssertEqual(wav[8..<16], Data("WAVEfmt ".utf8))
            XCTAssertEqual(wav[36..<40], Data("data".utf8))
            clips.insert(wav)
        }
        XCTAssertEqual(clips.count, 4)
    }
}
