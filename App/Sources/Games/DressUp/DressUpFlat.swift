import SwiftUI
import UIKit

// MARK: - DressUp Sunlit flat system
//
// The shared storybook girl is the DressUp model. Her wardrobe, hair, face,
// accessories and pets ship as ONE bundled manifest
// (App/Resources/Games/Storybook/storybook-dressup.json, schema
// glimmie.storybook-dressup.v1, built by tools/storybook/dressup_flat.py from
// the Dec 11 production assets) with every part already placed on her
// 1024x1024 canvas, plus 16 composed backdrop PNGs (one per bg id).
//
// Gameplay is untouched: item ids, categories, picks/colors/patterns/bg/pet
// save keys and palette behavior are exactly the old ones — this file only
// changes what a look is drawn with. Anything the flat manifest does not
// cover (the 12 procedural Hanbok / jewel-fairy pieces, pet wear) is drawn
// from the old vector art transformed onto the flat canvas, and if the
// manifest or a backdrop PNG is missing/invalid every surface falls back to
// the old doll/scene/item painting wholesale.

struct FlatPart: Decodable, Equatable {
    let d: String
    let fill: String?
    let stroke: String?
    let strokeWidth: Double?
    let opacity: Double?
    let clip: [Double]?
    let bbox: [Double]
    let tintRole: String?
    /// Body/hair-split roles: under, underSleeve, underCollar, arm, leg,
    /// hairSplitFront. Nil for ordinary item parts.
    let role: String?
    /// Per-part z override (body parts, hair split fronts).
    let z: Int?

    var paintOpacity: Double { opacity ?? 1 }

    var bboxRect: CGRect {
        guard bbox.count == 4 else { return .zero }
        return CGRect(x: bbox[0], y: bbox[1], width: bbox[2], height: bbox[3])
    }
    var clipRect: CGRect? {
        guard let clip, clip.count == 4 else { return nil }
        return CGRect(x: clip[0], y: clip[1], width: clip[2], height: clip[3])
    }
}

struct FlatItem: Decodable, Equatable {
    let category: String
    let z: Int
    let bbox: [Double]
    let thumb: [Double]
    let parts: [FlatPart]

    var thumbRect: CGRect {
        guard thumb.count == 4 else { return CGRect(x: 0, y: 0, width: 1024, height: 1024) }
        return CGRect(x: thumb[0], y: thumb[1], width: thumb[2], height: thumb[3])
    }
}

struct FlatPetAnchors: Decodable, Equatable {
    let hat: [Double]
    let eyes: [Double]
    let neck: Double
    let wide: Double
}

struct FlatPet: Decodable, Equatable {
    let bbox: [Double]
    let thumb: [Double]
    let anchors: FlatPetAnchors
    let parts: [FlatPart]
}

struct FlatBackground: Decodable, Equatable {
    let file: String
    let size: [Double]
    let kind: String
    let base: String?
}

struct FlatManifest: Decodable, Equatable {
    static let schemaID = "glimmie.storybook-dressup.v1"

    let schema: String
    let id: String
    let canvas: [Double]
    let petCanvas: [Double]
    let body: [FlatPart]
    let items: [String: FlatItem]
    let pets: [String: FlatPet]
    let backgrounds: [String: FlatBackground]

    /// Structural QA mirroring tools/storybook/dressup_flat.py validate.
    /// A manifest with errors must not render; hosts fall back to old art.
    func validationErrors() -> [String] {
        var errors: [String] = []
        if schema != Self.schemaID { errors.append("schema \(schema)") }
        if items.isEmpty { errors.append("no items") }
        if body.isEmpty { errors.append("no body") }
        for (id, item) in items {
            if item.parts.isEmpty && !id.hasSuffix("_none") {
                errors.append("\(id): no parts")
            }
            for part in item.parts {
                for hex in [part.fill, part.stroke].compactMap({ $0 }) {
                    if Color.isNearBlack(storybookHex: hex) {
                        errors.append("\(id): near-black \(hex)")
                    }
                }
                if StorybookPathParser.path(part.d) == nil {
                    errors.append("\(id): unparseable path data")
                }
            }
        }
        // Paint-order anchors the design depends on.
        func z(_ id: String) -> Int? { items[id]?.z }
        if let hb = z("hb_long"), hb >= 20 { errors.append("hairBack not behind body") }
        if let hf = z("hf_classic"), hf <= 40 { errors.append("hairFront not above eyes") }
        if let mk = z("mk_shadow"), let eye = z("e_sparkle"), mk >= eye {
            errors.append("mk_shadow not under eyes")
        }
        if let er = z("er_pearl"), let hf = z("hf_classic"), er <= hf {
            errors.append("earrings not over hairFront")
        }
        return errors
    }
}

