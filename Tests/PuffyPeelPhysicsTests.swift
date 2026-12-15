import Foundation
import XCTest
@testable import Glimmie

final class PuffyPeelPhysicsTests: XCTestCase {
    func testZHeightIsZeroBehindCreasePositiveAcrossCurlAndZeroWhenSeatedOrReduced() {
        XCTAssertEqual(PuffyPeelProfile.zHeight(at: 0.3, progress: 0), 0)
        XCTAssertEqual(PuffyPeelProfile.zHeight(at: 0.3, progress: 1), 0)
        XCTAssertEqual(PuffyPeelProfile.zHeight(at: 0.3, progress: 0.55, reduceMotion: true), 0)

        let p: CGFloat = 0.55
        let reveal = p * p * (3 - 2 * p)
        let front = 0.48 - 0.68 * reveal
        XCTAssertEqual(PuffyPeelProfile.zHeight(at: front - 0.15, progress: p), 0)
        XCTAssertGreaterThan(PuffyPeelProfile.zHeight(at: front + 0.10, progress: p), 0)
        XCTAssertGreaterThan(
            PuffyPeelProfile.zHeight(at: front + 0.35, progress: p),
            PuffyPeelProfile.zHeight(at: front + 0.10, progress: p)
        )
    }

    func testStripsSplitBoardShadowBetweenStuckAndLiftedSlicesAndExposeBackface() {
        let motion = PuffyStickerMotion(progress: 0.57)
        let strips = PuffyPeelProfile.strips(motion: motion, grip: 0.36, pull: .zero, side: 120)
        XCTAssertFalse(strips.isEmpty)

        let stuck = strips.filter { $0.zHeight <= 0.0005 }
        let lifted = strips.filter { $0.zHeight > 0.0005 }
        XCTAssertFalse(stuck.isEmpty)
        XCTAssertFalse(lifted.isEmpty)
        XCTAssertTrue(strips.contains { $0.isBackface })
        XCTAssertTrue(strips.contains { $0.ridgeSpecular > 0.25 })
        XCTAssertTrue(stuck.contains { $0.creaseOcclusion > 0.05 })

        let maxStuckBlur = stuck.map(\.shadowBlur).max() ?? 0
        let maxLiftedBlur = lifted.map(\.shadowBlur).max() ?? 0
        let maxStuckDY = stuck.map(\.shadowOffsetY).max() ?? 0
        let maxLiftedDY = lifted.map(\.shadowOffsetY).max() ?? 0
        XCTAssertGreaterThan(maxLiftedBlur, maxStuckBlur)
        XCTAssertGreaterThan(maxLiftedDY, maxStuckDY)
    }

    func testStickyStrandsEmitFiveTaperedStrandsUnderTensionAndEmptyAtRestOrReduced() {
        let midTension = PuffyStickerMotion(progress: 0.78)
        let strands = PuffyPeelProfile.stickyStrands(
            motion: midTension,
            center: CGPoint(x: 320, y: 240),
            side: 120,
            scale: 1.0,
            axis: .pi,
            pull: CGSize(width: -28, height: 4)
        )
        XCTAssertEqual(strands.count, 5)
        for s in strands {
            XCTAssertGreaterThan(s.opacity, 0.2)
            XCTAssertGreaterThan(s.endRadius, s.midThickness * 0.5)
        }

        for p: CGFloat in [0, 1] {
            let calm = PuffyStickerMotion(progress: p)
            XCTAssertTrue(PuffyPeelProfile.stickyStrands(
                motion: calm, center: .zero, side: 120, scale: 1, axis: 0, pull: .zero
            ).isEmpty)
        }

        let reduced = PuffyStickerMotion(progress: 0.78, reduceMotion: true)
        XCTAssertTrue(PuffyPeelProfile.stickyStrands(
            motion: reduced, center: .zero, side: 120, scale: 1, axis: 0, pull: .zero
        ).isEmpty)
    }

    func testStretchScaleElongatesAlongPullAndStaysNeutralWhenReduced() {
        let stretched = PuffyPeelProfile.stretchScale(motion: PuffyStickerMotion(progress: 0.78))
        XCTAssertGreaterThan(stretched.width, 1.05)
        XCTAssertLessThan(stretched.height, 1.0)

        let calm = PuffyPeelProfile.stretchScale(motion: PuffyStickerMotion(progress: 0.78, reduceMotion: true))
        XCTAssertEqual(calm, CGSize(width: 1, height: 1))
    }

    func testCarryDynamicsEvaluatesAltitudeTiltGlossAndElasticRecoil() {
        let initial = PuffyCarryDynamics.evaluate(
            peel: 1.0,
            velocity: CGSize(width: 500, height: -300),
            secondsSinceDetach: 0.0,
            reduceMotion: false
        )
        let settled = PuffyCarryDynamics.evaluate(
            peel: 1.0,
            velocity: CGSize(width: 1800, height: 0),
            secondsSinceDetach: 0.6,
            reduceMotion: false
        )
        XCTAssertGreaterThan(initial.altitude, 10)
        XCTAssertGreaterThan(settled.altitude, 15)
        XCTAssertGreaterThanOrEqual(settled.tiltDegrees, -9)
        XCTAssertLessThanOrEqual(settled.tiltDegrees, 9)
        XCTAssertGreaterThanOrEqual(settled.glossShift.width, -0.28)
        XCTAssertLessThanOrEqual(settled.glossShift.width, 0.28)
        XCTAssertGreaterThan(initial.recoilScale.width, 1.06)
        XCTAssertLessThan(initial.recoilScale.height, 0.96)
        XCTAssertEqual(settled.recoilScale.width, 1.05, accuracy: 0.01)
        XCTAssertEqual(settled.recoilScale.height, 1.05, accuracy: 0.01)

        let reduced = PuffyCarryDynamics.evaluate(
            peel: 1.0,
            velocity: CGSize(width: 500, height: -300),
            secondsSinceDetach: 0.05,
            reduceMotion: true
        )
        XCTAssertEqual(reduced.altitude, 0)
        XCTAssertEqual(reduced.tiltDegrees, 0)
        XCTAssertEqual(reduced.glossShift, .zero)
        XCTAssertEqual(reduced.recoilScale, CGSize(width: 1, height: 1))
    }

    func testSeatedPokeScaleAndDynamicShadowRespondToPress() {
        let pressed = PuffyPeelProfile.seatedPokeScale(pressing: true, reduced: false)
        XCTAssertGreaterThan(pressed.width, 1.0)
        XCTAssertLessThan(pressed.height, 1.0)
        XCTAssertEqual(PuffyPeelProfile.seatedPokeScale(pressing: true, reduced: true), CGSize(width: 1, height: 1))

        let pressShadow = PuffyPeelProfile.dynamicShadow(rise: 0, side: 120, pressing: true)
        let restShadow = PuffyPeelProfile.dynamicShadow(rise: 0, side: 120, pressing: false)
        let liftShadow = PuffyPeelProfile.dynamicShadow(rise: 16, side: 120, pressing: false)
        XCTAssertLessThan(pressShadow.dy, restShadow.dy)
        XCTAssertGreaterThan(liftShadow.dy, restShadow.dy)
        XCTAssertGreaterThan(liftShadow.radius, restShadow.radius)
    }
}
