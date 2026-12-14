import SwiftUI
import UIKit

// MARK: - Tidy / Unpacking Sunlit flat system
//
// All 65 union item kinds (+7 filler variants), 12 Tidy scenes (+7 front
// layers) and 6 Unpacking rooms ship as ONE bundled manifest
// (App/Resources/Games/Storybook/storybook-tidy.json, schema
// glimmie.storybook-tidy.v1, built by tools/storybook/tidy_flat.py from the
// Dec 11 production assets) plus raster scene/room/front plates next to it.
//
// Gameplay is untouched: item/scene/room ids, slot and surface geometry,
// rest positions, drag/drop, strict color matching and save keys are exactly
// the old ones — this file only changes what things are drawn with. Items
// scale-to-fill their exact repo rect (TidyKind.size /
// UnpackingItemKind.size) around the bottom-center rest anchor, which is
// also the book-aspect fix (front-cover art fills the 34x140 spine slot
// instead of contain-fitting to a thumbnail). Body-color parts carry a
// tintRole and recolor with the item's palette color index, so strict
// books/crayons/socks/blocks keep their color identity; natural kinds keep
// traced colors. If the manifest or a plate is missing/invalid, every
// surface falls back to the old vector art wholesale.

struct TidyFlatPart: Decodable, Equatable {
    let d: String
    let fill: String
    let bbox: [Double]
    let tintRole: String?
}

struct TidyFlatItem: Decodable, Equatable {
    let category: String
    let coverage: Bool
    let art: [Double]
    let repo: [Double]?
    let anchor: [Double]
    let fit: String
    let parts: [TidyFlatPart]
}

/// One composition shape of a scene/room plate, in design coordinates.
/// Rects are [x, y, w, h]; paint order is array order. The plates are the
/// rendered form of these specs; the specs stay bundled so the furniture
/// geometry is inspectable (and SwiftUI-Shape-ready) without the PNGs.
struct TidyFlatShape: Decodable, Equatable {
    let kind: String
    let rect: [Double]?
    let points: [[Double]]?
    let fill: String?
    let radius: Double?
    let width: Double?
    let alpha: Double?
    let note: String?
}

struct TidyFlatScene: Decodable, Equatable {
    let file: String
    let front: String?
    let design: [Double]
    let topDown: Bool
    let shapes: [TidyFlatShape]
    let frontShapes: [TidyFlatShape]
}

struct TidyFlatSurface: Decodable, Equatable {
    let id: String
    let kind: String
    let rect: [Double]
    let restY: Double
}

struct TidyFlatRoom: Decodable, Equatable {
    let file: String
    let design: [Double]
    let floorY: Double
    let surfaces: [TidyFlatSurface]
    let shapes: [TidyFlatShape]
}

struct TidyFlatManifest: Decodable, Equatable {
    static let schemaID = "glimmie.storybook-tidy.v1"
    static let frontScenes: Set<String> = ["fridge", "drawer", "bathroom",
                                           "pencilCase", "socks",
                                           "backpack", "crate"]

    let schema: String
    let id: String
    let sceneDesign: [Double]
    let roomDesign: [Double]
    let items: [String: TidyFlatItem]
    let scenes: [String: TidyFlatScene]
    let rooms: [String: TidyFlatRoom]

