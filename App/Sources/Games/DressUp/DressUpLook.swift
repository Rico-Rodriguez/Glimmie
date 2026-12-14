import SwiftUI
import UIKit

// MARK: - A look (what the doll is wearing)
//
// Saved on her iPad (Application Support/Games/dressup/). Every update must still load old saves:
// only add fields, give them defaults in `init(from:)`, never rename one.
/// Kept alongside its picture. The immutable picture ID is the wallet receipt.
struct PictureEarning: Codable, Equatable {
    let signature: String
    var pending = true
}

struct Look: Codable, Equatable, Identifiable {
    var id = UUID()
    var earning: PictureEarning?
    var skin = 1
    var hair = 3
    var eye = 6
    /// category id -> item id. A missing optional category means nothing is worn there.
    var picks: [String: String] = [:]
    /// category id -> cloth palette index, for items colored by the player.
    var colors: [String: Int] = [:]
    /// category id -> fabric pattern name.
    var patterns: [String: String] = [:]
    var bg = "bg_bedroom"
    var saved = Date()
    /// The pet sitting at her feet, in its outfit (from the pet corner).
    var pet: PetLook?
    /// category id -> a color she mixed herself ("#RRGGBB"), used instead of `colors` for that item.
    var mixed: [String: String] = [:]
    /// Stickers and a frame on a gallery photo (the studio after the camera).
    var stickers: [PhotoSticker] = []
    var frame: String?
    /// What she painted in the makeup studio, and her nail polish (Beauty.swift).
    var makeup: [BeautyStroke] = []
    var nails: [NailPaint] = []

    static let maxStickers = 30
    static let maxMakeupPoints = 6000

    init() {}

