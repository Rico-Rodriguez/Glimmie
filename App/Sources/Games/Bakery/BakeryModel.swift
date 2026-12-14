import AVFoundation
import SwiftUI

// MARK: - Colors and choices (everything is free and open)

struct Flavor {
    let color: RGB
    /// 0 none, 1 chocolate chips, 2 cookie bits (ice cream only)
    let chips: Int
    /// The topping drawn on the flavor's bottle or tub label.
    let icon: String
}

enum BakeryPalette {
    static let flavorNames = ["vanilla", "chocolate", "strawberry", "blueberry", "banana", "mint chip",
                              "orange", "grape", "bubblegum", "red velvet", "pistachio", "cookies and cream"]
    static let frostingNames = ["white", "cream", "blush", "rose", "lavender", "purple",
                                "pale blue", "sky blue", "mint", "yellow", "peach", "chocolate"]
    static let linerNames = ["peach", "sky blue", "yellow", "mint", "purple", "orange", "rose", "blue", "green", "cream"]
    static let candyNames = ["rose", "pink", "red", "orange", "yellow", "mint", "green", "sky blue", "blue", "purple", "violet", "cream"]
    static let trayNames = ["fruit", "candy", "cookies and sweets", "decorations", "sprinkles"]

    static let flavors: [Flavor] = [
        Flavor(color: RGB(hex: "#FFF0C8"), chips: 0, icon: "top_flower"),      // vanilla
        Flavor(color: RGB(hex: "#9B6146"), chips: 0, icon: "top_chocolate"),   // chocolate
        Flavor(color: RGB(hex: "#FFA8C0"), chips: 0, icon: "top_strawberry"),  // strawberry
        Flavor(color: RGB(hex: "#9DB8F5"), chips: 0, icon: "top_blueberry"),   // blueberry
        Flavor(color: RGB(hex: "#FFE27A"), chips: 0, icon: "top_banana"),      // banana
        Flavor(color: RGB(hex: "#A8E8CF"), chips: 1, icon: "top_mint"),        // mint chip
        Flavor(color: RGB(hex: "#FFB26B"), chips: 0, icon: "top_orange"),      // orange
        Flavor(color: RGB(hex: "#CDB4FF"), chips: 0, icon: "top_grapes"),      // grape
        Flavor(color: RGB(hex: "#9FD8F7"), chips: 0, icon: "top_pearl"),       // bubblegum
        Flavor(color: RGB(hex: "#E8607A"), chips: 0, icon: "top_heart"),       // red velvet
        Flavor(color: RGB(hex: "#C8E09A"), chips: 0, icon: "top_kiwi"),        // pistachio
        Flavor(color: RGB(hex: "#F3F0EC"), chips: 2, icon: "top_cookie"),      // cookies and cream
    ]

    static let scoopFlavors = flavors + [
        Flavor(color: RGB(hex: "#FFC55C"), chips: 0, icon: "top_orange"),      // mango
    ]

    static let frostings: [RGB] = ["#FFFFFF", "#FDF5E4", "#F6C6C1", "#E2857E", "#C9D0EE", "#8E9ED6",
                                   "#DCEEFB", "#74B3E0", "#8EC7BA", "#F4CF65", "#F3B397", "#8A5A44"].map { RGB(hex: $0) }

    static let liners: [RGB] = ["#F3B397", "#74B3E0", "#F4CF65", "#8EC7BA", "#8E9ED6", "#F2A45A",
                                "#E2857E", "#4E8EC0", "#8CB88E", "#FDF8EE"].map { RGB(hex: $0) }

    static let candy: [RGB] = ["#E2857E", "#F6C6C1", "#C2655E", "#F2A45A", "#F4CF65", "#8EC7BA",
                               "#8CB88E", "#74B3E0", "#4E8EC0", "#8E9ED6", "#6B7BB5", "#FDF8EE"].map { RGB(hex: $0) }

    static let sauces: [RGB] = ["#6B3A2E", "#C2655E", "#D98C3A", "#6B7BB5", "#FDF8EE", "#8CB88E"].map { RGB(hex: $0) }

    static let cones = ["waffle", "sugar", "choco", "pinkdip", "cup"]
    static let frostStyles = ["swirl", "cloud", "dome"]
    static let customers = ["bunny", "kitty", "bear", "puppy", "panda", "fox", "piggy", "frog"]

