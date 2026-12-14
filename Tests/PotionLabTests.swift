import XCTest
@testable import Glimmie

final class PotionLabTests: XCTestCase {
    override func setUp() {
        super.setUp()
        StickerBook.shared.demo = true
        Coins.shared.resetForTests(balance: 0)
    }

    private func freshSim() -> PotionSim {
        let sim = PotionSim(save: nil)
        sim.demo = true
        sim.trackRewards = true
        return sim
    }

    private func run(_ sim: PotionSim, seconds: Double) {
        let frames = max(1, Int((seconds * 60).rounded()))
        for _ in 0..<frames {
            sim.step(dt: 1.0 / 60)
        }
    }

    func testUnchangedCheckpointSkipsWriteButFailedWritesRetry() {
        let sim = PotionSim(save: nil)
        sim.trackRewards = false
        var writes = 0
        sim.save { _ in writes += 1; return false }
        sim.save { _ in writes += 1; return true }
        sim.save { _ in writes += 1; return true }
        XCTAssertEqual(writes, 2)
        sim.burner = .boil
        sim.save { snapshot in
            writes += 1
            XCTAssertEqual(snapshot.heat, BurnerLevel.boil.rawValue)
            return true
        }
        XCTAssertEqual(writes, 3)
    }

    func testCauldronLevelFollowsVolumeAndShape() {
        XCTAssertEqual(PotionGeometry.level(for: 0), PotionGeometry.bottomY, accuracy: 0.5)
        XCTAssertEqual(PotionGeometry.level(for: PotionGeometry.capacity), PotionGeometry.rimY, accuracy: 0.5)
        var last = PotionGeometry.bottomY + 1
        for k in 1..<20 {
            let v = PotionGeometry.capacity * CGFloat(k) / 20
            let y = PotionGeometry.level(for: v)
            XCTAssertLessThan(y, last)
            XCTAssertEqual(PotionGeometry.volume(below: y), v, accuracy: v * 0.015)
            last = y
        }
    }

    func testBottleShapesHoldLiquidLevelWhenTipped() {
        for shape in PBottleShape.allCases {
            XCTAssertGreaterThan(shape.area, 2500, "\(shape) should hold potion")
            let poly = PPoly.transform(shape.outline, at: .zero, angle: 0.85, scale: 1)
            let y = PPoly.level(poly, fill: 0.5)
            XCTAssertEqual(PPoly.area(PPoly.below(poly, y)), shape.area * 0.5, accuracy: shape.area * 0.03, "\(shape)")
        }
    }

    func testAddingIngredientGuaranteesIntegerScoopsAndLuminousColor() {
        let sim = freshSim()
        XCTAssertTrue(sim.ingredients.isEmpty)
        XCTAssertEqual(sim.meanColor().1, 0, accuracy: 0.001)

        sim.addIngredient(.fairyRose)
        XCTAssertEqual(sim.ingredients[.fairyRose], 1)
        sim.addIngredient(.fairyRose, from: CGPoint(x: 520, y: 310))
        XCTAssertEqual(sim.ingredients[.fairyRose], 2)

        run(sim, seconds: 0.3)
        let (color, strength) = sim.meanColor()
        XCTAssertGreaterThan(strength, 0.05)
        XCTAssertGreaterThan(color.r, color.g)

        // Mixing complementary hues stays luminous and never collapses to muddy grey/brown.
        let muddyInput = RGB(0.50, 0.48, 0.47)
        let boosted = PotionColor.luminous(muddyInput)
        let spread = max(boosted.r, max(boosted.g, boosted.b)) - min(boosted.r, min(boosted.g, boosted.b))
        XCTAssertGreaterThan(spread, 0.35, "luminous boost must keep mixed potions vibrant")
    }

    func testDirectFingerStirringMovesPaddleSwirlsFluidAndPlaysHarpChimes() {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)

        let center = PotionGeometry.cauldronCenter
        sim.beginStir(at: CGPoint(x: center.x - 55, y: center.y + 10))
        for k in 0..<45 {
            let a = CGFloat(k) / 45 * 2 * .pi
            sim.moveStir(to: CGPoint(x: center.x + cos(a) * 65, y: center.y + 15 + sin(a) * 55))
            sim.step(dt: 1.0 / 60)
        }
        sim.endStir()

