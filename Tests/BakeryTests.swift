import CoreGraphics
import XCTest
@testable import Glimmie

final class BakeryTests: XCTestCase {
    func testPickerNamesAndSpokenWish() {
        XCTAssertEqual(BakeryPalette.flavorNames.count, BakeryPalette.flavors.count)
        XCTAssertEqual(BakeryPalette.frostingNames.count, BakeryPalette.frostings.count)
        XCTAssertEqual(BakeryPalette.candyNames.count, BakeryPalette.candy.count)
        XCTAssertEqual(BakeryPalette.linerNames.count, BakeryPalette.liners.count)
        XCTAssertEqual(BakeryPalette.trayNames.count, BakeryPalette.trays.count)
        var order = BakeryOrder.random(customer: 0)
        order.flavor = 2
        order.topping = "top_cherry"
        XCTAssertTrue(order.spokenWish.contains("strawberry"))
        XCTAssertTrue(order.spokenWish.contains("cherry"))
        XCTAssertEqual(order.spokenPart(.flavor), "strawberry")
        XCTAssertEqual(order.spokenPart(.topping), "cherry")
        order.frosting = -1
        XCTAssertEqual(order.spokenPart(.color), "frosting")
    }

    func testPartialPoursRestoreInHandsNotOnlyInPlateRing() {
        let hands = HandsOnBowl()
        hands.restoreProgress(added: ["butter"], pours: ["milk": 0.625, "eggs": 0.5])
        XCTAssertEqual(hands.progress(.milk), 0.625)
        XCTAssertEqual(hands.eggsCracked, 1)
        XCTAssertTrue(hands.finished.contains(.butter))
    }

    func testFreshSaleCountSurvivesDeletionAndGalleryDoesNotEvict() throws {
        let cake = Treat(kind: .cake)
        var save = BakerySave(served: Array(repeating: cake, count: 4))
        let legacy = try JSONDecoder().decode(BakerySave.self, from: JSONEncoder().encode(save))
        save.lifetimeServed = legacy.knownServes
        save.served.removeLast()
        let id = UUID()
        save.completeSale(cake, stars: 2, receipt: id)
        save.completeSale(cake, stars: 2, receipt: id)
        XCTAssertEqual(save.pendingSales?.last?.totalServed, 5)
        XCTAssertEqual(save.hearts, 2)
        save.served = Array(repeating: cake, count: 60)
        save.completeSale(Treat(kind: .cupcake), stars: 1)
        let restored = try JSONDecoder().decode(BakerySave.self, from: JSONEncoder().encode(save))
        XCTAssertEqual(restored.served.count, 61)
        XCTAssertEqual(restored.served.last, cake)
        XCTAssertEqual(restored.lifetimeServed, 61)
    }

    func testKitchenPinsOnlyTheCurrentStationWish() {
        XCTAssertEqual([BakeStep.mix, .bake, .frost, .decorate].map(\.wishPart),
                       [.flavor, .kind, .color, .topping])
    }

    func testFailedCounterSaleDoesNotPublishHeartsOrArchive() {
        var initial = BakerySave()
        initial.hearts = 7
        let prior = Treat(kind: .cupcake)
        initial.served = [prior]
        let store = BakeryStore(snapshot: initial)
        let onCounter = Treat(kind: .cake)
        XCTAssertFalse(store.recordCounterSale(onCounter, stars: 3, commit: { candidate in
            XCTAssertEqual(candidate.hearts, 10)
            XCTAssertEqual(candidate.served.map(\.kind), [.cake, .cupcake])
            return false
        }))
        XCTAssertEqual(store.hearts, 7)
        XCTAssertEqual(store.served.map(\.kind), [.cupcake])
    }

