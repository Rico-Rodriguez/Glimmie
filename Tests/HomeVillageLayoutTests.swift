import Foundation
import CoreGraphics
import XCTest
@testable import Glimmie

final class HomeVillageLayoutTests: XCTestCase {
    func testFourNeighborhoodsCoverAllSeventeenLiveRoutesWithZeroDuplicatesOrRetiredIDs() {
        let liveRoutes = [
            "dressup", "coloring", "petvet", "bakery", "icecream", "pizza", "garden",
            "spa", "aquarium", "potionlab", "salon", "tidy", "fairies",
            "puffy-stickers", "window-fog", "bubble-garden", "felt-board"
        ]
        let ordered = HomeVillageLayout.ordered(liveRoutes)
        XCTAssertEqual(ordered.count, 17)
        XCTAssertEqual(Set(ordered), Set(liveRoutes))
        XCTAssertFalse(ordered.contains("water-paint"))
        XCTAssertEqual(HomeNeighborhood.meadow.roomIDs, ["puffy-stickers", "felt-board", "bubble-garden", "window-fog"])
        XCTAssertEqual(HomeNeighborhood.allOrderedRoomIDs.count, 17)
        XCTAssertEqual(Set(HomeNeighborhood.allOrderedRoomIDs), Set(liveRoutes))

        for id in liveRoutes {
            XCTAssertNotNil(HomeVillageLayout.neighborhood(for: id), id)
        }
        XCTAssertNil(HomeVillageLayout.neighborhood(for: "water-paint"))
        XCTAssertNil(HomeVillageLayout.neighborhood(for: "not-a-room"))

        XCTAssertEqual(HomeNeighborhood.meadow.next(), .terrace)
        XCTAssertEqual(HomeNeighborhood.creek.next(), .meadow)
        XCTAssertEqual(HomeNeighborhood.meadow.previous(), .creek)
    }

    func testCottagesSeatSolidlyOnPathWithoutOverlapAndClearMascotAcrossViewports() {
        let windows = [
            CGSize(width: 568, height: 320),
            CGSize(width: 667, height: 375),
            CGSize(width: 1024, height: 768),
            CGSize(width: 1194, height: 834)
        ]

        for window in windows {
            let chrome = HomeVillageLayout.chromeHeight(for: window)
            XCTAssertEqual(chrome, window.height >= 500 ? 74 : 58)
            let stageSize = CGSize(width: window.width, height: window.height - chrome)
            let layout = HomeVillageLayout(size: stageSize)

            for count in [4, 5] {
                var rects: [CGRect] = []
                for idx in 0..<count {
                    let rect = layout.cottageRect(at: idx, count: count)
                    XCTAssertGreaterThanOrEqual(rect.width, 90, "\(window) count=\(count)")
                    XCTAssertGreaterThan(rect.minX, 0)
                    XCTAssertLessThan(rect.maxX, stageSize.width)
                    XCTAssertGreaterThan(rect.minY, 0)
                    XCTAssertEqual(rect.maxY, layout.doorFoot, accuracy: 0.001)
                    rects.append(rect)
                }
                for idx in 0..<(count - 1) {
                    XCTAssertLessThan(rects[idx].maxX, rects[idx + 1].minX)
                }
            }

            let mascot = layout.mascotRect
            XCTAssertGreaterThanOrEqual(mascot.minY, layout.doorFoot)
            XCTAssertLessThanOrEqual(mascot.maxY, stageSize.height)
            XCTAssertGreaterThanOrEqual(mascot.width, 54)

            let backdropRect = HomeVillageLayout.backdropDrawRect(
                imageSize: CGSize(width: 2048, height: 1536),
                in: CGRect(origin: .zero, size: stageSize)
            )
            XCTAssertLessThanOrEqual(backdropRect.minX, 0.001)
            XCTAssertGreaterThanOrEqual(backdropRect.maxX, stageSize.width - 0.001)
            XCTAssertLessThanOrEqual(backdropRect.minY, 0.001)
            XCTAssertGreaterThanOrEqual(backdropRect.maxY, stageSize.height - 0.001)
        }
    }

    func testAllWorldsPictureShelfFitsAllSeventeenRoomsWithZeroScrollAndZeroOverlap() {
        let stages: [(CGSize, CGFloat, Bool)] = [
            (CGSize(width: 568, height: 262), 72, false),
            (CGSize(width: 667, height: 317), 88, false),
            (CGSize(width: 1024, height: 694), 130, true),
            (CGSize(width: 1194, height: 760), 130, true)
        ]

        for (stageSize, minCardSide, expectBookmarks) in stages {
            let shelf = ShelfGridLayout(size: stageSize)
            XCTAssertEqual(shelf.showLaneBookmarks, expectBookmarks)
            XCTAssertEqual(shelf.rows.flatMap(\.roomIDs).count, 17)
            XCTAssertGreaterThanOrEqual(shelf.cardSize.width, minCardSide, "\(stageSize)")
            XCTAssertGreaterThanOrEqual(shelf.cardSize.height, minCardSide, "\(stageSize)")

            var placed: [CGRect] = []
            for rIdx in shelf.rows.indices {
                if let bm = shelf.bookmarkRect(row: rIdx) {
                    XCTAssertGreaterThanOrEqual(bm.minX, 0)
                    XCTAssertLessThanOrEqual(bm.maxY, stageSize.height)
                }
                for cIdx in shelf.rows[rIdx].roomIDs.indices {
                    let rect = shelf.cardRect(row: rIdx, column: cIdx)
                    XCTAssertGreaterThanOrEqual(rect.minX, 0)
                    XCTAssertLessThanOrEqual(rect.maxX, stageSize.width)
                    XCTAssertGreaterThanOrEqual(rect.minY, 0)
                    XCTAssertLessThanOrEqual(rect.maxY + shelf.plankHeight, stageSize.height + 0.001)
                    for prev in placed {
                        XCTAssertFalse(prev.intersects(rect), "Overlap in \(stageSize)")
                    }
                    placed.append(rect)
                }
            }
            XCTAssertEqual(placed.count, 17)
        }
    }
}
