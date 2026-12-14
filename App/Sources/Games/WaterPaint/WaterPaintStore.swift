import Combine
import Foundation

enum WaterPaintScene: String, Codable, CaseIterable, Identifiable {
    case princess, unicorn, fairy, mermaid, forest, bakery, aquarium, kingfisher
    case castleGarden = "castle-garden"
    case reefParade = "reef-parade"
    var id: String { rawValue }
}

struct WaterPaintPoint: Equatable {
    let x: Double
    let y: Double

    fileprivate var valid: Bool { (0...1).contains(x) && (0...1).contains(y) }
}

/// A compact deterministic mask. No interpolation ever connects separate strokes.
enum WaterPaintMask {
    static let columns = 96
    static let rows = 72
    static let count = columns * rows
    static let maxSamples = 2_048
    private static let radius = 3

    static func cells(for points: [WaterPaintPoint]) -> Set<Int> {
        guard !points.isEmpty, points.count <= maxSamples, points.allSatisfy(\.valid) else { return [] }
        var result = Set<Int>()
        func stamp(x: Double, y: Double) {
            let cx = Int(x.rounded()), cy = Int(y.rounded())
            for dy in -radius...radius {
                let row = cy + dy
                guard (0..<rows).contains(row) else { continue }
                for dx in -radius...radius where dx * dx + dy * dy <= radius * radius {
                    let col = cx + dx
                    if (0..<columns).contains(col) { result.insert(row * columns + col) }
                }
            }
        }
        var start = points[0]
        stamp(x: start.x * Double(columns - 1), y: start.y * Double(rows - 1))
        for end in points.dropFirst() {
            let ax = start.x * Double(columns - 1), ay = start.y * Double(rows - 1)
            let dx = (end.x - start.x) * Double(columns - 1), dy = (end.y - start.y) * Double(rows - 1)
            let steps = max(1, Int(ceil(max(abs(dx), abs(dy)))))
            for i in 1...steps {
                let t = Double(i) / Double(steps)
                stamp(x: ax + dx * t, y: ay + dy * t)
            }
            start = end
        }
        return result
    }
}

enum WaterPaintLayout {
    static let rail: CGFloat = 60
    static func surface(in viewport: CGSize) -> CGSize {
        CGSize(width: max(1, viewport.width - rail), height: viewport.height)
    }
}

struct WaterPaintStroke {
    let token = UUID()
    let page: WaterPaintScene
    var last: WaterPaintPoint?
    let baseline: Set<Int>
    var preview: Set<Int> = []

    mutating func leaveCanvas() { last = nil }

    mutating func sample(_ point: WaterPaintPoint) -> Bool {
        let segment = last.map { [$0, point] } ?? [point]
        let marks = WaterPaintMask.cells(for: segment)
        let changed = marks.contains { !baseline.contains($0) && !preview.contains($0) }
        preview.formUnion(marks)
        last = point
        return changed
    }
}

struct WaterPaintCanvas: Codable, Equatable {
    static let historyLimit = 24
    private(set) var revealed: [Int] = []
    private var undoStack: [[Int]] = []
    private var redoStack: [[Int]] = []

    func coverage(of target: Set<Int>) -> Double {
        guard !target.isEmpty else { return 0 }
        return Double(target.intersection(revealed).count) / Double(target.count)
    }

    func isComplete(revealing target: Set<Int>) -> Bool { coverage(of: target) >= 0.9 }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    fileprivate var valid: Bool {
        guard undoStack.count + redoStack.count <= Self.historyLimit,
              Self.validCells(revealed) else { return false }
        var claimed = Set<Int>()
        let painted = Set(revealed)
        for patch in undoStack {
            guard !patch.isEmpty, Self.validCells(patch), painted.isSuperset(of: patch),
                  patch.allSatisfy({ claimed.insert($0).inserted }) else { return false }
        }
        for patch in redoStack {
            guard !patch.isEmpty, Self.validCells(patch), painted.isDisjoint(with: patch),
                  patch.allSatisfy({ claimed.insert($0).inserted }) else { return false }
        }
        return true
    }