    enum CodingKeys: String, CodingKey { case id, earning, skin, hair, eye, picks, colors, patterns, bg, saved, pet, mixed, stickers, frame, makeup, nails }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Look()
        id = (try? c.decodeIfPresent(UUID.self, forKey: .id)) ?? UUID()
        earning = try c.decodeIfPresent(PictureEarning.self, forKey: .earning)
        skin = (try? c.decodeIfPresent(Int.self, forKey: .skin)) ?? d.skin
        hair = (try? c.decodeIfPresent(Int.self, forKey: .hair)) ?? d.hair
        eye = (try? c.decodeIfPresent(Int.self, forKey: .eye)) ?? d.eye
        picks = (try? c.decodeIfPresent([String: String].self, forKey: .picks)) ?? [:]
        colors = (try? c.decodeIfPresent([String: Int].self, forKey: .colors)) ?? [:]
        patterns = (try? c.decodeIfPresent([String: String].self, forKey: .patterns)) ?? [:]
        bg = (try? c.decodeIfPresent(String.self, forKey: .bg)) ?? d.bg
        saved = (try? c.decodeIfPresent(Date.self, forKey: .saved)) ?? Date()
        pet = try? c.decodeIfPresent(PetLook.self, forKey: .pet)
        mixed = (try? c.decodeIfPresent([String: String].self, forKey: .mixed)) ?? [:]
        stickers = (try? c.decodeIfPresent([PhotoSticker].self, forKey: .stickers)) ?? []
        frame = try? c.decodeIfPresent(String.self, forKey: .frame)
        makeup = (try? c.decodeIfPresent([BeautyStroke].self, forKey: .makeup)) ?? []
        nails = (try? c.decodeIfPresent([NailPaint].self, forKey: .nails)) ?? []
    }

    static var starter: Look {
        var l = Look()
        l.picks = ["hairBack": "hb_long", "hairFront": "hf_classic", "face": "face_round", "nose": "n_dot",
                   "eyes": "e_sparkle", "brows": "br_soft",
                   "mouth": "m_smile", "cheeks": "b_soft", "dress": "d_princess", "shoes": "sh_maryjane",
                   "socks": "s_frilly", "hat": "h_twobows"]
        l.bg = "bg_bedroom"
        return l
    }

    /// Drops anything this build doesn't know, and fills required categories.
    func sanitized(_ art: DressUpArt = .shared) -> Look {
        var l = self
        let clamp = { (v: Int, n: Int) in n == 0 ? 0 : min(max(v, 0), n - 1) }
        l.skin = clamp(l.skin, art.skin.count)
        l.hair = clamp(l.hair, art.hair.count)
        l.eye = clamp(l.eye, art.eye.count)
        // the little pets she used to hold now come from the pet corner
        if let h = l.picks["hold"], let kind = PetSave.legacy[h], art.items[h] == nil {
            l.picks["hold"] = nil
            if l.pet == nil { l.pet = PetLook(kind: kind) }
        }
        l.pet = l.pet?.sanitized(.shared, art)
        for (cat, item) in l.picks where art.items[item]?.category != cat { l.picks[cat] = nil }
        for c in art.categories where c.required && c.id != "skin" && c.id != "bg" && l.picks[c.id] == nil {
            l.picks[c.id] = Look.starter.picks[c.id] ?? c.items.first
        }
        if art.items[l.bg]?.category != "bg" { l.bg = art.category("bg")?.items.first ?? l.bg }
        l.colors = l.colors.mapValues { clamp($0, art.cloth.count) }
        l.patterns = l.patterns.filter { art.patterns[$0.value] != nil }
        l.mixed = l.mixed.filter { Look.isHex($0.value) && ($0.key == "hair" || $0.key == "eye" || art.category($0.key) != nil) }
        let unit = { (v: Double) in v.isFinite ? min(max(v, 0), 1) : 0.5 }
        l.stickers = Array(l.stickers.filter { Stickers.isKnown($0.kind) }.suffix(Look.maxStickers)).map { s in
            var s = s
            s.x = unit(s.x); s.y = unit(s.y)
            s.size = s.size.isFinite ? min(max(s.size, 0.08), 0.5) : 0.2
            s.turn = s.turn.isFinite ? s.turn.truncatingRemainder(dividingBy: 360) : 0
            return s
        }
        if let f = l.frame, !Stickers.frames.contains(f) { l.frame = nil }
        // makeup: known tools and colors, whole finite points, and not too many of them
        var budget = Look.maxMakeupPoints
        l.makeup = l.makeup.compactMap { st in
            guard BeautyStroke.tools.contains(st.tool), BeautyColors.isColor(st.color), budget > 0 else { return nil }
            var st = st
            if st.pts.count % 2 == 1 { st.pts.removeLast() }
            st.pts = st.pts.map { $0.isFinite ? min(max($0, -100), 1000) : 0 }
            if st.pts.count > budget { st.pts = Array(st.pts.prefix(budget - budget % 2)) }
            budget -= st.pts.count
            return st.pts.isEmpty ? nil : st
        }
        l.nails = Array(l.nails.prefix(5)).map { n in
            var n = n
            if let c = n.color, !Look.isHex(c) { n.color = nil }
            if !NailGrid.isMask(n.mask) { n.mask = "" }
            n.coats = min(max(n.coats, 0), 3)
            n.gems = Array(n.gems.filter { NailGem.isKnown($0.kind) && Look.isHex($0.color) }.prefix(6)).map { g in
                var g = g
                g.u = g.u.isFinite ? min(max(g.u, -1), 1) : 0
                g.v = g.v.isFinite ? min(max(g.v, 0), 1) : 0.5
                g.turn = g.turn.isFinite ? g.turn.truncatingRemainder(dividingBy: 360) : 0
                return g
            }
            return n
        }
        if l.nails.allSatisfy({ !$0.hasArt }) { l.nails = [] }
        return l
    }

    // MARK: Changing it

    mutating func wear(_ itemID: String, in cat: String) {
        if cat == "bg" { bg = itemID; return }
        picks[cat] = itemID
        // a dress replaces a top and bottom, and the other way round
        if cat == "dress" { picks["top"] = nil; picks["bottom"] = nil }
        if cat == "top" || cat == "bottom" { picks["dress"] = nil }
    }

    mutating func takeOff(_ cat: String) { picks[cat] = nil }

    static func isHex(_ s: String) -> Bool {
        s.count == 7 && s.hasPrefix("#") && UInt32(s.dropFirst(), radix: 16) != nil
    }

    /// The palette index currently used for an item's main color.
    func colorIndex(for item: ArtItem) -> Int {
        switch item.colorSource {
        case .hair: return hair
        case .eye: return eye
        case .skin: return skin
        case .own, .noColor: return colors[item.category] ?? item.defaultColor
        }
    }

    func paints(for item: ArtItem, _ art: DressUpArt = .shared) -> PaintSet {
        let skinRGB = art.skin[safe: skin] ?? RGB(1, 0.86, 0.8)
        let main: RGB
        switch item.colorSource {
        case .hair: main = mixed["hair"].map(RGB.init(hex:)) ?? art.hair[safe: hair] ?? skinRGB
        case .eye: main = mixed["eye"].map(RGB.init(hex:)) ?? art.eye[safe: eye] ?? skinRGB
        case .skin: main = skinRGB
        case .own, .noColor:
            if item.colorSource == .own, let hex = mixed[item.category] {
                main = RGB(hex: hex)
            } else {
                main = art.cloth[safe: colors[item.category] ?? item.defaultColor] ?? Shades.white
            }
        }
        let pattern = item.patternable ? patterns[item.category] : nil
        let inks = DressUpFace.inks(item.category, tone: skin, base: main)
        return PaintSet(main: inks?.main ?? main, accent: inks?.accent ?? item.accent,
                        skin: skinRGB, pattern: pattern)
    }

    // MARK: Surprise me

    static func random(_ art: DressUpArt = .shared) -> Look {
        var l = Look()
        func pick(_ cat: String) -> String? { art.category(cat)?.availableItems.randomElement() }
        l.skin = Int.random(in: 0..<max(1, art.skin.count))
        l.hair = Int.random(in: 0..<max(1, art.hair.count))
        l.eye = Int.random(in: 0..<max(1, art.eye.count))
        for c in ["hairBack", "hairFront", "face", "nose", "eyes", "brows", "mouth", "cheeks"] { l.picks[c] = pick(c) }
        if Bool.random() {
            l.picks["dress"] = pick("dress")
        } else {
            l.picks["top"] = pick("top"); l.picks["bottom"] = pick("bottom")
        }
        let chances: [(String, Double)] = [("shoes", 0.95), ("socks", 0.6), ("hat", 0.6), ("glasses", 0.15),
                                            ("neck", 0.3), ("back", 0.25), ("hold", 0.35), ("outer", 0.15),
                                            ("makeup", 0.25), ("earrings", 0.3)]
        for (c, p) in chances where Double.random(in: 0..<1) < p { l.picks[c] = pick(c) }
        for c in ["dress", "top", "bottom", "outer", "socks", "shoes", "hat", "glasses", "neck", "back", "hold", "makeup", "earrings"] {
            l.colors[c] = Int.random(in: 0..<max(1, art.cloth.count))
            if Double.random(in: 0..<1) < 0.3 { l.patterns[c] = art.patternNames.randomElement() }
        }
        l.bg = pick("bg") ?? l.bg
        if Double.random(in: 0..<1) < 0.3, let kind = PetArt.shared.order.randomElement() {
            l.pet = PetLook.random(kind: kind, .shared, art)
        }
        return l
    }

    // MARK: Cross-app doll palette bridge

    static let skinHexKey = "glimmie.doll.skinHex"
    static let hairHexKey = "glimmie.doll.hairHex"
    static let eyeHexKey = "glimmie.doll.eyeHex"

    /// Writes `#RRGGBB` hex strings into UserDefaults so Hair Salon's "My Doll" button matches her doll.
    func syncDollDefaults(_ defaults: UserDefaults = .standard, art: DressUpArt = .shared) {
        let skinRGB = art.skin[safe: skin] ?? RGB(hex: "#FFDCCB")
        let hairRGB = mixed["hair"].map(RGB.init(hex:)) ?? art.hair[safe: hair] ?? RGB(hex: "#C98A55")
        let eyeRGB = mixed["eye"].map(RGB.init(hex:)) ?? art.eye[safe: eye] ?? RGB(hex: "#5C9BEB")
        defaults.set(skinRGB.hexString, forKey: Self.skinHexKey)
        defaults.set(hairRGB.hexString, forKey: Self.hairHexKey)
        defaults.set(eyeRGB.hexString, forKey: Self.eyeHexKey)
    }

    /// Deterministic fingerprint of the look's visual styling, used to guard duplicate coin rewards.
    var styleSignature: String {
        let pickSig = picks.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        let colorSig = colors.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        let patSig = patterns.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        let mixSig = mixed.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        let petSig = pet.map { "\($0.kind):\($0.wear.count):\($0.dye ?? -1)" } ?? "none"
        let paintedNails = nails.filter(\.hasArt).count
        return "\(skin)|\(hair)|\(eye)|\(bg)|\(pickSig)|\(colorSig)|\(patSig)|\(mixSig)|\(petSig)|m\(makeup.count)|n\(paintedNails)"
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

/// A rendered Backyard Playhouse scene snapshot saved into Dress Up's gallery.
struct PlayhousePhoto: Codable, Equatable, Identifiable {
    var id = UUID()
    var fileName: String
    var saved = Date()
    var favorite: Bool? = nil
    var earning: PictureEarning?

    var fileURL: URL {
        GameStorage.folder(LookStore.game).appendingPathComponent(fileName)
    }

    func loadImage() -> UIImage? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return UIImage(data: data)
    }
}