    func testCounterSaleFinalizesDraftAndKeepsReceiptAcrossReload() throws {
        let treat = Treat.sample(.cake, seed: 4)
        let order = BakeryOrder.random(customer: 0, seed: 12)
        let receipt = UUID()
        var state = BakerySave(draft: BakeryDraft(treat: treat, order: order, step: 3, readyToServe: true))
        state.completeSale(treat, stars: 3, receipt: receipt)
        state.completeSale(treat, stars: 3, receipt: receipt)
        let restored = try JSONDecoder().decode(BakerySave.self, from: JSONEncoder().encode(state))
        XCTAssertNil(restored.draft)
        XCTAssertEqual(restored.hearts, 3)
        XCTAssertEqual(restored.served.count, 1)
        XCTAssertEqual(restored.pendingSales?.first?.id, receipt)
    }

    func testFullBatterExtendsInsideLipAndEveryFillingHasItsOwnTarget() {
        let base = BakeLayout.batterCenter(1) + 26
        XCTAssertGreaterThanOrEqual(base - BakeLayout.rimY - BakeLayout.lipDepth, BakeLayout.overlap)
        let plates = BungeoppangFilling.allCases.map { f -> CGRect in
            let p = BakeLayout.fillingCenter(f.rawValue)
            return CGRect(x: p.x - 59, y: p.y - 59, width: 118, height: 118)
        }
        for i in plates.indices {
            for j in plates.indices where j != i { XCTAssertFalse(plates[i].intersects(plates[j])) }
            XCTAssertLessThanOrEqual(plates[i].maxX, 1024)
            XCTAssertLessThanOrEqual(plates[i].maxY, 834)
        }
    }

    func testKitchenCheckpointRoundTripAndLegacyDraft() throws {
        let order = BakeryOrder.random(customer: 0, seed: 20)
        let treat = Treat.sample(.cake, seed: 8)
        var progress = BakeryKitchenProgress()
        progress.mixing = .init(added: ["flour", "milk"], pours: ["sugar": 0.5], flavorChosen: true, mixed: 0.25)
        progress.oven = .init(phase: .baking, pouredSeconds: 2.4, bakedSeconds: 1.25)
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let legacy = BakeryDraft(treat: treat, order: order, step: 1)
        let upgraded = try decoder.decode(BakeryDraft.self, from: encoder.encode(legacy))
        XCTAssertNil(upgraded.progress)
        let draft = BakeryDraft(treat: treat, order: order, step: 3, progress: progress, readyToServe: true)
        let resumed = try decoder.decode(BakeryDraft.self, from: encoder.encode(draft))
        XCTAssertEqual(resumed.progress, progress)
        XCTAssertEqual(resumed.treat, treat)
        XCTAssertEqual(resumed.readyToServe, true)

        let bowl = BowlSim()
        bowl.prefill([.flour, .milk])
        bowl.restoreMix(fraction: 0.25, complete: false)
        XCTAssertEqual(bowl.progress, 0.25, accuracy: 0.0001)
    }

    let art = BakeryArt.shared

    func testBowlOpeningClearsTheLiquidAndTheFishRestsOnItsDish() {
        let opening = BowlGeo.opening.insetBy(dx: 3, dy: 3)
        for i in 0..<32 {
            let angle = CGFloat(i) * .pi / 16
            let point = BowlGeo.art(CGPoint(x: cos(angle), y: sin(angle)))
            XCTAssertTrue(CGPath(ellipseIn: opening, transform: nil).contains(point))
        }
        let belly = BungeoppangArt.bodyPath().boundingRect.maxY
        XCTAssertTrue((BungeoppangArt.contact.minY...BungeoppangArt.contact.maxY).contains(belly))
        XCTAssertLessThan(492 + BungeoppangArt.plateOffset, belly)
        XCTAssertGreaterThan(586 + BungeoppangArt.plateOffset, belly)
    }

