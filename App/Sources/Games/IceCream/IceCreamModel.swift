import AVFoundation
import SwiftUI

// MARK: - Ice Cream & Smoothie Shop: colors, choices, orders, saves and sounds
//
// Everything is open and free. Nothing to read: every choice is a picture.

/// A stable pseudo-random number in 0..<1 for (i, salt). The shop's own, so it never depends on another game.
func icRand(_ i: Int, _ salt: Int) -> CGFloat {
    var x = UInt64(bitPattern: Int64((i &* 73_856_093) ^ (salt &* 19_349_663))) &+ 0x9E37_79B9_7F4A_7C15
    x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
    x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
    x ^= x >> 31
    return CGFloat(x % 100_000) / 100_000
}

func icClamp(_ t: CGFloat, _ lo: CGFloat = 0, _ hi: CGFloat = 1) -> CGFloat { max(lo, min(hi, t)) }

func icEase(_ t: CGFloat) -> CGFloat {
    let x = icClamp(t)
    return x * x * (3 - 2 * x)
}

/// A plain sRGB color that can be mixed and shaded.
struct ICColor: Equatable, Codable {
    var r: Double
    var g: Double
    var b: Double

    init(_ hex: UInt32) {
        r = Double((hex >> 16) & 0xFF) / 255
        g = Double((hex >> 8) & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
    }

    init(r: Double, g: Double, b: Double) {
        self.r = r
        self.g = g
        self.b = b
    }

    func mix(_ o: ICColor, _ t: CGFloat) -> ICColor {
        let k = Double(icClamp(t))
        return ICColor(r: r + (o.r - r) * k, g: g + (o.g - g) * k, b: b + (o.b - b) * k)
    }

    /// k < 0 darkens toward a deeper version of the color, k > 0 lightens toward white.
    func shade(_ k: Double) -> ICColor {
        if k >= 0 { return mix(ICColor(0xFFFFFF), CGFloat(k)) }
        let d = 1 + k
        return ICColor(r: r * d * 0.95, g: g * d * 0.9, b: b * d * 0.98)
    }

    func distance(_ o: ICColor) -> Double { abs(r - o.r) + abs(g - o.g) + abs(b - o.b) }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }
    func color(_ a: Double) -> Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }
}

/// Pigment that adds up: each pour or chopped fruit adds its color with a weight.
struct ICPaint: Equatable, Codable {
    var r: Double = 0
    var g: Double = 0
    var b: Double = 0
    var w: Double = 0

    mutating func add(_ c: ICColor, _ amount: Double) {
        guard amount > 0 else { return }
        r += c.r * amount
        g += c.g * amount
        b += c.b * amount
        w += amount
    }

    var color: ICColor {
        guard w > 0.0001 else { return ICColor(0xFFFFFF) }
        return ICColor(r: r / w, g: g / w, b: b / w)
    }
}

// MARK: Choices

enum ICStation: String, CaseIterable, Codable {
    case scoop, soft, smoothie, bingsu
}

/// The scoop cabinet's tubs.
enum ICFlavor: Int, CaseIterable, Codable {
    case vanilla, chocolate, strawberry, mint, blueberry, mango

    var color: ICColor {
        switch self {
        case .vanilla: return ICColor(0xFFF0C9)
        case .chocolate: return ICColor(0x8C5536)
        case .strawberry: return ICColor(0xFFA2BE)
        case .mint: return ICColor(0xAEEBD2)
        case .blueberry: return ICColor(0xA9B8F6)
        case .mango: return ICColor(0xFFC55C)
        }
    }

    /// Little bits in it (chips, berry pieces, vanilla specks).
    var bits: ICColor? {
        switch self {
        case .vanilla: return ICColor(0x6B4A30)
        case .chocolate: return ICColor(0x5A321D)
        case .strawberry: return ICColor(0xE2385C)
        case .mint: return ICColor(0x4A2C1E)
        case .blueberry: return ICColor(0x4B4FB8)
        case .mango: return nil
        }
    }
}

/// Soft-serve handles, left to right.
enum ICSoft: Int, CaseIterable, Codable {
    case vanilla, chocolate, twist, strawberry

