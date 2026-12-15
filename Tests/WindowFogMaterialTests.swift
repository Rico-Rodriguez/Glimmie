import CoreGraphics
import Foundation
import XCTest
@testable import Glimmie

final class WindowFogMaterialTests: XCTestCase {
    func testWindowStartsFullyFoggedAcrossEntirePane() {
        let sim = WindowFogSimulation()
        XCTAssertGreaterThan(sim.averageFogDensity, 0.82)
        // Verify corners & center are all thoroughly fogged (no sparse island)
        for pt in [CGPoint(x: 0.05, y: 0.05), CGPoint(x: 0.95, y: 0.05),
                   CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.05, y: 0.95), CGPoint(x: 0.95, y: 0.95)] {
            XCTAssertGreaterThan(sim.fogDensity(at: pt), 0.78)
        }
    }

    func testFingerWipeClearsFogSpawnsBeadsAndReMistsOverTime() {
        let sim = WindowFogSimulation()
        let before = sim.fogDensity(at: CGPoint(x: 0.5, y: 0.5))
        let resistance = sim.wipe(from: CGPoint(x: 0.25, y: 0.5), to: CGPoint(x: 0.75, y: 0.5), speed: 0.6)
        let afterWipe = sim.fogDensity(at: CGPoint(x: 0.5, y: 0.5))

        XCTAssertGreaterThan(resistance, 0.1)
        XCTAssertLessThan(afterWipe, before * 0.45)

        // Advance 18 seconds: cleared glass visibly reforms condensation!
        for _ in 0..<360 { sim.step(dt: 0.05) }
        let afterRemist = sim.fogDensity(at: CGPoint(x: 0.5, y: 0.5))
        XCTAssertGreaterThan(afterRemist, afterWipe + 0.15)
    }

    func testDropletsCoalesceRunUnderGravityAndCarveClearRivulet() {
        let sim = WindowFogSimulation()
        // Place two medium beads adjacent to each other at y = 0.25 -> they coalesce above run threshold!
        sim.addTestDroplet(x: 0.50, y: 0.25, mass: 0.32)
        sim.addTestDroplet(x: 0.503, y: 0.252, mass: 0.34)
        let beforeBelow = sim.fogDensity(at: CGPoint(x: 0.50, y: 0.40))

        // Step ~2.5 seconds so merged drop accelerates downward under gravity
        var sawRunning = false
        for _ in 0..<65 {
            sim.step(dt: 0.04)
            if sim.runningDropletCount > 0 { sawRunning = true }
        }
        XCTAssertTrue(sawRunning)
        // Gravity rivulet cleared a trail below its starting point!
        let afterBelow = sim.fogDensity(at: CGPoint(x: 0.50, y: 0.40))
        XCTAssertLessThan(afterBelow, beforeBelow - 0.20)
    }

    func testBreathPuffImmediatelyRestoresCondensation() {
        let sim = WindowFogSimulation()
        sim.wipe(from: CGPoint(x: 0.3, y: 0.5), to: CGPoint(x: 0.7, y: 0.5), speed: 0.5)
        let wiped = sim.fogDensity(at: CGPoint(x: 0.5, y: 0.5))
        sim.applyBreathPuff(strength: 1.0)
        let fogged = sim.fogDensity(at: CGPoint(x: 0.5, y: 0.5))
        XCTAssertGreaterThan(fogged, wiped + 0.5)
        XCTAssertGreaterThan(fogged, 0.80)
    }

    func testRenderImagesAndDirtyFlagBehavior() {
        let sim = WindowFogSimulation()
        XCTAssertTrue(sim.consumeDirty())
        XCTAssertFalse(sim.consumeDirty())
        XCTAssertNotNil(sim.renderFogOverlayImage())
        XCTAssertNotNil(sim.renderWaterFilmImage())
        XCTAssertNotNil(WindowFogSimulation.microMistTileImage)

        sim.wipe(from: CGPoint(x: 0.2, y: 0.4), to: CGPoint(x: 0.5, y: 0.4), speed: 0.5)
        XCTAssertTrue(sim.consumeDirty())
        sim.step(dt: 0.04)
        XCTAssertTrue(sim.consumeDirty())
    }
}
