"""Run the native purse acknowledgment regression with external I/O and AV stubs."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
COINS = (ROOT / "App/Sources/Shared/Coins.swift").read_text(encoding="utf-8")
TESTS = (ROOT / "Tests/CoinsTests.swift").read_text(encoding="utf-8")
name = "testCollectionAcknowledgmentKeepsBadgeUntilACombinedSaveSucceeds"
source = COINS.split("// MARK: - One coin", 1)[0]
source = source.replace("import SwiftUI", "").replace(": ObservableObject", "").replace("@Published ", "")
start = TESTS.index(f"    func {name}(")
end = TESTS.index("\n    func ", start + 1)
stub = """
import Foundation
import XCTest
enum GameStorage {
    static func load<T>(_ type: T.Type, game: String, file: String) -> T? { nil }
    static func save<T>(_ value: T, game: String, file: String) -> Bool { true }
    static func saveAsync<T>(_ value: T, game: String, file: String) {}
    static func isRetiredGameRecord(_ id: String) -> Bool { false }
}
final class Sound {
    enum Cue { case coin, till }
    static let shared = Sound()
    let feedbackEpoch: UInt64 = 0
    func play(_ cue: Cue, volume: Double) {}
    func tap() {}
}
enum Treasures {
    struct Item { let id: String; let price: Int }
    static let all: [Item] = []
    static func items(for game: String) -> [Item] { [] }
}
"""
program = stub + source + "\nfinal class PurseHost: XCTestCase {\n" + TESTS[start:end] + "\n}\n"
program += f'XCTMain([testCase([("{name}", PurseHost.{name})])])'
assert "game.map { !reduceMotion && coins.isAnimating(game: $0) } ?? false" in COINS
subprocess.run(["docker", "run", "--rm", "--pull=never", "--network", "none",
                "-i", "swift:6.0", "swift", "-D", "DEBUG", "-"],
               check=True, input=program.encode("utf-8"))