    var colors: (ICColor, ICColor) {
        switch self {
        case .vanilla: return (ICColor(0xFFF6DE), ICColor(0xFFF6DE))
        case .chocolate: return (ICColor(0x9A6040), ICColor(0x9A6040))
        case .twist: return (ICColor(0xFFF6DE), ICColor(0x9A6040))
        case .strawberry: return (ICColor(0xFFB3C9), ICColor(0xFFB3C9))
        }
    }
}

enum ICFruit: Int, CaseIterable, Codable {
    case strawberry, banana, blueberry, mango, kiwi, ice

    /// The color it blends into.
    var juice: ICColor {
        switch self {
        case .strawberry: return ICColor(0xEE4A6C)
        case .banana: return ICColor(0xFFE9A8)
        case .blueberry: return ICColor(0x6A5CC8)
        case .mango: return ICColor(0xFFAA2E)
        case .kiwi: return ICColor(0x9ACB48)
        case .ice: return ICColor(0xEAF6FF)
        }
    }

    /// How strongly its color shows in the blend.
    var strength: Double {
        switch self {
        case .strawberry: return 1.2
        case .banana: return 0.6
        case .blueberry: return 1.5
        case .mango: return 1.0
        case .kiwi: return 0.9
        case .ice: return 0.15
        }
    }

    /// Radius of one piece, in design points.
    var radius: CGFloat {
        switch self {
        case .strawberry: return 19
        case .banana: return 17
        case .blueberry: return 10
        case .mango: return 16
        case .kiwi: return 18
        case .ice: return 16
        }
    }

    /// Pieces that come out of the bin at once.
    var handful: Int { self == .blueberry ? 4 : 1 }
}

/// Korean bingsu signature hero toppings.
enum ICBingsuHero: Int, CaseIterable, Codable {
    case redBean, mango, strawberry, injeolmi

    var topping: ICTopping {
        switch self {
        case .redBean: return .redBean
        case .mango: return .mangoCubes
        case .strawberry: return .strawberries
        case .injeolmi: return .injeolmi
        }
    }
}

enum ICBase: String, CaseIterable, Codable {
    case waffle, choco, cup, glass, bowl

    /// Depth of the inside below the rim, where soft serve can sink in.
    var floor: CGFloat {
        switch self {
        case .waffle, .choco: return -8
        case .cup: return -46
        case .glass: return -132
        case .bowl: return -26
        }
    }

    /// Inner half-width at the rim.
    var rim: CGFloat {
        switch self {
        case .waffle, .choco: return 46
        case .cup: return 52
        case .glass: return 50
        case .bowl: return 64
        }
    }

    /// How far it reaches below the rim (where its bottom sits on the counter when standing).
    var depth: CGFloat {
        switch self {
        case .waffle, .choco: return 146
        case .cup: return 70
        case .glass: return 168
        case .bowl: return 76
        }
    }

    var isCone: Bool { self == .waffle || self == .choco }
    var isParlorBase: Bool { self == .waffle || self == .choco || self == .cup }

    static let parlorBases: [ICBase] = [.waffle, .choco, .cup]
}

enum ICTopping: String, CaseIterable, Codable {
    case sprinkles, chocoSauce, berrySauce, whip, cherry, wafer, straw
    case redBean, mangoCubes, strawberries, injeolmi, condensedMilk

    var spokenName: String {
        switch self {
        case .chocoSauce: return "chocolate sauce"
        case .berrySauce: return "berry sauce"
        case .redBean: return "red bean"
        case .mangoCubes: return "mango cubes"
        case .condensedMilk: return "condensed milk"
        case .whip: return "whipped cream"
        default: return rawValue
        }
    }

    static let parlor: [ICTopping] = [.sprinkles, .chocoSauce, .berrySauce, .whip, .cherry, .wafer, .straw]
    static let smoothie: [ICTopping] = [.whip, .cherry, .sprinkles, .straw]
    static let bingsu: [ICTopping] = [.redBean, .mangoCubes, .strawberries, .injeolmi, .condensedMilk]

    var isBingsuChunk: Bool {
        self == .redBean || self == .mangoCubes || self == .strawberries || self == .injeolmi
    }

    var sauceColor: ICColor? {
        switch self {
        case .chocoSauce: return ICColor(0x5A2F1F)
        case .berrySauce: return ICColor(0xE0305E)
        case .condensedMilk: return ICColor(0xFFF6DF)
        default: return nil
        }
    }
}

