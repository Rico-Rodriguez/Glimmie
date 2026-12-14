import XCTest
@testable import Glimmie

final class CoinsTests: XCTestCase {
    override func setUp() {
        super.setUp()
        Coins.shared.resetForTests()
    }

    func testCollectionNamesAndReplayedFinds() {
        XCTAssertEqual(CollectionSpeech.name("dressup/h_hanbokCrown"), "hanbok Crown")
        XCTAssertEqual(CollectionSpeech.name("pizza/starCutter"), "star Cutter")
        let book = StickerBook.shared
        book.resetForTests()
        defer { book.resetForTests() }
        XCTAssertTrue(book.checkpoint(game: "pizza", ids: ["firstPizza", "firstPizza", "cheesePull"]))
        XCTAssertEqual(book.count(game: "pizza"), 2)
        XCTAssertEqual(book.consumeUnseen(game: "pizza").count, 2)
        XCTAssertTrue(book.checkpoint(game: "pizza", ids: ["firstPizza", "cheesePull"]))
        XCTAssertFalse(book.hasUnseen(game: "pizza"))
        XCTAssertFalse(book.find(game: "pizza", id: "cheesePull"))
    }

    func testEveryCustomerPaysAndHappierOnesPayMore() {
        XCTAssertEqual(Coins.reward(stars: 1), 3)
        XCTAssertEqual(Coins.reward(stars: 2), 4)
        XCTAssertEqual(Coins.reward(stars: 3), 5)
        XCTAssertEqual(Coins.reward(stars: 0), 3, "even a mixed-up order pays")
        XCTAssertEqual(Coins.reward(stars: 9), 5)
    }

    func testEarningFillsThePurse() {
        let c = Coins.shared
        c.earn(4, game: "bakery")
        c.earn(5, game: "pizza")
        XCTAssertEqual(c.balance, 9)
        XCTAssertEqual(c.earned, 9)
        XCTAssertEqual(c.lastPay?.game, "pizza")
        c.earn(0, game: "pizza")
        XCTAssertEqual(c.balance, 9)
    }

    func testEveryLandingPreservesPendingCountWithoutMutatingTheWallet() throws {
        let c = Coins.shared
        c.earn(8, game: "bakery")
        let start = try XCTUnwrap(c.lastPay?.at)
        for i in 0..<8 {
            let t = start.addingTimeInterval(Coins.land(i))
            XCTAssertEqual(c.flying(game: "bakery", at: t.addingTimeInterval(-0.001)), 8 - i)
            XCTAssertEqual(c.flying(game: "bakery", at: t.addingTimeInterval(0.001)), 7 - i)
        }
        XCTAssertEqual(c.balance, 8)
        XCTAssertEqual(c.earned, 8)
    }

    func testCoinsCountOnlyOnceTheyLand() {
        let c = Coins.shared
        c.earn(3, game: "icecream")
        let at = c.lastPay!.at
        XCTAssertEqual(c.flying(game: "icecream", at: at), 3)
        XCTAssertEqual(c.flying(game: "bakery", at: at), 0, "another game's purse doesn't wait for them")
        XCTAssertEqual(c.flying(game: "icecream", at: at.addingTimeInterval(Coins.land(0) + 0.01)), 2)
        XCTAssertEqual(c.flying(game: "icecream", at: at.addingTimeInterval(Coins.land(2) + 0.01)), 0)
    }

    func testPaymentAnimationTracksActiveWindowAndSettles() throws {
        let c = Coins.shared
        XCTAssertFalse(c.isAnimating(game: "bakery"))
        XCTAssertFalse(c.isShowerAnimating(game: "bakery"))

        c.earn(3, game: "bakery")
        let at = try XCTUnwrap(c.lastPay?.at)
        XCTAssertTrue(c.isAnimating(game: "bakery", at: at))
        XCTAssertTrue(c.isAnimating(game: nil, at: at))
        XCTAssertFalse(c.isAnimating(game: "pizza", at: at))
        XCTAssertTrue(c.isShowerAnimating(game: "bakery", at: at))
        XCTAssertFalse(c.isShowerAnimating(game: "bakery", at: at.addingTimeInterval(Coins.showerDuration(amount: 3) + 0.01)))
        XCTAssertTrue(c.isAnimating(game: "bakery", at: at.addingTimeInterval(Coins.land(2) + 0.1)))
        XCTAssertFalse(c.isAnimating(game: "bakery", at: at.addingTimeInterval(Coins.counterDuration(amount: 3) + 0.01)))
    }

