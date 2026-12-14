import Combine
import Foundation

enum FeltBoardScene: String, CaseIterable, Codable, Identifiable {
    case princess, unicorn, mermaid, fairy, bakery, aquarium

    var id: String { rawValue }

    /// Order is part of the disk format. Never reuse a position for another piece.
    var pieceKeys: [String] {
        switch self {
        case .princess: return ["princess", "crown", "carriage", "rose"]
        case .unicorn: return ["unicorn", "rainbow", "star", "foal"]
        case .mermaid: return ["mermaid", "seahorse", "shell", "kelp"]
        case .fairy: return ["fairy", "bunny", "mushroom", "butterfly"]
        case .bakery: return ["bear", "cupcake", "cake", "whisk"]
        case .aquarium: return ["clownfish", "octopus", "turtle", "coral"]
        }
    }

    var pieceCount: Int { pieceKeys.count }
}

struct FeltBoardPlacement: Codable, Equatable, Identifiable {
    let pieceID: Int
    let x, y: Double
    fileprivate var material: Int? = nil
    var id: Int { pieceID }
    var materialID: Int { material ?? pieceID }

    fileprivate var valid: Bool { (0..<Int(Int32.max)).contains(pieceID) && (0...1).contains(x) && (0...1).contains(y) }
}

private struct FeltBoardPage: Codable, Equatable {
    var placed: [FeltBoardPlacement] = []
    var previous: [FeltBoardPlacement]? = nil

    var nextID: Int? = nil

    func valid(materialCount: Int, legacy: Bool = false) -> Bool {
        func valid(_ items: [FeltBoardPlacement]) -> Bool {
            items.count <= (legacy ? materialCount : FeltBoardSave.capacity)
                && items.allSatisfy { item in
                    item.valid && (0..<materialCount).contains(item.materialID)
                        && (!legacy || item.material == nil)
                        && (nextID.map { item.pieceID < $0 } ?? (item.material == nil))
                }
                && Set(items.map(\.pieceID)).count == items.count
        }
        return (!legacy || nextID == nil) && (nextID.map { (materialCount...Int(Int32.max)).contains($0) } ?? true)
            && valid(placed) && (previous.map(valid) ?? true)
    }
}

struct FeltBoardSave: Codable, Equatable {
    static let capacity = 32
    private var version: Int
    private var pages: [String: FeltBoardPage]

    init() { version = 2; pages = [:] }
    private enum CodingKeys: String, CodingKey { case version, pages }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        pages = try c.decode([String: FeltBoardPage].self, forKey: .pages)
        let legacy = version == 1
        guard (legacy || version == 2), pages.count <= 32, pages.allSatisfy({ key, page in
            !key.isEmpty && key.utf8.count <= 64 && page.valid(materialCount: FeltBoardScene(rawValue: key)?.pieceCount ?? 32, legacy: legacy)
        }) else {
            throw DecodingError.dataCorruptedError(forKey: .pages, in: c, debugDescription: "Invalid felt board layout")
        }
        version = 2
    }

    /// Back to front; independent cutouts can share a material.
    func placements(on scene: FeltBoardScene) -> [FeltBoardPlacement] { pages[scene.rawValue]?.placed ?? [] }
    func canUndo(scene: FeltBoardScene) -> Bool { pages[scene.rawValue]?.previous != nil }

    func hasRoom(on scene: FeltBoardScene) -> Bool { placements(on: scene).count < Self.capacity }
    fileprivate func nextID(on scene: FeltBoardScene) -> Int { pages[scene.rawValue]?.nextID ?? scene.pieceCount }

    fileprivate mutating func edit(_ scene: FeltBoardScene, nextID: Int? = nil, mutate: (inout [FeltBoardPlacement]) -> Bool) -> Bool {
        let current = placements(on: scene)
        var changed = current
        guard mutate(&changed), changed != current,
              pages[scene.rawValue] != nil || pages.count < 32 else { return false }
        let page = FeltBoardPage(placed: changed, previous: current, nextID: nextID ?? pages[scene.rawValue]?.nextID)
        guard page.valid(materialCount: scene.pieceCount) else { return false }
        pages[scene.rawValue] = page
        return true
    }

    fileprivate mutating func undo(_ scene: FeltBoardScene) -> Bool {
        guard var page = pages[scene.rawValue], let previous = page.previous else { return false }
        page.placed = previous
        page.previous = nil
        pages[scene.rawValue] = page
        return true
    }
}

final class FeltBoardStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }
    static let gameID = "felt-board"
    static let file = "boards.json"
    @Published private(set) var board: FeltBoardSave
    @Published private(set) var status: Status
    private let write: (FeltBoardSave) -> Bool

    convenience init() {
        self.init(read: GameStorage.read(FeltBoardSave.self, game: Self.gameID, file: Self.file),
                  write: { GameStorage.save($0, game: Self.gameID, file: Self.file) })
    }

    init(read: GameStorage.ReadResult<FeltBoardSave>, write: @escaping (FeltBoardSave) -> Bool) {
        self.write = write
        switch read {
        case .missing: board = FeltBoardSave(); status = .ready
        case .saved(let saved): board = saved; status = .ready
        case .recovered(let saved): board = saved; status = .recovered
        case .protected: board = FeltBoardSave(); status = .protected
        }
    }

    func placement(scene: FeltBoardScene, pieceID: Int) -> FeltBoardPlacement? {
        board.placements(on: scene).first { $0.pieceID == pieceID }
    }

    @discardableResult
    func add(scene: FeltBoardScene, materialID: Int, x: Double, y: Double) -> Int? {
        guard (0..<scene.pieceCount).contains(materialID), board.hasRoom(on: scene) else { return nil }
        let id = board.nextID(on: scene)
        let piece = FeltBoardPlacement(pieceID: id, x: x, y: y, material: materialID)
        guard piece.valid else { return nil }
        let saved = commit { $0.edit(scene, nextID: id + 1) {
            $0.append(piece)
            return true
        } }
        return saved ? id : nil
    }

    @discardableResult
    func move(scene: FeltBoardScene, pieceID: Int, x: Double, y: Double) -> Bool {
        guard let old = placement(scene: scene, pieceID: pieceID) else { return false }
        let piece = FeltBoardPlacement(pieceID: pieceID, x: x, y: y, material: old.material)
        guard piece.valid else { return false }
        return commit { $0.edit(scene) {
            guard let i = $0.firstIndex(where: { $0.id == pieceID }) else { return false }
            $0.remove(at: i)
            $0.append(piece)
            return true
        } }
    }

    @discardableResult
    func undo(scene: FeltBoardScene) -> Bool { commit { $0.undo(scene) } }

    private func commit(_ transaction: (inout FeltBoardSave) -> Bool) -> Bool {
        guard status != .protected else { return false }
        var next = board
        guard transaction(&next) else { return false }
        guard write(next) else {
            status = .writeFailed
            return false
        }
        board = next
        status = .ready
        return true
    }
}