        XCTAssertTrue(PotionGeometry.inside(sim.spoon), "stirring paddle stays inside glass")
        XCTAssertGreaterThan(sim.swirl, 0.5, "stirring swirls the liquid")
        XCTAssertFalse(sim.harpNotes.isEmpty, "sweeping the paddle emits harp chimes")
        XCTAssertEqual(sim.rare, .love)
    }

    func testBurnerSwitchesDirectlyBetweenOffAndBoil() {
        let sim = freshSim()
        XCTAssertEqual(sim.burner, .off)

        sim.cycleBurner()
        XCTAssertEqual(sim.burner, .boil)
        run(sim, seconds: 2.0)
        XCTAssertGreaterThan(sim.boiling, 0.5)
        XCTAssertFalse(sim.bubbles.isEmpty)

        sim.cycleBurner()
        XCTAssertEqual(sim.burner, .off)
        let hotTemp = sim.temp
        run(sim, seconds: 3.0)
        XCTAssertLessThan(sim.temp, hotTemp)
    }

    func testFixedDrainValveOrientationAndCleanCauldronReset() {
        let sim = freshSim()
        XCTAssertFalse(sim.draining)
        XCTAssertEqual(sim.valveAngle, 0, accuracy: 0.001, "lever is vertical when shut")

        sim.addIngredient(.mermaidWave)
        sim.addIngredient(.bubbleBerry)
        sim.stir()
        run(sim, seconds: 0.6)
        XCTAssertEqual(sim.rare, .mermaid)

        sim.toggleDrain()
        XCTAssertTrue(sim.draining)
        XCTAssertEqual(sim.valveAngle, .pi / 4, accuracy: 0.001, "lever tilts open toward the spout without hitting the pipe or basin")

        run(sim, seconds: 2.5)
        XCTAssertFalse(sim.draining)
        XCTAssertEqual(sim.valveAngle, 0, accuracy: 0.001)
        XCTAssertTrue(sim.ingredients.isEmpty)
        XCTAssertNil(sim.rare)
        XCTAssertEqual(sim.meanColor().1, 0, accuracy: 0.01, "cauldron resets sparkling clean")
        XCTAssertGreaterThan(sim.volume, PotionGeometry.baseVolume * 0.9, "cauldron refills with crystal water ready to brew")
    }

    func testPassiveTicksDoNotAutoCompleteOrAutoBottleWithoutStirring() {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)

        run(sim, seconds: 3.0)
        XCTAssertLessThanOrEqual(sim.mixProgress, 0.55 + 0.001, "passive settling must cap at 0.55 without stirring")
        XCTAssertNil(sim.rare, "2-ingredient recipe must not auto-complete from passive ticks")
        XCTAssertTrue(sim.stand.isEmpty, "2-ingredient recipe must not auto-bottle without stirring")
        XCTAssertEqual(Coins.shared.balance, 0)

        sim.stir()
        XCTAssertEqual(sim.rare, .love)
        XCTAssertEqual(sim.bottleCurrentBrew()?.potion, .love)
        XCTAssertTrue(sim.ingredients.isEmpty)
        XCTAssertEqual(Coins.shared.balance, 4)
    }

    func testAllTenRarePotionRecipesUnlockStickersAwardCoinsAndBottleOntoStand() {
        for kind in PotionKind.allCases {
            Coins.shared.resetForTests(balance: 0)
            let sim = freshSim()
            if kind.recipe.requiresBoil { sim.setBurner(.boil) }
            if kind.recipe.requiresMoonlit { sim.setMoonlit(true) }

            for ing in kind.recipe.ingredients {
                sim.addIngredient(ing)
            }
            sim.stir()
            run(sim, seconds: 0.6)

            XCTAssertEqual(sim.rare, kind, "expected recipe for \(kind)")
            XCTAssertTrue(StickerBook.shared.has(game: PotionSim.gameID, id: kind.rawValue), "instant sticker unlock for \(kind)")
            XCTAssertEqual(Coins.shared.balance, 4, "instant 4 Play Coins reward for \(kind)")
            XCTAssertEqual(sim.bottleCurrentBrew()?.potion, kind, "tasting stand receives bottled \(kind)")
            XCTAssertEqual(sim.stand.last?.bottleShape, kind.shape, "bottle uses specialty shape for \(kind)")
        }
    }

    func testRepeatBrewInSameSessionDoesNotFarmCoins() {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)
        sim.stir()
        XCTAssertEqual(sim.rare, .love)
        XCTAssertEqual(Coins.shared.balance, 4)

        // Drain and re-brew the exact same recipe in the same session: zero extra coins.
        sim.toggleDrain()
        run(sim, seconds: 2.5)
        XCTAssertTrue(sim.ingredients.isEmpty)

        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)
        sim.stir()
        XCTAssertEqual(sim.rare, .love)
        XCTAssertEqual(Coins.shared.balance, 4, "repeating the same recipe after draining must not farm coins")

        // Brewing a new distinct recipe in the same session still pays 4 coins.
        sim.toggleDrain()
        run(sim, seconds: 2.5)
        sim.addIngredient(.mermaidWave)
        sim.addIngredient(.bubbleBerry)
        sim.stir()
        XCTAssertEqual(sim.rare, .mermaid)
        XCTAssertEqual(Coins.shared.balance, 8)
    }

    func testConditionalRecipesRequireBoilOrMoonlitAndWildPrecedence() {
        // Moonlight needs moonlit == true.
        let moonSim = freshSim()
        moonSim.addIngredient(.sleepyLavender)
        moonSim.addIngredient(.starGlitter)
        moonSim.stir()
        run(moonSim, seconds: 0.6)
        XCTAssertNil(moonSim.rare)
        moonSim.setMoonlit(true)
        XCTAssertEqual(moonSim.rare, .moonlight)

        // Dragon needs burner == .boil.
        let dragonSim = freshSim()
        dragonSim.addIngredient(.dragonChili)
        dragonSim.addIngredient(.starGlitter)
        dragonSim.stir()
        run(dragonSim, seconds: 0.6)
        XCTAssertNil(dragonSim.rare)
        dragonSim.setBurner(.simmer)
        XCTAssertNil(dragonSim.rare)
        dragonSim.setBurner(.boil)
        XCTAssertEqual(dragonSim.rare, .dragon)

        // Specific 3-ingredient recipe wins over .wild even when a 4th distinct ingredient is present.
        let specificSim = freshSim()
        specificSim.addIngredient(.rainbowMane)
        specificSim.addIngredient(.fairyRose)
        specificSim.addIngredient(.mermaidWave)
        specificSim.addIngredient(.frostFlake)
        specificSim.stir()
        XCTAssertEqual(specificSim.rare, .rainbow, "specific recipes must take precedence over .wild")

        // Wild triggers for 4+ distinct ingredients that do not match a specific recipe.
        let wildSim = freshSim()
        wildSim.addIngredient(.frostFlake)
        wildSim.addIngredient(.dragonChili)
        wildSim.addIngredient(.rainbowMane)
        wildSim.addIngredient(.sleepyLavender)
        wildSim.stir()
        run(wildSim, seconds: 0.6)
        XCTAssertEqual(wildSim.rare, .wild)
    }

    func testSatisfiedPinWinsWithoutChangingFreePlaySpecificity() {
        let scoops: [PIngredient: Int] = [.fairyRose: 1, .starGlitter: 1, .dragonChili: 1]
        XCTAssertEqual(PotionKind.match(ingredients: scoops, heat: .off, moonlit: false), .golden)
        XCTAssertEqual(PotionKind.match(ingredients: scoops, heat: .off, moonlit: false, pinned: .love), .love)
        XCTAssertEqual(PotionKind.match(ingredients: scoops, heat: .off, moonlit: false, pinned: .dragon), .golden)
    }

    func testFailedBottleReplacementKeepsBrewAndRackUntilRetryCommits() throws {
        let sim = freshSim()
        sim.trackRewards = false
        for _ in 0..<PotionGeometry.standCapacity {
            sim.addIngredient(.fairyRose)
            sim.stir()
            XCTAssertNotNil(sim.bottleCurrentBrew())
        }
        sim.addIngredient(.dragonChili)
        sim.stir()
        sim.demo = false
        let before = sim.makeSave()
        let oldest = try XCTUnwrap(before.bottles.first)
        let flightCount = sim.flyers.count
        let cueCount = sim.cues.count
        var proposed: PotionSave?
        XCTAssertNil(sim.bottleCurrentBrew(replacingOldest: oldest.id, write: {
            proposed = $0
            return false
        }))
        XCTAssertEqual(sim.makeSave(), before)
        XCTAssertEqual(sim.flyers.count, flightCount)
        XCTAssertEqual(sim.cues.count, cueCount)
        XCTAssertTrue(sim.canBottle)
        let saved = try XCTUnwrap(proposed)
        let result = try XCTUnwrap(sim.bottleCurrentBrew(replacingOldest: oldest.id, write: {
            XCTAssertEqual($0, saved)
            return true
        }))
        XCTAssertEqual(saved.bottles, Array(before.bottles.dropFirst()) + [result])
        XCTAssertEqual(PotionSim(save: saved).stand, sim.stand)
        XCTAssertTrue(PotionSim(save: saved).ingredients.isEmpty)
        XCTAssertTrue(sim.ingredients.isEmpty)
    }

    func testCustomBrewBottlingAndFiveSlotTastingStandCap() {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.frostFlake)
        sim.stir()
        run(sim, seconds: 0.6)
        XCTAssertNil(sim.rare)
        XCTAssertTrue(sim.canBottle)

        for index in 0..<7 {
            if index > 0 {
                sim.addIngredient(.fairyRose)
                XCTAssertNil(sim.bottleCurrentBrew())
                sim.stir()
            }
            if index >= PotionGeometry.standCapacity {
                let before = sim.stand
                XCTAssertNil(sim.bottleCurrentBrew())
                XCTAssertNil(sim.bottleCurrentBrew(replacingOldest: before[1].id))
                XCTAssertEqual(sim.stand, before)
                XCTAssertTrue(sim.canBottle)
                XCTAssertNotNil(sim.bottleCurrentBrew(replacingOldest: before[0].id))
                XCTAssertEqual(Array(sim.stand.dropLast()), Array(before.dropFirst()))
            } else {
                XCTAssertNotNil(sim.bottleCurrentBrew())
            }
        }
        XCTAssertEqual(sim.stand.count, PotionGeometry.standCapacity)
        XCTAssertEqual(sim.stand.count, 5)
    }

    func testSwitchableCreaturesTransformAndResetWithWater() {
        let sim = freshSim()
        XCTAssertEqual(LabCreature.allCases, [.unicorn, .dragon, .kitty, .frog])

        for friend in LabCreature.allCases {
            sim.selectCreature(friend)
            XCTAssertEqual(sim.creature, friend)
        }

        // Mermaid/bubble potion floats creature high.
        sim.addIngredient(.mermaidWave)
        sim.addIngredient(.bubbleBerry)
        sim.stir()
        run(sim, seconds: 0.6)
        _ = sim.bottleCurrentBrew()
        let floatEffect = sim.serveBottle(at: 0)
        XCTAssertEqual(floatEffect, .mermaid)
        XCTAssertTrue(sim.hasActiveEffect)
        run(sim, seconds: 1.2)
        XCTAssertLessThan(sim.creatureState.floatY, -80, "creature floats high inside giant bubble")

        // Water drop reset splashes droplets, shakes off effects, and lands smoothly back on cushion.
        sim.resetCreatureEffects()
        XCTAssertNil(sim.creatureState.activeEffect)
        XCTAssertFalse(sim.hasActiveEffect)
        XCTAssertGreaterThan(sim.creatureState.shake, 0.5)
        run(sim, seconds: 1.5)
        XCTAssertEqual(sim.creatureState.floatY, 0, accuracy: 0.5)
    }

    func testUnicornStickersRequireUnicornCreature() {
        XCTAssertNil(TransformationEffect.mermaid.unlocksStickerID(for: .frog))
        XCTAssertNil(TransformationEffect.bubbleFloat.unlocksStickerID(for: .frog))
        XCTAssertNil(TransformationEffect.rainbow.unlocksStickerID(for: .dragon))
        XCTAssertEqual(TransformationEffect.bubbleFloat.unlocksStickerID(for: .unicorn), "floatingUnicorn")
        XCTAssertEqual(TransformationEffect.rainbow.unlocksStickerID(for: .unicorn), "rainbowUnicorn")

        // Feeding mermaid to Frog must NOT unlock floatingUnicorn.
        let frogSim = freshSim()
        frogSim.selectCreature(.frog)
        frogSim.addIngredient(.mermaidWave)
        frogSim.addIngredient(.bubbleBerry)
        frogSim.stir()
        _ = frogSim.bottleCurrentBrew()
        let frogEffect = frogSim.serveBottle(at: 0)
        XCTAssertEqual(frogEffect, .mermaid)
        XCTAssertFalse(frogSim.unlockedStickersInSession.contains("floatingUnicorn"))

        // Feeding bubbleFloat to Unicorn unlocks floatingUnicorn.
        let unicornFloatSim = freshSim()
        unicornFloatSim.selectCreature(.unicorn)
        unicornFloatSim.addIngredient(.bubbleBerry)
        unicornFloatSim.stir()
        guard let bubbleBottle = unicornFloatSim.bottleCurrentBrew() else {
            return XCTFail("Expected custom bubble bottle")
        }
        XCTAssertEqual(bubbleBottle.effect, .bubbleFloat)
        _ = unicornFloatSim.applyToCreature(bubbleBottle)
        XCTAssertTrue(unicornFloatSim.unlockedStickersInSession.contains("floatingUnicorn"))
        XCTAssertTrue(StickerBook.shared.has(game: PotionSim.gameID, id: "floatingUnicorn"))

        // Feeding rainbow to Dragon must NOT unlock rainbowUnicorn, while Unicorn DOES.
        let dragonSim = freshSim()
        dragonSim.selectCreature(.dragon)
        dragonSim.addIngredient(.rainbowMane)
        dragonSim.addIngredient(.fairyRose)
        dragonSim.addIngredient(.mermaidWave)
        dragonSim.stir()
        dragonSim.tapCreature()
        XCTAssertEqual(dragonSim.creatureState.activeEffect, .rainbow)
        XCTAssertFalse(dragonSim.unlockedStickersInSession.contains("rainbowUnicorn"))

        let unicornRainbowSim = freshSim()
        unicornRainbowSim.selectCreature(.unicorn)
        unicornRainbowSim.addIngredient(.rainbowMane)
        unicornRainbowSim.addIngredient(.fairyRose)
        unicornRainbowSim.addIngredient(.mermaidWave)
        unicornRainbowSim.stir()
        unicornRainbowSim.tapCreature()
        XCTAssertEqual(unicornRainbowSim.creatureState.activeEffect, .rainbow)
        XCTAssertTrue(unicornRainbowSim.unlockedStickersInSession.contains("rainbowUnicorn"))
        XCTAssertTrue(StickerBook.shared.has(game: PotionSim.gameID, id: "rainbowUnicorn"))
    }

    func testCompactDockOriginsFitAndStaySeparated() {
        let centers = PIngredient.allCases.map { PotionGeometry.dockSlotCenter($0.dockIndex, pitch: 110) }
        XCTAssertGreaterThan(centers.map { $0.x }.min() ?? 0, 52)
        XCTAssertLessThan(centers.map { $0.x }.max() ?? 1024, PotionGeometry.stageWidth - 52)
        XCTAssertEqual(Set(centers.map { $0.x }).count, PIngredient.allCases.count)
        XCTAssertGreaterThanOrEqual(CGFloat(104) * 354 / 834, 44)
    }

    func testReusablePotionReturnsAndCannotBeTappedWhileInFlight() throws {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.stir()
        let bottle = try XCTUnwrap(sim.bottleCurrentBrew())
        run(sim, seconds: 1)
        XCTAssertTrue(sim.tasteFromStand(slot: 0, expectedID: bottle.id))
        XCTAssertTrue(sim.hiddenStandIndices.contains(0))
        XCTAssertFalse(sim.tasteFromStand(slot: 0, expectedID: bottle.id))
        run(sim, seconds: 0.7)
        XCTAssertTrue(sim.flyers.contains { $0.bottle.id == bottle.id && $0.returnsToStand && !$0.pouringOnCreature })
        XCTAssertTrue(sim.hiddenStandIndices.contains(0))
        run(sim, seconds: 0.7)
        XCTAssertFalse(sim.hiddenStandIndices.contains(0))
        XCTAssertEqual(sim.stand, [bottle])
        XCTAssertEqual(Coins.shared.balance, 0)
    }

    func testWishServeWriteFailureKeepsBottleAndRetryCommitsOneWish() throws {
        Coins.shared.resetForTests(balance: 0)
        let sim = freshSim()
        sim.trackRewards = false
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)
        sim.stir()
        let bottle = try XCTUnwrap(sim.bottleCurrentBrew())
        run(sim, seconds: 1)
        sim.demo = false
        sim.trackRewards = true
        let before = sim.makeSave()
        let cues = sim.cues.count
        XCTAssertNil(sim.serveBottle(at: 0, write: { _ in false }))
        XCTAssertTrue(sim.servingSaveFailed)
        XCTAssertEqual(sim.makeSave(), before)
        XCTAssertEqual(sim.stand, [bottle])
        XCTAssertTrue(sim.flyers.isEmpty)
        XCTAssertEqual(sim.cues.count, cues)
        XCTAssertEqual(Coins.shared.balance, 0)
        let effect = sim.serveBottle(at: 0, write: { candidate in
            XCTAssertTrue(candidate.bottles.isEmpty)
            XCTAssertNotEqual(candidate.creatureWish, before.creatureWish)
            XCTAssertEqual(candidate.pendingPayouts.map(\.reason), [.wish])
            return true
        })
        XCTAssertNotNil(effect)
        XCTAssertTrue(sim.stand.isEmpty)
        XCTAssertEqual(Coins.shared.balance, 3)
        XCTAssertNil(sim.serveBottle(at: 0, write: { _ in
            XCTFail("Consumed bottle cannot pay again")
            return true
        }))
    }

    func testAccessibleStandRejectsInFlightAndStaleBottleActions() throws {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)
        sim.stir()
        let bottle = try XCTUnwrap(sim.bottleCurrentBrew())
        XCTAssertFalse(sim.tasteFromStand(slot: 0, expectedID: bottle.id))
        run(sim, seconds: 2)
        XCTAssertFalse(sim.tasteFromStand(slot: 0, expectedID: bottle.id + 1))
        XCTAssertTrue(sim.tasteFromStand(slot: 0, expectedID: bottle.id))
        XCTAssertFalse(sim.tasteFromStand(slot: 0, expectedID: bottle.id))
        XCTAssertEqual(Coins.shared.balance, 7)
    }

    func testRepinningAfterReloadCannotPayTwiceForSameBrew() throws {
        let sim = freshSim()
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)
        sim.stir()
        sim.addIngredient(.dragonChili)
        sim.stir()
        XCTAssertEqual(Coins.shared.balance, 8)
        let bytes = try JSONEncoder().encode(sim.makeSave())
        let restored = PotionSim(save: try JSONDecoder().decode(PotionSave.self, from: bytes))
        restored.demo = true
        restored.chooseBenchRecipe(.love)
        XCTAssertEqual(restored.rare, .love)
        XCTAssertEqual(Coins.shared.balance, 8)
    }

    func testInterruptedPayoutReplaysOnceAcrossRepeatedRecovery() throws {
        let snapshot = PotionSave()
        var interrupted = snapshot
        StickerBook.shared.resetForTests()
        interrupted.pendingFinds = [PotionKind.love.rawValue]
        interrupted.pendingPayouts = [
            PotionPayout(receipt: UUID(), reason: .wish),
            PotionPayout(receipt: UUID(), reason: .discovery)
        ]
        let bytes = try JSONEncoder().encode(interrupted)
        for _ in 0..<2 {
            let saved = try JSONDecoder().decode(PotionSave.self, from: bytes)
            let sim = PotionSim(save: saved)
            sim.demo = true
            sim.reconcilePayouts()
            XCTAssertEqual(Coins.shared.balance, 7)
            XCTAssertTrue(sim.makeSave().pendingPayouts.isEmpty)
            XCTAssertNil(sim.makeSave().pendingFinds)
            XCTAssertTrue(StickerBook.shared.has(game: PotionSim.gameID, id: PotionKind.love.rawValue))
        }
        let legacy = try JSONDecoder().decode(PotionSave.self, from: Data("{}".utf8))
        XCTAssertTrue(legacy.pendingPayouts.isEmpty)
        XCTAssertNil(legacy.pendingFinds)
        XCTAssertNil(legacy.discoveries)
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(legacy))
        let root = try XCTUnwrap(json as? [String: Any])
        XCTAssertNil(root["pendingFinds"])
        XCTAssertNil(root["discoveries"])
    }

    func testSaveLoadRoundTripAndLegacySaveCompatibility() throws {
        let sim = freshSim()
        sim.selectCreature(.kitty)
        sim.setMoonlit(true)
        sim.setBurner(.boil)
        sim.addIngredient(.fairyRose)
        sim.addIngredient(.starGlitter)
        sim.stir()
        run(sim, seconds: 0.6)

        _ = sim.bottleCurrentBrew()
        sim.addIngredient(.fairyRose)
        let encoded = try JSONEncoder().encode(sim.makeSave())
        let decoded = try JSONDecoder().decode(PotionSave.self, from: encoded)
        let restored = PotionSim(save: decoded)

        XCTAssertEqual(restored.creature, .kitty)
        XCTAssertTrue(restored.moonlit)
        XCTAssertEqual(restored.burner, .boil)
        XCTAssertEqual(restored.ingredients[.fairyRose], 1)
        XCTAssertNil(restored.ingredients[.starGlitter])
        XCTAssertFalse(restored.canBottle)
        XCTAssertEqual(restored.stand.count, 1)
        XCTAssertEqual(restored.stand.first?.potion, .love)
        _ = restored.serveBottle(at: 0)
        XCTAssertNotEqual(restored.creatureWish, .love)
        XCTAssertTrue(restored.stand.isEmpty)

        // Legacy potionlab.json format without new fields decodes cleanly.
        let legacyJSON = """
        {
            "bottles": [],
            "nextID": 5,
            "volume": 32000,
            "pr": 0.4,
            "pg": 0.2,
            "pb": 0.6,
            "pa": 0.8,
            "doses": { "nectar": 1.0, "stars": 2.0 },
            "lightsOn": false,
            "heat": 3,
            "made": 4
        }
        """.data(using: .utf8)!
        let legacySave = try JSONDecoder().decode(PotionSave.self, from: legacyJSON)
        let fromLegacy = PotionSim(save: legacySave)
        XCTAssertTrue(fromLegacy.moonlit)
        XCTAssertEqual(fromLegacy.burner, .boil)
        XCTAssertEqual(fromLegacy.creature, .unicorn)
        XCTAssertEqual(fromLegacy.ingredients[.fairyRose], 1)
        XCTAssertEqual(fromLegacy.ingredients[.starGlitter], 2)
    }

    func testStickerBookHasAllTwelvePotionStickers() {
        let ids = Set(PotionGame.entry.stickers.map(\.id))
        XCTAssertEqual(ids.count, 12)
        for kind in PotionKind.allCases {
            XCTAssertTrue(ids.contains(kind.rawValue))
        }
        XCTAssertTrue(ids.contains("rainbowUnicorn"))
        XCTAssertTrue(ids.contains("floatingUnicorn"))
    }

    func testBundledPotionLabAudioExists() {
        for sfx in PotionSFX.allCases {
            let url = GameFiles.url(sfx.rawValue, "caf", game: "PotionLab")
                ?? GameFiles.url(sfx.rawValue, "wav", game: "PotionLab")
            XCTAssertNotNil(url, "missing bundled audio \(sfx.rawValue)")
        }
    }

    func testHeartCauldronAndFairyLadleTreasureUnlocks() {
        let sim = freshSim()
        XCTAssertFalse(sim.hasHeartCauldron)
        XCTAssertFalse(sim.hasFairyLadle)

        Coins.shared.resetForTests(balance: 60)
        XCTAssertTrue(Coins.shared.buy("potionlab/heartCauldron", price: 14))
        XCTAssertTrue(Coins.shared.buy("potionlab/fairyLadle", price: 12))
        XCTAssertTrue(sim.hasHeartCauldron)
        XCTAssertTrue(sim.hasFairyLadle)

        let center = PotionGeometry.cauldronCenter
        sim.motes.removeAll()
        sim.beginStir(at: CGPoint(x: center.x - 50, y: center.y + 10))
        for k in 0..<40 {
            let a = CGFloat(k) / 40 * 2 * .pi
            sim.moveStir(to: CGPoint(x: center.x + cos(a) * 60, y: center.y + 12 + sin(a) * 48))
            sim.step(dt: 1.0 / 60)
        }
        sim.endStir()
        XCTAssertTrue(sim.motes.contains { $0.kind == .sparkle }, "fairy ladle should trail starlight sparkles when stirring")
    }

    func testLiftedDockClearsWorkbenchAndCreatureControls() {
        XCTAssertEqual(GameChromeLayout.dockY, 740)
        XCTAssertEqual(PotionGeometry.dockY, 740)
        let dockTop = PotionGeometry.dockY - 51

        XCTAssertLessThanOrEqual(PotionGeometry.burnerCenter.y + 28, 650)
        XCTAssertLessThanOrEqual(PotionGeometry.dialCenter.y + PotionGeometry.dialRadius + 5, 650)
        XCTAssertLessThanOrEqual(PotionGeometry.basinRect.maxY, 650)
        XCTAssertLessThan(PotionGeometry.creatureSwitcherCenter.y + 32, dockTop)
        XCTAssertTrue(PotionGeometry.inside(PotionSim.spoonRest))
    }
}
