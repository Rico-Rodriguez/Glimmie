import Combine
import Foundation

enum PuffyStickerPage: String, CaseIterable, Identifiable, Codable {
    case princess
    case princessGarden = "princess-garden"
    case unicorn
    case unicornCloud = "unicorn-cloud"
    case fairy, mermaid, forest, aquarium, salon, bakery, spa, garden, beach, farm
    case moonlitLibrary = "moonlit-library"
    case sunCourt = "sun-court"
    case moonCourt = "moon-court"
    case fernBrook = "fern-brook"
    case bonbonSalon = "bonbon-salon"
    case roseCourt = "rose-court"

    /// Rose Court supplies a Studio-only heroine, not an ordinary stock sheet.
    static let allCases: [Self] = [
        .princess, .princessGarden, .unicorn, .unicornCloud, .fairy, .mermaid,
        .forest, .aquarium, .salon, .bakery, .spa, .garden, .beach, .farm,
        .moonlitLibrary, .sunCourt, .moonCourt, .fernBrook, .bonbonSalon
    ]

    var authoredCount: Int {
        switch self {
        case .sunCourt, .moonCourt, .fernBrook, .bonbonSalon: return 20
        default: return 12
        }
    }

    var id: String { rawValue }
    var sheet: PuffySheet? { PuffySheet.library[self] }
    var keys: [String] { sheet?.keys ?? [] }
    var order: [Int] { sheet?.order ?? [] }
    var dock: UInt32 { sheet?.color ?? 0xF9DFDC }
    var stickerIDs: Range<Int> { keys.indices }

    // Frozen v2 save schema. Slots without a matching PNG remain playable
    // as supplementary vector pieces after the catalog's first three groups.
    var originals: [String] {
        switch self {
        case .princess:
            return ["crown", "slipper", "carriage", "rose", "castle",
                    "wand", "heart", "princess", "moonPrincess", "unicorn",
                    "sunPrincess", "fairy", "tiara", "puppy", "rainbow",
                    "cake", "swan", "jewel", "tea", "star"]
        case .unicorn:
            return ["unicorn", "rainbowUnicorn", "pegasus", "rainbow", "moonPrincess",
                    "fairy", "bunny", "butterfly", "pinkUnicorn", "cupcake",
                    "daisies", "star", "heart", "sun", "cloud",
                    "pondFrog", "bow", "wand", "crown", "moon"]
        case .fairy:
            return ["fairy", "sunFairy", "moonFairy", "butterfly", "unicorn",
                    "mushroom", "bunny", "snail", "acorn", "ladybug",
                    "rose", "moon", "star", "leaf", "fox",
                    "owl", "lantern", "strawberry", "daisies", "bee"]
        case .mermaid:
            return ["mermaid", "coralMermaid", "pearlMermaid", "seahorse", "turtle",
                    "shell", "pearl", "starfish", "jellyfish", "clownfish",
                    "dolphin", "treasure", "crown", "pinkFish", "blueFish",
                    "octopus", "coral", "heart", "whale", "wand"]
        case .salon:
            return ["comb", "bow", "polish", "mirror", "dryer",
                    "brush", "clip", "perfume", "sunPrincess", "moonPrincess",
                    "princess", "unicorn", "tiara", "kitty", "puppy",
                    "heart", "rose", "fairy", "jewel", "butterfly"]
        case .bakery:
            return ["cake", "cupcake", "cookie", "croissant", "baker",
                    "bunny", "bear", "strawberry", "tea", "pie",
                    "donut", "macaron", "berry", "iceCream", "bread",
                    "cherry", "heart", "sunPrincess", "puppy", "rose"]
        case .forest:
            return ["bunny", "fox", "mushroom", "acorn", "butterfly",
                    "leaf", "owl", "berry", "bear", "snail",
                    "hedgehog", "bird", "deer", "ladybug", "lantern",
                    "pondFrog", "bee", "daisies", "strawberry", "fairy"]
        case .aquarium:
            return ["whale", "dolphin", "octopus", "turtle", "jellyfish",
                    "seahorse", "clownfish", "blueFish", "pinkFish", "starfish",
                    "shell", "treasure", "pearl", "coral", "mermaid",
                    "coralMermaid", "pearlMermaid", "swan", "heart", "star"]
        case .garden:
            return ["daisies", "bee", "wateringCan", "snail", "flowerPot",
                    "rose", "pondFrog", "bird", "ladybug", "hedgehog",
                    "butterfly", "carrot", "sunflower", "strawberry", "bunny",
                    "mushroom", "leaf", "fairy", "unicorn", "rainbow"]
        case .spa:
            return ["spaKitty", "bathDuck", "towel", "soap", "candles",
                    "perfume", "mirror", "daisies", "cucumber", "lotion",
                    "rose", "polish", "brush", "clip", "shell",
                    "butterfly", "bunny", "sunPrincess", "tea", "heart"]
        case .beach, .farm, .princessGarden, .unicornCloud, .sunCourt, .moonCourt, .moonlitLibrary, .fernBrook, .bonbonSalon, .roseCourt: return []
        }
    }