    /// Structural QA mirroring tools/storybook/tidy_flat.py validate, plus
    /// exact agreement with the repo's ids and geometry. A manifest with
    /// errors must not render; hosts fall back to old art.
    func validationErrors() -> [String] {
        var errors: [String] = []
        if schema != Self.schemaID { errors.append("schema \(schema)") }
        if sceneDesign != [760, 500] { errors.append("sceneDesign \(sceneDesign)") }
        if roomDesign != [1024, 834] { errors.append("roomDesign \(roomDesign)") }

        let coverage = items.filter { $0.value.coverage }
        let fillers = items.filter { !$0.value.coverage }
        let expectedKinds = Set(TidyKind.allCases.map(\.rawValue))
            .union(UnpackingItemKind.allCases.filter { !UnpackingItemKind.authoredItems.contains($0) }.map(\.rawValue))
        if Set(coverage.keys) != expectedKinds {
            errors.append("coverage kinds \(Set(coverage.keys).symmetricDifference(expectedKinds))")
        }
        if fillers.count != 7 { errors.append("fillers \(fillers.count) != 7") }
        for (id, item) in items {
            if item.parts.isEmpty { errors.append("\(id): no parts") }
            if item.anchor != [0.5, 1.0] { errors.append("\(id): anchor \(item.anchor)") }
            if item.fit != "fill" { errors.append("\(id): fit \(item.fit)") }
            if item.art.count != 2 || item.art.contains(where: { $0 <= 0 }) {
                errors.append("\(id): art \(item.art)")
            }
            for part in item.parts {
                if Color.isNearBlack(storybookHex: part.fill) {
                    errors.append("\(id): near-black \(part.fill)")
                }
                if StorybookPathParser.path(part.d) == nil {
                    errors.append("\(id): unparseable path data")
                }
            }
        }
        // Repo sizes pinned: tidy kinds at TidyKind.size, unpacking-only
        // kinds at UnpackingItemKind.size.
        for kind in TidyKind.allCases {
            let repo = items[kind.rawValue]?.repo
            if repo != [Double(kind.size.width), Double(kind.size.height)] {
                errors.append("\(kind.rawValue): repo size \(String(describing: repo))")
            }
        }
        for kind in UnpackingItemKind.allCases where kind.tidyKind == nil && !UnpackingItemKind.authoredItems.contains(kind) {
            let repo = items[kind.rawValue]?.repo
            if repo != [Double(kind.size.width), Double(kind.size.height)] {
                errors.append("\(kind.rawValue): repo size \(String(describing: repo))")
            }
        }

        if Set(scenes.keys) != Set(TidyScene.allCases.map(\.rawValue)) {
            errors.append("scene ids \(Set(scenes.keys))")
        }
        let fronts = Set(scenes.filter { $0.value.front != nil }.keys)
        if fronts != Self.frontScenes { errors.append("front scenes \(fronts)") }
        for (id, scene) in scenes {
            if scene.design != sceneDesign { errors.append("\(id): design") }
            if scene.shapes.isEmpty { errors.append("\(id): no shapes") }
            if scene.front != nil && scene.frontShapes.isEmpty {
                errors.append("\(id): front without shapes")
            }
            if let kind = TidyScene(rawValue: id), scene.topDown != kind.topDown {
                errors.append("\(id): topDown")
            }
        }

        if Set(rooms.keys) != Set(UnpackingRoomID.allCases.filter { !UnpackingRoomID.authoredRooms.contains($0) }.map(\.rawValue)) {
            errors.append("room ids \(Set(rooms.keys))")
        }
        for roomID in UnpackingRoomID.allCases {
            guard let room = rooms[roomID.rawValue] else { continue }
            let spec = UnpackingRooms.spec(for: roomID)
            if room.design != roomDesign { errors.append("\(roomID): design") }
            if room.floorY != Double(spec.floorY) {
                errors.append("\(roomID): floorY \(room.floorY)")
            }
            if room.shapes.isEmpty { errors.append("\(roomID): no shapes") }
            if room.surfaces.count != spec.surfaces.count {
                errors.append("\(roomID): surface count")
                continue
            }
            for (flat, zone) in zip(room.surfaces, spec.surfaces) {
                let rect = [Double(zone.rect.minX), Double(zone.rect.minY),
                            Double(zone.rect.width), Double(zone.rect.height)]
                if flat.id != zone.id || flat.kind != zone.kind.rawValue
                    || flat.rect != rect || flat.restY != Double(zone.restY) {
                    errors.append("\(roomID)/\(zone.id): surface geometry")
                }
            }
        }
        return errors
    }
}

/// The decoded manifest plus every part path parsed once (the stage redraws
/// at 60fps; path parsing must not happen per frame) and plate images cached.
final class TidyFlatArt {
    static let shared: TidyFlatArt? = load()

    let manifest: TidyFlatManifest
    private var itemPaths: [String: [Path]] = [:]
    private var plateImages: [String: UIImage] = [:]

    private init(manifest: TidyFlatManifest) {
        self.manifest = manifest
        for (id, item) in manifest.items {
            itemPaths[id] = item.parts.map { StorybookPathParser.path($0.d) ?? Path() }
        }
    }

