import XCTest
@testable import Glimmie

final class BubbleGardenArtTests: XCTestCase {
    func testEachSceneAndRevealParsesEveryCanonicalShape() {
        XCTAssertEqual(BubbleGardenArt.sceneIDs, ["meadow", "pond", "twilight"])
        XCTAssertEqual(BubbleGardenArt.revealIDs, ["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"])
        let ids = BubbleGardenArt.sceneIDs + BubbleGardenArt.revealIDs
        XCTAssertEqual(Set(ids).count, 9)
        XCTAssertTrue(ids.allSatisfy(BubbleGardenArt.hasCompleteArtwork))
        XCTAssertFalse(BubbleGardenArt.hasCompleteArtwork("missing"))
    }

    func testRasterAssetsAndAllProceduralSoundCuesArePresentAndValid() {
        for scene in BubbleGardenArt.sceneIDs {
            XCTAssertNotNil(BubbleGardenRasterArt.sceneImage(scene), "Missing scene-\(scene)")
        }
        for kind in BubbleGardenArt.revealIDs {
            for variant in 0..<3 {
                XCTAssertNotNil(BubbleGardenRasterArt.revealImage(kind, variant: variant), "Missing reveal-\(kind)-v\(variant)")
            }
        }
        XCTAssertNotNil(BubbleGardenRasterArt.soapBottleImage(), "Missing soap-bottle.png")
        XCTAssertNotNil(BubbleGardenRasterArt.bubbleWandImage(), "Missing bubble-wand.png")
        XCTAssertNotNil(BubbleGardenRasterArt.wandImage(), "Missing wand-icon.png")

        XCTAssertEqual(BubbleGardenSound.Cue.allCases.count, 11)
        for cue in BubbleGardenSound.Cue.allCases {
            let pcm = BubbleGardenSound.samples(cue)
            XCTAssertGreaterThan(pcm.count, 2_000, "Cue \(cue) too short")
            XCTAssertTrue(pcm.contains { abs(Int($0)) > 150 }, "Cue \(cue) is silent")
            let wav = BubbleGardenSound.wave(cue)
            XCTAssertEqual(wav.count, 44 + pcm.count * 2)
        }
    }
}