    /// Index = catalog ID, value = the old physical slot with the same subject.
    /// A nil indicates a new piece, never a license to reuse a different saved ID.
    var priorSlots: [Int?] {
        switch self {
        case .princess: return [0,1,2,3,4,5,6,7,8,nil,nil,nil]
        case .forest:   return [0,1,2,3,4,5,6,7,10,12,9,11]
        case .salon:    return [0,1,2,3,4,5,6,7,nil,nil,17,nil]
        case .unicorn:  return [nil,2,0,3,14,13,7,nil,nil,11,6,nil]
        case .fairy:    return [0,2,1,nil,nil,nil,nil,nil,nil,16,nil,nil]
        case .mermaid:  return [0,1,nil,3,11,5,8,nil,6,7,nil,nil]
        case .aquarium: return [6,2,nil,nil,3,nil,nil,nil,nil,nil,13,nil]
        case .bakery:   return [6,5,0,1,10,2,11,nil,15,nil,nil,7]
        case .garden:   return [12,2,nil,1,13,6,8,nil,nil,nil,nil,17]
        case .spa:      return [1,nil,nil,nil,8,nil,nil,nil,nil,nil,3,2]
        case .beach, .farm, .princessGarden, .unicornCloud, .sunCourt, .moonCourt, .moonlitLibrary, .fernBrook, .bonbonSalon:
            return Array(repeating: nil, count: authoredCount)
        case .roseCourt: return []
        }
    }
}

struct PuffySheet {
    let board: PuffyContentCatalog.Board
    let color: UInt32
    let keys: [String]
    let order: [Int]
    let upgrade: [Int: Int]

    /// Stickers per sheet screen on non-dense boards: 2 columns x 4 rows.
    static let bankSize = 8

    /// The catalog is a prefix. Every unmatched legacy piece follows it,
    /// including the last partial bank; the room must not truncate this order.
    var bankCount: Int { (order.count + Self.bankSize - 1) / Self.bankSize }

    static let library: [PuffyStickerPage: Self] = {
        guard let catalog = try? PuffyContentCatalog.load(in: Bundle.main),
              catalog.boards.count == PuffyStickerPage.allCases.count else { return [:] }
        var sheets = [PuffyStickerPage: Self]()
        for board in catalog.boards {
            guard let page = PuffyStickerPage(rawValue: board.id), sheets[page] == nil,
                  PuffyStickerPage.allCases.contains(page),
                  let sheet = Self(page: page, board: board) else { return [:] }
            sheets[page] = sheet
        }
        return sheets
    }()

    init?(page: PuffyStickerPage, board: PuffyContentCatalog.Board) {
        let old = page.originals
        let matches = page.priorSlots
        let linked = matches.compactMap { $0 }
        let sorted = board.stickers.sorted { $0.id < $1.id }
        guard board.id == page.rawValue, let color = UInt32(board.sheetColor, radix: 16),
              sorted.map(\.id) == Array(matches.indices),
              Set(linked).count == linked.count, linked.allSatisfy(old.indices.contains),
              Set(sorted.map(\.image)).count == sorted.count,
              sorted.allSatisfy({ (0...1).contains($0.x) && (0...1).contains($0.y)
                  && (0.1...0.5).contains($0.side) && $0.image.hasPrefix(board.id + "/") }) else { return nil }
        self.board = board
        self.color = color
        var keys = sorted.map(\.image)
        var upgrade = [Int: Int]()
        for (id, prior) in matches.enumerated() {
            if let prior { upgrade[prior] = id }
        }
        for (id, key) in old.enumerated() where upgrade[id] == nil {
            upgrade[id] = keys.count
            keys.append(key)
        }
        self.upgrade = upgrade
        self.keys = keys
        let first = page == .princess ? [7,9,8,2] : [0,1,2,3]
        order = first + keys.indices.filter { !first.contains($0) }
    }

    func sticker(_ id: Int) -> PuffyContentCatalog.Sticker? {
        board.stickers.first { $0.id == id }
    }
}

