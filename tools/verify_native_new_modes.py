"""Run portable new-mode XCTest cases with Swift 6 on Linux.

Parse the actual Swift files first. Compile logic in a temporary directory
with no app lifecycle, SwiftUI renderer, physical output, rewards or Combine.
Route names come from the registry and the six entry declarations. The other
drawer names are fixture data for layout tests. UIKit tests need Xcode.
"""
import json
import re
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "App/Sources"
TESTS = ROOT / "Tests"
GAMES = SRC / "Games"
TIDY = GAMES / "Tidy"
MODES = ("WaterPaint", "WindowFog", "BubbleGarden", "FeltBoard", "PuffySticker")


def folder(mode):
    return GAMES / ("PuffyStickers" if mode == "PuffySticker" else mode)


def read(file):
    return file.read_text(encoding="utf-8")


def section(path, start, end):
    text = read(path)
    i = text.index(start)
    return text[i:text.index(end, i)]


def parse():
    files = [*sorted((SRC / "Drawer").glob("*.swift")), GAMES / "PlayControlFeedback.swift",
             GAMES / "PuffyContent/PuffyContentCatalog.swift", TIDY / "TidyGame.swift",
             *sorted(TIDY.glob("Unpacking*.swift")), TESTS / "TidyTests.swift",
             TESTS / "DrawerLayoutTests.swift", TESTS / "RevealPlateLayoutTests.swift"]
    for mode in MODES:
        files.extend(sorted(folder(mode).glob("*.swift")))
    for prefix in ("Puffy", "Unpacking", *MODES[:-1]):
        files.extend(sorted(TESTS.glob(prefix + "*Tests.swift")))
    subprocess.run(["swiftc", "-frontend", "-parse", *files], check=True)
    print(f"Parsed {len(files)} Swift files", flush=True)


def drawer():
    registry = read(SRC / "Drawer/GameRegistry.swift")
    legacy, standalone = registry.split("static let drawerEntries:")
    ids = {"PotionGame": "potionlab"}
    ids["TidyGame"] = re.search(r'static let id = "([^"]+)"', read(TIDY / "TidyGame.swift"))[1]
    for mode in MODES:
        entry = mode + ("Game" if mode == "PuffySticker" else "Room") + ".swift"
        code = read(folder(mode) / entry)
        ids[mode + "Game"] = re.search(r'GameEntry\(\s*id: "([^"]+)"', code)[1]

    def names(text):
        return [ids.get(key, key[:-4].lower()) for key in re.findall(r"(\w+Game)\.entry", text)]

    base, extra = names(legacy), names(standalone)
    view = SRC / "Drawer/DrawerView.swift"
    return f"""import Foundation
enum GameRegistry {{
    struct Entry {{ let id: String }}
    static let all: [Entry] = {json.dumps(base)}.map(Entry.init)
    static let drawerEntries: [Entry] = all + {json.dumps(extra)}.map(Entry.init)
}}
""" + section(view, "enum DrawerFocus", "/// The home") + section(
        view, "struct DrawerLayout", "private struct SoundMuteButton")


# Test boundaries for the Unpacking simulation. Payment and collection
# tests are deliberately excluded. Unexpected reward attempts fail closed.
BOUNDARIES = """
protocol ObservableObject {}
enum AccessColor { static func words(_ symbol: String) -> String { symbol } }
@propertyWrapper struct Published<T> { var wrappedValue: T }
struct CGVector { let dx, dy: CGFloat }
struct TRGB {
    static let white = TRGB(0)
    init(_ i: UInt32) {}
    var light: TRGB { self }
}
enum TidyPalette {
    static func c(_ i: Int) -> TRGB { TRGB(0) }
    static let colors = Array(repeating: TRGB(0), count: 8)
}
enum TidyGame { static let id = "tidy" }
struct Coins {
    static let shared = Coins()
    func earnOnce(_ n: Int, receipt: UUID, game: String) -> Bool { false }
}
struct TidySound {
    static let shared = TidySound()
    enum Impact { case rigid, soft, light }
    func play(_ s: TidySFX, volume: Float = 1, rate: Float = 1) {}
    func haptic(_ style: Impact) {}
    func place(_ mat: TidyMaterial, volume: Float = 1, rate: Float = 1) {}
    func success() {}
}
struct Sound {
    static let shared = Sound()
    func play(_ s: SFX, volume: Float = 1) {}
}
enum TidyWorld {
    static let hasStarBroom = false
    static func rewardReceipt(roomIndex: Int, unpacking: Bool) -> UUID { UUID() }
}
enum TidyFind: String { case firstRoom, kitchenWhiz, cozyCloset, toyMaster, tidyChampion }
struct StickerBook {
    static let shared = StickerBook()
    func checkpoint(game: String, ids: [String]) -> Bool { false }
}
"""


