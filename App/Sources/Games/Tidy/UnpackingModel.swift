import Foundation
import SwiftUI

// MARK: - Unpacking Mode Domain Model

enum UnpackingRoomID: String, CaseIterable, Identifiable, Codable {
    case bedroom
    case cozyWardrobe
    case bathroom
    case koreanKitchen
    case livingRoom
    case artNook
    case fairyPlayroom
    case starlightBalcony
    case gardenShed
    case readingLoft

    /// Rooms whose plates are authored directly inside `App/Resources/Games/Tidy/`
    /// rather than listed in the legacy `storybook-tidy.json` 6-room manifest.
    static let authoredRooms: Set<Self> = [.bathroom, .gardenShed, .cozyWardrobe, .readingLoft]

    var id: String { rawValue }

    /// Sunlit Storybook chapter accents (warm sun-baked pastels, zero neon).
    var accentHex: UInt32 {
        switch self {
        case .bedroom: return 0xE2857E
        case .cozyWardrobe: return 0xF3B397
        case .bathroom: return 0x8EC7BA
        case .koreanKitchen: return 0xF2A45A
        case .livingRoom: return 0x8CB88E
        case .artNook: return 0xF4CF65
        case .fairyPlayroom: return 0x8E9ED6
        case .starlightBalcony: return 0x6B7BB5
        case .gardenShed: return 0xC9A47A
        case .readingLoft: return 0xD4829C
        }
    }

    var badgeSymbol: String {
        switch self {
        case .bedroom: return "bed.double.fill"
        case .cozyWardrobe: return "hanger"
        case .bathroom: return "bathtub.fill"
        case .koreanKitchen: return "cup.and.saucer.fill"
        case .livingRoom: return "sofa.fill"
        case .artNook: return "paintpalette.fill"
        case .fairyPlayroom: return "sparkles"
        case .starlightBalcony: return "moon.stars.fill"
        case .gardenShed: return "leaf.fill"
        case .readingLoft: return "book.fill"
        }
    }

    var next: UnpackingRoomID {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .bedroom }
        return all[(idx + 1) % all.count]
    }
}

enum SurfaceKind: String, CaseIterable, Codable {
    case shelf
    case desk
    case bed
    case floor
    case wall
    case wardrobe
}

struct SurfaceZone: Identifiable, Equatable {
    let id: String
    let kind: SurfaceKind
    let rect: CGRect
    /// Baseline Y where standing items ground their bottom edge (for `.wardrobe`, the hanging rod line sits near `rect.minY + 30`; ignored for free-2D `.wall` surfaces).
    let restY: CGFloat
}

enum UnpackingContainerKind: String, CaseIterable, Codable {
    case cardboardBox
    case vintageSuitcase
    case wovenBasket
}

enum UnpackingWeightClass: Int, Codable {
    case feather   // paper, socks, seed packets, fairy lights
    case light     // plush, towels, hats, hangers, sponges
    case medium    // books, lamps, mugs, clocks, toys, boots
    case heavy     // rice cooker, kettle, teapot, watering can, piggy bank

    /// Subtle carry-tilt responsiveness: heavier treasures feel grounded and calm.
    var tiltScale: CGFloat {
        switch self {
        case .feather: return 1.18
        case .light: return 1.05
        case .medium: return 0.88
        case .heavy: return 0.62
        }
    }

    /// Extra shadow depth & contact weight when lifted and seated.
    var shadowStrength: Double {
        switch self {
        case .feather: return 0.16
        case .light: return 0.21
        case .medium: return 0.26
        case .heavy: return 0.32
        }
    }

    /// Lift height multiplier: heavy appliances stay slightly closer to the tabletop.
    var liftScale: CGFloat {
        switch self {
        case .feather: return 1.12
        case .light: return 1.04
        case .medium: return 0.96
        case .heavy: return 0.84
        }
    }
}

