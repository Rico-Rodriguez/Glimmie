import SwiftUI
import XCTest
@testable import Glimmie

final class DressUpSceneTests: XCTestCase {
    func testFlatPetFeetShareOneFloorThroughTheirOwnBaselines() throws {
        let pets = try XCTUnwrap(DressUpFlatArt.shared).manifest.pets
        let scale: CGFloat = 0.78
        let floor: CGFloat = 732
        XCTAssertEqual(pets.count, 20)
        for (id, pet) in pets {
            let baseline = FlatPetFit.baseline(pet)
            let y = FlatPetFit.groundedOriginY(baseline: baseline, scale: scale, floor: floor)
            XCTAssertEqual(y + baseline * scale, floor, accuracy: 0.001, id)
        }
    }

    func testAllFlatPetsHaveMeasuredWearLandmarks() throws {
        let pets = try XCTUnwrap(DressUpFlatArt.shared).manifest.pets
        XCTAssertEqual(Set(FlatPetFit.all.keys), Set(pets.keys))
        XCTAssertEqual(FlatPetFit.all["bunny"]?.eyeY, 377)
        for (id, pet) in pets {
            let fit = try XCTUnwrap(FlatPetFit.all[id])
            XCTAssertLessThan(fit.crown, fit.eyeY, id)
            XCTAssertLessThan(fit.eyeY, fit.neck, id)
            XCTAssertLessThan(fit.neck + 30, FlatPetFit.baseline(pet), id)
        }
    }

    @MainActor
    func testPetClearsHandsAndFitsInsideTheStageWithOrWithoutProp() throws {
        let stage = DressUpFlat.flatBox(DressUpView.stageBox)
        let pets = try XCTUnwrap(DressUpFlatArt.shared).manifest.pets
        for holding in [false, true] {
            let pair = DressUpPair(hasPet: true, holding: holding)
            for (id, pet) in pets {
                let x = pair.petX + (CGFloat(pet.bbox[0]) - 300) * DressUpPair.scale
                let end = x + CGFloat(pet.bbox[2]) * DressUpPair.scale
                XCTAssertGreaterThan(x, stage.minX, id)
                XCTAssertLessThan(end, stage.maxX, id)
                XCTAssertLessThan(DressUpPair.feetY, stage.maxY)
                if holding {
                    XCTAssertLessThan(end, DressUpFlat.flatHands[0].x + pair.offset - 25, id)
                } else {
                    XCTAssertGreaterThan(x, DressUpFlat.flatHands[1].x + pair.offset + 25, id)
                }
            }
        }
        XCTAssertEqual(DressUpPair(hasPet: false, holding: true).offset, 0)
    }

    func testLandscapePlatesKeepSunAndFloorInFrame() {
        for size in [CGSize(width: 1812, height: 834), CGSize(width: 1024, height: 768)] {
            let frame = DressUpScene.plate(in: size)
            XCTAssertGreaterThan(frame.minY + frame.height * 0.10, 0)
            XCTAssertLessThan(frame.minY + frame.height * 0.90, size.height)
            XCTAssertEqual(frame.midX, size.width / 2, accuracy: 0.01)
        }
    }
}