/// Prevents empty-save coin spamming while rewarding genuinely styled looks and scenes.
struct DressUpCoinGuard {
    var cooldown: TimeInterval
    private(set) var lastSignature: String?
    private(set) var lastAwardedAt: Date = .distantPast

    init(cooldown: TimeInterval = 5.0) {
        self.cooldown = cooldown
    }

    mutating func canReward(signature: String, now: Date = Date()) -> Bool {
        guard !signature.isEmpty else { return false }
        if signature == lastSignature { return false }
        if now.timeIntervalSince(lastAwardedAt) < cooldown { return false }
        lastSignature = signature
        lastAwardedAt = now
        return true
    }
}

// MARK: - Saving

final class LookStore: ObservableObject {
    static let game = "dressup"
    static let maxSaved = 60
    static let maxPlayhousePhotos = 40
    static let maxUndoDepth = 15
    static let galleryCoinReward = 2
    static let playhouseCoinReward = 3

    @Published var current: Look {
        didSet {
            current.syncDollDefaults()
            scheduleSave()
        }
    }
    @Published private(set) var gallery: [Look]
    @Published private(set) var playhousePhotos: [PlayhousePhoto]
    @Published private(set) var undoStack: [Look] = []
    /// Colors she mixed, newest first (at most 12).
    @Published var mixes: [String] { didSet { GameStorage.save(mixes, game: Self.game, file: "mixes.json") } }