enum UnpackingItemKind: String, CaseIterable, Codable {
    // 24 established personal Unpacking treasures
    case deskLamp
    case hanbokDoll
    case jewelCompact
    case familyPhoto
    case piggyBank
    case succulentPot
    case alarmClock
    case diaryBook
    case plushBunny
    case fairyLights
    case riceCooker
    case kettle
    case teapot
    case slippers
    case artPoster
    case flowerVase
    case plushCat
    case musicBox
    case foldedTowel
    case soapPump
    case bathSponge
    case wateringCan
    case seedPacket
    case handTrowel

    // 10 brand-new Sunlit Storybook Unpacking treasures (wardrobe, reading loft & cozy rooms)
    case dressHanger
    case coatHanger
    case foldedSweater
    case sunHat
    case rainBoots
    case storyGlobe
    case nightLight
    case teaCaddy
    case wallClock
    case paintCup

    // 18 classic Tidy items adapted to cozy room scale
    case book
    case teddy
    case plant
    case crayon
    case mug
    case bowl
    case plate
    case shoe
    case hat
    case ball
    case car
    case star
    case lunchbox
    case jar
    case jam
    case frame
    case block
    case duck

    var tidyKind: TidyKind? {
        switch self {
        case .book: return .book
        case .teddy: return .teddy
        case .plant: return .plant
        case .crayon: return .crayon
        case .mug: return .mug
        case .bowl: return .bowl
        case .plate: return .plate
        case .shoe: return .shoe
        case .hat: return .hat
        case .ball: return .ball
        case .car: return .car
        case .star: return .star
        case .lunchbox: return .lunchbox
        case .jar: return .jar
        case .jam: return .jam
        case .frame: return .frame
        case .block: return .block
        case .duck: return .duck
        default: return nil
        }
    }

    var size: CGSize {
        switch self {
        case .deskLamp: return CGSize(width: 66, height: 92)
        case .hanbokDoll: return CGSize(width: 64, height: 92)
        case .jewelCompact: return CGSize(width: 56, height: 50)
        case .familyPhoto: return CGSize(width: 78, height: 68)
        case .piggyBank: return CGSize(width: 72, height: 56)
        case .succulentPot: return CGSize(width: 56, height: 64)
        case .alarmClock: return CGSize(width: 60, height: 64)
        case .diaryBook: return CGSize(width: 58, height: 70)
        case .plushBunny: return CGSize(width: 66, height: 90)
        case .fairyLights: return CGSize(width: 176, height: 42)
        case .riceCooker: return CGSize(width: 82, height: 72)
        case .kettle: return CGSize(width: 72, height: 66)
        case .teapot: return CGSize(width: 76, height: 60)
        case .slippers: return CGSize(width: 86, height: 42)
        case .artPoster: return CGSize(width: 86, height: 102)
        case .flowerVase: return CGSize(width: 58, height: 88)
        case .plushCat: return CGSize(width: 74, height: 66)
        case .musicBox: return CGSize(width: 64, height: 74)
        case .foldedTowel: return CGSize(width: 78, height: 34)
        case .soapPump: return CGSize(width: 48, height: 76)
        case .bathSponge: return CGSize(width: 56, height: 49)
        case .wateringCan: return CGSize(width: 88, height: 65)
        case .seedPacket: return CGSize(width: 55, height: 69)
        case .handTrowel: return CGSize(width: 39, height: 86)
        // 10 new cozy storybook treasures
        case .dressHanger: return CGSize(width: 74, height: 112)
        case .coatHanger: return CGSize(width: 78, height: 114)
        case .foldedSweater: return CGSize(width: 82, height: 44)
        case .sunHat: return CGSize(width: 84, height: 48)
        case .rainBoots: return CGSize(width: 74, height: 64)
        case .storyGlobe: return CGSize(width: 64, height: 78)
        case .nightLight: return CGSize(width: 62, height: 68)
        case .teaCaddy: return CGSize(width: 52, height: 66)
        case .wallClock: return CGSize(width: 72, height: 72)
        case .paintCup: return CGSize(width: 54, height: 76)
        // Reused classic items scaled naturally for full rooms
        case .book: return CGSize(width: 24, height: 84)
        case .teddy: return CGSize(width: 68, height: 76)
        case .plant: return CGSize(width: 60, height: 80)
        case .crayon: return CGSize(width: 20, height: 72)
        case .mug: return CGSize(width: 48, height: 44)
        case .bowl: return CGSize(width: 68, height: 32)
        case .plate: return CGSize(width: 82, height: 18)
        case .shoe: return CGSize(width: 68, height: 38)
        case .hat: return CGSize(width: 72, height: 44)
        case .ball: return CGSize(width: 54, height: 54)
        case .car: return CGSize(width: 72, height: 42)
        case .star: return CGSize(width: 58, height: 58)
        case .lunchbox: return CGSize(width: 80, height: 56)
        case .jar: return CGSize(width: 44, height: 58)
        case .jam: return CGSize(width: 44, height: 50)
        case .frame: return CGSize(width: 64, height: 78)
        case .block: return CGSize(width: 46, height: 46)
        case .duck: return CGSize(width: 52, height: 46)
        }
    }