    func testCounterDraftKeepsTheCustomOrderAndFrosting() throws {
        var order = BakeryOrder.random(customer: 1, seed: 6)
        let original = order
        order.cycle(.flavor)
        order.cycle(.topping)
        XCTAssertNotEqual(order.flavor, original.flavor)
        XCTAssertNotEqual(order.topping, original.topping)
        var cake = Treat(kind: .cake)
        cake.swoosh = [[20, 40, 28, 48]]
        cake.frosting = 3
        let draft = BakeryDraft(treat: cake, order: order, step: 2)
        let data = try JSONEncoder().encode(BakerySave(draft: draft, hearts: 2))
        let resumed = try XCTUnwrap(JSONDecoder().decode(BakerySave.self, from: data).draft)
        XCTAssertEqual(resumed.treat, cake)
        XCTAssertEqual(resumed.order, order)
        XCTAssertEqual(resumed.step, 2)
    }

    func testArtLoads() {
        XCTAssertGreaterThan(art.sprites.count, 100)
        XCTAssertEqual(art.tiers.count, 3)
        for name in ["plate", "liner", "cupcake_top", "scoop", "sauce", "bowl_back", "bowl_front", "batter", "oven", "pan", "counter"] {
            XCTAssertNotNil(art.sprites[name], name)
        }
        for c in BakeryPalette.customers { XCTAssertNotNil(art.sprites["cust_\(c)"], c) }
        for c in BakeryPalette.cones { XCTAssertNotNil(art.sprites["cone_\(c)"], c) }
        for s in BakeryPalette.frostStyles { for k in 1...3 { XCTAssertNotNil(art.sprites["frost_\(s)\(k)"], s) } }
        for i in 0..<3 { XCTAssertNotNil(art.sprites["cake_body\(i)"]); XCTAssertNotNil(art.sprites["cake_frost\(i)"]) }
        for f in BakeryPalette.flavors { XCTAssertNotNil(art.sprites[f.icon], f.icon) }
        for e in ["eyes_open", "eyes_blink", "eyes_happy", "eyes_star", "mouth_smile", "mouth_open", "mouth_chew"] {
            XCTAssertNotNil(art.sprites[e], e)
        }
    }

    func testEveryTrayToppingHasArt() {
        var count = 0
        for tray in BakeryPalette.trays {
            XCTAssertNotNil(art.sprites[tray.icon], tray.icon)
            for item in tray.items {
                let name = item.hasPrefix("*") ? "bit_" + item.dropFirst() : "top_" + item
                XCTAssertNotNil(art.sprites[name], name)
                count += 1
            }
        }
        XCTAssertGreaterThanOrEqual(count, 40)
    }

    func testEveryPathParses() {
        for (name, shapes) in art.sprites {
            for s in shapes { XCTAssertFalse(s.path.isEmpty, name) }
        }
    }

    func testFrostSamplesCoverEveryTier() {
        for n in 1...3 { XCTAssertGreaterThan(FrostStepView.makeSamples(tiers: n).count, 40 * n) }
    }

    func testTreatRoundTrip() throws {
        for k in TreatKind.allCases {
            let t = Treat.sample(k, seed: 3)
            let back = try JSONDecoder().decode(Treat.self, from: JSONEncoder().encode(t))
            XCTAssertEqual(back, t)
        }
    }

    func testRandomSpotsLandOnTheTreat() {
        for k in TreatKind.allCases {
            var t = Treat.sample(k, seed: 1)
            for tiers in 1...3 {
                t.tiers = tiers
                for _ in 0..<50 {
                    let p = TreatPainter.randomSpot(on: t)
                    XCTAssert(p.x > 80 && p.x < 520 && p.y > 40 && p.y < 560, "\(k) \(p)")
                }
            }
        }
    }

    func testSoundsAreBundled() {
        XCTAssertFalse(BakeSFX.allCases.map { $0.rawValue }.contains("pour"))
        for s in BakeSFX.allCases { XCTAssertNotNil(BakerySound.url(for: s), s.rawValue) }
    }
    // MARK: Realistic kitchen

