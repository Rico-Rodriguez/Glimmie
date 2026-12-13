import XCTest
@testable import Glimmie

final class StationRailTests: XCTestCase {
    @MainActor
    func testRequestedPizzaToppingsLeadWithoutLosingAnyChoices() {
        let kinds = PizzaView.toppingOrder(for: [.ham, .olive, .ham])
        XCTAssertEqual(Array(kinds.prefix(2)), [.ham, .olive])
        XCTAssertEqual(kinds.count, ToppingKind.allCases.count)
        XCTAssertEqual(Set(kinds), Set(ToppingKind.allCases))
    }

    func testStationTargetsFitWithoutCoveringPlayOrHeaderButtons() {
        for (width, height) in [(568, 320), (667, 375), (812, 375), (844, 390),
                                (932, 430), (1024, 768), (1194, 834), (1366, 1024)] {
            let size = CGSize(width: CGFloat(width), height: CGFloat(height))
            let rail = StationRailLayout(size: size)
            let map = GameStageMap(size: size)
            let long = rail.side * 4 + rail.gap * 3 + rail.inset * 2
            let short = rail.side + rail.inset * 2
            XCTAssertGreaterThanOrEqual(rail.side, 48, "\(size)")
            if rail.vertical {
                XCTAssertGreaterThan(rail.center.x - short / 2, 0)
                XCTAssertLessThan(rail.center.x + short / 2, map.origin.x)
                XCTAssertLessThan(long, size.height)
            } else {
                XCTAssertGreaterThan(rail.center.x - long / 2, map.screen(CGPoint(x: 164, y: 0)).x)
                XCTAssertLessThan(rail.center.x + long / 2, map.screen(CGPoint(x: 600, y: 0)).x)
                XCTAssertGreaterThan(rail.center.y - short / 2, 0)
                XCTAssertLessThan(rail.center.y + short / 2, map.screen(CGPoint(x: 0, y: 102)).y)
            }
        }
    }

    func testEmptySoftServeBaseAdvancesHintWithoutAwardingFlavor() {
        let order = ICOrder(customer: 0, kind: .soft, base: .waffle, flavors: [0], topping: .cherry)
        var build = ICBuild()
        XCTAssertTrue(order.needs(.base, at: .soft, build: build))
        build.base = .waffle
        XCTAssertFalse(order.needs(.base, at: .soft, build: build))
        XCTAssertTrue(order.needs(.flavor, at: .soft, build: build))
        XCTAssertTrue(order.needs(.base, at: .scoop, build: build))
        XCTAssertFalse(order.matches(.base, build))
    }

    func testCutterRoutesThroughOvenAndBellWaitsForDelivery() {
        Coins.shared.resetForTests(balance: 0)
        defer { Coins.shared.resetForTests() }
        let sim = PizzaSim(load: false)
        sim.demo = true
        sim.manualNextCustomer = true
        sim.chooseStation(.slice)
        XCTAssertEqual(sim.stage, .bake)
        sim.chooseStation(.slice)
        XCTAssertEqual(sim.stage, .bake)
        sim.bake = 1
        sim.chooseStation(.slice)
        XCTAssertEqual(sim.stage, .slice)
        sim.serveFromBell()
        XCTAssertNil(sim.stars)
        XCTAssertTrue(sim.quickSlice())
        sim.serveFromBell()
        XCTAssertNotNil(sim.lifted)
        sim.chooseStation(.dough)
        XCTAssertEqual(sim.stage, .slice)
        for _ in 0..<180 { sim.step(dt: 1.0 / 60) }
        XCTAssertNil(sim.lifted)
        XCTAssertNotNil(sim.stars)
        XCTAssertEqual(sim.stage, .slice)
    }

    func testAllPinnedRecipesReachTheBellAndKeepThePayoff() {
        for kind in PotionKind.allCases {
            let sim = PotionSim(save: nil)
            sim.demo = true
            sim.trackRewards = false
            sim.chooseBenchRecipe(kind)
            let first = sim.benchStep
            sim.performBenchStep(first)
            sim.performBenchStep(first)
            XCTAssertEqual(sim.ingredients.values.reduce(0, +), 1, "A stale tap repeated \(kind)")
            for _ in 0..<9 {
                let step = sim.benchStep
                if step == .waiting { break }
                sim.performBenchStep(step)
            }
            XCTAssertEqual(sim.stand.last?.potion, kind)
            XCTAssertEqual(sim.benchStep, .waiting)
            for _ in 0..<40 { sim.step(dt: 1.0 / 60) }
            XCTAssertEqual(sim.benchStep, .serve(0))
            sim.performBenchStep(.serve(0))
            XCTAssertEqual(sim.benchDelight, kind)
            XCTAssertEqual(sim.benchStep, .waiting)
            for _ in 0..<40 { sim.step(dt: 1.0 / 60) }
            XCTAssertEqual(sim.benchStep, .next)
            sim.addIngredient(.bubbleBerry)
            sim.performBenchStep(.next)
            XCTAssertEqual(sim.ingredients[.bubbleBerry], 1)
            XCTAssertNil(sim.pinnedBenchRecipe)
            XCTAssertNil(sim.benchDelight)
        }
    }
}
