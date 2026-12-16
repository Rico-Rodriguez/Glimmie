import Foundation
import XCTest
@testable import Glimmie

final class PuffyStickerSoundTests: XCTestCase {
    func testPlaybackGainReservesTheStrongestCueForSeating() {
        let phases = PuffyStickerFeedback.Phase.allCases
        for phase in phases {
            XCTAssertGreaterThan(PuffyStickerSound.gain(phase), 0)
            XCTAssertLessThanOrEqual(PuffyStickerSound.gain(phase), PuffyStickerSound.volume)
        }
        XCTAssertGreaterThan(PuffyStickerSound.gain(.press), PuffyStickerSound.gain(.lift))
        XCTAssertGreaterThan(PuffyStickerSound.gain(.lift), PuffyStickerSound.gain(.stickyRelease))
        XCTAssertGreaterThan(PuffyStickerSound.gain(.stickyRelease), PuffyStickerSound.gain(.return))
    }

    func testRaisedGainsStayBelowClippingForBundledClipPeaks() {
        XCTAssertEqual(PuffyStickerSound.gain(.lift), 0.68, accuracy: 0.001)
        XCTAssertEqual(PuffyStickerSound.gain(.stickyRelease), 0.60, accuracy: 0.001)
        XCTAssertEqual(PuffyStickerSound.gain(.press), 0.80, accuracy: 0.001)
        XCTAssertEqual(PuffyStickerSound.sheetFlipGain, 0.56, accuracy: 0.001)
        // Bundled WAV peaks (peel 0.240, pop 0.230, stick 0.281, flip
        // 0.190 of full scale, Dec 15 SFX pass): even all four at once
        // stay well under 1.
        let worst = 0.240 * PuffyStickerSound.gain(.lift)
            + 0.230 * PuffyStickerSound.gain(.stickyRelease)
            + 0.281 * PuffyStickerSound.gain(.press)
            + 0.190 * PuffyStickerSound.sheetFlipGain
        XCTAssertLessThan(worst, 0.75)
    }

    func testInterleavedContactsVaryWithEnoughHeadroomEvenIfAllVoicesOverlap() {
        let phases = PuffyStickerFeedback.Phase.allCases
        var sequence = PuffyStickerSound.Sequence()
        var sum = 0
        var unique = Set<Data>()
        for _ in 0..<PuffyStickerSound.variants {
            for phase in phases {
                let variant = sequence.next(phase)
                let pcm = PuffyStickerSound.samples(phase, variant: variant)
                XCTAssertTrue(unique.insert(PuffyStickerSound.wave(phase, variant: variant)).inserted)
                XCTAssertEqual(pcm.first, 0)
                XCTAssertEqual(pcm.last, 0)
                let peak = pcm.map { abs(Int($0)) }.max() ?? 0
                XCTAssertGreaterThan(peak, 900)
                XCTAssertLessThan(peak, 5200)
                sum += peak
                let steps = zip(pcm, pcm.dropFirst()).map { abs(Int($0) - Int($1)) }
                XCTAssertLessThan(steps.max() ?? 0, 1800, "Abrupt sample step in \(phase)")
            }
        }
        for phase in phases { XCTAssertEqual(sequence.next(phase), 0) }
        XCTAssertLessThan(Float(sum) * PuffyStickerSound.volume, Float(Int16.max))
    }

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
