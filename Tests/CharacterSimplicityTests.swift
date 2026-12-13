import XCTest
@testable import Glimmie

final class CharacterSimplicityTests: XCTestCase {
    func testPagerIsBoundedAndKeepsEveryChoiceReachable() {
        XCTAssertEqual(CharacterChoiceBudget.maximum, 4)
        XCTAssertTrue(CharacterChoiceBudget.page(0, count: 0).isEmpty)
        for count in 1...30 {
            let numberOfPages = (count + CharacterChoiceBudget.pageSize - 1) / CharacterChoiceBudget.pageSize
            let pages = (0..<numberOfPages).map { CharacterChoiceBudget.page($0, count: count) }
            XCTAssertEqual(pages.flatMap { Array($0) }, Array(0..<count))
            for page in pages {
                XCTAssertLessThanOrEqual(page.count + (numberOfPages > 1 ? 2 : 1), CharacterChoiceBudget.maximum)
            }
            XCTAssertEqual(CharacterChoiceBudget.page(-3, count: count), pages.first!)
            XCTAssertEqual(CharacterChoiceBudget.page(999, count: count), pages.last!)
        }
    }

    func testFairyRoomCapsInvitesAndStationPlacementAtThree() {
        let defaults = UserDefaults(suiteName: "test.character-simplicity.\(UUID().uuidString)")!
        let sim = FairiesSim(persist: false, userDefaults: defaults)
        sim.quiet = true
        XCTAssertEqual(FairiesSim.maxCompactFairies, 3)
        for kind in FairyKind.allCases {
            XCTAssertTrue(sim.inviteFairyToCompact(kind))
            XCTAssertLessThanOrEqual(sim.compactActors.count, 3)
            XCTAssertTrue(sim.placeFairy(kind, at: .danceStage))
            XCTAssertLessThanOrEqual(sim.compactActors.count, 3)
        }
        XCTAssertEqual(sim.compactActors.count, 3)
    }

    func testFreshBathClearsAppliedFaceCareAndKeepsRoutineCounter() {
        let sim = SpaSim(look: .starter)
        sim.quiet = true
        sim.guidedWishes = true
        sim.cucumbersOn = true
        sim.sheepTowelOn = true
        sim.maskCov[0] = 0.5
        sim.wishCompletedCount = 4
        sim.resetBath()
        XCTAssertFalse(sim.cucumbersOn)
        XCTAssertFalse(sim.sheepTowelOn)
        XCTAssertEqual(sim.maskCoverage, 0)
        XCTAssertEqual(sim.wishCompletedCount, 4)
        XCTAssertFalse(sim.awaitingNextWish)
        XCTAssertTrue(sim.hasWater)
    }
}
