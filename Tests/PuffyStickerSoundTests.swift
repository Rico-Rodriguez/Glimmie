import Foundation
import XCTest
@testable import Glimmie

final class PuffyStickerSoundTests: XCTestCase {
    func testShortBoundedContactsWithQuietBoundaries() {
        for phase in PuffyStickerFeedback.Phase.allCases {
            let pcm = PuffyStickerSound.samples(phase)
            XCTAssertEqual(pcm.first, 0)
            XCTAssertEqual(pcm.last, 0)
            XCTAssertLessThan(pcm.count, PuffyStickerSound.rate * 3 / 10)
            let peak = pcm.map { abs(Int($0)) }.max() ?? 0
            XCTAssertGreaterThan(peak, 400)
            XCTAssertLessThanOrEqual(peak, 7800)
        }
    }

    func testThockHasASoftTailAndPeelIsSustained() {
        func energy(_ phase: PuffyStickerFeedback.Phase, _ start: Int, _ end: Int) -> Double {
            let pcm = PuffyStickerSound.samples(phase)
            let chunk = pcm[(start * PuffyStickerSound.rate / 1000)..<(end * PuffyStickerSound.rate / 1000)]
            var squares: Double = 0
            for sample in chunk { squares += Double(sample) * Double(sample) }
            return sqrt(squares / Double(chunk.count))
        }
        XCTAssertGreaterThan(energy(.lift, 90, 155), 250)
        XCTAssertGreaterThan(energy(.press, 0, 25), 3 * energy(.press, 90, 155))
        XCTAssertGreaterThan(energy(.press, 90, 155), 35)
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