enum ICKind: String, CaseIterable, Codable {
    case scoops, soft, smoothie, bingsu
}

// MARK: - Orders

struct ICOrder: Equatable, Codable {
    var customer: Int
    var kind: ICKind
    var base: ICBase
    /// scoops: flavors bottom to top; soft: one ICSoft; smoothie: one or two ICFruit; bingsu: one ICBingsuHero.
    var flavors: [Int]
    var topping: ICTopping

    enum Part: CaseIterable { case base, flavor, topping }

    var spokenWish: String {
        let ingredients: [String] = flavors.compactMap { index in
            switch kind {
            case .scoops: return ICFlavor(rawValue: index).map { String(describing: $0) }
            case .soft: return ICSoft(rawValue: index).map { String(describing: $0) }
            case .smoothie: return ICFruit(rawValue: index).map { String(describing: $0) }
            case .bingsu: return ICBingsuHero(rawValue: index)?.topping.spokenName
            }
        }
        let container = base == .choco ? "chocolate cone" : base == .waffle ? "waffle cone" : base.rawValue
        let style = kind == .soft ? "soft serve" : kind.rawValue
        return ([style, container] + ingredients + [topping.spokenName]).joined(separator: ", ")
    }

    static func random(customer: Int, seed: Int = Int.random(in: 0..<1_000_000), kind requested: ICKind? = nil) -> ICOrder {
        var r = ICRandom(seed)
        let kinds: [ICKind] = [.scoops, .soft, .smoothie, .bingsu]
        let kind = requested ?? kinds[r.int(kinds.count)]
        switch kind {
        case .scoops:
            let n = 1 + r.int(2)
            var available = Array(0..<ICFlavor.allCases.count)
            var f: [Int] = []
            for _ in 0..<n where !available.isEmpty {
                let idx = r.int(available.count)
                f.append(available.remove(at: idx))
            }
            let bases: [ICBase] = [.waffle, .choco, .cup]
            let tops: [ICTopping] = [.sprinkles, .chocoSauce, .berrySauce, .cherry, .wafer, .whip]
            return ICOrder(customer: customer, kind: kind, base: bases[r.int(3)], flavors: f, topping: tops[r.int(tops.count)])
        case .soft:
            let bases: [ICBase] = [.waffle, .choco, .cup]
            let tops: [ICTopping] = [.sprinkles, .chocoSauce, .berrySauce, .cherry, .wafer]
            return ICOrder(customer: customer, kind: kind, base: bases[r.int(3)], flavors: [r.int(ICSoft.allCases.count)],
                           topping: tops[r.int(tops.count)])
        case .smoothie:
            let fruits: [ICFruit] = [.strawberry, .banana, .blueberry, .mango, .kiwi]
            let a = r.int(fruits.count)
            var f = [fruits[a].rawValue]
            if r.int(2) == 0 { f.append(fruits[(a + 1 + r.int(fruits.count - 1)) % fruits.count].rawValue) }
            let tops: [ICTopping] = [.whip, .straw, .cherry, .sprinkles]
            return ICOrder(customer: customer, kind: kind, base: .glass, flavors: f, topping: tops[r.int(tops.count)])
        case .bingsu:
            let heroes = ICBingsuHero.allCases
            let hero = heroes[r.int(heroes.count)]
            let others = heroes.filter { $0 != hero }.map { $0.topping }
            let tops: [ICTopping] = [.condensedMilk, .condensedMilk] + others
            return ICOrder(customer: customer, kind: .bingsu, base: .bowl, flavors: [hero.rawValue],
                           topping: tops[r.int(tops.count)])
        }
    }

    /// A bare cone has no swirl yet, so ICBuild.kind still reports scoops.
    /// Advance the picture prompt as soon as the right base is seated, without
    /// changing the final order scoring or the snow requirement for bingsu.
    func needs(_ part: Part, at station: ICStation, build: ICBuild) -> Bool {
        if part == .base && kind == .soft && station == .soft && build.base == base {
            return false
        }
        return !matches(part, build)
    }

