import XCTest
@testable import Glimmie

final class DrawerLayoutTests: XCTestCase {
    func testDrawerFirstValidReleaseOwnsTheRoomAndItsFeedback() {
        var route = DrawerLayout.LaunchGate()
        XCTAssertFalse(route.claim("retired-room", valid: false))
        XCTAssertNil(route.destination)
        XCTAssertTrue(route.claim("pizza", valid: true))
        XCTAssertFalse(route.claim("pizza", valid: true))
        XCTAssertFalse(route.claim("aquarium", valid: true))
        XCTAssertEqual(route.destination, "pizza")

        // Returning home creates a fresh drawer appearance.
        var returned = DrawerLayout.LaunchGate()
        XCTAssertTrue(returned.claim("aquarium", valid: true))
    }

    func testCompactReturnCoversDirectStationRoutes() {
        for id in ["tidy", "puffy-stickers", "water-paint", "window-fog", "bubble-garden", "felt-board"] {
            XCTAssertEqual(GameRegistry.drawerEntries.filter { $0.id == id }.count, 1)
            XCTAssertEqual(DrawerLayout.stationReturnTarget(id), id)
        }
        for id in ["petvet", "bakery", "tidy", "garden", "aquarium", "icecream", "pizza", "potionlab"] {
            XCTAssertTrue(GameRegistry.all.contains { $0.id == id })
            XCTAssertEqual(DrawerLayout.stationReturnTarget(id), id)
        }
        XCTAssertNil(DrawerLayout.stationReturnTarget(nil))
        XCTAssertNil(DrawerLayout.stationReturnTarget("not-a-room"))
    }
    func testCollectionReturnTargetsCannotCollideWithChapterIDs() {
        let targets: Set<DrawerFocus> = [.shop, .book, .chapter("shop"), .chapter("book")]
        XCTAssertEqual(targets.count, 4)
    }

    func testTopBarReservesRealTouchAreaInShortLandscapes() {
        for window in [CGSize(width: 568, height: 320), CGSize(width: 667, height: 375),
                       CGSize(width: 724, height: 354), CGSize(width: 1194, height: 790)] {
            let s = GameStageMap(size: window).scale
            let home = GameChromeLayout.controlSide(64, scale: s, minimum: 48)
            let side = GameChromeLayout.controlSide(64, scale: s)
            let gap = GameChromeLayout.controlGap(scale: s)
            XCTAssertGreaterThanOrEqual(home * s, 48)
            XCTAssertGreaterThanOrEqual(side * s, 44)
            XCTAssertGreaterThanOrEqual(gap * s, 7)
            XCTAssertLessThan((home + 4 * side + 4 * gap + 44) * s, window.width)
        }
        XCTAssertEqual(GameChromeLayout.controlSide(76, scale: 1), 76)
        XCTAssertEqual(GameChromeLayout.spokenAction("xmark"), "Close")
        XCTAssertEqual(GameChromeLayout.spokenAction("arrow.uturn.backward"), "Undo")
    }

    func testDrawerSpeaksEarnedStateWithoutReadingAnIcon() {
        XCTAssertEqual(DrawerLayout.purseLabel(1, affordable: false), "1 coin")
        XCTAssertEqual(DrawerLayout.purseLabel(8, affordable: true), "8 coins, treasure available")
        XCTAssertEqual(DrawerLayout.chapterValue(newSticker: true, newTreasure: true, complete: true),
                       "New sticker, New treasure, Sticker page complete")
        XCTAssertEqual(DrawerLayout.chapterValue(newSticker: false, newTreasure: false, complete: false), "")
    }

    /// Grid area on an 11-inch iPad in landscape, under the title.
    private let ipad11 = CGSize(width: 1194, height: 760)
    /// Grid area on an iPad mini in landscape, under the title.
    private let mini = CGSize(width: 1133, height: 680)

    /// Every game in the drawer today is on one screen, with no scrolling, even on the smallest iPad.
    func testAllGamesFitOnOneScreen() {
        for size in [ipad11, mini] {
            let n = GameRegistry.drawerEntries.count
            let layout = DrawerLayout.best(count: n, in: size)
            XCTAssertGreaterThanOrEqual(layout.tile, DrawerLayout.minFitTile, "\(size)")
            let rows = (n + layout.columns - 1) / layout.columns
            let height = CGFloat(rows) * (layout.tile + DrawerLayout.labelHeight)
                + CGFloat(rows - 1) * DrawerLayout.rowSpacing + DrawerLayout.verticalPadding * 2
            XCTAssertLessThanOrEqual(height, size.height, "\(size)")
        }
    }