def run(host):
    suites = []

    def put(name, source):
        text = source.replace("import SwiftUI", "import Foundation").replace("import UIKit", "")
        text = text.replace("import CoreGraphics", "import Foundation").replace("import Combine", "")
        text = text.replace("import AVFoundation", "").replace("@testable import Glimmie", "")
        (host / name).write_text(text, encoding="utf-8")

    def copy(path):
        put(path.name, read(path))

    def suite(name, code=None):
        if code is None:
            code = read(TESTS / (name + ".swift"))
        methods = re.findall(r"func (test\w+)\(", code)
        if not methods:
            raise ValueError("No tests found in " + name)
        put(name + ".swift", code)
        cases = ", ".join(f'("{m}", {name}.{m})' for m in methods)
        suites.append(f"testCase([{cases}])")

    (host / "Games").mkdir()
    (host / "Games/PuffyContent").symlink_to(ROOT / "App/Resources/Games/PuffyContent")
    put("Drawer.swift", drawer())
    copy(SRC / "Shared/GameStorage.swift")
    copy(SRC / "Shared/FingerLift.swift")
    copy(GAMES / "PuffyContent/PuffyContentCatalog.swift")
    copy(GAMES / "PuffyStickers/PuffyStickerContact.swift")
    copy(GAMES / "PuffyStickers/PuffyMannequinSnap.swift")
    copy(GAMES / "PuffyStickers/PuffyPrincessStore.swift")
    copy(GAMES / "PuffyStickers/PuffyPrincessPlayGeometry.swift")
    copy(GAMES / "WaterPaint/RevealPlateLayout.swift")
    for name in ("PuffyContactTests", "PuffyMannequinSnapTests", "PuffyPrincessStoreTests",
                 "PuffyPrincessPlayGeometryTests", "PuffyStickerRoomTests", "PuffyStickerSoundTests",
                 "RevealPlateLayoutTests", "DrawerLayoutTests", "WindowFogDetailsTests"):
        suite(name)

    for mode in MODES:
        def part(suffix, end, close=""):
            f = folder(mode) / (mode + suffix + ".swift")
            text = read(f)
            return text[:text.index(end)] + close

        copy(folder(mode) / (mode + "Store.swift"))
        suite(mode + "StoreTests")
        cues = part("Feedback", "    private static func play", "}\n")
        cues = re.sub(r"= \w+Feedback.play\w+", "= { _ in }", cues)
        put(mode + "Feedback.swift", cues)
        suite(mode + "FeedbackTests")
        if mode in ("BubbleGarden", "FeltBoard"):
            kind = "enum " if mode == "BubbleGarden" else "struct "
            layout = section(folder(mode) / (mode + "Room.swift"), kind + mode + "Layout",
                             "private struct " + mode + "Room")
            put(mode + "Layout.swift", "import Foundation\n" + layout +
                f"enum {mode}Game {{ static let entry = GameRegistry.Entry(id: {mode}Store.gameID) }}")
            copy(folder(mode) / (mode + "Motion.swift"))
            suite(mode + "RoomTests")
        if mode == "PuffySticker":
            put(mode + "Motion.swift", part("Motion", "/// One resolved"))
        if mode in ("FeltBoard", "PuffySticker"):
            put(mode + "Sound.swift", part("Sound", "final class "))
        if mode in ("FeltBoard", "PuffySticker", "BubbleGarden"):
            suite(mode + "MotionTests")
        if mode == "WindowFog":
            put("WindowFogDetails.swift", part("Details", "    static func draw", "}\n"))

    chrome = SRC / "Shared/GameChrome.swift"
    put("Simulation.swift", "\n".join([
        "import Foundation", BOUNDARIES,
        section(chrome, "enum GameChromeLayout", "/// A flat, drawn"),
        section(chrome, "struct GameStageMap", "\n}\n") + "\n}",
        section(TIDY / "UnpackingRooms.swift", "enum UnpackingRooms", "// MARK: - Storybook"),
        section(TIDY / "UnpackingView.swift", "struct UnpackingViewportMap", "private struct UnpackingViewport"),
        section(TIDY / "TidyItems.swift", "enum TidyMaterial", "// MARK: - Paint"),
        section(TIDY / "TidyWorld.swift", "struct TVec", "struct TCircle"),
        section(TIDY / "TidyWorld.swift", "struct TidyRing", "final class TidyWorld"),
        section(TIDY / "TidyGame.swift", "enum TidySFX", "/// Tidy Up"),
        section(SRC / "Shared/Sound.swift", "enum SFX", "\n}") + "\n}",
    ]))
    for suffix in ("SeatFeedback", "Model", "World"):
        copy(TIDY / ("Unpacking" + suffix + ".swift"))
    for suffix in ("SeatFeedback", "Recovery", "Viewport"):
        suite("Unpacking" + suffix + "Tests")
    methods = re.findall(r"    func test(?:Unpacking(?:Keeps|BoxTap|FreeForm|Assist|Selects)|ReUnpack).*?\n    }\n",
                         read(TESTS / "TidyTests.swift"), flags=re.S)
    if len(methods) != 6:
        raise ValueError("Review portable Unpacking test selection")
    suite("RoomLogicTests", "import XCTest\nfinal class RoomLogicTests: XCTestCase {\n" + "".join(methods) + "}\n")
    put("main.swift", "import XCTest\nXCTMain([\n" + ",\n".join(suites) + "])\n")
    binary = host / "check"
    subprocess.run(["swiftc", "-swift-version", "5", "-whole-module-optimization",
                    "-Xfrontend", "-warn-long-expression-type-checking=500",
                    *sorted(host.glob("*.swift")), "-o", binary], check=True)
    subprocess.run([binary], check=True)


if __name__ == "__main__":
    parse()
    with tempfile.TemporaryDirectory() as work:
        run(Path(work).resolve())
