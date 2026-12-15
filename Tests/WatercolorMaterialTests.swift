import CoreGraphics
import Foundation
import XCTest
@testable import Glimmie

final class WatercolorMaterialTests: XCTestCase {
    func testBrushLoadDepletesAlongStrokeAndRefillsOnPanDip() {
        var brush = WatercolorBrushState()
        brush.dip(in: .cerulean)
        XCTAssertEqual(brush.pigmentLoad, 1.0, accuracy: 0.001)
        XCTAssertEqual(brush.waterLoad, 0.94, accuracy: 0.001)

        let sim = WatercolorSimulation()
        sim.applyStroke(from: CGPoint(x: 0.1, y: 0.5), to: CGPoint(x: 0.9, y: 0.5), speed: 0.5, brush: &brush)
        XCTAssertLessThan(brush.pigmentLoad, 0.72)
        XCTAssertLessThan(brush.waterLoad, 0.75)

        brush.dip(in: .coralRose)
        XCTAssertEqual(brush.pigment, .coralRose)
        XCTAssertEqual(brush.pigmentLoad, 1.0, accuracy: 0.001)
    }

    func testWetPigmentBleedsOutwardAfterBrushLiftAndDriesPermanently() {
        let sim = WatercolorSimulation()
        var brush = WatercolorBrushState()
        brush.dip(in: .cerulean)
        sim.applyStroke(from: CGPoint(x: 0.5, y: 0.5), to: CGPoint(x: 0.5, y: 0.5), speed: 0.1, brush: &brush)

        let initialCount = sim.pigmentedCellCount
        let initialWater = sim.totalWater
        XCTAssertGreaterThan(initialCount, 0)
        XCTAssertGreaterThan(initialWater, 0)

        // Simulate 2.4 seconds after brush lift: pigment diffuses outward into damp paper!
        for _ in 0..<60 { sim.step(dt: 0.04) }
        let afterBleedCount = sim.pigmentedCellCount
        XCTAssertGreaterThan(afterBleedCount, initialCount)

        // Simulate 30 more seconds: water evaporates and pigment settles permanently into dry paper
        for _ in 0..<600 { sim.step(dt: 0.05) }
        XCTAssertFalse(sim.hasActiveMoisture)
        XCTAssertEqual(sim.totalWater, 0, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(sim.pigmentedCellCount, initialCount)
    }

    func testSlowStrokePoolsMoreWaterThanFastStroke() {
        let slowSim = WatercolorSimulation()
        var slowBrush = WatercolorBrushState()
        slowBrush.dip(in: .coralRose)
        slowSim.applyStroke(from: CGPoint(x: 0.2, y: 0.5), to: CGPoint(x: 0.6, y: 0.5), speed: 0.12, brush: &slowBrush)

        let fastSim = WatercolorSimulation()
        var fastBrush = WatercolorBrushState()
        fastBrush.dip(in: .coralRose)
        fastSim.applyStroke(from: CGPoint(x: 0.2, y: 0.5), to: CGPoint(x: 0.6, y: 0.5), speed: 1.4, brush: &fastBrush)

        XCTAssertGreaterThan(slowSim.totalWater, fastSim.totalWater * 1.4)
    }

    func testSubtractiveWetMixingBlueAndYellowProducesGreen() {
        let sim = WatercolorSimulation()
        var brush = WatercolorBrushState()
        brush.dip(in: .cerulean)
        sim.applyStroke(from: CGPoint(x: 0.5, y: 0.5), to: CGPoint(x: 0.5, y: 0.5), speed: 0.1, brush: &brush)
        brush.dip(in: .buttercup)
        sim.applyStroke(from: CGPoint(x: 0.5, y: 0.5), to: CGPoint(x: 0.5, y: 0.5), speed: 0.1, brush: &brush)
        for _ in 0..<25 { sim.step(dt: 0.04) }

        let rgb = sim.sampleRGB(at: CGPoint(x: 0.5, y: 0.5))
        // Subtractive blue + yellow => green dominates both red and blue channels!
        XCTAssertGreaterThan(rgb.g, rgb.r)
        XCTAssertGreaterThan(rgb.g, rgb.b)
    }

    func testGalleryStoreRoundTripAndProtection() throws {
        let sim = WatercolorSimulation()
        var brush = WatercolorBrushState()
        brush.dip(in: .berryPlum)
        sim.applyStroke(from: CGPoint(x: 0.3, y: 0.4), to: CGPoint(x: 0.5, y: 0.4), speed: 0.2, brush: &brush)
        let snap = sim.makeSnapshot(includeWet: true)

        let store = WatercolorGalleryStore(read: .missing, write: { _ in true })
        XCTAssertTrue(store.save(snap, for: .castleGarden))
        let encoded = try JSONEncoder().encode(store.board)
        let decoded = try JSONDecoder().decode(WatercolorGalleryBoard.self, from: encoded)
        XCTAssertEqual(decoded.snapshot(for: .castleGarden), snap)

        let protected = WatercolorGalleryStore(read: .protected, write: { _ in XCTFail("Must not write"); return true })
        XCTAssertFalse(protected.save(snap, for: .castleGarden))
        XCTAssertEqual(protected.status, .protected)
    }

    func testSustainedPoolingAndMultiColorOverlapNeverPoolBlack() {
        let sim = WatercolorSimulation()
        var brush = WatercolorBrushState()
        for pan in [WatercolorPigment.cerulean, .buttercup, .coralRose, .berryPlum] {
            brush.dip(in: pan)
            sim.applyStroke(from: CGPoint(x: 0.45, y: 0.5), to: CGPoint(x: 0.55, y: 0.5), speed: 0.12, brush: &brush)
            sim.poolAt(point: CGPoint(x: 0.5, y: 0.5), dt: 0.4, brush: &brush)
        }
        // Step to t = 10.0s (200 ticks * 0.05s)
        for _ in 0..<200 { sim.step(dt: 0.05) }

        let rgb = sim.sampleRGB(at: CGPoint(x: 0.5, y: 0.5))
        let luma = 0.2126 * rgb.r + 0.7152 * rgb.g + 0.0722 * rgb.b
        XCTAssertGreaterThan(luma, 0.22)
        XCTAssertNotNil(sim.renderPigmentImage())
        XCTAssertNotNil(sim.renderWetSheenImage())
        XCTAssertNotNil(WatercolorSimulation.coldPressGrainImage)
    }
}
