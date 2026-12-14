import Combine
import Foundation

enum PuffyStickerPage: String, CaseIterable, Identifiable, Codable {
    case princess, unicorn, fairy, mermaid, salon, bakery, forest, aquarium, garden, spa

    var id: String { rawValue }
    static let stickerIDs = 0..<20

    // Durable IDs are array positions. The first eight of the three original
    // pages retain their v1 meaning even when displayed in a different order.
    var keys: [String] {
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
        }
    }

    var order: [Int] {
        let first: [Int]
        switch self {
        case .princess: first = [7, 9, 8, 10]
        case .salon: first = [8, 1, 10, 3]
        default: first = [0, 1, 2, 3]
        }
        return first + Self.stickerIDs.filter { !first.contains($0) }
    }

    var dock: UInt32 {
        switch self {
        case .princess, .fairy: return 0x795391
        case .aquarium, .mermaid: return 0x295687
        case .salon, .bakery, .unicorn: return 0xA54870
        default: return 0x347B75
        }
    }
}

struct PuffyStickerPlacement: Codable, Equatable, Identifiable {
    let stickerID: Int
    let x: Double
    let y: Double
    let scale: Double
    let rotation: Double
    var id: Int { stickerID }

    static let scaleRange = 0.65...1.65
    fileprivate var valid: Bool {
        PuffyStickerPage.stickerIDs.contains(stickerID)
            && (0...1).contains(x) && (0...1).contains(y)
            && Self.scaleRange.contains(scale) && (-180...180).contains(rotation)
    }
}

/// Arrays are paint order, back to front. An ID absent from its array is
/// physically on its original sheet slot; a placed sticker leaves a silhouette.
struct PuffyStickerBoard: Codable, Equatable {
    private var version = 2
    private var pages: [String: [PuffyStickerPlacement]] = [:]

    init() {}

    private enum CodingKeys: String, CodingKey { case version, pages }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        version = try fields.decode(Int.self, forKey: .version)
        pages = try fields.decode([String: [PuffyStickerPlacement]].self, forKey: .pages)
        let legacy = version == 1
        guard (legacy || version == 2), pages.allSatisfy({ key, pieces in
            PuffyStickerPage(rawValue: key) != nil
                && (!legacy || (["forest", "princess", "salon"].contains(key) && pieces.allSatisfy { $0.id < 8 }))
                && pieces.count <= PuffyStickerPage.stickerIDs.count
                && pieces.allSatisfy(\.valid)
                && Set(pieces.map(\.stickerID)).count == pieces.count
        }) else {
            throw DecodingError.dataCorruptedError(forKey: .pages, in: fields,
                                                    debugDescription: "Invalid puffy sticker board")
        }
        version = 2
    }

    func placements(on page: PuffyStickerPage) -> [PuffyStickerPlacement] { pages[page.rawValue] ?? [] }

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

    func placement(page: PuffyStickerPage, stickerID: Int) -> PuffyStickerPlacement? {
        board.placements(on: page).first { $0.stickerID == stickerID }
    }

    @discardableResult
    func place(page: PuffyStickerPage, stickerID: Int, x: Double, y: Double,
               scale: Double = 1, rotation: Double = 0) -> Bool {
        let piece = PuffyStickerPlacement(stickerID: stickerID, x: x, y: y, scale: scale, rotation: rotation)
        guard piece.valid else { return false }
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

    private func commit(page: PuffyStickerPage, pieces: [PuffyStickerPlacement]) -> Bool {
        guard status != .protected else { return false }
        var next = board
        next.replace(on: page, with: pieces)
        guard next != board else { return true }
        guard write(next) else {
            status = .writeFailed
            return false
        }
        board = next
        status = .ready
        return true
    }
}