    func testStirringMixesTheBowl() {
        let sim = BowlSim()
        sim.prefill([.milk, .eggs, .flour, .sugar, .butter, .flavor], flavor: 2)
        sim.setTarget(BakeryPalette.flavors[2].color)
        XCTAssertLessThan(sim.progress, 0.1)
        XCTAssertEqual(sim.poolRadius(Date()), 1, accuracy: 0.001)
        var t = Date()
        var steps = 0
        var moved: CGFloat = 0
        while sim.progress < 0.96 && steps < 3000 {
            let a = Double(steps) * 0.12
            moved += sim.stir(to: CGPoint(x: cos(a) * 0.5, y: sin(a) * 0.5), at: t)
            t = t.addingTimeInterval(1.0 / 60)
            steps += 1
        }
        XCTAssertGreaterThanOrEqual(sim.progress, 0.96)
        // about as much stirring as a few big circles: never more than the safety stop in the view
        XCTAssertLessThan(moved, 16)
    }

    func testPouringQueuesOneAfterAnother() {
        let sim = BowlSim()
        let a = sim.pour(.flour, from: CGPoint(x: 600, y: 0))
        let b = sim.pour(.milk, from: CGPoint(x: 600, y: 0))
        XCTAssertGreaterThanOrEqual(b.start.timeIntervalSince(a.start), a.pourEnd - 0.01)
        XCTAssertGreaterThan(sim.blobs.count, 4)
    }

    func testLiquidStreamFallsAndBreaks() throws {
        let m = CGPoint(x: 100, y: 0)
        XCTAssertNil(LiquidStream(mouth: m, floorY: 200, vx: 0, width: 10, v0: 0, age: 0, stopped: nil, phase: 0))
        let s = try XCTUnwrap(LiquidStream(mouth: m, floorY: 200, vx: 0, width: 10, v0: 0, age: 2, stopped: nil, phase: 0))
        XCTAssertTrue(s.reachesFloor)
        XCTAssertLessThan(s.widths.last ?? 99, s.widths.first ?? 0)
        // long after the pour stopped, the stream has fallen away
        XCTAssertNil(LiquidStream(mouth: m, floorY: 200, vx: 0, width: 10, v0: 0, age: 5, stopped: 3, phase: 0))
    }

    func testPourFlowFillsWhileHeld() {
        let f = PourFlow()
        let t0 = Date()
        f.press(t0)
        XCTAssertEqual(f.level(t0.addingTimeInterval(PourFlow.delay)), 0, accuracy: 0.001)
        f.release(t0.addingTimeInterval(PourFlow.delay + 1.2))
        let mid = f.level(t0.addingTimeInterval(10))
        XCTAssertEqual(Double(mid), 1.2 / PourFlow.fullTime, accuracy: 0.01)
        f.press(t0.addingTimeInterval(11))
        XCTAssertEqual(f.level(t0.addingTimeInterval(11 + PourFlow.delay + PourFlow.fullTime)), 1, accuracy: 0.001)
        XCTAssertTrue(f.flowing(at: t0.addingTimeInterval(0.5)))
        XCTAssertFalse(f.flowing(at: t0.addingTimeInterval(5)))
    }

    func testOldSavesWithoutSpatulaMarksStillLoad() throws {
        var t = Treat.sample(.cake, seed: 4)
        t.swoosh = [[100, 200, 120, 210, 140, 205]]
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(t)) as! [String: Any]
        XCTAssertNotNil(json["swoosh"])
        json.removeValue(forKey: "swoosh")
        let old = try JSONDecoder().decode(Treat.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(old.swoosh)
        XCTAssertEqual(t.swooshPoints.first?.count, 3)
        XCTAssertEqual(t.swooshPoints.first?.last, CGPoint(x: 140, y: 205))
    }

    func testPipingGoesAllTheWayAround() {
        for style in BakeryPalette.frostStyles {
            for stage in 1...3 {
                let start = Piping.nozzle(style: style, stage: stage, f: 0)
                let half = Piping.nozzle(style: style, stage: stage, f: 0.5)
                XCTAssertLessThan(start.x, 300, style)
                XCTAssertGreaterThan(half.x, 300, style)
                XCTAssertFalse(Piping.wedge(style: style, stage: stage, f: 0.3).isEmpty)
                let r = Piping.ring(style: style, stage: stage)
                XCTAssertTrue(Piping.wedge(style: style, stage: stage, f: 1).contains(CGPoint(x: 300, y: r.cy - 20)), style)
            }
        }
    }