    private static func load() -> TidyFlatArt? {
        guard let url = GameFiles.url("storybook-tidy", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(TidyFlatManifest.self, from: data),
              manifest.validationErrors().isEmpty else { return nil }
        let art = TidyFlatArt(manifest: manifest)
        // Every plate must resolve too, or the whole system falls back.
        let plates = manifest.scenes.values.map(\.file)
            + manifest.scenes.values.compactMap(\.front)
            + manifest.rooms.values.map(\.file)
        guard plates.allSatisfy({ art.plateImage($0) != nil }) else { return nil }
        return art
    }

    /// Test seam: build from an in-memory manifest (fallback tests).
    convenience init?(validating manifest: TidyFlatManifest) {
        guard manifest.validationErrors().isEmpty else { return nil }
        self.init(manifest: manifest)
    }

    func paths(item id: String) -> [Path] { itemPaths[id] ?? [] }

    func plateImage(_ file: String) -> UIImage? {
        if let cached = plateImages[file] { return cached }
        let name = (file as NSString).deletingPathExtension
        guard let url = GameFiles.url(name, "png", game: "Storybook"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        plateImages[file] = image
        return image
    }
}

enum TidyFlat {
    static var isAvailable: Bool { TidyFlatArt.shared != nil }

    /// The color a flat part is drawn with for this palette color index.
    /// Tint-family parts recolor (main/shade/light planes of the palette
    /// color); everything else keeps its traced fill.
    static func rgb(for part: TidyFlatPart, colorIndex: Int) -> TRGB {
        let family = TidyPalette.family(colorIndex)
        switch part.tintRole {
        case "main": return family.main
        case "shade": return family.shade
        case "light": return family.light
        default:
            let hex = part.fill.hasPrefix("#") ? String(part.fill.dropFirst()) : part.fill
            return TRGB(UInt32(hex, radix: 16) ?? 0xF4EBD9)
        }
    }

    /// Draw one flat item centered on (0, 0), scale-to-filled into `size`
    /// (the exact repo rect; bottom edge = rest line). False -> old art.
    @discardableResult
    static func drawItem(_ id: String, colorIndex: Int, size: CGSize,
                         in ctx: GraphicsContext,
                         art: TidyFlatArt? = .shared) -> Bool {
        guard let art, let item = art.manifest.items[id],
              item.art.count == 2, item.art[0] > 0, item.art[1] > 0,
              size.width > 0, size.height > 0 else { return false }
        var g = ctx
        g.translateBy(x: -size.width / 2, y: -size.height / 2)
        g.scaleBy(x: size.width / item.art[0], y: size.height / item.art[1])
        let paths = art.paths(item: id)
        for (index, part) in item.parts.enumerated() {
            guard index < paths.count else { continue }
            // A narrow local edge keeps the pale working ends visible at tray size.
            if index == 0 && (id == "fork" || id == "knife" || id == "glass" || id == "toothbrush") {
                var tip = g
                let height = item.art[1] * (id == "glass" ? 0.21 : id == "toothbrush" ? 0.29 : 0.57)
                tip.clip(to: Path(CGRect(x: 0, y: 0, width: item.art[0], height: height)))
                tip.stroke(paths[index], with: .color(Theme.lilacShade),
                           style: StrokeStyle(lineWidth: 6, lineJoin: .round))
            }
            g.fill(paths[index], with: .color(rgb(for: part, colorIndex: colorIndex).color))
        }
        if id == "teddy" {
            // The traced teddy has no distinct bow fill; the old art colored
            // the bow by palette index, so draw it as a flat overlay.
            let bow = TidyPalette.c(colorIndex)
            let cy = -size.height * 0.04
            let w = size.width * 0.19
            let h = size.height * 0.075
            for side in [CGFloat(-1), 1] {
                var wing = Path()
                wing.move(to: CGPoint(x: 0, y: cy))
                wing.addLine(to: CGPoint(x: side * w, y: cy - h))
                wing.addLine(to: CGPoint(x: side * w, y: cy + h))
                wing.closeSubpath()
                ctx.fill(wing, with: .color(bow.color))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: -w * 0.28, y: cy - h * 0.55,
                                            width: w * 0.56, height: h * 1.1)),
                     with: .color(bow.color))
        }
        return true
    }

    /// Scene back plate in 760x500 scene coordinates. False -> old art.
    @discardableResult
    static func drawSceneBack(_ scene: TidyScene, in ctx: GraphicsContext,
                              art: TidyFlatArt? = .shared) -> Bool {
        guard let art, let entry = art.manifest.scenes[scene.rawValue],
              let image = art.plateImage(entry.file) else { return false }
        // Bind each inset illustration like a page. Its painted wallpaper
        // used to cut off the larger room at a raw rectangular seam.
        let frame = CGRect(origin: .zero, size: TidyScene.size)
        let edge = Path(roundedRect: frame, cornerRadius: 28)
        var panel = ctx
        panel.clip(to: edge)
        panel.draw(Image(uiImage: image), in: frame)
        ctx.stroke(edge, with: .color(Theme.timber), lineWidth: 5)
        return true
    }

    /// Scene front layer (over placed items) in scene coordinates. Scenes
    /// without a front layer draw nothing and still report true, matching
    /// the old front() switch. False -> old art.
    @discardableResult
    static func drawSceneFront(_ scene: TidyScene, in ctx: GraphicsContext,
                               art: TidyFlatArt? = .shared) -> Bool {
        guard let art, let entry = art.manifest.scenes[scene.rawValue] else {
            return false
        }
        guard let front = entry.front else { return true }
        guard let image = art.plateImage(front) else { return false }
        ctx.draw(Image(uiImage: image),
                 in: CGRect(origin: .zero, size: TidyScene.size))
        return true
    }

    /// Unpacking room plate in 1024x834 room coordinates (furniture aligned
    /// to the repo surface rects/restY). False -> old art.
    @discardableResult
    static func drawRoom(_ room: UnpackingRoomID, in ctx: GraphicsContext,
                         art: TidyFlatArt? = .shared) -> Bool {
        if UnpackingCozyRoomsArt.drawRoom(room.rawValue, in: ctx) { return true }
        guard let art, let entry = art.manifest.rooms[room.rawValue],
              let image = art.plateImage(entry.file) else { return false }
        ctx.draw(Image(uiImage: image),
                 in: CGRect(x: 0, y: 0, width: 1024, height: 834))
        return true
    }
}