/// The decoded manifest plus every part path parsed once (the stage redraws
/// at 60fps; path parsing must not happen per frame).
final class DressUpFlatArt {
    static let shared: DressUpFlatArt? = load()

    let manifest: FlatManifest
    private var itemPaths: [String: [Path]] = [:]
    private var petPaths: [String: [Path]] = [:]
    private var bodyPaths: [Path] = []
    private var backgroundImages: [String: UIImage] = [:]

    private init(manifest: FlatManifest) {
        self.manifest = manifest
        bodyPaths = manifest.body.map { StorybookPathParser.path($0.d) ?? Path() }
        for (id, item) in manifest.items {
            itemPaths[id] = item.parts.map { StorybookPathParser.path($0.d) ?? Path() }
        }
        for (kind, pet) in manifest.pets {
            petPaths[kind] = pet.parts.map { StorybookPathParser.path($0.d) ?? Path() }
        }
    }

    private static func load() -> DressUpFlatArt? {
        guard let url = GameFiles.url("storybook-dressup", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(FlatManifest.self, from: data),
              manifest.validationErrors().isEmpty else { return nil }
        return DressUpFlatArt(manifest: manifest)
    }

    /// Test seam: build from an in-memory manifest (fallback tests).
    convenience init?(validating manifest: FlatManifest) {
        guard manifest.validationErrors().isEmpty else { return nil }
        self.init(manifest: manifest)
    }

    func paths(item id: String) -> [Path] { itemPaths[id] ?? [] }
    func paths(pet kind: String) -> [Path] { petPaths[kind] ?? [] }
    func bodyPath(_ index: Int) -> Path { bodyPaths[safe: index] ?? Path() }

    func backgroundImage(_ bg: String) -> UIImage? {
        if let cached = backgroundImages[bg] { return cached }
        guard let entry = manifest.backgrounds[bg] else { return nil }
        let name = (entry.file as NSString).deletingPathExtension
        guard let url = GameFiles.url(name, "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        backgroundImages[bg] = image
        return image
    }
}

// MARK: - Composition

/// One drawable layer of a flat look, back to front.
struct FlatLayer {
    let z: Int
    let order: Int
    let itemID: String
    let category: String
    /// Flat part + its parsed path; nil for a legacy fallback item.
    let part: FlatPart?
    let path: Path?
    /// Old vector item drawn transformed onto the flat canvas (procedural
    /// pieces the flat manifest does not cover yet).
    let legacy: ArtItem?
}

enum DressUpFlat {
    static var isAvailable: Bool { DressUpFlatArt.shared != nil }

    /// Every layer of the look, back to front. Mirrors DollPainter.layers
    /// semantics: expression swaps eyes/mouth, a worn torso layer hides the
    /// underlayer sleeves/collar, and a hair split front only shows when no
    /// hairFront pick is worn.
    static func layers(_ look: Look, _ expression: Expression,
                       art: DressUpFlatArt? = .shared,
                       dressArt: DressUpArt = .shared) -> [FlatLayer] {
        guard let art else { return [] }
        let manifest = art.manifest
        var picks = look.picks
        picks["bg"] = nil
        switch expression {
        case .normal:
            break
        case .blink:
            picks["eyes"] = nil
            picks["special"] = "eyes_closed"
        case .happy:
            picks["eyes"] = nil
            picks["mouth"] = "m_open"
            picks["special"] = "eyes_happy"
        }
        if (picks["special"] != nil || ["e_sleepy", "e_dreamy"].contains(picks["eyes"] ?? "")),
           ["mk_shadow", "mk_liner"].contains(picks["makeup"] ?? "") {
            picks["makeup"] = nil  // the closed-eye stroke replaces the open lash
        }
        // A stale save can carry separates as well as a dress. Resolve that
        // conflict only for painting; never mutate the saved outfit.
        if picks["dress"] != nil {
            picks["top"] = nil
            picks["bottom"] = nil
        }
        var out: [FlatLayer] = []
        var order = 0
        for (index, part) in manifest.body.enumerated() {
            for (body, path) in DressUpFit.body(part, path: art.bodyPath(index), picks: picks) {
                out.append(FlatLayer(z: body.z ?? 20, order: order, itemID: "body",
                                     category: "body", part: body, path: path, legacy: nil))
                order += 1
            }
        }
        for (category, itemID) in picks.sorted(by: { $0.key < $1.key }) {
            if let item = manifest.items[itemID] {
                let paths = art.paths(item: itemID)
                for (index, part) in item.parts.enumerated() {
                    guard DressUpFit.visible(itemID, part) else { continue }
                    if part.role == "sleeve", category != "outer", picks["outer"] != nil { continue }
                    if part.role == "hairSplitFront" && picks["hairFront"] != nil {
                        continue
                    }
                    let belowEyes = category == "brows" || itemID == "mk_liner"
                    let baseZ = part.z ?? item.z
                    let z = category == "face" ? 36 : (belowEyes ? 39 : baseZ)
                    out.append(FlatLayer(z: z, order: order,
                                         itemID: itemID, category: category,
                                         part: part, path: paths[safe: index],
                                         legacy: nil))
                    order += 1
                }
            } else if let legacy = dressArt.items[itemID] {
                // Procedural / uncovered piece: keep it wearable on the flat
                // girl via the old vector shapes at their old z.
                let z = legacy.layers.map(\.z).min() ?? 30
                out.append(FlatLayer(z: z, order: order, itemID: itemID,
                                     category: category, part: nil, path: nil,
                                     legacy: legacy))
                order += 1
            }
        }
        if picks["hairBack"] != nil || picks["hairFront"] != nil,
           let crown = DressUpFlatHair.crownLayer(art: art, order: order) {
            out.append(crown)
        }
        // Fingers fold over the handle, before the saved nail art at 70.5.
        return out.sorted {
            let a = $0.part?.role == "grip" ? Int.max : $0.order
            let b = $1.part?.role == "grip" ? Int.max : $1.order
            return ($0.z, a) < ($1.z, b)
        }
    }

    // MARK: Tint resolution

    /// The color a flat part is drawn with for this look. Cloth items keep
    /// their traced colors until the player picks a color (colors/mixed) —
    /// then the dominant hue family (main/shade/light) tints and the accent
    /// hues stay fixed, like the old c/a paint roles.
    static func rgb(for part: FlatPart, category: String, look: Look,
                    dressArt: DressUpArt = .shared) -> RGB? {
        let traced = (part.fill ?? part.stroke).map(RGB.init(hex:))
        guard let role = part.tintRole else { return traced }
        switch role {
        case "skin":
            return dressArt.skin[safe: look.skin] ?? traced
        case "skinShade":
            return (dressArt.skin[safe: look.skin]).map(Shades.shade) ?? traced
        case "hair", "hairShade", "hairLight", "hairDeep":
            let base = look.mixed["hair"].map(RGB.init(hex:))
                ?? dressArt.hair[safe: look.hair]
            guard let base else { return traced }
            switch role {
            case "hairShade": return base.mix(Shades.ink, 0.26)
            case "hairDeep": return base.mix(Shades.ink, 0.47)
            case "hairLight": return Shades.light(base)
            default: return base
            }
        case "eye", "brow", "complexion", "complexionAccent", "cheek", "cheekAccent",
             "mouth", "mouthAccent", "nose":
            let hair = role == "brow"
            let base = look.mixed[hair ? "hair" : "eye"].map(RGB.init(hex:))
                ?? (hair ? dressArt.hair[safe: look.hair] : dressArt.eye[safe: look.eye]) ?? Shades.ink
            guard let colors = DressUpFace.inks(category, tone: look.skin, base: base) else { return traced }
            return role.hasSuffix("Accent") ? colors.accent : colors.main
        case "main", "shade", "light":
            guard look.colors[category] != nil || look.mixed[category] != nil else {
                return traced
            }
            let base = look.mixed[category].map(RGB.init(hex:))
                ?? dressArt.cloth[safe: look.colors[category] ?? 0]
            guard let base else { return traced }
            switch role {
            case "shade": return Shades.shade(base)
            case "light": return Shades.light(base)
            default: return base
            }
        default:
            return traced
        }
    }

    static func strokeRGB(for part: FlatPart, category: String, look: Look,
                          dressArt: DressUpArt = .shared) -> RGB? {
        guard part.stroke != nil else { return nil }
        if part.tintRole != nil {
            return rgb(for: part, category: category, look: look, dressArt: dressArt)
        }
        return part.stroke.map(RGB.init(hex:))
    }

    // MARK: Coordinate mapping (old 600x900 doll box -> flat 1024 canvas)

    /// Callers frame the doll with boxes in old art coordinates; map the box
    /// onto the flat girl so every existing crop (stage, head, torso) keeps
    /// framing the same part of her.
    static func flatBox(_ old: CGRect) -> CGRect {
        CGRect(x: 512 + (old.minX - 300) * 1.25,
               y: 128 + (old.minY - 118) * 1.16,
               width: old.width * 1.25,
               height: old.height * 1.16)
    }

    /// Old doll coordinates -> flat canvas (legacy items, beauty strokes).
    static var legacyTransform: CGAffineTransform {
        CGAffineTransform(a: 1.3, b: 0, c: 0, d: 1.16,
                          tx: 512 - 300 * 1.3, ty: 492 - 410 * 1.16)
    }

    /// The exact same projection used by dressup_flat.py install_head.
    static let faceTransform = CGAffineTransform(a: 1.25, b: 0, c: 0, d: 1.25,
                                                  tx: 512 - 300 * 1.25, ty: 538 - 422 * 1.25)

    static let flatHands = [CGPoint(x: 358, y: 686), CGPoint(x: 666, y: 686)]
}

// MARK: - Painting

enum DressUpFlatPainter {
    /// Draws the flat girl (and her pet) for `look`, framed by an old-art
    /// box. Returns false when the flat manifest is unavailable so the caller
    /// paints the old doll instead.
    @discardableResult
    static func paintDoll(_ look: Look, _ expression: Expression, box: CGRect? = nil,
                          in ctx: inout GraphicsContext, size: CGSize,
                          t: Double = 0, motion: DollMotion? = nil) -> Bool {
        guard let art = DressUpFlatArt.shared else { return false }
        let flatBox = box.map(DressUpFlat.flatBox)
            ?? CGRect(x: 120, y: 40, width: 784, height: 900)
        ArtPainter.fit(&ctx, box: flatBox, into: size)
        // Leave face-detail crops centered. Keep the companion behind the figure,
        // on the side opposite the held object, even during the dance.
        let pair = DressUpPair(hasPet: look.pet != nil && flatBox.height >= 800,
                               holding: look.picks["hold"] != nil)
        if pair.hasPet, let pet = look.pet {
            var pose = PetPose()
            if motion != nil {
                pose.squash = 1 + 0.012 * CGFloat(sin(t * 2.6 + 1))
                pose.flap = CGFloat(sin(t * 5))
                pose.time = t
                if (t + 0.7).truncatingRemainder(dividingBy: 4.3) < 0.14 { pose.eyes = "blink" }
                if expression == .happy { pose.eyes = "happy"; pose.mouth = "grin" }
            }
            var petCtx = ctx
            if let motion, motion.dancing {
                let mv = motion.danceMove(t - 0.18)
                petCtx.translateBy(x: -mv.dx * 0.75, y: mv.dy * 0.8)
                pose.squash = 1 + 0.08 * CGFloat(sin(t * 2 * .pi * 2.5))
                pose.tilt = -mv.lean * 1.4
                pose.eyes = "happy"; pose.mouth = "grin"
            }
            drawCompanion(pet, pose: pose, pair: pair, in: petCtx)
        }
        var g = ctx
        g.translateBy(x: pair.offset, y: 0)
        if flatBox.height >= 800 {
            g.fill(Path(ellipseIn: CGRect(x: 389, y: 853, width: 246, height: 33)),
                   with: .color(Theme.ink.opacity(0.15)))
        }
        if let motion {
            // Breath + dance, about her feet (same feel as LiveDollPainter).
            let breath = 1 + 0.005 * CGFloat(sin(t * 2.1))
            let mv = motion.danceMove(t)
            g.translateBy(x: 512 + mv.dx * 1.25, y: 880 + mv.dy * 1.16)
            if mv.lean != 0 { g.rotate(by: .degrees(mv.lean)) }
            g.scaleBy(x: mv.flip, y: breath)
            g.translateBy(x: -512, y: -880)
        }
        let layers = DressUpFlat.layers(look, expression, art: art)
        BeautyPainter.interleaveFlat(layers, z: { $0.z }, look: look, t: t, in: g) { layer in
            var local = g
            if DressUpFace.isHead(layer.category) { local.concatenate(DressUpFace.head) }
            draw(layer, look: look, t: t, motion: motion, in: local)
        }
        return true
    }

    private static func draw(_ layer: FlatLayer, look: Look, t: Double,
                             motion: DollMotion?, in ctx: GraphicsContext) {
        if let legacy = layer.legacy {
            var g = ctx
            g.concatenate(DressUpFace.isHead(layer.category) ? DressUpFlat.faceTransform : DressUpFit.procedural(layer.category))
            let paints = look.paints(for: legacy)
            for l in legacy.layers.sorted(by: { $0.z < $1.z }) {
                // These three props include an old, circular hand as the last path.
                ArtPainter.draw(layer.category == "hold" ? Array(l.shapes.dropLast()) : l.shapes, paints, in: g)
            }
            return
        }
        guard let part = layer.part, let path = layer.path else { return }
        var g = ctx
        g.opacity *= part.paintOpacity
        if let art = DressUpFlatArt.shared, let item = art.manifest.items[layer.itemID] {
            g.concatenate(DressUpFit.transform(id: layer.itemID, item: item, part: part,
                                              look: look, art: art))
        }
        if layer.z == DressUpFlatHair.crownZ {
            g.clip(to: Path(CGRect(x: 0, y: 0, width: 1024, height: 228)))
        } else if let clip = part.clipRect {
            g.clip(to: Path(clip))
        }
        if let motion, LiveDollPainter.wings.contains(layer.itemID) {
            let speed = layer.itemID == "w_butterfly" ? 7.0 : 4.5
            let flap = CGFloat(sin(t * speed))
            g.translateBy(x: 512, y: 580)
            g.scaleBy(x: 1 + 0.06 * flap, y: 1 - 0.015 * flap)
            g.translateBy(x: -512, y: -580)
        }
        let fill = part.fill == nil ? nil : DressUpFlat.rgb(for: part, category: layer.category, look: look)
        if let motion, let sway = sway(for: layer, motion: motion), part.stroke == nil,
           look.patterns[layer.category] == nil {
            drawSwaying(path, fill: fill, sway: sway, in: g)
        } else if let fill {
            g.fill(path, with: .color(fill.color))
        }
        if let stroke = DressUpFlat.strokeRGB(for: part, category: layer.category, look: look) {
            g.stroke(path, with: .color(stroke.color),
                     style: StrokeStyle(lineWidth: CGFloat(part.strokeWidth ?? 4),
                                        lineCap: .round, lineJoin: .round))
        }
        // Fabric pattern over the tintable family, like the old patterned shapes.
        if part.tintRole == "main" || part.tintRole == "shade",
           let item = DressUpArt.shared.items[layer.itemID], item.patternable,
           let pattern = look.patterns[layer.category] {
            var p = g
            p.clip(to: path)
            let base = DressUpFlat.rgb(for: part, category: layer.category, look: look)
                ?? Shades.white
            let patternPath = DressUpPatterns.path(for: pattern)
                .applying(CGAffineTransform(a: 1024.0 / 600.0, b: 0, c: 0,
                                            d: 1024.0 / 900.0, tx: 0, ty: 0))
            p.fill(patternPath, with: .color(Shades.pattern(base).color))
        }
        if t > 0, LiveDollPainter.sparkly.contains(layer.itemID),
           part.tintRole == "main" {
            twinkles(in: part.bboxRect, seed: layer.itemID, t: t, in: g)
        }
    }

    // Fabric sway, same band-skew as LiveDollPainter with flat pivots.
    private struct FlatSway {
        let pivot: CGFloat
        let length: CGFloat
        let a: Double
        let b: Double
        let flare: Double
        func offset(_ y: CGFloat) -> CGFloat {
            let d = max(0, y - pivot)
            let u = d / length
            return d * CGFloat(a) + d * u * CGFloat(b - a)
        }
        func scale(_ y: CGFloat) -> CGFloat { 1 + CGFloat(flare) * max(0, y - pivot) / length }
    }

    private static func sway(for layer: FlatLayer, motion m: DollMotion) -> FlatSway? {
        if layer.part?.role == "sleeve" || layer.itemID == "d_bunnypj" { return nil }
        switch layer.category {
        case "dress":
            return FlatSway(pivot: 620, length: 260, a: m.skirtA.x, b: m.skirtB.x, flare: m.flare.x)
        case "bottom" where !LiveDollPainter.stiff.contains(layer.itemID):
            return FlatSway(pivot: 620, length: 240, a: m.skirtA.x, b: m.skirtB.x, flare: m.flare.x)
        case "back" where layer.itemID == "w_cape":
            return FlatSway(pivot: 540, length: 340, a: m.skirtA.x * 0.7,
                            b: m.skirtB.x * 0.8, flare: m.flare.x * 0.5)
        case "hairBack":
            return FlatSway(pivot: 480, length: 380, a: m.hairA.x, b: m.hairB.x,
                            flare: m.flare.x * 0.25)
        default:
            return nil
        }
    }

    private static func drawSwaying(_ path: Path, fill: RGB?, sway s: FlatSway,
                                    in ctx: GraphicsContext) {
        guard let fill else { return }
        let bounds = path.boundingRect
        var top = ctx
        top.clip(to: Path(CGRect(x: -1000, y: -1000, width: 3000, height: s.pivot + 1000.5)))
        top.fill(path, with: .color(fill.color))
        guard bounds.maxY > s.pivot + 1 else { return }
        let bands = max(4, min(14, Int((bounds.maxY - s.pivot) / 22)))
        let h = (bounds.maxY - s.pivot) / CGFloat(bands)
        for j in 0..<bands {
            let y0 = s.pivot + CGFloat(j) * h
            let y1 = y0 + h
            let o0 = s.offset(y0), o1 = s.offset(y1)
            let k = (o1 - o0) / h
            let sc = s.scale((y0 + y1) / 2)
            var g = ctx
            g.clip(to: Path(CGRect(x: -1000, y: y0, width: 3000, height: h + 0.6)))
            g.concatenate(CGAffineTransform(a: sc, b: 0, c: k, d: 1,
                                            tx: 512 - 512 * sc + o0 - k * y0, ty: 0))
            g.fill(path, with: .color(fill.color))
        }
    }

    private static func twinkles(in box: CGRect, seed: String, t: Double,
                                 in ctx: GraphicsContext) {
        guard box.width > 20, box.height > 20 else { return }
        var rng = SeededGenerator(seed: UInt64(abs(seed.hashValue)))
        for i in 0..<3 {
            let fx = 0.2 + 0.6 * Double(rng.next() % 1000) / 1000
            let fy = 0.2 + 0.6 * Double(rng.next() % 1000) / 1000
            let phase = t / 1.3 + Double(i) * 0.61
            let u = phase - floor(phase)
            guard u < 0.6 else { continue }
            let life = sin(u / 0.6 * .pi)
            let q = CGPoint(x: box.minX + box.width * fx, y: box.minY + box.height * fy)
            let r = CGFloat(7 + 7 * life)
            var g = ctx
            g.translateBy(x: q.x, y: q.y)
            g.blendMode = .plusLighter
            g.rotate(by: .degrees(u * 90))
            g.fill(Twinkle().path(in: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)),
                   with: .color(.white.opacity(life)))
        }
    }

    // MARK: Scene / item thumbs

    /// Backdrop PNG for a bg id, aspect-filled. False -> old scene painting.
    @discardableResult
    static func paintScene(_ bg: String, in ctx: inout GraphicsContext, size: CGSize) -> Bool {
        guard let art = DressUpFlatArt.shared,
              let image = art.backgroundImage(bg) else { return false }
        DressUpScene.paint(bg, image: image, in: ctx, size: size)
        return true
    }

    /// Expose the same ordered parts as the tray for paint-order regression checks.
    static func hairPreviewParts(_ id: String, look: Look, art: DressUpFlatArt) -> [(id: String, index: Int)] {
        DressUpFlatHair.preview(id, look: look, art: art).layers.compactMap { layer in
            guard let part = layer.part,
                  let i = art.manifest.items[layer.itemID]?.parts.firstIndex(of: part) else { return nil }
            return (layer.itemID, i)
        }
    }

    /// Zoom in on a feature instead of shrinking every unrelated pick
    /// into each little cell. Coordinates match the projected B anchors.
    static func detailBox(_ id: String, category: String) -> CGRect? {
        let y: CGFloat, side: CGFloat
        switch category {
        case "eyes": (y, side) = (408, 300)
        case "brows": (y, side) = (345, 300)
        case "mouth": (y, side) = (471, 124)
        case "nose": (y, side) = (431, 66)
        case "cheeks": (y, side) = (447, 346)
        case "makeup":
            (y, side) = id == "mk_liner" || id == "mk_shadow" ? (388, 310) : (447, 366)
        default: return nil
        }
        return CGRect(x: 512 - side / 2, y: y - side / 2, width: side, height: side)
    }

    /// One flat item on its own. False -> old item painting.
    @discardableResult
    static func paintItem(_ id: String, look: Look, in ctx: inout GraphicsContext,
                          size: CGSize) -> Bool {
        guard let art = DressUpFlatArt.shared, let item = art.manifest.items[id] else {
            return false
        }
        if item.category == "bg" { return paintScene(id, in: &ctx, size: size) }
        if item.category == "hairBack" || item.category == "hairFront" {
            let preview = DressUpFlatHair.preview(id, look: look, art: art)
            ArtPainter.fit(&ctx, box: preview.box, into: size)
            // Retain just the shoulders under the chin, without cropping
            // the tails of longer styles to the same portrait vignette.
            var bust = ctx
            bust.clip(to: Path(ellipseIn: CGRect(x: 348, y: 420, width: 328, height: 247)))
            for layer in preview.layers {
                let torso = ["body", "dress", "top", "outer"].contains(layer.category)
                draw(layer, look: look, t: 0, motion: nil, in: torso ? bust : ctx)
            }
            return true
        }
        let detail = detailBox(id, category: item.category)
        let collar = item.category == "neck"
        let box = collar ? CGRect(x: 392, y: 472, width: 240, height: 180)
            : (detail ?? DressUpFit.thumbnail(id: id, item: item, look: look, art: art))
        ctx.clip(to: Path(CGRect(origin: .zero, size: size)))
        ArtPainter.fit(&ctx, box: box, into: size)
        if detail != nil, let skin = DressUpArt.shared.skin[safe: look.skin] {
            ctx.fill(Path(ellipseIn: box), with: .color(skin.color))
        }
        if collar {
            var preview = look
            preview.picks["neck"] = nil
            var bust = ctx
            bust.clip(to: Path(ellipseIn: box))
            bust.fill(Path(box), with: .color(Theme.peachWash))
            for layer in DressUpFlat.layers(preview, .normal, art: art)
                where ["body", "top", "dress", "outer"].contains(layer.category) {
                DressUpFlatPainter.draw(layer, look: preview, t: 0, motion: nil, in: bust)
            }
        }
        func drawPart(_ itemID: String, index: Int) {
            guard let it = art.manifest.items[itemID], let part = it.parts[safe: index] else { return }
            guard let path = art.paths(item: itemID)[safe: index] else { return }
            var g = ctx
            g.opacity *= part.paintOpacity
            guard DressUpFit.visible(itemID, part) else { return }
            if it.category == "earrings", part.bboxRect.midX > 512 { return }
            g.concatenate(DressUpFit.transform(id: itemID, item: it, part: part, look: look, art: art))
            if let clip = part.clipRect { g.clip(to: Path(clip)) }
            if part.fill != nil, let fill = DressUpFlat.rgb(for: part, category: it.category, look: look) {
                if itemID == "w_angel", index == 0 {
                    g.stroke(path, with: .color(Color(hex: 0xA8825A)),
                             style: StrokeStyle(lineWidth: 8, lineJoin: .round))
                }
                g.fill(path, with: .color(fill.color))
            }
            if let stroke = DressUpFlat.strokeRGB(for: part, category: it.category, look: look) {
                g.stroke(path, with: .color(stroke.color),
                         style: StrokeStyle(lineWidth: CGFloat(part.strokeWidth ?? 4),
                                            lineCap: .round, lineJoin: .round))
            }
        }
        func drawItem(_ itemID: String) {
            guard let it = art.manifest.items[itemID] else { return }
            for i in it.parts.indices where it.parts[i].role != "hairSplitFront" {
                drawPart(itemID, index: i)
            }
        }
        let underEyes = id == "mk_liner" || id == "mk_shadow"
        drawItem(id)
        if underEyes || item.category == "face" {
            drawItem(look.picks["eyes"] ?? "e_sparkle")
        }
        if item.category == "face" {
            drawItem(look.picks["brows"] ?? "br_soft")
            drawItem(look.picks["nose"] ?? "n_dot")
            drawItem(look.picks["mouth"] ?? "m_smile")
            drawItem(look.picks["cheeks"] ?? "b_soft")
        }
        return true
    }

    // MARK: Pets

    /// Flat pet in pet coordinates (600x660), with the existing wear items,
    /// dye, polish, cheek sticker and sparkle drawn over it. Pose eye/mouth
    /// swaps replay the kitty and puppy face over the same moving body.
    /// False -> old pet painting (also when a preferred atlas is requested,
    /// so PotionLab keeps its sprite rigs).
    @discardableResult
    static func paintPet(_ pet: PetLook, pose: PetPose = .still,
                         furShading: GraphicsContext.Shading? = nil,
                         under: ((GraphicsContext) -> Void)? = nil,
                         over: ((GraphicsContext) -> Void)? = nil,
                         in ctx: GraphicsContext) -> Bool {
        guard let art = DressUpFlatArt.shared,
              let flat = art.manifest.pets[pet.kind],
              let animal = PetArt.shared.animals[pet.kind] else { return false }
        var g = ctx
        let feet = CGPoint(x: 300, y: PetArt.feetY)
        g.translateBy(x: feet.x, y: feet.y)
        if pose.tilt != 0 { g.rotate(by: .degrees(pose.tilt)) }
        if pose.squash != 1 { g.scaleBy(x: 1 / sqrt(pose.squash), y: pose.squash) }
        g.translateBy(x: -feet.x, y: -feet.y)

        let fit = FlatPetFit.all[pet.kind]
        func wear(_ slot: String) {
            guard let id = pet.wear[slot], let item = PetArt.shared.wear[id] else { return }
            var w = g
            guard let fit else { return }
            fit.place(slot, baseline: FlatPetFit.baseline(flat), flap: pose.flap, in: &w)
            _ = animal
            ArtPainter.draw(item.shapes, pet.paints(for: item), in: w)
        }

        let paths = art.paths(pet: pet.kind)
        let face = smallPetFace(pet.kind)
        let swapEyes = pose.eyes == "blink" || pose.eyes == "happy"
        let swapMouth = pose.mouth == "grin"
        func hideBaked(_ index: Int) -> Bool {
            guard let face else { return false }
            return (swapEyes && face.eyes.contains(index)) || (swapMouth && face.mouth.contains(index))
        }
        func body() {
            for (index, part) in flat.parts.enumerated() where !hideBaked(index) {
                guard let path = paths[safe: index],
                      let fill = part.fill.map(RGB.init(hex:)) else { continue }
                var p = g
                if let opacity = part.opacity { p.opacity = opacity }
                p.fill(path, with: .color(fill.color))
            }
        }
        wear("back")
        if let dyeFill = furShading ?? PetPainter.flatDyeShading(pet.dye) {
            g.drawLayer { l in
                l.clipToLayer { c in
                    for path in paths { c.fill(path, with: .color(.white)) }
                }
                // body under the dye, drawn into the layer
                for (index, part) in flat.parts.enumerated() where !hideBaked(index) {
                    guard let path = paths[safe: index],
                          let fill = part.fill.map(RGB.init(hex:)) else { continue }
                    l.fill(path, with: .color(fill.color))
                }
                var c = l
                c.blendMode = .color
                c.fill(Path(CGRect(x: -100, y: -100, width: 800, height: 900)), with: dyeFill)
                c.blendMode = .multiply
                c.opacity = 0.35
                c.fill(Path(CGRect(x: -100, y: -100, width: 800, height: 900)), with: dyeFill)
            }
        } else {
            body()
        }
        if let face { replayPetFace(face, eyes: swapEyes ? pose.eyes : nil, grin: swapMouth, in: g) }
        under?(g)
        wear("body")
        if let n = pet.nails { PetPainter.flatPolish(n, in: g) }
        wear("neck")
        if let c = pet.cheek {
            PetPainter.flatCheekSticker(c, eyeY: fit?.eyeY ?? 270, in: g)
        }
        if pet.glitter { PetPainter.flatSparkleFur(time: pose.time, in: g) }
        wear("glasses")
        wear("hat")
        over?(g)
        return true
    }

    // Indices of the shipped trace, kept separate from the dyeable fur.
    private struct SmallPetFace {
        let eyes, mouth: Set<Int>
        let centers: [CGPoint]
        let nose: CGPoint
    }

    private static func smallPetFace(_ kind: String) -> SmallPetFace? {
        switch kind {
        case "kitty": return .init(eyes: [11], mouth: [7],
                                  centers: [CGPoint(x: 215, y: 325), CGPoint(x: 382, y: 325)],
                                  nose: CGPoint(x: 299, y: 344))
        case "puppy": return .init(eyes: [11, 12], mouth: [9, 14],
                                   centers: [CGPoint(x: 226, y: 349), CGPoint(x: 374, y: 348)],
                                   nose: CGPoint(x: 300, y: 368))
        default: return nil
        }
    }

    private static func replayPetFace(_ face: SmallPetFace, eyes: String?, grin: Bool, in g: GraphicsContext) {
        let ink = Color(hex: 0x334761)
        if let eyes {
            for c in face.centers {
                var lid = Path()
                lid.move(to: CGPoint(x: c.x-17, y: c.y))
                lid.addQuadCurve(to: CGPoint(x: c.x+17, y: c.y),
                                 control: CGPoint(x: c.x, y: c.y + (eyes == "happy" ? -27 : 8)))
                g.stroke(lid, with: .color(ink), style: StrokeStyle(lineWidth: 8, lineCap: .round))
            }
        }
        if grin {
            let n = face.nose
            g.fill(Path(ellipseIn: CGRect(x: n.x-16, y: n.y-10, width: 32, height: 20)), with: .color(ink))
            var smile = Path()
            smile.move(to: CGPoint(x: n.x-30, y: n.y+14))
            smile.addQuadCurve(to: CGPoint(x: n.x+30, y: n.y+14), control: CGPoint(x: n.x, y: n.y+25))
            smile.addQuadCurve(to: CGPoint(x: n.x-30, y: n.y+14), control: CGPoint(x: n.x, y: n.y+60))
            smile.closeSubpath()
            g.fill(smile, with: .color(ink))
            g.fill(Path(ellipseIn: CGRect(x: n.x-12, y: n.y+27, width: 24, height: 8)),
                   with: .color(Color(hex: 0xE2857E)))
        }
    }

    /// A flat pet at the flat girl's feet (1024 canvas coordinates).
    static func drawCompanion(_ pet: PetLook, pose: PetPose = .still,
                              pair: DressUpPair, in ctx: GraphicsContext) {
        var g = ctx
        let k = DressUpPair.scale
        let baseline = DressUpFlatArt.shared?.manifest.pets[pet.kind].map(FlatPetFit.baseline) ?? PetArt.feetY
        g.translateBy(x: pair.petX - 300 * k, y: DressUpPair.feetY - baseline * k)
        g.scaleBy(x: k, y: k)
        g.fill(Path(ellipseIn: CGRect(x: 151, y: baseline - 29, width: 298, height: 55)),
               with: .color(Theme.ink.opacity(0.14)))
        if !paintPet(pet, pose: pose, in: g) {
            PetPainter.draw(pet, pose: pose, in: g)
        }
    }
}
