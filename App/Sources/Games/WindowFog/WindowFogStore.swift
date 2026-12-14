import Combine
import Foundation

enum WindowFogScene: String, CaseIterable, Codable, Identifiable {
    case garden, lantern, seaside
    var id: String { rawValue }
}

struct WindowFogPoint: Equatable {
    let x, y: Double
}

enum WindowFogMask {
    static let columns = 96
    static let rows = 72
    static let count = columns * rows
    static let maxSamples = 2048

    static func nextPatch(excluding cleared: Set<Int>) -> Int? {
        for y in stride(from: 3, to: rows, by: 5) {
            for x in stride(from: 3, to: columns, by: 5) {
                let index = y * columns + x
                if !cleared.contains(index) { return index }
            }
        }
        return (0..<count).first { !cleared.contains($0) }
    }

    // Rasterize a normalized gesture as connected circles. Each new gesture
    // begins with a fresh point; no line crosses an earlier finger-up.
    static func cells(for points: [WindowFogPoint]) -> Set<Int> {
        guard let first = points.first, points.count <= maxSamples,
              points.allSatisfy({ (0...1).contains($0.x) && (0...1).contains($0.y) }) else { return [] }
        var mask = Set<Int>()
        func stamp(_ x: Double, _ y: Double) {
            let col = Int(x.rounded()), row = Int(y.rounded())
            for dy in -3...3 where (0..<rows).contains(row + dy) {
                for dx in -3...3 where dx * dx + dy * dy <= 9 && (0..<columns).contains(col + dx) {
                    mask.insert((row + dy) * columns + col + dx)
                }
            }
        }
        func grid(_ p: WindowFogPoint) -> (Double, Double) {
            (p.x * Double(columns - 1), p.y * Double(rows - 1))
        }
        var start = grid(first)
        stamp(start.0, start.1)
        for end in points.dropFirst() {
            let finish = grid(end)
            // Canonicalize endpoints to make even an exact half-cell reverse identically.
            let a = start.0 < finish.0 || (start.0 == finish.0 && start.1 <= finish.1) ? start : finish
            let b = a == start ? finish : start
            let dx = b.0 - a.0, dy = b.1 - a.1
            let steps = max(1, Int(ceil(max(abs(dx), abs(dy)))))
            stamp(a.0, a.1)
            for step in 1...steps {
                let t = Double(step) / Double(steps)
                stamp(a.0 + dx * t, a.1 + dy * t)
            }
            start = finish
        }
        return mask
    }
}

struct WindowFogCanvas: Codable, Equatable {
    fileprivate(set) var revealed: [Int] = []
    fileprivate var parked: [Int]? = nil
    fileprivate var lastStroke: [Int]? = nil
    var canUndo: Bool { lastStroke != nil }
    var canRestore: Bool { parked != nil }
    var canRefog: Bool { !revealed.isEmpty && parked == nil }

    fileprivate var valid: Bool {
        func isMask(_ indices: [Int]) -> Bool {
            indices.count <= WindowFogMask.count
                && indices.allSatisfy { (0..<WindowFogMask.count).contains($0) }
                && zip(indices, indices.dropFirst()).allSatisfy { $0.0 < $0.1 }
        }
        guard isMask(revealed) else { return false }
        if let parked, parked.isEmpty || !isMask(parked) { return false }
        guard let lastStroke else { return true }
        return !lastStroke.isEmpty && isMask(lastStroke) && Set(revealed).isSuperset(of: lastStroke)
    }
}

struct WindowFogBoard: Codable, Equatable {
    private let version: Int
    private var scenes: [String: WindowFogCanvas]
    init() { version = 1; scenes = [:] }

    private enum CodingKeys: String, CodingKey { case version, scenes }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        scenes = try c.decode([String: WindowFogCanvas].self, forKey: .scenes)
        guard version == 1, scenes.count <= 32, scenes.allSatisfy({
            !$0.key.isEmpty && $0.key.utf8.count <= 64 && $0.value.valid
        }) else {
            throw DecodingError.dataCorruptedError(forKey: .scenes, in: c, debugDescription: "Invalid window fog save")
        }
    }

    func canvas(for scene: WindowFogScene) -> WindowFogCanvas { scenes[scene.rawValue] ?? WindowFogCanvas() }
    fileprivate mutating func replace(_ scene: WindowFogScene, with canvas: WindowFogCanvas) -> Bool {
        guard canvas.valid, scenes[scene.rawValue] != nil || scenes.count < 32 else { return false }
        scenes[scene.rawValue] = canvas
        return true
    }
}

final class WindowFogStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }
    static let gameID = "window-fog"
    static let file = "windows.json"

    @Published private(set) var board: WindowFogBoard
    @Published private(set) var status: Status
    private let write: (WindowFogBoard) -> Bool

    convenience init() {
        self.init(read: GameStorage.read(WindowFogBoard.self, game: Self.gameID, file: Self.file),
                  write: { GameStorage.save($0, game: Self.gameID, file: Self.file) })
    }

    init(read: GameStorage.ReadResult<WindowFogBoard>, write: @escaping (WindowFogBoard) -> Bool) {
        self.write = write
        switch read {
        case .missing: board = WindowFogBoard(); status = .ready
        case .saved(let saved): board = saved; status = .ready
        case .recovered(let saved): board = saved; status = .recovered
        case .protected: board = WindowFogBoard(); status = .protected
        }
    }

    @discardableResult
    func wipe(scene: WindowFogScene, points: [WindowFogPoint]) -> Bool {
        wipe(scene: scene, cells: WindowFogMask.cells(for: points))
    }

    @discardableResult
    func wipe(scene: WindowFogScene, cells: Set<Int>) -> Bool {
        guard cells.count <= WindowFogMask.count, cells.allSatisfy({ (0..<WindowFogMask.count).contains($0) }) else { return false }
        return apply(scene) {
            let old = Set($0.revealed)
            let delta = cells.subtracting(old)
            guard !delta.isEmpty else { return false }
            $0.revealed = old.union(delta).sorted()
            $0.lastStroke = delta.sorted()
            return true
        }
    }

    @discardableResult
    func undo(scene: WindowFogScene) -> Bool {
        apply(scene) {
            guard let delta = $0.lastStroke else { return false }
            $0.revealed = Set($0.revealed).subtracting(delta).sorted()
            $0.lastStroke = nil
            return true
        }
    }

    @discardableResult
    func refog(scene: WindowFogScene) -> Bool {
        apply(scene) {
            guard $0.canRefog else { return false }
            $0.parked = $0.revealed
            $0.revealed = []
            $0.lastStroke = nil
            return true
        }
    }

    @discardableResult
    func restore(scene: WindowFogScene) -> Bool {
        apply(scene) {
            guard let previous = $0.parked else { return false }
            $0.parked = $0.revealed.isEmpty ? nil : $0.revealed
            $0.revealed = previous
            $0.lastStroke = nil
            return true
        }
    }

    private func apply(_ scene: WindowFogScene, edit: (inout WindowFogCanvas) -> Bool) -> Bool {
        guard status != .protected else { return false }
        var canvas = board.canvas(for: scene)
        guard edit(&canvas) else { return false }
        var next = board
        guard next.replace(scene, with: canvas), write(next) else {
            status = .writeFailed
            return false
        }
        board = next
        status = .ready
        return true
    }
}