    /// Topping trays: (tray icon, toppings)
    static let trays: [(icon: String, items: [String])] = [
        ("top_strawberry", ["strawberry", "cherry", "cherries", "blueberry", "raspberry", "banana", "kiwi", "orange", "grapes", "mint"]),
        ("top_heart", ["heart", "star", "gumdrop", "gummy", "lollipop", "cane", "worm", "pearl", "mochi"]),
        ("top_macaron", ["macaron", "donut", "marshmallow", "cream", "cookie", "wafer", "chocolate", "chocheart", "chip"]),
        ("top_candle", ["candle", "crown", "horn", "butterfly", "flower", "bow", "rainbow", "cloud", "sparkle"]),
        ("bit_sprinkle", ["*sprinkle", "*nonpareil", "*confheart", "*confstar", "*curl"]),
    ]
}

enum BungeoppangFilling: Int, CaseIterable, Codable {
    case redBean, custard, strawberry, sweetPotato, chocolate, matcha

    var fillHex: UInt32 {
        switch self {
        case .redBean: return 0x7A2E3B
        case .custard: return 0xFFE07A
        case .strawberry: return 0xE2857E
        case .sweetPotato: return 0xF5B942
        case .chocolate: return 0x6B3E2E
        case .matcha: return 0x8FD18B
        }
    }

    var accentHex: UInt32 {
        switch self {
        case .redBean: return 0x4E1924
        case .custard: return 0xD99E34
        case .strawberry: return 0xE2385C
        case .sweetPotato: return 0xD68228
        case .chocolate: return 0x452418
        case .matcha: return 0x569955
        }
    }
}

// MARK: - A treat

enum TreatKind: String, Codable, CaseIterable {
    case cake, cupcake, bungeoppang, iceCream

    /// Treats baked in the Bakery kitchen (`.iceCream` is kept only to decode legacy bakery.json saves).
    static let kitchenCases: [TreatKind] = [.cake, .cupcake, .bungeoppang]
}

struct PlacedTopping: Codable, Equatable, Identifiable {
    var id = UUID()
    /// Sprite name, "top_<name>" or "bit_<name>".
    var sprite: String
    var x: Double
    var y: Double
    var rot: Double = 0
    var scale: Double = 1
    var color: Int = 0
}

struct Treat: Codable, Equatable {
    var kind: TreatKind = .cake
    var flavor = 0
    var tiers = 1
    /// Frosting color, nil until frosted.
    var frosting: Int?
    var frostStyle = "swirl"
    /// Cupcake frosting: 0 (none) to 3 swirls.
    var frostStage = 0
    var liner = 0
    var cone = "waffle"
    var scoops: [Int] = []
    var sauce: Int?
    var toppings: [PlacedTopping] = []
    /// Spatula strokes in the cake frosting, as flat x, y pairs (stage units). nil in older saves.
    var swoosh: [[Int]]?
    var spreadFinished: Bool?
    /// Bungeoppang filling (`BungeoppangFilling.rawValue`). nil in older saves.
    var filling: Int?
    /// Korean Strawberry Fresh-Cream Cake whipped-cream & sliced-strawberry crown. nil in older saves.
    var freshCreamCrown: Bool?

    init(kind: TreatKind = .cake) { self.kind = kind }

    var swooshPoints: [[CGPoint]] {
        (swoosh ?? []).map { s in
            stride(from: 0, to: s.count - 1, by: 2).map { CGPoint(x: CGFloat(s[$0]), y: CGFloat(s[$0 + 1])) }
        }
    }

    var bungeoppangFilling: BungeoppangFilling {
        BungeoppangFilling(rawValue: filling ?? 0) ?? .redBean
    }

