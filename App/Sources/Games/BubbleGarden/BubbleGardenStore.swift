import Combine
import Foundation

enum BubbleGardenScene: String, CaseIterable, Codable, Identifiable {
    case meadow, pond, twilight
    var id: String { rawValue }
}

enum BubbleGardenKind: String, CaseIterable, Codable {
    case daisy, tulip, sunflower, butterfly, ladybug, bunny
}

struct BubbleGardenCreation: Codable, Equatable, Identifiable {
    let id: UUID
    let kind: BubbleGardenKind
    let variant: Int
    let x, y: Double

    var artID: String { kind.rawValue }

    fileprivate var valid: Bool {
        (0...1).contains(x) && (0...1).contains(y) && (0...2).contains(variant)
    }
}

struct BubbleGardenPlot: Codable, Equatable {
    static let capacity = 32
    fileprivate(set) var creations: [BubbleGardenCreation] = []
    fileprivate var parked: [BubbleGardenCreation]? = nil
    fileprivate var undoID: UUID? = nil

    var canRefill: Bool { !creations.isEmpty && parked == nil }
    var canRestore: Bool { parked != nil }
    var canUndo: Bool { undoID != nil }
    var hasRoom: Bool { creations.count < Self.capacity }

    fileprivate var valid: Bool {
        func valid(_ pieces: [BubbleGardenCreation]) -> Bool {
            pieces.count <= Self.capacity && pieces.allSatisfy(\.valid) && Set(pieces.map(\.id)).count == pieces.count
        }
        guard valid(creations), undoID == nil || creations.last?.id == undoID else { return false }
        guard let parked else { return true }
        guard !parked.isEmpty, valid(parked) else { return false }
        let activeIDs = Set(creations.map(\.id))
        return parked.allSatisfy { !activeIDs.contains($0.id) }
    }
}

struct BubbleGardenBoard: Codable, Equatable {
    private let version: Int
    private var plots: [String: BubbleGardenPlot]

    init() { version = 1; plots = [:] }

    private enum CodingKeys: String, CodingKey { case version, plots }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        plots = try c.decode([String: BubbleGardenPlot].self, forKey: .plots)
        guard version == 1, plots.count <= 32, plots.allSatisfy({
            !$0.key.isEmpty && $0.key.utf8.count <= 64 && $0.value.valid
        }) else {
            throw DecodingError.dataCorruptedError(forKey: .plots, in: c, debugDescription: "Invalid Bubble Garden save")
        }
    }

    func plot(for scene: BubbleGardenScene) -> BubbleGardenPlot { plots[scene.rawValue] ?? BubbleGardenPlot() }
    func creations(for scene: BubbleGardenScene) -> [BubbleGardenCreation] { plot(for: scene).creations }

    fileprivate mutating func replace(_ scene: BubbleGardenScene, with plot: BubbleGardenPlot) -> Bool {
        guard plot.valid, plots[scene.rawValue] != nil || plots.count < 32 else { return false }
        plots[scene.rawValue] = plot
        return true
    }
}

final class BubbleGardenStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }
    static let gameID = "bubble-garden"
    static let file = "garden.json"

    @Published private(set) var board: BubbleGardenBoard
    @Published private(set) var status: Status
    private let write: (BubbleGardenBoard) -> Bool

    convenience init() {
        self.init(read: GameStorage.read(BubbleGardenBoard.self, game: Self.gameID, file: Self.file),
                  write: { GameStorage.save($0, game: Self.gameID, file: Self.file) })
    }

    init(read: GameStorage.ReadResult<BubbleGardenBoard>, write: @escaping (BubbleGardenBoard) -> Bool) {
        self.write = write
        switch read {
        case .missing: board = BubbleGardenBoard(); status = .ready
        case .saved(let saved): board = saved; status = .ready
        case .recovered(let saved): board = saved; status = .recovered
        case .protected: board = BubbleGardenBoard(); status = .protected
        }
    }

    @discardableResult
    func discover(scene: BubbleGardenScene, kind: BubbleGardenKind, variant: Int = 0,
                  x: Double, y: Double, id: UUID = UUID()) -> Bool {
        let piece = BubbleGardenCreation(id: id, kind: kind, variant: variant, x: x, y: y)
        guard piece.valid else { return false }
        return apply(scene) {
            guard $0.hasRoom, !$0.creations.contains(where: { $0.id == id }),
                  $0.parked?.contains(where: { $0.id == id }) != true else { return false }
            $0.creations.append(piece)
            $0.undoID = id
            return true
        }
    }

    @discardableResult
    func undo(scene: BubbleGardenScene) -> Bool {
        apply(scene) {
            guard let id = $0.undoID, $0.creations.last?.id == id else { return false }
            $0.creations.removeLast()
            $0.undoID = nil
            return true
        }
    }

    @discardableResult
    func refill(scene: BubbleGardenScene) -> Bool {
        apply(scene) {
            guard $0.canRefill else { return false }
            $0.parked = $0.creations
            $0.creations = []
            $0.undoID = nil
            return true
        }
    }

    @discardableResult
    func restore(scene: BubbleGardenScene) -> Bool {
        apply(scene) {
            guard let old = $0.parked else { return false }
            $0.parked = $0.creations.isEmpty ? nil : $0.creations
            $0.creations = old
            $0.undoID = nil
            return true
        }
    }

    private func apply(_ scene: BubbleGardenScene, edit: (inout BubbleGardenPlot) -> Bool) -> Bool {
        guard status != .protected else { return false }
        var plot = board.plot(for: scene)
        guard edit(&plot) else { return false }
        var next = board
        guard next.replace(scene, with: plot), write(next) else {
            status = .writeFailed
            return false
        }
        board = next
        status = .ready
        return true
    }
}
