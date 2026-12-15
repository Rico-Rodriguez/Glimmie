import XCTest
@testable import Glimmie

final class BubbleGardenRoomTests: XCTestCase {
    func testWandSweepAimsWithoutStackingAndPondAreaScales() throws {
        let size = CGSize(width: 640, height: 360)
        XCTAssertNil(BubbleGardenLayout.aimedSpawn(.zero, occupied: [], in: size))
        let swing = CGSize(width: -90, height: 95)
        let p = try XCTUnwrap(BubbleGardenLayout.aimedSpawn(swing, occupied: [], in: size))
        XCTAssertLessThan(p.x, size.width * 0.76)
        XCTAssertGreaterThan(p.y, size.height * 0.30)
        XCTAssertNil(BubbleGardenLayout.aimedSpawn(swing, occupied: [p], in: size))
        XCTAssertTrue(BubbleGardenLayout.isOverPond(CGPoint(x: 0.82 * size.width, y: 0.87 * size.height), in: size))
        XCTAssertFalse(BubbleGardenLayout.isOverPond(CGPoint(x: 0.2 * size.width, y: 0.87 * size.height), in: size))
    }

    func testRefillingAFreeSlotDoesNotHideTheUnpoppedBubble() {
        for size in [CGSize(width: 568, height: 261), CGSize(width: 1024, height: 709)] {
            let points = BubbleGardenLayout.origins.map { BubbleGardenLayout.point($0, in: size) }
            for vacant in points.indices {
                var occupied = points
                let free = occupied.remove(at: vacant)
                let spawned = BubbleGardenLayout.spawn(sequence: points.count, occupied: occupied, in: size)
                XCTAssertEqual(spawned, free)
            }
        }
    }

    func testSeparateDrawerRouteAndPictorialSpawnLayout() {
        let id = BubbleGardenGame.entry.id
        XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
        XCTAssertFalse(GameRegistry.all.contains { $0.id == id })
        XCTAssertEqual(BubbleGardenLayout.origins.count, 7)
        let phone = CGSize(width: 667, height: 316)
        let radius = BubbleGardenLayout.radius(phone)
        XCTAssertGreaterThanOrEqual(radius * 2, 44)
        let first = BubbleGardenLayout.point(BubbleGardenLayout.origins[0], in: phone)
        XCTAssertEqual(first.x, 186.76, accuracy: 0.001)
        XCTAssertEqual(first.y, 158, accuracy: 0.001)
        for size in [phone, CGSize(width: 1024, height: 709)] {
            let side = BubbleGardenLayout.radius(size) * 1.75
            let topLeft = BubbleGardenLayout.revealCenter(.zero, in: size)
            XCTAssertGreaterThanOrEqual(topLeft.x, side / 2)
            XCTAssertGreaterThanOrEqual(topLeft.y, side * 0.8)
        }
    }

    func testBottleIsGroundedAndNoGroundRevealFloatsOrLandsInPondWater() {
        for size in [CGSize(width: 667, height: 316), CGSize(width: 1024, height: 709)] {
            let bottle = BubbleGardenLayout.bottleFrame(in: size)
            XCTAssertGreaterThanOrEqual(bottle.minX, 12)
            XCTAssertLessThanOrEqual(bottle.maxY, size.height)
            XCTAssertGreaterThan(bottle.maxY, size.height * 0.90, "Bottle must rest grounded near lower meadow")

            let wandRest = BubbleGardenLayout.wandRestPosition(in: size)
            let mouth = BubbleGardenLayout.bottleMouthCenter(in: size)
            XCTAssertLessThan(hypot(wandRest.x - mouth.x, wandRest.y - mouth.y), bottle.height)

            for scene in BubbleGardenScene.allCases {
                // Popping a ground flower in high sky or directly over pond still seats cleanly on grass!
                for rawPop in [
                    CGPoint(x: size.width * 0.50, y: size.height * 0.14),
                    CGPoint(x: size.width * 0.82, y: size.height * 0.86),
                    CGPoint(x: bottle.midX, y: bottle.midY)
                ] {
                    let daisySeat = BubbleGardenLayout.seatedRevealCenter(rawPop, kind: .daisy, scene: scene, occupied: [], in: size)
                    let horizon = BubbleGardenLayout.groundHorizonY(at: daisySeat.x, scene: scene, in: size)
                    XCTAssertGreaterThanOrEqual(daisySeat.y, horizon - 0.5, "\(scene) ground reveal floated above horizon")
                    XCTAssertFalse(BubbleGardenLayout.isOverPond(daisySeat, in: size), "\(scene) ground reveal landed in pond")
                    XCTAssertFalse(bottle.contains(daisySeat), "\(scene) reveal overlapped soap bottle")
                    if scene == .pond {
                        XCTAssertFalse(daisySeat.x > size.width * 0.42 && daisySeat.y > size.height * 0.53,
                                       "Pond ground reveal must stay out of Cedar Bridge lagoon")
                    }
                }

                // Butterflies fly in upper garden air above ground horizon
                let bfSeat = BubbleGardenLayout.seatedRevealCenter(
                    CGPoint(x: size.width * 0.55, y: size.height * 0.88),
                    kind: .butterfly,
                    scene: scene,
                    occupied: [],
                    in: size
                )
                XCTAssertLessThan(bfSeat.y, BubbleGardenLayout.groundHorizonY(at: bfSeat.x, scene: scene, in: size))
            }
        }
    }
}