    func matches(_ p: Part, _ b: ICBuild) -> Bool {
        switch p {
        case .base:
            if kind == .bingsu {
                return b.base == .bowl && b.kind == .bingsu && b.snowLevel >= 0.4
            }
            return b.base == base && b.kind == kind
        case .flavor:
            switch kind {
            case .scoops:
                var counts: [Int: Int] = [:]
                for s in b.scoops { counts[s.flavor.rawValue, default: 0] += 1 }
                var needed: [Int: Int] = [:]
                for f in flavors { needed[f, default: 0] += 1 }
                return !b.scoops.isEmpty && needed.allSatisfy { counts[$0.key, default: 0] >= $0.value }
            case .soft:
                return b.softFlavor?.rawValue == flavors.first
            case .smoothie:
                let total = b.fruitIn.enumerated().reduce(CGFloat(0)) { sum, pair in
                    pair.offset == ICFruit.ice.rawValue ? sum : sum + pair.element
                }
                guard total > 0.01 else { return false }
                return flavors.allSatisfy { f in f < b.fruitIn.count && b.fruitIn[f] / total > 0.10 }
            case .bingsu:
                let hero = ICBingsuHero(rawValue: flavors.first ?? 0) ?? .redBean
                return b.has(hero.topping)
            }
        case .topping:
            return b.has(topping)
        }
    }

    /// Decoration help must apply the picture before it can advance to serving.
    func guidedDecoration(at station: ICStation, build: ICBuild) -> ICTopping? {
        if kind == .bingsu && station == .bingsu && build.snowLevel >= 0.5 && !matches(.flavor, build) {
            return (ICBingsuHero(rawValue: flavors.first ?? 0) ?? .redBean).topping
        }
        return matches(.flavor, build) && !matches(.topping, build) ? topping : nil
    }

    func stars(for b: ICBuild) -> Int {
        let n = Part.allCases.filter { matches($0, b) }.count
        return n == 3 ? 3 : n == 2 ? 2 : 1
    }

    /// The treat the customer is dreaming of, for the order card.
    func picture() -> ICBuild {
        var b = ICBuild()
        b.base = base
        switch kind {
        case .scoops:
            var h: CGFloat = 0
            for (i, f) in flavors.enumerated() {
                let r: CGFloat = 44
                let s = ICScoop(id: i, flavor: ICFlavor(rawValue: f) ?? .vanilla, swirl: nil, r: r, dx: 0, h: h + r * (i == 0 ? 0.62 : 0.78))
                b.scoops.append(s)
                h = s.h + r * 0.55
            }
        case .soft:
            b.rope = ICBuild.sampleSwirl(ICSoft(rawValue: flavors.first ?? 0) ?? .vanilla, floor: base.floor)
        case .smoothie:
            var p = ICPaint()
            for f in flavors {
                let fr = ICFruit(rawValue: f) ?? .strawberry
                p.add(fr.juice, fr.strength)
                b.fruitIn[fr.rawValue] += 1
            }
            p.add(ICColor(0xFFFDF7), 0.4)
            b.layers = [ICLayer(top: 0.86, color: p.color)]
        case .bingsu:
            b.snowLevel = 1
            let hero = ICBingsuHero(rawValue: flavors.first ?? 0) ?? .redBean
            b.bingsuPieces.append(contentsOf: ICBuild.sampleBingsuPieces(for: hero.topping, ring: 0))
        }
        switch topping {
        case .sprinkles:
            for i in 0..<26 {
                b.sprinkles.append(ICStuck(dx: (icRand(i, 3) - 0.5) * 70, dy: 0, rot: icRand(i, 4) * 6.3, color: i % 6, onTop: true))
            }
        case .chocoSauce, .berrySauce, .condensedMilk:
            b.pictureSauce = topping
        case .whip:
            b.whip = ICBuild.sampleWhip()
        case .cherry:
            b.cherry = ICBody(dx: 0, h: 0, vx: 0, vh: 0, resting: true)
        case .wafer:
            b.wafer = ICStick(dx: 14, h: 0, angle: 0.35)
        case .straw:
            b.straw = ICStick(dx: 18, h: 0, angle: 0.22)
        case .redBean, .mangoCubes, .strawberries, .injeolmi:
            b.bingsuPieces.append(contentsOf: ICBuild.sampleBingsuPieces(for: topping, ring: 1))
        }
        b.picture = true
        b.settlePicture()
        return b
    }
}