    func testBuyingTakesCoinsOnceAndNeverGoesBelowZero() {
        let c = Coins.shared
        c.earn(10, game: "bakery")
        XCTAssertFalse(c.buy("shop/crown", price: 12))
        XCTAssertEqual(c.balance, 10)
        XCTAssertFalse(c.owns("shop/crown"))
        XCTAssertTrue(c.buy("shop/bow", price: 6))
        XCTAssertTrue(c.owns("shop/bow"))
        XCTAssertEqual(c.balance, 4)
        XCTAssertTrue(c.buy("shop/bow", price: 6), "buying it again keeps it and costs nothing")
        XCTAssertEqual(c.balance, 4)
        XCTAssertFalse(c.spend(5))
        XCTAssertTrue(c.spend(4))
        XCTAssertEqual(c.balance, 0)
    }

    func testPurchasePublishesOnlyAfterACombinedSnapshotSucceeds() {
        let c = Coins.shared
        c.resetForTests(balance: 10)
        var writes = 0
        XCTAssertFalse(c.buy("test/gift", price: 4) { proposal in
            writes += 1
            XCTAssertEqual(proposal.balance, 6)
            XCTAssertEqual(proposal.owned, ["test/gift"])
            XCTAssertEqual(proposal.unseenTreasures, ["test/gift"])
            return false
        })
        XCTAssertEqual(c.balance, 10)
        XCTAssertFalse(c.owns("test/gift"))
        XCTAssertTrue(c.buy("test/gift", price: 4) { proposal in
            writes += 1
            XCTAssertEqual(proposal.balance, 6)
            XCTAssertEqual(proposal.owned, ["test/gift"])
            return true
        })
        XCTAssertTrue(c.buy("test/gift", price: 4) { _ in XCTFail("duplicate write"); return false })
        XCTAssertEqual(writes, 2)
        XCTAssertEqual(c.balance, 6)
    }

    func testCollectionAcknowledgmentKeepsBadgeUntilACombinedSaveSucceeds() {
        let purse = Coins.shared
        purse.resetForTests(balance: 20)
        XCTAssertTrue(purse.buy("dressup/sample", price: 3))
        XCTAssertTrue(purse.buy("fairies/sample", price: 4))

        purse.markTreasuresSeen(game: "dressup", persist: { candidate in
            XCTAssertEqual(candidate.balance, 13)
            XCTAssertEqual(Set(candidate.owned), Set(["dressup/sample", "fairies/sample"]))
            XCTAssertEqual(candidate.unseenTreasures, ["fairies/sample"])
            return false
        })
        XCTAssertTrue(purse.hasUnseenTreasure(game: "dressup"))
        XCTAssertTrue(purse.hasUnseenTreasure(game: "fairies"))

        purse.markTreasuresSeen(game: "dressup", persist: { _ in true })
        XCTAssertFalse(purse.hasUnseenTreasure(game: "dressup"))
        XCTAssertTrue(purse.hasUnseenTreasure(game: "fairies"))
        XCTAssertEqual(purse.balance, 13)
        XCTAssertTrue(purse.owns("dressup/sample"))
    }

    func testReceiptPaysOnlyOnce() {
        let c = Coins.shared
        let receipt = UUID()
        XCTAssertTrue(c.earnOnce(4, receipt: receipt, game: "icecream"))
        XCTAssertTrue(c.earnOnce(4, receipt: receipt, game: "icecream"))
        XCTAssertEqual(c.balance, 4)
        XCTAssertEqual(c.activePayments.count, 1)
    }