struct PuffyStickerPlacement: Codable, Equatable, Identifiable {
    let stickerID: Int
    let x: Double
    let y: Double
    let scale: Double
    let rotation: Double
    var id: Int { stickerID }

    static func scaleRange(on page: PuffyStickerPage) -> ClosedRange<Double> {
        0.65...(page == .moonlitLibrary ? 2.10 : 1.65)
    }
    fileprivate func valid(on page: PuffyStickerPage) -> Bool {
        (0...1).contains(x) && (0...1).contains(y)
            && Self.scaleRange(on: page).contains(scale) && (-180...180).contains(rotation)
    }
}

/// Arrays are paint order, back to front. An ID absent from its array is
/// physically on its original sheet slot; a placed sticker leaves a silhouette.
struct PuffyStickerBoard: Codable, Equatable {
    private var version = 3
    private var pages: [String: [PuffyStickerPlacement]] = [:]

    init() {}

    private enum CodingKeys: String, CodingKey { case version, pages }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        version = try fields.decode(Int.self, forKey: .version)
        pages = try fields.decode([String: [PuffyStickerPlacement]].self, forKey: .pages)
        func corrupt() -> DecodingError {
            DecodingError.dataCorruptedError(forKey: .pages, in: fields,
                                             debugDescription: "Invalid puffy sticker board")
        }
        guard (1...3).contains(version) else { throw corrupt() }
        let schema = version
        var restored = [String: [PuffyStickerPlacement]]()
        for (key, pieces) in pages {
            guard let page = PuffyStickerPage(rawValue: key), let sheet = page.sheet,
                  schema != 1 || ["forest","princess","salon"].contains(key),
                  schema == 3 || !sheet.upgrade.isEmpty,
                  pieces.count <= sheet.keys.count else { throw corrupt() }
            var ids = Set<Int>()
            var placements: [PuffyStickerPlacement] = []
            for p in pieces {
                guard ids.insert(p.id).inserted, p.valid(on: page), schema != 1 || p.id < 8 else { throw corrupt() }
                if schema == 3 {
                    guard sheet.keys.indices.contains(p.id) else { throw corrupt() }
                    placements.append(p)
                } else {
                    guard let id = sheet.upgrade[p.id] else { throw corrupt() }
                    let migrated = PuffyStickerPlacement(stickerID: id, x: p.x, y: p.y,
                                                        scale: p.scale, rotation: p.rotation)
                    placements.append(migrated)
                }
            }
            restored[key] = placements
        }
        pages = restored
        version = 3
    }

    func placements(on page: PuffyStickerPage) -> [PuffyStickerPlacement] { pages[page.rawValue] ?? [] }

    /// A fresh book opens like a real sticker book: every scene already
    /// carries a dense first spread of seated stickers at the authored
    /// homes a tap would choose (the same suggestion / suggested-scale /
    /// normalized path as `placeFromSheet`), while later pieces stay on
    /// the sheet. Computed on the canonical 1024x768 book; the stored
    /// coordinates are viewport-free and `PuffyBookLayout.center`
    /// re-clamps them per device at draw time.
    static func seededFirstOpen() -> PuffyStickerBoard {
        var book = PuffyStickerBoard()
        for page in PuffyStickerPage.allCases {
            guard let sheet = page.sheet else { continue }
            var layout = PuffyBookLayout(size: CGSize(width: 1024, height: 768))
            layout.mannequin = PuffyMannequinSnap.target(stickerID: 0, boardID: page.rawValue) != nil
            if sheet.board.stickers.count >= 15 { layout.denseCount = page.order.count }
            var pieces: [PuffyStickerPlacement] = []
            func seat(_ id: Int) {
                let visual = layout.suggestedScale(page: page, id: id)
                let home = layout.normalized(layout.suggestion(page: page, id: id), scale: visual)
                pieces.append(PuffyStickerPlacement(stickerID: id, x: Double(home.x), y: Double(home.y),
                                                    scale: layout.mannequin ? 1 : visual, rotation: 0))
            }
            if layout.mannequin {
                // One full outfit worn (the first variant of each slot) at
                // its registered anchor, plus every loose court decoration.
                // The alternate garments stay stocked on the sheet.
                for id in stride(from: 0, to: 12, by: 2) {
                    guard let anchor = PuffyMannequinSnap.target(stickerID: id, boardID: page.rawValue) else { continue }
                    pieces.append(PuffyStickerPlacement(stickerID: id, x: anchor.x, y: anchor.y, scale: 1, rotation: 0))
                }
                for sticker in sheet.board.stickers where sticker.id >= 12 { seat(sticker.id) }
            } else {
                let catalog = sheet.board.stickers.map(\.id)
                // Dense 20-piece sheets seat 16 and keep 4 on the sheet;
                // 12-piece sheets seat the whole catalog.
                let seated = catalog.count >= 15 ? Array(catalog.prefix(16)) : catalog
                // Any legacy vector pieces after the catalog stay stocked
                // on the sheet, untouched by the seeding.
                for id in seated { seat(id) }
            }
            book.replace(on: page, with: pieces)
        }
        return book
    }

    fileprivate mutating func replace(on page: PuffyStickerPage, with pieces: [PuffyStickerPlacement]) {
        pages[page.rawValue] = pieces.isEmpty ? nil : pieces
    }
}