    /// A pretty finished treat (for the wish bubble, tiles and screenshots).
    static func sample(_ kind: TreatKind, seed: Int) -> Treat {
        var t = Treat(kind: kind)
        var rng = SeededRandom(seed)
        t.flavor = rng.int(BakeryPalette.flavors.count)
        t.frosting = rng.int(BakeryPalette.frostings.count)
        t.liner = rng.int(BakeryPalette.liners.count)
        switch kind {
        case .cake:
            if seed == 4 || seed % 3 == 1 {
                t.flavor = 0
                t.tiers = seed == 4 ? 2 : 1 + rng.int(3)
                t.frosting = 0
                t.freshCreamCrown = true
                let top = BakeryArt.shared.tiers[t.tiers - 1]
                t.toppings = [PlacedTopping(sprite: "top_strawberry", x: 300, y: Double(top.t - 26), scale: 1.05)]
            } else {
                t.tiers = 1 + rng.int(3)
                let top = BakeryArt.shared.tiers[t.tiers - 1]
                t.toppings = [PlacedTopping(sprite: "top_strawberry", x: 300, y: Double(top.t - 22)),
                              PlacedTopping(sprite: "top_cream", x: Double(300 - top.hw * 0.55), y: Double(top.t - 4), scale: 0.7, color: 11),
                              PlacedTopping(sprite: "top_cream", x: Double(300 + top.hw * 0.55), y: Double(top.t - 4), scale: 0.7, color: 11)]
            }
        case .cupcake:
            t.frostStyle = BakeryPalette.frostStyles[rng.int(3)]
            t.frostStage = 3
            t.toppings = [PlacedTopping(sprite: "top_cherry", x: 300, y: 196)]
        case .bungeoppang:
            t.flavor = seed == 9 ? 0 : rng.int(BakeryPalette.flavors.count)
            t.filling = seed == 9 ? BungeoppangFilling.redBean.rawValue : rng.int(BungeoppangFilling.allCases.count)
            t.frosting = seed == 9 ? 2 : 2 + rng.int(BakeryPalette.frostings.count - 2)
            t.toppings = [PlacedTopping(sprite: "top_strawberry", x: 288, y: 318, scale: 0.85),
                          PlacedTopping(sprite: "top_cream", x: 336, y: 326, scale: 0.72, color: 11)]
        case .iceCream:
            t.cone = BakeryPalette.cones[rng.int(BakeryPalette.cones.count)]
            t.scoops = (0..<(1 + rng.int(3))).map { _ in rng.int(BakeryPalette.flavors.count) }
            t.sauce = rng.int(2) == 0 ? rng.int(BakeryPalette.sauces.count) : nil
            let top = BakeryArt.shared.scoopY0 - CGFloat(t.scoops.count - 1) * BakeryArt.shared.scoopDY
            t.toppings = [PlacedTopping(sprite: "top_cherry", x: 300, y: Double(top - 96))]
        }
        return t
    }
}

struct SeededRandom {
    private var state: UInt64
    init(_ seed: Int) { state = UInt64(truncatingIfNeeded: seed) &* 0x9E3779B97F4A7C15 &+ 0x1234567 }
    mutating func next() -> UInt64 {
        state ^= state >> 12; state ^= state << 25; state ^= state >> 27
        return state &* 2685821657736338717
    }
    mutating func int(_ n: Int) -> Int { n <= 0 ? 0 : Int(next() % UInt64(n)) }
    mutating func unit() -> Double { Double(next() % 10_000) / 10_000 }
}

// MARK: - Saved things: served treats and hearts

struct BakeryKitchenProgress: Codable, Equatable {
    struct Mixing: Codable, Equatable {
        var added: [String] = []
        var pours: [String: Double] = [:]
        var flavorChosen = false
        var mixed = 0.0
        var done = false
    }

    struct Oven: Codable, Equatable {
        enum Phase: String, Codable { case choose, pour, ready, baking, done }
        var phase: Phase = .choose
        var pouredSeconds = 0.0
        var bakedSeconds = 0.0
    }

    var mixing = Mixing()
    var oven = Oven()
}

struct BakeryDraft: Codable {
    var treat: Treat
    var order: BakeryOrder
    var step: Int
    var progress: BakeryKitchenProgress? = nil
    var readyToServe: Bool? = nil
}

struct BakerySale: Codable {
    let id: UUID
    let treat: Treat
    let stars: Int
    let totalServed: Int
}

struct BakerySave: Codable {
    var draft: BakeryDraft?
    var hearts = 0
    var served: [Treat] = []
    var importedIceCreamHearts: Bool?
    var pendingSales: [BakerySale]? = nil
    var lifetimeServed: Int? = nil
    var knownServes: Int {
        max(lifetimeServed ?? 0, served.count, pendingSales?.map(\.totalServed).max() ?? 0)
    }

    mutating func completeSale(_ treat: Treat, stars: Int, receipt: UUID = UUID()) {
        guard pendingSales?.contains(where: { $0.id == receipt }) != true else { return }
        draft = nil
        hearts += max(1, stars)
        let total = knownServes
        let next = total == Int.max ? total : total + 1
        lifetimeServed = next
        served.insert(treat, at: 0)
        pendingSales = (pendingSales ?? []) + [BakerySale(id: receipt, treat: treat, stars: stars, totalServed: next)]
    }
}

final class BakeryStore: ObservableObject {
    static let game = "bakery"
    private var lifetimeServed: Int

    var draft: BakeryDraft?
    private var pendingSales: [BakerySale]
    @Published var hearts: Int
    @Published var served: [Treat]

    convenience init() {
        let s = GameStorage.load(BakerySave.self, game: BakeryStore.game, file: "bakery.json") ?? BakerySave()
        self.init(snapshot: s)
    }

    init(snapshot s: BakerySave) {
        hearts = s.hearts
        served = s.served
        lifetimeServed = s.knownServes
        draft = s.draft
        pendingSales = s.pendingSales ?? []
    }