struct ICRandom {
    private var s: UInt64
    init(_ seed: Int) { s = UInt64(bitPattern: Int64(seed)) &+ 0x2545_F491_4F6C_DD1D }
    mutating func next() -> UInt64 {
        s = s &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return s >> 33
    }
    mutating func int(_ n: Int) -> Int { n <= 0 ? 0 : Int(next() % UInt64(n)) }
}

// MARK: - Saves

/// shop.json in the game's save folder.
struct ICServeReceipt: Codable, Equatable {
    let id: UUID
    let treat: ICBuild
    let stars: Int
    let servedCount: Int
}

struct ICSave: Codable, Equatable {
    var hearts: Int = 0
    var served: Int = 0
    var shelf: ICWorkShelf? = nil
    var pending: [ICServeReceipt]? = nil

    mutating func serve(_ treat: ICBuild, stars: Int, station: ICStation, receipt: UUID = UUID()) {
        if pending?.contains(where: { $0.id == receipt }) == true { return }
        hearts += max(1, stars)
        served += 1
        shelf?.work[station] = nil
        pending = (pending ?? []) + [ICServeReceipt(id: receipt, treat: treat, stars: stars, servedCount: served)]
    }
}

enum ICStorage {
    static func load() -> ICSave { GameStorage.load(ICSave.self, game: IceSim.gameID, file: "shop.json") ?? ICSave() }
    @discardableResult
    static func save(_ s: ICSave) -> Bool { GameStorage.save(s, game: IceSim.gameID, file: "shop.json") }
}

final class IceCreamStore: ObservableObject {
    @Published var hearts: Int
    @Published var served: Int
    private(set) var shelf: ICWorkShelf?
    private var pending: [ICServeReceipt]

    init() {
        let s = ICStorage.load()
        hearts = s.hearts
        served = s.served
        shelf = s.shelf
        pending = s.pending ?? []
    }

    func recordServe(hearts earned: Int) {
        hearts += max(1, earned)
        served += 1
        save()
    }

    @discardableResult
    func saveWork(_ work: ICWorkShelf) -> Bool {
        guard shelf != work else { return true }
        var updated = snapshot()
        updated.shelf = work
        guard ICStorage.save(updated) else { return false }
        shelf = work
        return true
    }

    @discardableResult
    func serve(_ treat: ICBuild, stars: Int, station: ICStation, work: ICWorkShelf) -> Bool {
        var updated = snapshot()
        updated.shelf = work
        updated.serve(treat, stars: stars, station: station)
        guard ICStorage.save(updated) else { return false }
        shelf = updated.shelf
        pending = updated.pending ?? []
        hearts = updated.hearts
        served = updated.served
        reconcileRewards()
        return true
    }

    func reconcileRewards() {
        for receipt in pending {
            guard Coins.shared.earnOnce(Coins.reward(stars: receipt.stars), receipt: receipt.id, game: IceSim.gameID,
                                        from: CGPoint(x: ICGeo.customer.x, y: ICGeo.customer.y - 20)) else { break }
            for find in IceCreamFind.earned(for: receipt.treat, stars: receipt.stars, totalServed: receipt.servedCount) {
                StickerBook.shared.find(game: IceSim.gameID, id: find.rawValue)
            }
            pending.removeAll { $0.id == receipt.id }
            // Replaying this receipt is harmless if the game is interrupted before deleting it.
            save()
        }
    }

    private func snapshot() -> ICSave { ICSave(hearts: hearts, served: served, shelf: shelf, pending: pending.isEmpty ? nil : pending) }
    func save() { ICStorage.save(snapshot()) }
}

// MARK: - Sounds

/// Deliberate quiet space between the served dish, the last taste and the
/// completion chord. Timing uses the shipped local cue lengths at 1×.
enum IceServeTiming {
    static let servesAfter: [TimeInterval] = [1.05, 1.65, 2.25]
    static func finish(smoothie: Bool) -> TimeInterval { smoothie ? 2.92 : 2.60 }
}

enum IceSFX: String, CaseIterable {
    case scrape, plop, clink, lever, soft, blend, chop, plunk, pour, shake, sauce, whip, boing, crunch,
         bell, nom, yay, slurp, drip, tub, glass, door
}