    var hasGalleryItems: Bool { !gallery.isEmpty || !playhousePhotos.isEmpty }
    var canUndo: Bool { !undoStack.isEmpty }

    private var pending: DispatchWorkItem?
    private var galleryCoinGuard = DressUpCoinGuard(cooldown: 5.0)
    private var playhouseCoinGuard = DressUpCoinGuard(cooldown: 5.0)

    init() {
        let art = DressUpArt.shared
        let loaded = (GameStorage.load(Look.self, game: Self.game, file: "current.json") ?? .starter).sanitized(art)
        current = loaded
        gallery = (GameStorage.load([Look].self, game: Self.game, file: "gallery.json") ?? []).map { $0.sanitized(art) }
        let savedScenes = GameStorage.load([PlayhousePhoto].self, game: Self.game, file: "playhouse_gallery.json") ?? []
        playhousePhotos = savedScenes.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) }
        mixes = (GameStorage.load([String].self, game: Self.game, file: "mixes.json") ?? []).filter(Look.isHex)
        loaded.syncDollDefaults(art: art)
        if let latest = gallery.first(where: { $0.earning != nil }), let earning = latest.earning {
            _ = galleryCoinGuard.canReward(signature: earning.signature, now: latest.saved)
        }
        if let latest = playhousePhotos.first(where: { $0.earning != nil }), let earning = latest.earning {
            _ = playhouseCoinGuard.canReward(signature: earning.signature, now: latest.saved)
        }
        settlePictures()
    }

    private func scheduleSave() {
        pending?.cancel()
        let look = current
        let w = DispatchWorkItem { GameStorage.save(look, game: Self.game, file: "current.json") }
        pending = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: w)
    }

    /// Fail closed at capacity. Never discard an earlier picture for a new one.
    static func hasRoom(_ count: Int, playhouse: Bool) -> Bool {
        count < (playhouse ? maxPlayhousePhotos : maxSaved)
    }

    @discardableResult func saveToGallery(reward: Bool = false, now: Date = Date()) -> Look? {
        guard Self.hasRoom(gallery.count, playhouse: false) else { return nil }
        var l = current
        l.id = UUID()
        l.saved = now
        l.stickers = []
        l.frame = nil
        var gate = galleryCoinGuard
        l.earning = reward && gate.canReward(signature: l.styleSignature, now: now)
            ? PictureEarning(signature: l.styleSignature) : nil
        guard commitGallery([l] + gallery) else { return nil }
        galleryCoinGuard = gate
        current.syncDollDefaults()
        settlePictures()
        return gallery.first
    }

    private func commitGallery(_ next: [Look]) -> Bool {
        guard GameStorage.save(next, game: Self.game, file: "gallery.json") else { return false }
        gallery = next
        return true
    }

    private func settlePictures() {
        var looks = gallery
        var scenes = playhousePhotos
        var changedLooks = false
        var changedScenes = false
        for i in looks.indices where looks[i].earning?.pending == true {
            if Coins.shared.earnOnce(Self.galleryCoinReward, receipt: looks[i].id, game: Self.game, from: CGPoint(x: 260, y: 420)) {
                looks[i].earning?.pending = false
                changedLooks = true
            }
        }
        for i in scenes.indices where scenes[i].earning?.pending == true {
            if Coins.shared.earnOnce(Self.playhouseCoinReward, receipt: scenes[i].id, game: Self.game, from: CGPoint(x: 512, y: 360)) {
                scenes[i].earning?.pending = false
                changedScenes = true
            }
        }
        if changedLooks { _ = commitGallery(looks) }
        if changedScenes { _ = commitPlayhouseAlbum(scenes) }
    }

    /// Saves a rendered Backyard Playhouse scene PNG into Dress Up's gallery.
    @discardableResult
    func savePlayhouseSnapshot(_ image: UIImage, signature: String = "") -> PlayhousePhoto? {
        guard Self.hasRoom(playhousePhotos.count, playhouse: true), let data = image.pngData() else { return nil }
        let id = UUID()
        var photo = PlayhousePhoto(id: id, fileName: "playhouse_\(id.uuidString).png", saved: Date())
        var gate = playhouseCoinGuard
        if gate.canReward(signature: signature, now: photo.saved) {
            photo.earning = PictureEarning(signature: signature)
        }
        do {
            try data.write(to: photo.fileURL, options: .atomic)
        } catch {
            return nil
        }
        let next = [photo] + playhousePhotos
        guard commitPlayhouseAlbum(next) else {
            try? FileManager.default.removeItem(at: photo.fileURL)
            return nil
        }
        playhouseCoinGuard = gate
        settlePictures()
        return playhousePhotos.first
    }

    @discardableResult func deletePlayhousePhoto(_ photo: PlayhousePhoto) -> Bool {
        settlePictures()
        guard !playhousePhotos.contains(where: { $0.id == photo.id && $0.earning?.pending == true }) else { return false }
        return commitPlayhouseAlbum(playhousePhotos.filter { $0.id != photo.id })
    }

    @discardableResult func togglePlayhouseFavorite(_ id: UUID) -> Bool {
        var next = playhousePhotos
        guard let i = next.firstIndex(where: { $0.id == id }) else { return false }
        next[i].favorite = next[i].favorite != true
        return commitPlayhouseAlbum(next)
    }

    private func commitPlayhouseAlbum(_ next: [PlayhousePhoto]) -> Bool {
        // Commit the new index before collecting any PNG. The previous index remains recoverable.
        guard GameStorage.save(next, game: Self.game, file: "playhouse_gallery.json") else { return false }
        let keep = Set((playhousePhotos + next).map(\.fileName))
        playhousePhotos = next
        let folder = GameStorage.folder(Self.game)
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix("playhouse_") && file.pathExtension == "png" &&
            !keep.contains(file.lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
        return true
    }

    /// Puts a decorated photo back in its place in the gallery.
    @discardableResult func update(_ look: Look) -> Bool {
        guard let i = gallery.firstIndex(where: { $0.id == look.id }) else { return false }
        var next = gallery
        next[i] = look
        next[i].earning = gallery[i].earning
        return commitGallery(next)
    }

    @discardableResult func delete(_ look: Look) -> Bool {
        settlePictures()
        guard !gallery.contains(where: { $0.id == look.id && $0.earning?.pending == true }) else { return false }
        return commitGallery(gallery.filter { $0.id != look.id })
    }

    func pushUndoSnapshot(_ look: Look? = nil) {
        let snapshot = look ?? current
        if undoStack.last == snapshot { return }
        undoStack.append(snapshot)
        if undoStack.count > Self.maxUndoDepth {
            undoStack.removeFirst(undoStack.count - Self.maxUndoDepth)
        }
    }

    @discardableResult
    func undo() -> Bool {
        guard let previous = undoStack.popLast() else { return false }
        current = previous
        return true
    }

    func applySurprise(using randomLook: Look? = nil) {
        pushUndoSnapshot()
        current = (randomLook ?? Look.random()).sanitized()
    }

    func applyOutfitSet(_ set: OutfitSet) {
        let next = set.apply(to: current).sanitized()
        guard next != current else { return }
        pushUndoSnapshot()
        current = next
    }

    func open(_ look: Look) {
        var l = look
        l.id = current.id
        l.earning = nil
        l.stickers = []
        l.frame = nil
        if l.styleSignature != current.styleSignature {
            pushUndoSnapshot()
        }
        current = l
    }

    func flush() {
        pending?.perform()
        pending = nil
    }
}