    // MARK: Orders

    func testTheOrderedTreatGetsThreeStars() {
        for seed in 0..<40 {
            let o = BakeryOrder.random(customer: seed % BakeryPalette.customers.count, seed: seed)
            XCTAssertEqual(o.matchCount(o.picture), 4, "\(o)")
            XCTAssertEqual(o.stars(for: o.picture), 3)
            XCTAssertNotNil(BakeryArt.shared.sprites[o.topping], o.topping)
            XCTAssertGreaterThanOrEqual(o.frosting, 2)
        }
    }

    func testStarsAreGentle() {
        var o = BakeryOrder.random(customer: 0, seed: 3)
        o.kind = .cake
        o.flavor = 1
        o.frosting = 4
        o.topping = "top_star"
        var t = Treat(kind: .iceCream)
        XCTAssertEqual(o.stars(for: t), 1, "a different treat still gets a star")
        t = Treat(kind: .cake)
        t.flavor = 1
        XCTAssertEqual(o.stars(for: t), 2)
        t.frosting = 4
        XCTAssertEqual(o.stars(for: t), 2)
        t.toppings = [PlacedTopping(sprite: "top_star", x: 300, y: 380)]
        XCTAssertEqual(o.stars(for: t), 3)
        // ice cream: the cone and any scoop of the flavor count
        o.kind = .iceCream
        o.cone = "sugar"
        var ic = Treat(kind: .iceCream)
        ic.cone = "sugar"
        ic.scoops = [3, 1]
        ic.toppings = t.toppings
        XCTAssertEqual(o.matchCount(ic), 4)
    }

    // MARK: Hands-on ingredients

    func testHoldingMilkOverTheBowlPoursUntilFull() {
        let sim = BowlSim()
        let hands = HandsOnBowl()
        hands.sim = sim
        var t = Date()
        hands.grab(.milk, at: CGPoint(x: 300, y: 0), now: t)
        XCTAssertTrue(hands.overBowl())
        var full: [Ingredient] = []
        var n = 0
        while full.isEmpty && n < 600 {
            t = t.addingTimeInterval(1.0 / 60)
            full = hands.step(t)
            n += 1
        }
        XCTAssertEqual(full, [.milk])
        XCTAssertLessThan(Double(n) / 60, 3, "a couple of seconds of pouring fills it")
        XCTAssertNil(hands.holding)
        XCTAssertGreaterThan(sim.poolRadius(t.addingTimeInterval(2)), 0.8)
    }

    func testNothingPoursAwayFromTheBowl() {
        let hands = HandsOnBowl()
        var t = Date()
        hands.grab(.flour, at: CGPoint(x: 560, y: 0), now: t)
        XCTAssertFalse(hands.overBowl())
        for _ in 0..<120 { t = t.addingTimeInterval(1.0 / 60); _ = hands.step(t) }
        XCTAssertEqual(hands.progress(.flour), 0)
        XCTAssertTrue(hands.grains.isEmpty)
    }

    func testShakingTheFlourPoursFaster() {
        func seconds(shake: Bool) -> Double {
            let hands = HandsOnBowl()
            hands.sim = BowlSim()
            var t = Date()
            hands.grab(.flour, at: CGPoint(x: 300, y: 0), now: t)
            var n = 0
            while hands.holding != nil && n < 900 {
                t = t.addingTimeInterval(1.0 / 60)
                if shake { hands.move(to: CGPoint(x: 300 + CGFloat(sin(Double(n) * 0.8)) * 30, y: 0), now: t) }
                _ = hands.step(t)
                n += 1
            }
            return Double(n) / 60
        }
        XCTAssertLessThan(seconds(shake: true), seconds(shake: false))
    }