    private static func validCells(_ cells: [Int]) -> Bool {
        cells.count <= WaterPaintMask.count
            && cells.allSatisfy { (0..<WaterPaintMask.count).contains($0) }
            && zip(cells, cells.dropFirst()).allSatisfy { $0.0 < $0.1 }
    }

    fileprivate mutating func add(_ mask: Set<Int>) -> Bool {
        let old = Set(revealed)
        let delta = mask.subtracting(old)
        guard !delta.isEmpty else { return false }
        revealed = old.union(delta).sorted()
        undoStack.append(delta.sorted())
        if undoStack.count > Self.historyLimit { undoStack.removeFirst() }
        redoStack.removeAll()
        return true
    }

    fileprivate mutating func undo() -> Bool {
        guard let patch = undoStack.popLast() else { return false }
        revealed = Set(revealed).subtracting(patch).sorted()
        redoStack.append(patch)
        return true
    }

    fileprivate mutating func redo() -> Bool {
        guard let patch = redoStack.popLast() else { return false }
        revealed = Set(revealed).union(patch).sorted()
        undoStack.append(patch)
        return true
    }
}

struct WaterPaintBoard: Codable, Equatable {
    private let version: Int
    private var scenes: [String: WaterPaintCanvas]
    init() { version = 1; scenes = [:] }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        version = try fields.decode(Int.self, forKey: .version)
        scenes = try fields.decode([String: WaterPaintCanvas].self, forKey: .scenes)
        // Preserve valid scenes unknown to this build when writing a familiar one.
        guard version == 1, scenes.count <= 64,
              scenes.allSatisfy({ !$0.key.isEmpty && $0.key.utf8.count <= 64 && $0.value.valid }) else {
            throw DecodingError.dataCorruptedError(forKey: .scenes, in: fields, debugDescription: "Invalid water paint board")
        }
    }

    private enum CodingKeys: String, CodingKey { case version, scenes }
    func canvas(for scene: WaterPaintScene) -> WaterPaintCanvas { scenes[scene.rawValue] ?? WaterPaintCanvas() }
    fileprivate mutating func replace(_ scene: WaterPaintScene, with canvas: WaterPaintCanvas) -> Bool {
        guard scenes[scene.rawValue] != nil || scenes.count < 64, canvas.valid else { return false }
        scenes[scene.rawValue] = canvas
        return true
    }
}

final class WaterPaintStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }
    static let gameID = "water-paint"
    static let file = "scenes.json"
    @Published private(set) var board: WaterPaintBoard
    @Published private(set) var status: Status
    private let write: (WaterPaintBoard) -> Bool

    convenience init() {
        self.init(read: GameStorage.read(WaterPaintBoard.self, game: Self.gameID, file: Self.file),
                  write: { GameStorage.save($0, game: Self.gameID, file: Self.file) })
    }

    init(read: GameStorage.ReadResult<WaterPaintBoard>, write: @escaping (WaterPaintBoard) -> Bool) {
        self.write = write
        switch read {
        case .missing: board = WaterPaintBoard(); status = .ready
        case .saved(let saved): board = saved; status = .ready
        case .recovered(let saved): board = saved; status = .recovered
        case .protected: board = WaterPaintBoard(); status = .protected
        }
    }

    @discardableResult
    func reveal(scene: WaterPaintScene, points: [WaterPaintPoint]) -> Bool {
        reveal(scene: scene, cells: WaterPaintMask.cells(for: points))
    }

    @discardableResult
    func reveal(scene: WaterPaintScene, cells: Set<Int>) -> Bool {
        let area = WaterPaintMask.columns * WaterPaintMask.rows
        guard !cells.isEmpty, cells.count <= area, cells.allSatisfy({ (0..<area).contains($0) }) else { return false }
        return update(scene) { $0.add(cells) }
    }

    @discardableResult
    func undo(scene: WaterPaintScene) -> Bool { update(scene) { $0.undo() } }

    @discardableResult
    func redo(scene: WaterPaintScene) -> Bool { update(scene) { $0.redo() } }

    private func update(_ scene: WaterPaintScene, change: (inout WaterPaintCanvas) -> Bool) -> Bool {
        guard status != .protected else { return false }
        var canvas = board.canvas(for: scene)
        guard change(&canvas) else { return false }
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