// MARK: - Drawing a look

enum Expression { case normal, blink, happy }

enum DollPainter {
    /// Every layer of the look, back to front.
    static func layers(_ look: Look, _ expression: Expression, art: DressUpArt = .shared) -> [(ArtLayer, PaintSet, ArtItem)] {
        var ids = ["body", "under"]
        for (cat, id) in look.picks where cat != "bg" {
            if cat == "eyes" && expression != .normal { continue }
            if cat == "mouth" && expression == .happy { continue }
            ids.append(id)
        }
        switch expression {
        case .normal: break
        case .blink: ids.append("eyes_closed")
        case .happy: ids.append("eyes_happy"); ids.append("m_open")
        }
        var out: [(Int, Int, ArtLayer, PaintSet, ArtItem)] = []
        for (n, id) in ids.sorted().enumerated() {
            guard let item = art.items[id] else { continue }
            let p = look.paints(for: item, art)
            for L in item.layers {
                if item.category == "hairBack", L.z >= 40, look.picks["hairFront"] != nil { continue }
                if (expression != .normal || ["e_sleepy", "e_dreamy"].contains(look.picks["eyes"] ?? "")),
                   id == "mk_shadow" || id == "mk_liner" { continue }
                out.append((L.z, n, L, p, item))
            }
        }
        out.sort { ($0.0, $0.1) < ($1.0, $1.1) }
        return out.map { ($0.2, $0.3, $0.4) }
    }