    func testNineGamesFitOnOneScreen() {
        let layout = DrawerLayout.best(count: 9, in: ipad11)
        XCTAssertGreaterThanOrEqual(layout.tile, DrawerLayout.minFitTile)
        let rows = (9 + layout.columns - 1) / layout.columns
        let height = CGFloat(rows) * (layout.tile + DrawerLayout.labelHeight)
            + CGFloat(rows - 1) * DrawerLayout.rowSpacing + DrawerLayout.verticalPadding * 2
        XCTAssertLessThanOrEqual(height, ipad11.height)
    }

    func testShortLandscapeWindowsKeepTheWholeCatalogInReach() {
        for size in [CGSize(width: 568, height: 230), CGSize(width: 667, height: 285),
                     CGSize(width: 724, height: 272), CGSize(width: 746, height: 287),
                     CGSize(width: 960, height: 625)] {
            for count in [4, 9, 12, 13, GameRegistry.drawerEntries.count] {
                let grid = DrawerLayout.best(count: count, in: size)
                let rows = DrawerLayout.rows(count: count, columns: grid.columns)
                XCTAssertFalse(grid.needsScroll)
                XCTAssertGreaterThanOrEqual(grid.tile, 64)
                let width = CGFloat(grid.columns) * (grid.tile + grid.columnGap) - grid.columnGap
                let height = CGFloat(rows.count) * (grid.tile + grid.rowGap + DrawerLayout.labelHeight) - grid.rowGap
                XCTAssertLessThanOrEqual(width + 2 * grid.gutter, size.width)
                XCTAssertLessThanOrEqual(height + 2 * grid.verticalInset, size.height)
            }
        }
    }

    func testManyGamesKeepBigTilesAndScroll() {
        let layout = DrawerLayout.best(count: 24, in: ipad11)
        XCTAssertGreaterThanOrEqual(layout.tile, DrawerLayout.scrollTile)
        XCTAssertGreaterThan(layout.columns, 1)
    }

    func testGridFitsTheWidth() {
        for size in [ipad11, CGSize(width: 834, height: 1050), CGSize(width: 1366, height: 880), CGSize(width: 700, height: 600)] {
            for count in [1, 4, 9, 12, 20] {
                let l = DrawerLayout.best(count: count, in: size)
                let width = CGFloat(l.columns) * l.tile + CGFloat(l.columns - 1) * l.columnGap
                XCTAssertLessThanOrEqual(width, size.width, "\(count) games in \(size)")
                XCTAssertLessThanOrEqual(l.tile, DrawerLayout.maxTile)
            }
        }
    }

    func testBalancedCenteredRowsForTwelveAndThirteenTiles() {
        XCTAssertEqual(DrawerLayout.rows(count: 0, columns: 4), [])
        XCTAssertEqual(DrawerLayout.rows(count: 11, columns: 4), [4, 4, 3])
        XCTAssertEqual(DrawerLayout.rows(count: 12, columns: 4), [4, 4, 4])
        XCTAssertEqual(DrawerLayout.rows(count: 13, columns: 5), [5, 4, 4])
        XCTAssertEqual(DrawerLayout.rows(count: 13, columns: 4), [4, 3, 3, 3])

        let split12 = DrawerLayout.split(Array(0..<12), columns: 4)
        XCTAssertEqual(split12.map(\.count), [4, 4, 4])
        XCTAssertEqual(split12.flatMap { $0 }, Array(0..<12))

        let split13 = DrawerLayout.split(Array(0..<13), columns: 5)
        XCTAssertEqual(split13.map(\.count), [5, 4, 4])
        XCTAssertEqual(split13.flatMap { $0 }, Array(0..<13))
    }

    func testTwelveAndThirteenTilesFitBalancedOnIPadSizes() {
        for count in [12, 13] {
            for size in [ipad11, mini] {
                let layout = DrawerLayout.best(count: count, in: size)
                let rows = DrawerLayout.rows(count: count, columns: layout.columns)
                XCTAssertEqual(rows.reduce(0, +), count)
                XCTAssertLessThanOrEqual((rows.max() ?? 0) - (rows.min() ?? 0), 1)
                XCTAssertLessThanOrEqual(rows.max() ?? 0, layout.columns)
                XCTAssertGreaterThanOrEqual(layout.tile, DrawerLayout.minFitTile, "\(count) in \(size)")
                let height = CGFloat(rows.count) * (layout.tile + DrawerLayout.labelHeight)
                    + CGFloat(rows.count - 1) * DrawerLayout.rowSpacing + DrawerLayout.verticalPadding * 2
                XCTAssertLessThanOrEqual(height, size.height, "\(count) in \(size)")
            }
        }
    }
}