final class PuffyStickerStore: ObservableObject {
    enum Status: Equatable { case ready, recovered, protected, writeFailed }

    static let gameID = "puffy-stickers"
    static let file = "board.json"

    @Published private(set) var board: PuffyStickerBoard
    @Published private(set) var status: Status
    // Per-scene snapshots keep the exact scale, angle and paint order, even
    // after returning a piece. Undo itself goes through the same durable write.
    private var history: [PuffyStickerPage: [[PuffyStickerPlacement]]] = [:]
    private let write: (PuffyStickerBoard) -> Bool

    convenience init() {
        self.init(read: GameStorage.read(PuffyStickerBoard.self, game: Self.gameID, file: Self.file),
                  write: { GameStorage.save($0, game: Self.gameID, file: Self.file) })
    }

    init(read: GameStorage.ReadResult<PuffyStickerBoard>, write: @escaping (PuffyStickerBoard) -> Bool) {
        self.write = write
        switch read {
        case .missing:
            board = PuffyStickerBoard()
            status = .ready
        case .saved(let saved):
            board = saved
            status = .ready
        case .recovered(let saved):
            board = saved
            status = .recovered
        case .protected:
            board = PuffyStickerBoard()
            status = .protected
        }
    }

    /// Seeds every scene at once, only when the whole book is empty (a
    /// first open, or a book a child has fully returned to the sheet).
    /// One durable write and no undo history: seeding is not a child's edit,
    /// and an existing book with any settled piece is never overwritten.
    @discardableResult
    func seedFirstOpenIfEmpty() -> Bool {
        guard status != .protected,
              PuffyStickerPage.allCases.allSatisfy({ board.placements(on: $0).isEmpty }) else { return false }
        let next = PuffyStickerBoard.seededFirstOpen()
        guard next != board else { return false }
        guard write(next) else { status = .writeFailed; return false }
        board = next
        status = .ready
        return true
    }

    func placement(page: PuffyStickerPage, stickerID: Int) -> PuffyStickerPlacement? {
        board.placements(on: page).first { $0.stickerID == stickerID }
    }

    @discardableResult
    func place(page: PuffyStickerPage, stickerID: Int, x: Double, y: Double,
               scale: Double = 1, rotation: Double = 0) -> Bool {
        let piece = PuffyStickerPlacement(stickerID: stickerID, x: x, y: y, scale: scale, rotation: rotation)
        guard page.stickerIDs.contains(stickerID), piece.valid(on: page) else { return false }
        var pieces = board.placements(on: page)
        pieces.removeAll { $0.id == stickerID }
        pieces.append(piece)
        return commit(page: page, pieces: pieces)
    }

    @discardableResult
    func returnToSheet(page: PuffyStickerPage, stickerID: Int) -> Bool {
        var pieces = board.placements(on: page)
        guard let index = pieces.firstIndex(where: { $0.id == stickerID }) else { return false }
        pieces.remove(at: index)
        return commit(page: page, pieces: pieces)
    }

    func canUndo(on page: PuffyStickerPage) -> Bool {
        history[page]?.isEmpty == false
    }

    @discardableResult
    func undo(on page: PuffyStickerPage) -> Bool {
        guard let previous = history[page]?.last else { return false }
        return commit(page: page, pieces: previous, undoing: true)
    }

    private func commit(page: PuffyStickerPage, pieces: [PuffyStickerPlacement], undoing: Bool = false) -> Bool {
        guard status != .protected else { return false }
        var next = board
        next.replace(on: page, with: pieces)
        guard next != board else { return true }
        guard write(next) else {
            status = .writeFailed
            return false
        }
        if undoing {
            history[page]?.removeLast()
        } else {
            var stack = history[page] ?? []
            if stack.count == 24 { stack.removeFirst() }
            stack.append(board.placements(on: page))
            history[page] = stack
        }
        board = next
        status = .ready
        return true
    }
}