    static func paintDoll(_ look: Look, _ expression: Expression, box: CGRect? = nil, in ctx: inout GraphicsContext, size: CGSize,
                          t: Double = 0, flat: Bool = true) {
        // Sunlit flat girl is the model; old vector doll is the fallback
        // (and stays the BeautyStudio close-up, whose stroke mapping is in
        // old doll coordinates).
        if flat, DressUpFlatPainter.paintDoll(look, expression, box: box, in: &ctx, size: size, t: t) {
            return
        }
        let art = DressUpArt.shared
        ArtPainter.fit(&ctx, box: box ?? CGRect(origin: .zero, size: art.dollSize), into: size)
        BeautyPainter.interleave(layers(look, expression, art: art), z: { $0.0.z }, look: look, t: t, in: ctx) { l in
            ArtPainter.draw(l.0.shapes, l.1, in: ctx)
        }
        if let pet = look.pet { PetPainter.drawCompanion(pet, in: ctx) }
    }

    static func paintScene(_ id: String, in ctx: inout GraphicsContext, size: CGSize) {
        if DressUpFlatPainter.paintScene(id, in: &ctx, size: size) { return }
        let art = DressUpArt.shared
        guard let item = art.items[id] else { return }
        ArtPainter.fit(&ctx, box: CGRect(origin: .zero, size: art.sceneSize), into: size, fill: true)
        let p = PaintSet(main: Shades.white, accent: Shades.white, skin: Shades.white, pattern: nil)
        for L in item.layers { ArtPainter.draw(L.shapes, p, in: ctx) }
    }

