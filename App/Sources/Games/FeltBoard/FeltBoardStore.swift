import Combine
import Foundation

enum FeltBoardScene: String, CaseIterable, Codable, Identifiable {
    case princess, unicorn, mermaid, fairy, bakery, aquarium

    var id: String { rawValue }

    /// Order is part of the disk format. Never reuse or reorder positions 0..<4.
    var pieceKeys: [String] {
        switch self {
        case .princess:
            return ["princess", "crown", "carriage", "rose", "knight_cat", "castle_banner", "tea_teapot", "songbird"]
        case .unicorn:
            return ["unicorn", "rainbow", "star", "foal", "fluffy_cloud", "sun_felt", "flower_tuft", "pine_tree"]
        case .mermaid:
            return ["mermaid", "seahorse", "shell", "kelp", "starfish", "whale_baby", "jellyfish", "treasure_chest"]
        case .fairy:
            return ["fairy", "bunny", "mushroom", "butterfly", "hedgehog", "lantern", "fern_bush", "fox_cub"]
        case .bakery:
            return ["bear", "cupcake", "cake", "whisk", "croissant", "teapot_bakery", "cookie_star", "berry_pie"]
        case .aquarium:
            return ["clownfish", "octopus", "turtle", "coral", "angelfish", "crab", "sand_castle", "anemone"]
        }
    }

    var pieceCount: Int { pieceKeys.count }
}

struct FeltBoardPlacement: Codable, Equatable, Identifiable {
    let pieceID: Int
    let x, y: Double
    fileprivate var material: Int? = nil
    var tilt: Double? = nil
    var smoothness: Double? = nil

    var id: Int { pieceID }
    var materialID: Int { material ?? pieceID }
    var tiltDegrees: Double { tilt ?? 0 }
    var adhesion: Double { smoothness ?? 1.0 }

    fileprivate var valid: Bool {
        (0..<Int(Int32.max)).contains(pieceID)
            && (0...1).contains(x)
            && (0...1).contains(y)
            && (tilt.map { $0.isFinite && (-18...18).contains($0) } ?? true)
            && (smoothness.map { $0.isFinite && (0...1).contains($0) } ?? true)
    }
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
        // Preserve backward-compatibility with v2 boards created under the earlier 4-piece catalog (nextID >= 0).
        return (!legacy || nextID == nil)
            && (nextID.map { (0...Int(Int32.max)).contains($0) } ?? true)
            && valid(placed)
            && (previous.map(valid) ?? true)
    }
}

struct FeltBoardSave: Codable, Equatable {
    static let capacity = 36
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
    fileprivate func nextID(on scene: FeltBoardScene) -> Int {
        let highestPlaced = placements(on: scene).map(\.pieceID).max() ?? -1
        return max(pages[scene.rawValue]?.nextID ?? scene.pieceCount, highestPlaced + 1)
    }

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

    /// Updates smoothed wool-nap adhesion in place without discarding the child's Undo snapshot.
    fileprivate mutating func updateSmoothness(_ scene: FeltBoardScene, pieceID: Int, adhesion: Double) -> Bool {
        guard adhesion.isFinite, (0...1).contains(adhesion),
              var page = pages[scene.rawValue],
              let idx = page.placed.firstIndex(where: { $0.pieceID == pieceID }) else { return false }
        let existing = page.placed[idx]
        guard abs(existing.adhesion - adhesion) > 0.002 else { return false }
        let updated = FeltBoardPlacement(
            pieceID: existing.pieceID, x: existing.x, y: existing.y,
            material: existing.material, tilt: existing.tilt, smoothness: adhesion
        )
        guard updated.valid else { return false }
        page.placed[idx] = updated
        pages[scene.rawValue] = page
        return true
    }

    fileprivate mutating func undo(_ scene: FeltBoardScene, fallbackPrevious: [FeltBoardPlacement]? = nil) -> Bool {
        guard var page = pages[scene.rawValue], let previous = page.previous else { return false }
        page.placed = previous
        page.previous = fallbackPrevious
        guard page.valid(materialCount: scene.pieceCount) else { return false }
        pages[scene.rawValue] = page
        return true
    }
}

final class FeltBoardStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }
    static let gameID = "felt-board"
    static let file = "boards.json"
    private static let maxUndoDepth = 16

    @Published private(set) var board: FeltBoardSave
    @Published private(set) var status: Status
    private var undoStacks: [FeltBoardScene: [[FeltBoardPlacement]]] = [:]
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
    func add(scene: FeltBoardScene, materialID: Int, x: Double, y: Double,
             tilt: Double = 0, smoothness: Double = 0.58) -> Int? {
        guard (0..<scene.pieceCount).contains(materialID), board.hasRoom(on: scene) else { return nil }
        let id = board.nextID(on: scene)
        let piece = FeltBoardPlacement(pieceID: id, x: x, y: y, material: materialID,
                                       tilt: tilt, smoothness: smoothness)
        guard piece.valid else { return nil }
        let prior = board.placements(on: scene)
        let saved = commit(pushUndoFor: scene, prior: prior) {
            $0.edit(scene, nextID: id + 1) {
                $0.append(piece)
                return true
            }
        }
        return saved ? id : nil
    }

    @discardableResult
    func move(scene: FeltBoardScene, pieceID: Int, x: Double, y: Double,
              tilt: Double? = nil, smoothness: Double? = nil) -> Bool {
        guard let old = placement(scene: scene, pieceID: pieceID) else { return false }
        let piece = FeltBoardPlacement(
            pieceID: pieceID, x: x, y: y, material: old.material,
            tilt: tilt ?? old.tilt, smoothness: smoothness ?? old.smoothness
        )
        guard piece.valid else { return false }
        let prior = board.placements(on: scene)
        return commit(pushUndoFor: scene, prior: prior) {
            $0.edit(scene) {
                guard let i = $0.firstIndex(where: { $0.id == pieceID }) else { return false }
                $0.remove(at: i)
                $0.append(piece)
                return true
            }
        }
    }

    @discardableResult
    func smooth(scene: FeltBoardScene, pieceID: Int, adhesion: Double) -> Bool {
        commit { $0.updateSmoothness(scene, pieceID: pieceID, adhesion: adhesion) }
    }

    @discardableResult
    func remove(scene: FeltBoardScene, pieceID: Int) -> Bool {
        let prior = board.placements(on: scene)
        return commit(pushUndoFor: scene, prior: prior) {
            $0.edit(scene) {
                guard let i = $0.firstIndex(where: { $0.id == pieceID }) else { return false }
                $0.remove(at: i)
                return true
            }
        }
    }

    @discardableResult
    func undo(scene: FeltBoardScene) -> Bool {
        var stack = undoStacks[scene] ?? []
        if !stack.isEmpty { stack.removeLast() }
        let nextPrevious = stack.last
        let saved = commit { $0.undo(scene, fallbackPrevious: nextPrevious) }
        if saved { undoStacks[scene] = stack }
        return saved
    }

    private func commit(pushUndoFor scene: FeltBoardScene? = nil,
                        prior: [FeltBoardPlacement]? = nil,
                        _ transaction: (inout FeltBoardSave) -> Bool) -> Bool {
        guard status != .protected else { return false }
        var next = board
        guard transaction(&next) else { return false }
        guard write(next) else {
            status = .writeFailed
            return false
        }
        if let scene, let prior {
            var stack = undoStacks[scene] ?? []
            stack.append(prior)
            if stack.count > Self.maxUndoDepth { stack.removeFirst() }
            undoStacks[scene] = stack
        }
        board = next
        status = .ready
        return true
    }
}