    func testEggsCrackOnTheRim() {
        let sim = BowlSim()
        let hands = HandsOnBowl()
        hands.sim = sim
        let t = Date()
        let x: CGFloat = 200
        let rest = HandsOnBowl.rimY(x) - 26
        // her finger is below the egg: `lift` under where the egg goes
        let up = HandsOnBowl.lift
        for egg in 0..<HandsOnBowl.eggs {
            hands.grab(.eggs, at: CGPoint(x: x, y: rest - 50 + up), now: t)
            // the egg can't go through the rim: pushing down knocks it, lifting and pushing again breaks it
            XCTAssertEqual(hands.move(to: CGPoint(x: x, y: rest + 30 + up), now: t), .knock)
            XCTAssertEqual(hands.hand.y, rest, accuracy: 0.01)
            XCTAssertEqual(hands.move(to: CGPoint(x: x, y: rest + 40 + up), now: t), .none, "one knock per push")
            hands.move(to: CGPoint(x: x, y: rest - 40 + up), now: t)
            XCTAssertEqual(hands.move(to: CGPoint(x: x, y: rest + 30 + up), now: t), .crack)
            XCTAssertEqual(hands.eggsCracked, egg + 1)
            XCTAssertNil(hands.holding)
        }
        XCTAssertTrue(hands.finished.contains(.eggs))
        XCTAssertEqual(sim.blobs.filter { $0.yolk }.count, 2)
    }

    func testAnEggLetGoOnTheRimWaitsForTaps() {
        let hands = HandsOnBowl()
        hands.sim = BowlSim()
        let t = Date()
        hands.grab(.eggs, at: CGPoint(x: 230, y: HandsOnBowl.rimY(230) - 30 + HandsOnBowl.lift), now: t)
        XCTAssertTrue(hands.release(now: t))
        XCTAssertTrue(hands.parked)
        XCTAssertTrue(hands.touchesParkedEgg(hands.hand))
        XCTAssertEqual(hands.knock(t), .knock)
        XCTAssertEqual(hands.knock(t), .crack)
        XCTAssertEqual(hands.eggsCracked, 1)
    }

    func testButterDropsInWhenLetGoOverTheBowl() {
        let sim = BowlSim()
        let hands = HandsOnBowl()
        hands.sim = sim
        let t = Date()
        hands.grab(.butter, at: CGPoint(x: 520, y: 100), now: t)
        XCTAssertFalse(hands.release(now: t), "let go beside the bowl: it goes back")
        hands.grab(.butter, at: CGPoint(x: 210, y: 20), now: t)
        XCTAssertTrue(hands.release(now: t))
        XCTAssertTrue(hands.finished.contains(.butter))
        XCTAssertEqual(sim.blobs.filter { $0.cube }.count, 1)
    }

    // MARK: Stickers & Treat Case

    func testBakeryFindsDefinesSixUniqueStickersWiredToEntry() {
        let expected = [
            "firstBake", "cakeArtist", "cupcakeStar",
            "bungeoppang", "koreanStrawberryCake", "fiveStarBaker",
        ]
        let stickers = BakeryFind.stickers
        XCTAssertEqual(stickers.count, 6)
        XCTAssertEqual(Set(stickers.map { $0.id }).count, 6)
        XCTAssertEqual(BakeryFind.allCases.map(\.rawValue), expected)
        XCTAssertEqual(BakeryGame.entry.stickers.map { $0.id }, expected)

        let strawCake = Treat.sample(.cake, seed: 4)
        let cakeFinds = Set(BakeryFind.earned(for: strawCake, stars: 3, totalServed: 1))
        XCTAssertEqual(cakeFinds, [.firstBake, .cakeArtist, .koreanStrawberryCake, .fiveStarBaker])

        let cupcakeFinds = Set(BakeryFind.earned(for: Treat.sample(.cupcake, seed: 2), stars: 2, totalServed: 2))
        XCTAssertEqual(cupcakeFinds, [.firstBake, .cupcakeStar])

        let fishFinds = Set(BakeryFind.earned(for: Treat.sample(.bungeoppang, seed: 9), stars: 1, totalServed: 5))
        XCTAssertEqual(fishFinds, [.firstBake, .bungeoppang, .fiveStarBaker])
    }