    /// One item on its own, framed by its thumbnail box (with a bare head under face items).
    static func paintItem(_ id: String, look: Look, in ctx: inout GraphicsContext, size: CGSize) {
        if DressUpFlatPainter.paintItem(id, look: look, in: &ctx, size: size) { return }
        let art = DressUpArt.shared
        guard let item = art.items[id] else { return }
        if item.category == "bg" { paintScene(id, in: &ctx, size: size); return }
        ArtPainter.fit(&ctx, box: item.thumb, into: size)
        let p = look.paints(for: item, art)
        if item.onHead {
            ArtPainter.draw([art.head], p, in: ctx)
        }
        for L in item.layers.sorted(by: { $0.z < $1.z }) { ArtPainter.draw(L.shapes, p, in: ctx) }
        if item.category == "hairBack" {
            // the back hair sits behind her head; show the head so the thumbnail reads as a hairstyle
            ArtPainter.draw([art.head], p, in: ctx)
        }
    }
}

struct DollView: View {
    let look: Look
    var expression: Expression = .normal
    /// Part of the doll to show, in art coordinates (nil = all of her).
    var box: CGRect? = nil

    var body: some View {
        Canvas { ctx, size in
            DollPainter.paintDoll(look, expression, box: box, in: &ctx, size: size)
        }
    }
}

struct SceneView: View {
    let bg: String
    var body: some View {
        Canvas { ctx, size in DollPainter.paintScene(bg, in: &ctx, size: size) }
    }
}

struct ItemThumb: View {
    let item: String
    let look: Look
    var body: some View {
        Canvas { ctx, size in DollPainter.paintItem(item, look: look, in: &ctx, size: size) }
    }
}