    func testTheCoinSoundsShip() {
        for sfx in [SFX.coin, .till] {
            XCTAssertNotNil(Sound.url(for: sfx), sfx.rawValue)
        }
    }

    func testTheFreeTraysStayWhole() {
        XCTAssertEqual(DecorKind.available.count, 8, "all the free garden decorations, no extras")
        XCTAssertEqual(AquaDecorKind.available.count, 12, "all the free aquarium decorations, no extras")
        XCTAssertFalse(DressUpArt.shared.category("hat")?.availableItems.contains("h_moonband") ?? true)
    }

    func testEveryTreasureShowsUpInItsGameOnceBought() {
        let gameIDs = Set(GameRegistry.all.map(\.id))
        let allIDs = Set(Treasures.all.map(\.id))
        XCTAssertEqual(Treasures.all.count, 32)
        XCTAssertEqual(allIDs.count, Treasures.all.count)
        XCTAssertTrue(allIDs.contains("icecream/rainbowBingsu"))
        XCTAssertTrue(allIDs.contains("icecream/unicornCone"))
        XCTAssertTrue(allIDs.contains("bakery/strawberryCrown"))

        let legacyIDs = [
            "garden/crystal", "garden/rainbow", "garden/unicorn",
            "aquarium/crystal", "aquarium/coral", "aquarium/unicorn",
            "dressup/h_moonband",
        ]
        for id in legacyIDs {
            XCTAssertTrue(allIDs.contains(id), "\(id) preserved for save compatibility")
        }

        for t in Treasures.all {
            XCTAssertTrue(gameIDs.contains(t.game), t.id)
            XCTAssertTrue(t.id.hasPrefix(t.game + "/"), t.id)
            XCTAssertGreaterThan(t.price, 0, t.id)
            XCTAssertGreaterThan(t.size.width, 0, t.id)
            XCTAssertGreaterThan(t.size.height, 0, t.id)
        }

        XCTAssertEqual(GameRegistry.all.count, 13)
        for game in GameRegistry.all {
            XCTAssertGreaterThanOrEqual(
                Treasures.items(for: game.id).count,
                2,
                "\(game.id) should have at least 2 treasures"
            )
        }

        var inGames = Set(DecorKind.allCases.compactMap(\.treasure) + AquaDecorKind.allCases.compactMap(\.treasure))
        inGames.formUnion(ArtCategory.treasureItems.values)
        for id in inGames {
            XCTAssertTrue(allIDs.contains(id), "\(id) must exist in Treasures.all")
        }

        Coins.shared.resetForTests(balance: 100)
        XCTAssertTrue(Coins.shared.buy("garden/unicorn", price: 15))
        XCTAssertTrue(Coins.shared.buy("aquarium/coral", price: 12))
        XCTAssertEqual(DecorKind.available.count, 9)
        XCTAssertEqual(DecorKind.available.last, .unicorn)
        XCTAssertEqual(AquaDecorKind.available.count, 13)
        XCTAssertEqual(AquaDecorKind.available.last, .rainbowCoral)
        XCTAssertTrue(Coins.shared.buy("dressup/h_moonband", price: 10))
        XCTAssertEqual(DressUpArt.shared.items["h_moonband"]?.category, "hat")
        XCTAssertTrue(DressUpArt.shared.category("hat")?.availableItems.contains("h_moonband") ?? false)
        XCTAssertTrue(Coins.shared.hasUnseenTreasure(game: "dressup"))
        Coins.shared.markTreasuresSeen(game: "dressup")
        XCTAssertFalse(Coins.shared.hasUnseenTreasure(game: "dressup"))
    }

    func testConcurrentPaymentsTrackFlyingCoinsWithoutDroppingEarlierPayment() {
        let c = Coins.shared
        c.earn(3, game: "bakery")
        c.earn(4, game: "bakery")
        let at = c.lastPay!.at
        XCTAssertEqual(c.activePayments.count, 2)
        XCTAssertEqual(c.flying(game: "bakery", at: at), 7)
        XCTAssertTrue(c.isShowerAnimating(game: "bakery", at: at))
    }
}