    func testKitchenOrdersExcludeIceCreamAndIncludeBungeoppang() {
        var seen: Set<TreatKind> = []
        for seed in 0..<80 {
            let o = BakeryOrder.random(customer: seed % BakeryPalette.customers.count, seed: seed)
            XCTAssertNotEqual(o.kind, .iceCream)
            seen.insert(o.kind)
            XCTAssertEqual(o.matchCount(o.picture), 4)
            XCTAssertEqual(o.stars(for: o.picture), 3)
        }
        XCTAssertEqual(seen, Set(TreatKind.kitchenCases))
    }

    func testBungeoppangAndKoreanStrawberryCakeRoundTrip() throws {
        XCTAssertGreaterThan(FrostStepView.makeBungeoppangSamples().count, 40)
        var fish = Treat.sample(.bungeoppang, seed: 9)
        fish.filling = BungeoppangFilling.custard.rawValue
        let decodedFish = try JSONDecoder().decode(Treat.self, from: JSONEncoder().encode(fish))
        XCTAssertEqual(decodedFish, fish)
        XCTAssertEqual(decodedFish.bungeoppangFilling, .custard)

        let cake = Treat.sample(.cake, seed: 4)
        XCTAssertEqual(cake.freshCreamCrown, true)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(cake)) as! [String: Any]
        json.removeValue(forKey: "filling")
        json.removeValue(forKey: "freshCreamCrown")
        let legacy = try JSONDecoder().decode(Treat.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(legacy.filling)
        XCTAssertNil(legacy.freshCreamCrown)
    }

    func testRemoveServedRemovesSavedTreatSafely() {
        let store = BakeryStore()
        let before = store.served
        let sample = Treat.sample(.cupcake, seed: 19)
        store.served = [sample, Treat.sample(.cake, seed: 23)]
        store.removeServed(at: 0)
        XCTAssertEqual(store.served.count, 1)
        XCTAssertEqual(store.served.first?.kind, .cake)
        store.removeServed(at: 99)
        XCTAssertEqual(store.served.count, 1)
        store.served = before
        store.save()
    }

    func testGoldenBungeoTreasureHookRespondsToOwnership() {
        Coins.shared.resetForTests(balance: 40)
        defer { Coins.shared.resetForTests() }

        XCTAssertEqual(BungeoppangArt.goldenTreasureID, "bakery/goldenBungeo")
        XCTAssertFalse(BungeoppangArt.hasGoldenMold)
        XCTAssertTrue(Coins.shared.buy("bakery/goldenBungeo", price: 10))
        XCTAssertTrue(BungeoppangArt.hasGoldenMold)
    }

    func testStrawberryCrownTreasureHookRespondsToOwnership() {
        Coins.shared.resetForTests(balance: 40)
        defer { Coins.shared.resetForTests() }

        XCTAssertEqual(TreatPainter.strawberryCrownTreasureID, "bakery/strawberryCrown")
        XCTAssertFalse(TreatPainter.hasStrawberryCrown)
        XCTAssertTrue(Coins.shared.buy("bakery/strawberryCrown", price: 12))
        XCTAssertTrue(TreatPainter.hasStrawberryCrown)
    }

    func testFreshCreamCrownPreservesExistingColoredFrosting() {
        var cake = Treat.sample(.cake, seed: 2)
        cake.frosting = 3
        cake.freshCreamCrown = false
        FrostStepView.applyCakeCrown(true, to: &cake)
        XCTAssertEqual(cake.freshCreamCrown, true)
        XCTAssertEqual(cake.frosting, 3, "toggling Fresh-Cream crown must preserve chosen frosting color")

        var bareCake = Treat(kind: .cake)
        bareCake.frosting = nil
        FrostStepView.applyCakeCrown(true, to: &bareCake)
        XCTAssertEqual(bareCake.freshCreamCrown, true)
        XCTAssertEqual(bareCake.frosting, 0)
    }
}