    var material: TidyMaterial {
        if let tk = tidyKind { return tk.material }
        switch self {
        case .deskLamp, .alarmClock, .kettle, .teaCaddy: return .metal
        case .hanbokDoll, .plushBunny, .plushCat, .slippers,
             .foldedTowel, .bathSponge, .dressHanger, .coatHanger, .foldedSweater, .sunHat: return .plush
        case .jewelCompact, .riceCooker, .soapPump, .wateringCan, .rainBoots, .nightLight: return .plastic
        case .familyPhoto, .artPoster, .diaryBook, .seedPacket: return .paper
        case .piggyBank, .succulentPot, .teapot, .paintCup: return .ceramic
        case .flowerVase, .fairyLights, .storyGlobe: return .glass
        case .musicBox, .wallClock: return .wood
        case .handTrowel: return .metal
        default: return .plastic
        }
    }

    var weightClass: UnpackingWeightClass {
        switch self {
        case .artPoster, .seedPacket, .fairyLights, .crayon, .bathSponge:
            return .feather
        case .plushBunny, .plushCat, .teddy, .hanbokDoll, .slippers, .foldedTowel,
             .foldedSweater, .dressHanger, .coatHanger, .sunHat, .hat, .duck, .star, .ball:
            return .light
        case .riceCooker, .kettle, .teapot, .piggyBank, .wateringCan, .storyGlobe:
            return .heavy
        default:
            return .medium
        }
    }

    /// Hanging wardrobe garments hook onto the brass wardrobe rod by their top hanger.
    var hangsOnRail: Bool {
        self == .dressHanger || self == .coatHanger
    }

    /// Forgiving natural surface compatibility: never traps the player in a 1-slot riddle.
    var allowedSurfaces: Set<SurfaceKind> {
        switch self {
        case .dressHanger, .coatHanger:
            return [.wardrobe, .bed]
        case .artPoster, .familyPhoto, .frame:
            return [.wall, .shelf, .desk]
        case .wallClock:
            return [.wall, .shelf]
        case .fairyLights:
            return [.wall, .shelf]
        case .slippers, .shoe:
            return [.floor]
        case .rainBoots:
            return [.floor, .shelf]
        case .riceCooker:
            return [.desk, .shelf, .floor]
        case .jewelCompact, .alarmClock, .flowerVase, .teapot, .kettle, .plate, .bowl,
             .mug, .jar, .jam, .musicBox, .storyGlobe, .nightLight, .teaCaddy, .paintCup:
            return [.shelf, .desk]
        case .foldedSweater, .sunHat:
            return [.shelf, .bed, .desk]
        default:
            return [.shelf, .desk, .bed, .floor]
        }
    }

    var prefersWall: Bool {
        switch self {
        case .artPoster, .familyPhoto, .frame, .fairyLights, .wallClock:
            return true
        default:
            return false
        }
    }

    var isLighting: Bool {
        self == .deskLamp || self == .fairyLights || self == .nightLight
    }

