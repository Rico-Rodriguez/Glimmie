import Foundation

/// Four cohesive Bluey picture-book storybook neighborhoods partitioning every live room in Glimmie.
/// Pure Foundation model: zero SwiftUI dependencies so layout and routing tests run deterministically.
enum HomeNeighborhood: String, CaseIterable, Identifiable, Equatable {
    case meadow
    case terrace
    case market
    case creek

    var id: String { rawValue }

    /// Canonical room IDs displayed in this neighborhood, in display order.
    var roomIDs: [String] {
        switch self {
        case .meadow:
            return ["puffy-stickers", "felt-board", "bubble-garden", "window-fog"]
        case .terrace:
            return ["dressup", "salon", "fairies", "coloring", "tidy"]
        case .market:
            return ["bakery", "icecream", "pizza", "potionlab"]
        case .creek:
            return ["petvet", "garden", "aquarium", "spa"]
        }
    }

    static let allOrderedRoomIDs: [String] = allCases.flatMap(\.roomIDs)

    static func neighborhood(for roomID: String) -> HomeNeighborhood? {
        allCases.first { $0.roomIDs.contains(roomID) }
    }

    var backdropAssetName: String { "bg-\(rawValue)" }
    var tabAssetName: String { "tab-\(rawValue)" }
    static func cottageAssetName(for roomID: String) -> String { "cottage-\(roomID)" }

    var accessibleTitle: String {
        switch self {
        case .meadow: return "Craft Meadow"
        case .terrace: return "Fairy Terrace"
        case .market: return "Treats Market"
        case .creek: return "Critter Creek"
        }
    }

    /// Harmonized sunlit storybook accent, wash, and shade tokens matching Theme.swift.
    var tintHex: UInt32 {
        switch self {
        case .meadow: return 0x8CB88E
        case .terrace: return 0xF3B397
        case .market: return 0xF2A45A
        case .creek: return 0x74B3E0
        }
    }

    var washHex: UInt32 {
        switch self {
        case .meadow: return 0xDDF0DE
        case .terrace: return 0xFCE5DA
        case .market: return 0xFCE8D2
        case .creek: return 0xDCEEFB
        }
    }

    var shadeHex: UInt32 {
        switch self {
        case .meadow: return 0x67946A
        case .terrace: return 0xD78F71
        case .market: return 0xD6833A
        case .creek: return 0x4E8EC0
        }
    }

    func next() -> HomeNeighborhood {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .meadow }
        return all[(idx + 1) % all.count]
    }

    func previous() -> HomeNeighborhood {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .meadow }
        return all[(idx + all.count - 1) % all.count]
    }
}
