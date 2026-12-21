import XCTest
import WebKit
@testable import Glimmie

final class ActivityBookTests: XCTestCase {
    func testBookResourcesAndLegacyArtwork() throws {
        let url = try XCTUnwrap(BookState.entry)
        for name in ["book.js", "book.css", "play.js", "closet.js", "picnic.js", "puzzle.js", "rig.js", "room.png", "hill.png", "lake.png", "worlds.png"] {
            XCTAssertTrue(FileManager.default.fileExists(atPath: url.deletingLastPathComponent().appendingPathComponent(name).path), name)
        }
        XCTAssertNotNil(GameFiles.url("pages", "json", game: "Coloring"))
        XCTAssertNotNil(GameFiles.url("storybook-coloring", "json", game: "Storybook"))
        XCTAssertEqual(ColoringGallery.gameID, "coloring")
        XCTAssertNotNil(SpriteAtlas.coloring.rootURL)
        XCTAssertNotNil(Bundle.main.url(forResource: "graphite", withExtension: "caf")
                        ?? Bundle.main.url(forResource: "graphite", withExtension: "wav"))
    }

    @MainActor
    func testInstalledBookOpensEveryPicture() async throws {
        var openedColoring = false
        let coordinator = BookHost.Coordinator { openedColoring = true }
        let view = BookHost.makeBrowser(coordinator: coordinator)
        view.frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        defer { BookHost.dismantleUIView(view, coordinator: coordinator) }
        for _ in 0..<150 {
            if !view.isLoading, view.url != nil { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        XCTAssertEqual(view.url?.lastPathComponent, "index.html")
        let result = try await view.evaluateJavaScript("""
        (() => {
          const open = key => document.querySelector('[data-goto="' + key + '"]').click();
          open('dress');
          const hat = document.getElementById('hat').getBoundingClientRect().width > 0;
          go('home'); open('stickers');
          const stickers = document.querySelectorAll('#sheet .puffy').length;
          go('home'); open('puzzle');
          const pieces = jigsaw.state().tiles.length;
          go('home'); open('color');
          return hat && stickers === 23 && [6,12,24].includes(pieces);
        })()
        """)
        XCTAssertEqual(result as? Bool, true)
        for _ in 0..<20 {
            if openedColoring { break }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        XCTAssertTrue(openedColoring)
    }
    func testSnapshotEnvelope() {
        XCTAssertTrue(BookState.valid(Data(#"{"v":1,"dress":{}}"#.utf8)))
        XCTAssertFalse(BookState.valid(Data(#"{"v":2}"#.utf8)))
        XCTAssertFalse(BookState.valid(Data("[]".utf8)))
        XCTAssertFalse(BookState.valid(Data(repeating: 1, count: 128_000)))
    }
}