    var isInteractive: Bool {
        switch self {
        case .deskLamp, .fairyLights, .nightLight, .musicBox, .alarmClock, .wallClock,
             .plushBunny, .plushCat, .riceCooker, .hanbokDoll, .jewelCompact, .piggyBank,
             .kettle, .teapot, .teddy, .storyGlobe, .soapPump, .wateringCan, .duck:
            return true
        default:
            return false
        }
    }

    static let authoredItems: Set<Self> = [
        .foldedTowel, .soapPump, .bathSponge, .wateringCan, .seedPacket, .handTrowel,
        .dressHanger, .coatHanger, .foldedSweater, .sunHat, .rainBoots,
        .storyGlobe, .nightLight, .teaCaddy, .wallClock, .paintCup
    ]

    static let newUnpackingItems: [UnpackingItemKind] = [
        .foldedTowel, .soapPump, .bathSponge, .wateringCan, .seedPacket, .handTrowel,
        .dressHanger, .coatHanger, .foldedSweater, .sunHat, .rainBoots,
        .storyGlobe, .nightLight, .teaCaddy, .wallClock, .paintCup,
        .deskLamp, .hanbokDoll, .jewelCompact, .familyPhoto, .piggyBank, .succulentPot,
        .alarmClock, .diaryBook, .plushBunny, .fairyLights, .riceCooker, .kettle,
        .teapot, .slippers, .artPoster, .flowerVase, .plushCat, .musicBox
    ]
}

struct UnpackingItemSpec: Equatable, Codable, Identifiable {
    let id: String
    let kind: UnpackingItemKind
    let color: Int
}

struct UnpackingBoxSpec: Equatable, Identifiable {
    let id: String
    let rect: CGRect
    let items: [UnpackingItemSpec]
    let container: UnpackingContainerKind
    let tintHex: UInt32

    init(
        id: String,
        rect: CGRect,
        items: [UnpackingItemSpec],
        container: UnpackingContainerKind = .cardboardBox,
        tintHex: UInt32 = 0xD4AB7B
    ) {
        self.id = id
        self.rect = rect
        self.items = items
        self.container = container
        self.tintHex = tintHex
    }
}

struct UnpackingRoomSpec: Identifiable {
    let id: UnpackingRoomID
    let floorY: CGFloat
    let surfaces: [SurfaceZone]
    let boxes: [UnpackingBoxSpec]

    var allItems: [UnpackingItemSpec] {
        boxes.flatMap(\.items)
    }

    func surface(id: String) -> SurfaceZone? {
        surfaces.first { $0.id == id }
    }
}

// MARK: - Persistence (`Games/tidy/unpacking.json`)

struct SavedUnpackingItem: Codable, Equatable {
    var itemID: String
    var kind: UnpackingItemKind
    var color: Int
    var surfaceID: String
    var x: CGFloat
    var y: CGFloat
    var z: Int
    var isLit: Bool
}

struct SavedUnpackingStagedItem: Codable, Equatable {
    var itemID: String
    var x: CGFloat
    var y: CGFloat
    var z: Int
}

struct SavedUnpackingRoom: Codable, Equatable {
    var completed: Bool
    var placed: [SavedUnpackingItem]
    var openedBoxes: [String]
    // Absent on older saves. These pieces have left the box but have no home yet.
    var staged: [SavedUnpackingStagedItem]? = nil
    // Absent on older saves and non-wardrobe rooms. Remembers open/closed oak wardrobe doors.
    var wardrobeOpen: Bool? = nil
}

struct UnpackingSave: Codable, Equatable {
    var rooms: [String: SavedUnpackingRoom] = [:]
    var earnedRooms: Set<String>? = nil
    var suspendedLayouts: [String: SavedUnpackingRoom]? = nil
}