    /// Serves a treat; the customer's stars go into the heart jar.
    func serve(_ t: Treat, hearts earned: Int = 1) {
        hearts += max(1, earned)
        served.insert(t, at: 0)
        if lifetimeServed < Int.max { lifetimeServed += 1 }
        save()
    }

    func removeServed(at index: Int) {
        guard served.indices.contains(index) else { return }
        var next = snapshot()
        next.served.remove(at: index)
        guard write(next) else { return }
        served = next.served
    }

    func earnHearts(_ earned: Int) {
        hearts += earned
        save()
    }

    func recordCounterSale(_ treat: Treat, stars: Int, commit: ((BakerySave) -> Bool)? = nil) -> Bool {
        var next = snapshot()
        next.completeSale(treat, stars: stars)
        guard (commit ?? write)(next) else { return false }
        draft = next.draft
        hearts = next.hearts
        served = next.served
        lifetimeServed = next.knownServes
        pendingSales = next.pendingSales ?? []
        reconcileSales()
        return true
    }

    func reconcileSales() {
        for sale in pendingSales {
            guard Coins.shared.earnOnce(Coins.reward(stars: sale.stars), receipt: sale.id, game: Self.game,
                                        from: CGPoint(x: 470, y: 360)) else { break }
            for find in BakeryFind.earned(for: sale.treat, stars: sale.stars, totalServed: sale.totalServed) {
                StickerBook.shared.find(game: Self.game, id: find.rawValue)
            }
            pendingSales.removeAll { $0.id == sale.id }
            save()
        }
    }

    private func snapshot() -> BakerySave {
        BakerySave(draft: draft, hearts: hearts, served: served, importedIceCreamHearts: true, pendingSales: pendingSales, lifetimeServed: lifetimeServed)
    }

    private func write(_ snapshot: BakerySave) -> Bool {
        GameStorage.save(snapshot, game: Self.game, file: "bakery.json")
    }

    func save() { _ = write(snapshot()) }
}

// MARK: - Sounds

/// The bakery's own effects from App/Resources/Games/Bakery (made by tools/bakery/sounds.py).
/// Effects only: no voice, never text-to-speech.
enum BakeSFX: String, CaseIterable {
    case plop, swish, squeeze, shake, nom, tick, doorbell, scoop, drizzle, oven, yay, magic, freeze
    case poof, grains, glug, sizzle, smear, batter
}

final class BakerySound {
    static let shared = BakerySound()
    private static let maxPoolSize = 3

    private let queue = DispatchQueue(label: "bakery.sound", qos: .userInitiated)
    private var players: [BakeSFX: [AVAudioPlayer]] = [:]
    private var missing: Set<BakeSFX> = []

    static func url(for s: BakeSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "Bakery") ?? GameFiles.url(s.rawValue, "wav", game: "Bakery")
    }

    private init() {
        _ = Sound.shared // sets up the audio session
    }

    func play(_ s: BakeSFX, volume: Float = 1) {
        guard !Sound.isMuted else { return }
        queue.async {
            guard !Sound.isMuted else { return }
            guard let p = self.player(for: s) else { return }
            p.volume = volume
            p.currentTime = 0
            p.play()
        }
    }

    private func player(for s: BakeSFX) -> AVAudioPlayer? {
        guard !missing.contains(s) else { return nil }
        let pool = players[s] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) { return idle }
        if pool.count < Self.maxPoolSize {
            if let url = Self.url(for: s), let created = try? AVAudioPlayer(contentsOf: url) {
                created.prepareToPlay()
                players[s] = pool + [created]
                return created
            }
            if pool.isEmpty { missing.insert(s) }
        }
        return pool.max(by: { $0.currentTime < $1.currentTime }) ?? pool.first
    }
}

extension Treat {
    /// The drawer tile's cupcake.
    static var tile: Treat {
        var t = Treat(kind: .cupcake)
        t.liner = 0; t.flavor = 1; t.frosting = 2; t.frostStyle = "swirl"; t.frostStage = 3
        t.toppings = [PlacedTopping(sprite: "top_cherry", x: 300, y: 190)]
        let bits: [(Double, Double, Double, Int)] = [(250, 300, 30, 4), (330, 290, 120, 7), (280, 350, 70, 9), (360, 340, 160, 0),
                                                     (230, 380, 10, 5), (310, 390, 100, 3), (370, 384, 50, 10), (290, 260, 140, 8)]
        for (x, y, r, c) in bits { t.toppings.append(PlacedTopping(sprite: "bit_sprinkle", x: x, y: y, rot: r, scale: 1, color: c)) }
        return t
    }
}