/// The shop's effects and loops, from App/Resources/Games/IceCream (made by tools/icecream/sounds.py).
final class IceSound {
    static let shared = IceSound()
    static let looping: Set<IceSFX> = [.scrape, .soft, .blend, .pour, .sauce, .whip]
    private static let maxPoolSize = 3

    private var players: [IceSFX: [AVAudioPlayer]] = [:]
    private var loops: [IceSFX: AVAudioPlayer] = [:]
    private var missing: Set<IceSFX> = []
    private var last: [IceSFX: Date] = [:]
    private var loopLevel: [IceSFX: Float] = [:]
    private var loopSent: [IceSFX: Float] = [:]
    private var rateSent: [IceSFX: Float] = [:]
    private let loopLock = NSLock()
    private var pauseObserver: NSObjectProtocol?
    /// Starting and fading players can stall for milliseconds, so it happens here, never on a drawing frame.
    private let queue = DispatchQueue(label: "icecream.sound", qos: .userInitiated)

    static func url(for s: IceSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "IceCream") ?? GameFiles.url(s.rawValue, "wav", game: "IceCream")
    }

    private init() {
        _ = Sound.shared // sets up the audio session
        pauseObserver = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.stopLoops()
        }
    }

    func play(_ s: IceSFX, volume: Float = 0.9, gap: Double = 0, rate: Float = 1) {
        guard !Sound.isMuted else { return }
        queue.async {
            guard !Sound.isMuted else { return }
            let now = Date()
            if gap > 0, let t = self.last[s], now.timeIntervalSince(t) < gap { return }
            self.last[s] = now
            guard let p = self.player(for: s) else { return }
            p.volume = volume
            p.rate = rate
            p.currentTime = 0
            p.play()
        }
    }

    /// Fades a loop toward `volume` (and its speed toward `rate`); it pauses when silent. Called every frame,
    /// but only reaches the player when the level has moved enough to hear.
    func setLoop(_ s: IceSFX, volume: Float, rate: Float = 1) {
        let targetVolume = Sound.isMuted ? 0 : volume
        loopLock.lock()
        let old = loopLevel[s] ?? 0
        let v = old + (targetVolume - old) * 0.2
        loopLevel[s] = v
        let sent = loopSent[s] ?? 0
        let on = v > 0.01 && !Sound.isMuted
        let rs = rateSent[s] ?? 1
        let rateMoved = abs(rate - rs) > 0.04
        let shouldUpdate = abs(v - sent) > 0.01 || (on != (sent > 0.01)) || (on && rateMoved)
        if shouldUpdate {
            loopSent[s] = on ? v : 0
            if rateMoved { rateSent[s] = rate }
        }
        loopLock.unlock()
        guard shouldUpdate else { return }
        queue.async {
            if on {
                guard let p = self.loopPlayer(for: s) else { return }
                p.volume = v
                if rateMoved { p.rate = rate }
                if !p.isPlaying { p.play() }
            } else if let p = self.loops[s] {
                p.volume = 0
                if p.isPlaying { p.pause() }
            }
        }
    }

    func stopLoops() {
        loopLock.lock()
        loopLevel.removeAll()
        loopSent.removeAll()
        rateSent.removeAll()
        loopLock.unlock()
        queue.async {
            for p in self.loops.values {
                p.pause()
                p.volume = 0
            }
        }
    }

    private func player(for s: IceSFX) -> AVAudioPlayer? {
        guard !missing.contains(s) else { return nil }
        let pool = players[s] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) { return idle }
        if pool.count < Self.maxPoolSize {
            if let url = Self.url(for: s), let created = try? AVAudioPlayer(contentsOf: url) {
                created.enableRate = true
                created.prepareToPlay()
                players[s] = pool + [created]
                return created
            }
            if pool.isEmpty { missing.insert(s) }
        }
        return pool.max(by: { $0.currentTime < $1.currentTime }) ?? pool.first
    }

    private func loopPlayer(for s: IceSFX) -> AVAudioPlayer? {
        if let existing = loops[s] { return existing }
        guard !missing.contains(s) else { return nil }
        guard let url = Self.url(for: s), let created = try? AVAudioPlayer(contentsOf: url) else {
            missing.insert(s)
            return nil
        }
        created.numberOfLoops = -1
        created.volume = 0
        created.enableRate = true
        created.prepareToPlay()
        loops[s] = created
        return created
    }
}
