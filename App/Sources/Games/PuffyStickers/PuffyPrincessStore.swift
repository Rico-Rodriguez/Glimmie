import Combine
import Foundation

struct PuffyPrincessPlacement: Codable, Equatable {
    static let scaleRange = 0.65...1.65
    static let sceneChoices: [PuffyStickerPage] = [.princess, .princessGarden, .sunCourt, .moonCourt, .fernBrook, .bonbonSalon]
    let scene: PuffyStickerPage
    let x: Double, y: Double, scale: Double, rotation: Double

    fileprivate var valid: Bool {
        PuffyStickerPage.allCases.contains(scene) && (0...1).contains(x) && (0...1).contains(y)
            && Self.scaleRange.contains(scale) && (-180...180).contains(rotation)
    }
}

struct PuffyPrincessDesign: Codable, Equatable, Identifiable {
    static let studioChoices: [PuffyStickerPage] = [.sunCourt, .moonCourt, .roseCourt]

    /// Existing wardrobe IDs remain immutable. The new third design for each
    /// family lives in the separate studio wardrobe, not the ordinary sheet.
    static func garmentSlot(_ id: Int) -> Int? {
        if (0..<12).contains(id) { return id / 2 }
        if (12..<18).contains(id) { return id - 12 }
        return nil
    }

    let id: UUID
    let studio: PuffyStickerPage
    /// Real wearable IDs at registered poses; array order is the authored outfit's z order.
    fileprivate(set) var outfit: [Int]
    fileprivate(set) var placement: PuffyPrincessPlacement?

    fileprivate var valid: Bool {
        guard Self.studioChoices.contains(studio),
              Set(outfit.compactMap(Self.garmentSlot)).count == outfit.count else { return false }
        return placement.map { $0.valid && !outfit.isEmpty } ?? true
    }
}

/// Separate archive: changing the studio can't overwrite a legacy sticker board.
struct PuffyPrincessBoard: Codable, Equatable {
    static let capacity = 48
    static let undoLimit = 20
    fileprivate(set) var designs: [PuffyPrincessDesign] = []
    fileprivate var history: [[PuffyPrincessDesign]] = []

    private enum CodingKeys: String, CodingKey { case designs, history, version }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        guard try c.decode(Int.self, forKey: .version) == 1 else {
            throw DecodingError.dataCorruptedError(forKey: .version, in: c, debugDescription: "Unknown studio archive")
        }
        designs = try c.decode([PuffyPrincessDesign].self, forKey: .designs)
        history = try c.decode([[PuffyPrincessDesign]].self, forKey: .history)
        guard Self.valid(designs), history.count <= Self.undoLimit, history.allSatisfy(Self.valid) else {
            throw DecodingError.dataCorruptedError(forKey: .designs, in: c, debugDescription: "Invalid studio designs")
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(1, forKey: .version)
        try c.encode(designs, forKey: .designs)
        try c.encode(history, forKey: .history)
    }

    fileprivate static func valid(_ list: [PuffyPrincessDesign]) -> Bool {
        list.count <= capacity && Set(list.map(\.id)).count == list.count && list.allSatisfy(\.valid)
    }
}

final class PuffyPrincessStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }

    static let file = "princess-studio.json"
    static let gameID = "puffy-stickers"
    @Published private(set) var board: PuffyPrincessBoard
    @Published private(set) var status: Status
    private let write: (PuffyPrincessBoard) -> Bool

    convenience init() {
        self.init(read: GameStorage.read(PuffyPrincessBoard.self, game: Self.gameID, file: Self.file),
                  write: { GameStorage.save($0, game: Self.gameID, file: Self.file) })
    }

    init(read: GameStorage.ReadResult<PuffyPrincessBoard>, write: @escaping (PuffyPrincessBoard) -> Bool) {
        self.write = write
        switch read {
        case .missing: board = PuffyPrincessBoard(); status = .ready
        case .saved(let archive): board = archive; status = .ready
        case .recovered(let archive): board = archive; status = .recovered
        case .protected: board = PuffyPrincessBoard(); status = .protected
        }
    }

    var canUndo: Bool { !board.history.isEmpty }
    var canCreate: Bool { status != .protected && board.designs.count < PuffyPrincessBoard.capacity }

    func design(_ id: UUID) -> PuffyPrincessDesign? { board.designs.first { $0.id == id } }

    @discardableResult
    func create(studio: PuffyStickerPage) -> UUID? {
        guard canCreate else { return nil }
        let design = PuffyPrincessDesign(id: UUID(), studio: studio, outfit: [], placement: nil)
        return commit(board.designs + [design]) ? design.id : nil
    }

    /// Makes an independent draft with identical art, not another reference to
    /// the physical composite already placed on a board.
    @discardableResult
    func copy(_ id: UUID) -> UUID? {
        guard canCreate, let original = design(id), !original.outfit.isEmpty else { return nil }
        let draft = PuffyPrincessDesign(id: UUID(), studio: original.studio, outfit: original.outfit, placement: nil)
        return commit(board.designs + [draft]) ? draft.id : nil
    }

    @discardableResult
    func wear(_ stickerID: Int, on id: UUID) -> Bool {
        guard let family = PuffyPrincessDesign.garmentSlot(stickerID),
              var draft = design(id), draft.placement == nil else { return false }
        if draft.outfit.contains(stickerID) { return true }
        if let slot = draft.outfit.firstIndex(where: { PuffyPrincessDesign.garmentSlot($0) == family }) {
            draft.outfit[slot] = stickerID
        } else {
            draft.outfit.append(stickerID)
        }
        return replace(draft)
    }

    @discardableResult
    func remove(_ stickerID: Int, from id: UUID) -> Bool {
        guard var draft = design(id), draft.placement == nil, draft.outfit.contains(stickerID) else { return false }
        draft.outfit.removeAll { $0 == stickerID }
        return replace(draft)
    }

    @discardableResult
    func move(_ id: UUID, to scene: PuffyStickerPage, x: Double, y: Double,
              scale: Double = 1, rotation: Double = 0) -> Bool {
        guard var piece = design(id), !piece.outfit.isEmpty else { return false }
        piece.placement = PuffyPrincessPlacement(scene: scene, x: x, y: y, scale: scale, rotation: rotation)
        guard piece.valid else { return false }
        return commit(board.designs.filter { $0.id != id } + [piece])
    }

    @discardableResult
    func takeBack(_ id: UUID) -> Bool {
        guard var piece = design(id), piece.placement != nil else { return false }
        piece.placement = nil
        return replace(piece)
    }

    @discardableResult
    func undo() -> Bool {
        guard let previous = board.history.last else { return false }
        return commit(previous, undoing: true)
    }

    private func replace(_ piece: PuffyPrincessDesign) -> Bool {
        commit(board.designs.map { $0.id == piece.id ? piece : $0 })
    }

    private func commit(_ next: [PuffyPrincessDesign], undoing: Bool = false) -> Bool {
        guard status != .protected, PuffyPrincessBoard.valid(next) else { return false }
        if next == board.designs && !undoing { return true }
        var candidate = board
        candidate.designs = next
        if undoing {
            candidate.history.removeLast()
        } else {
            if candidate.history.count >= PuffyPrincessBoard.undoLimit { candidate.history.removeFirst() }
            candidate.history.append(board.designs)
        }
        guard write(candidate) else { status = .writeFailed; return false }
        board = candidate
        status = .ready
        return true
    }
}