// A syntactically valid but damaged snapshot must reach GameStorage's
// recovery path before restoration can discard duplicates or overflow zCounter.
extension UnpackingSave {
    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        rooms = try fields.decode([String: SavedUnpackingRoom].self, forKey: .rooms)
        earnedRooms = try fields.decodeIfPresent(Set<String>.self, forKey: .earnedRooms)
        suspendedLayouts = try fields.decodeIfPresent([String: SavedUnpackingRoom].self, forKey: .suspendedLayouts)
        func validate(_ room: SavedUnpackingRoom, key: CodingKeys) throws {
            var ids = Set<String>()
            for item in room.placed {
                guard !item.itemID.isEmpty, ids.insert(item.itemID).inserted,
                      (0...Int(Int32.max)).contains(item.z), item.x.isFinite, item.y.isFinite else {
                    throw DecodingError.dataCorruptedError(forKey: key, in: fields,
                                                           debugDescription: "Invalid unpacking placement")
                }
            }
            for item in room.staged ?? [] {
                guard !item.itemID.isEmpty, ids.insert(item.itemID).inserted,
                      (0...Int(Int32.max)).contains(item.z), item.x.isFinite, item.y.isFinite else {
                    throw DecodingError.dataCorruptedError(forKey: key, in: fields,
                                                           debugDescription: "Invalid staged unpacking item")
                }
            }
        }
        for room in rooms.values { try validate(room, key: .rooms) }
        if let suspendedLayouts {
            for room in suspendedLayouts.values { try validate(room, key: .suspendedLayouts) }
        }
    }
}

final class UnpackingStore: ObservableObject {
    static let fileName = "unpacking.json"

    @Published var data: UnpackingSave
    private let commitsToDisk: Bool

    init(loadFromDisk: Bool = true) {
        commitsToDisk = loadFromDisk
        if loadFromDisk,
           let saved = GameStorage.load(UnpackingSave.self, game: TidyGame.id, file: Self.fileName) {
            data = saved
        } else {
            data = UnpackingSave()
        }
    }

    func roomSave(for id: UnpackingRoomID) -> SavedUnpackingRoom? {
        data.rooms[id.rawValue]
    }

    func suspendedLayout(for id: UnpackingRoomID) -> SavedUnpackingRoom? {
        data.suspendedLayouts?[id.rawValue]
    }

    func switchLayout(room id: UnpackingRoomID, to layout: SavedUnpackingRoom?,
                      parking previous: SavedUnpackingRoom?) -> Bool {
        var next = data
        if isCompleted(id) || previous?.completed == true || layout?.completed == true {
            next.earnedRooms = (next.earnedRooms ?? []).union([id.rawValue])
        }
        next.rooms[id.rawValue] = layout
        var parked = next.suspendedLayouts ?? [:]
        parked[id.rawValue] = previous
        next.suspendedLayouts = parked.isEmpty ? nil : parked
        guard !commitsToDisk || GameStorage.save(next, game: TidyGame.id, file: Self.fileName) else { return false }
        data = next
        return true
    }

    func isCompleted(_ id: UnpackingRoomID) -> Bool {
        data.earnedRooms?.contains(id.rawValue) == true || data.rooms[id.rawValue]?.completed == true
    }

    var completedCount: Int {
        UnpackingRoomID.allCases.filter { isCompleted($0) }.count
    }

    func update(room id: UnpackingRoomID, save roomSave: SavedUnpackingRoom, persist: Bool = true) {
        if roomSave.completed || isCompleted(id) { rememberCompletion(id) }
        data.rooms[id.rawValue] = roomSave
        if persist && commitsToDisk {
            GameStorage.saveAsync(data, game: TidyGame.id, file: Self.fileName)
        }
    }

    private func rememberCompletion(_ id: UnpackingRoomID) {
        var completed = data.earnedRooms ?? []
        completed.insert(id.rawValue)
        data.earnedRooms = completed
    }

    func clear(room id: UnpackingRoomID, persist: Bool = true) {
        if isCompleted(id) { rememberCompletion(id) }
        data.rooms.removeValue(forKey: id.rawValue)
        if persist && commitsToDisk {
            GameStorage.saveAsync(data, game: TidyGame.id, file: Self.fileName)
        }
    }

    func saveSync() {
        guard commitsToDisk else { return }
        GameStorage.save(data, game: TidyGame.id, file: Self.fileName)
    }
}
