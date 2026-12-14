import SwiftUI
import UIKit
import ImageIO

// One validated set, including both plates, backs *every* Pet Vet surface.
// All transforms are in the original VetArt coordinate spaces. Tints on tools
// remain shelf accents; traced colors, including bow/bug/leaf variants, are final.
struct PetVetFlatPart: Decodable, Equatable {
    let d: String
    let fill, stroke: String?
    let strokeWidth, opacity: Double?
    let bbox: [Double]
    let tintRole: String?
}

struct PetVetFlatFace: Decodable, Equatable {
    let eyes: [[Double]]
    let mouth: [Double]
    let cover, rightCover, ink, mouthCover: String
    let underlayCover: [Double]?
}

struct PetVetFlatItem: Decodable, Equatable {
    let category: String
    let coverage: Bool
    let art, artRect, repo: [Double]
    let fit: String
    let anchor: [Double]
    let parts: [PetVetFlatPart]
    let face: PetVetFlatFace?
    let eye, mouth, tip: [Double]?
    let tint: String?

    var repoRect: CGRect { repo.vetRect }
}

struct PetVetFlatShape: Decodable, Equatable {
    let kind: String
    let rect: [Double]
    let id, fill: String?
    let alpha: Int?
}

struct PetVetFlatPlate: Decodable, Equatable {
    let file: String
    let design: [Double]
    let shapes: [PetVetFlatShape]
}

private extension Array where Element == Double {
    var vetRect: CGRect {
        guard count == 4, self[2] > 0, self[3] > 0 else { return .zero }
        return CGRect(x: self[0], y: self[1], width: self[2], height: self[3])
    }

    func matches(_ p: CGPoint) -> Bool { self == [Double(p.x), Double(p.y)] }

    // The converter rounds the union bounding box (including cubic controls)
    // to tenths, without stroke padding or re-centering asymmetric props.
    func matches(_ r: CGRect) -> Bool {
        let bounds = [r.minX, r.minY, r.width, r.height]
        return count == 4 && zip(self, bounds).allSatisfy { abs($0 - Double($1)) < 0.051 }
    }
}

private func vetInk(_ hex: String) -> Bool {
    hex.hasPrefix("#") && !Color.isNearBlack(storybookHex: hex)
        && !["#FF8FB8", "#C9B6FF", "#FF9EC0"].contains(hex.uppercased())
}

struct PetVetFlatManifest: Decodable, Equatable {
    static let schemaID = "glimmie.storybook-petvet.v1"
    let schema, id: String
    let patient, room: [Double]
    let anchors: [String: [Double]]
    let order, toolOrder: [String]
    let items: [String: PetVetFlatItem]
    let plates: [String: PetVetFlatPlate]

    func validationErrors() -> [String] {
        var paths: [String: [Path]] = [:]
        return validate(paths: &paths)
    }

    fileprivate func validate(paths: inout [String: [Path]]) -> [String] {
        var errors: [String] = []
        let art = VetArt.shared
        if schema != Self.schemaID || id != "petvet" { errors.append("schema/id") }
        if patient != [600, 660] || room != [1400, 834]
            || art.patientSize != CGSize(width: 600, height: 660)
            || art.roomSize != CGSize(width: 1400, height: 834) {
            errors.append("canvas")
        }
        if anchors.count != VetAnchors.all.count || art.anchors != VetAnchors.all
            || VetAnchors.all.contains(where: { anchors[$0.key]?.matches($0.value) != true }) {
            errors.append("anchors")
        }
        if order != art.order || Set(order).count != 16 || art.props.count != 29
            || toolOrder != VetTool.allCases.map(\.rawValue) {
            errors.append("repo roster")
        }

        let eyes = ["open", "sparkle", "sad", "tired", "blink", "happy", "wince"]
        let mouths = ["smile", "grin", "frown", "wavy", "ouch", "o", "yum", "wide"]
        let extras: Set<String> = ["code:heart", "code:heart_cross", "code:sparkle"]
        let codes = eyes.map { "eyes_" + $0 } + mouths.map { "mouth_" + $0 }
            + ["cheeks", "heart", "heart_cross", "sparkle"]
        let categories: [String: [String]] = [
            "patient": art.order, "tool": VetTool.allCases.map(\.rawValue),
            "prop": Array(art.props.keys), "find": PetVetFind.allCases.map(\.rawValue),
            "code": codes,
            "roomProp": ["exam_table", "clinic_sign", "shelf_jars", "plant", "poster_paw", "scale_platform"]
        ]
        let required = categories.flatMap { category, names in names.map { category + ":" + $0 } }
        if Set(items.keys) != Set(required) { errors.append("incomplete item set") }
        for (category, names) in categories {
            for name in names {
                let key = category + ":" + name
                guard let item = items[key] else { continue }
                let covered = category != "roomProp" && !extras.contains(key)
                if item.category != category || item.coverage != covered
                    || item.fit != (category == "find" ? "contain" : "fill")
                    || item.anchor != [0.5, category == "patient" ? 1 : 0.5]
                    || item.art.count != 2 || item.art.contains(where: { $0 <= 0 })
                    || item.artRect.vetRect.isEmpty || item.repoRect.isEmpty || item.parts.isEmpty {
                    errors.append("\(key): metadata")
                    continue
                }
                if !hasGeometry(item, named: name, art: art) { errors.append("\(key): geometry") }
                var parsed: [Path] = []
                for part in item.parts {
                    let colors = [part.fill, part.stroke].compactMap { $0 }
                    guard !colors.isEmpty, colors.allSatisfy(vetInk),
                          part.stroke == nil || (part.strokeWidth ?? 0) > 0,
                          (part.opacity ?? 1) > 0, (part.opacity ?? 1) <= 1, part.bbox.count == 4,
                          part.d.hasPrefix("M"), part.d.contains("C"),
                          let path = StorybookPathParser.path(part.d), !path.isEmpty else {
                        errors.append("\(key): invalid part")
                        break
                    }
                    parsed.append(path)
                }
                // A corrupt source crop would shift tools off their pinned tips
                // or clip the face even when the destination is still correct.
                if category == "tool" || category == "prop" {
                    let crop = parsed.reduce(CGRect.null) { $0.union($1.cgPath.boundingBox) }
                    if !item.artRect.matches(crop) { errors.append("\(key): crop") }
                } else if item.artRect != [0, 0, item.art[0], item.art[1]] {
                    errors.append("\(key): art canvas")
                }
                paths[key] = parsed
            }
        }
        if Set(plates.keys) != ["exam", "lobby"] { errors.append("plate set") }
        for (name, plate) in plates {
            let ids = name == "exam"
                ? ["poster_paw", "shelf_jars", "clinic_sign", "plant", "scale_platform", "exam_table"]
                : ["clinic_sign", "poster_paw", "plant", "shelf_jars"]
            let rug = plate.shapes.first
            if plate.file != "petvet-\(name).png" || plate.design != room
                || rug?.kind != "ellipse" || rug?.fill != "#DCF2EC" || rug?.alpha != 160
                || plate.shapes.count != ids.count + 1
                || plate.shapes.dropFirst().compactMap(\.id) != ids
                || plate.shapes.dropFirst().contains(where: { $0.kind != "kitProp" })
                || plate.shapes.contains(where: { $0.rect.vetRect.isEmpty || !Self.roomBounds.contains($0.rect.vetRect) })
                || (name == "exam" && plate.shapes.last?.rect != [320, 570, 760, 230]) {
                errors.append("\(name): plate layout")
            }
        }
        return errors
    }

    private static let roomBounds = CGRect(x: 0, y: 0, width: 1400, height: 834)

    private func hasGeometry(_ item: PetVetFlatItem, named name: String, art: VetArt) -> Bool {
        func union(_ shapes: [VetShape]) -> CGRect {
            shapes.reduce(CGRect.null) { $0.union($1.path.cgPath.boundingBox) }
        }
        switch item.category {
        case "patient":
            guard let animal = art.animals[name], item.eye?.matches(animal.eye) == true,
                  item.mouth?.matches(animal.mouth) == true,
                  let face = item.face, face.eyes.count == 2 else { return false }
            let scale = 540 / max(item.art[0], item.art[1])
            let w = item.art[0] * scale, h = item.art[1] * scale
            let canvas = CGRect(origin: .zero, size: art.patientSize)
            if name == "puppy" {
                guard item.parts.count > 3, face.cover == "#F4EBD9",
                      item.parts[1].fill == "#C9A47A", item.parts[3].fill == "#C9A47A"
                else { return false }
            }
            if let extra = face.underlayCover {
                guard name == "fox", !extra.vetRect.isEmpty, canvas.contains(extra.vetRect) else { return false }
            } else if name == "fox" {
                return false
            }
            let features = (face.eyes + [face.mouth]).map(\.vetRect)
            return item.repo.matches(CGRect(x: 300 - w / 2, y: 640 - h, width: w, height: h))
                && features.allSatisfy { !$0.isEmpty && canvas.contains($0) }
                && features[0].midX < features[1].midX
                && max(features[0].midY, features[1].midY) < features[2].midY
                && [face.cover, face.rightCover, face.ink, face.mouthCover].allSatisfy(vetInk)
                && face.ink == (name == "panda" ? "#FDF8EE" : "#2E4057")
        case "tool":
            guard let tool = VetTool(rawValue: name), let old = art.tools[tool],
                  let tint = item.tint, vetInk(tint), VetArt.color(tint) == old.tint else { return false }
            return item.tip?.matches(old.tip) == true && item.repo.matches(union(old.shapes))
        case "prop":
            guard let old = art.props[name] else { return false }
            return item.repo.matches(union(old))
        case "find":
            return item.repo == [-50, -50, 100, 100]
        case "roomProp" where name == "exam_table":
            // The contact surface is part of the registered trace, not
            // the old room's decorative table rectangle.
            return item.art == [275, 159] && item.artRect == [0, 0, 275, 159]
                && item.parts.contains { $0.bbox == [13.7, 12.9, 248, 31.1] }
        case "code":
            if name.hasPrefix("eyes_") { return item.repo == [0, 0, 248, 120] }
            if name.hasPrefix("mouth_") { return item.repo == [-40, -25, 80, 50] }
            return name != "cheeks" || (item.repo == [0, 0, 300, 80]
                && item.parts.count == 2 && item.parts.allSatisfy { $0.fill != nil })
        default:
            return true
        }
    }
}

// The picker uses only vector artwork. Validate those paths once and share
// them with the clinic, where BOTH full-resolution plates are still mandatory.
final class PetVetFlatArt {
    static let picker: PetVetFlatArt? = {
        guard let url = GameFiles.url("storybook-petvet", "json", game: "Storybook"),
              let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(PetVetFlatManifest.self, from: data)
        else { return nil }
        var paths: [String: [Path]] = [:]
        guard manifest.validate(paths: &paths).isEmpty else { return nil }
        return PetVetFlatArt(manifest: manifest, paths: paths, images: [:])
    }()

    static let shared: PetVetFlatArt? = {
        guard let picker else { return nil }
        return PetVetFlatArt(validating: picker.manifest, paths: picker.itemPaths, loadPlate: loadPlate)
    }()

    let manifest: PetVetFlatManifest
    private let itemPaths: [String: [Path]]
    private let plateImages: [String: UIImage]

    static func loadPlate(_ file: String) -> UIImage? {
        let name = (file as NSString).deletingPathExtension
        // A truncated PNG can still yield a lazy UIImage. Force a complete
        // decode here rather than discovering the damage mid-exam.
        let options = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard let url = GameFiles.url(name, "png", game: "Storybook"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let pixels = CGImageSourceCreateImageAtIndex(source, 0, options),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete
        else { return nil }
        return UIImage(cgImage: pixels)
    }

    private init(manifest: PetVetFlatManifest, paths: [String: [Path]], images: [String: UIImage]) {
        self.manifest = manifest
        itemPaths = paths
        plateImages = images
    }

    convenience init?(validating manifest: PetVetFlatManifest,
                      loadPlate: (String) -> UIImage? = PetVetFlatArt.loadPlate) {
        var parsed: [String: [Path]] = [:]
        guard manifest.validate(paths: &parsed).isEmpty else { return nil }
        self.init(validating: manifest, paths: parsed, loadPlate: loadPlate)
    }

    private convenience init?(validating manifest: PetVetFlatManifest, paths: [String: [Path]],
                              loadPlate: (String) -> UIImage?) {
        var images: [String: UIImage] = [:]
        for plate in manifest.plates.values {
            guard let image = loadPlate(plate.file), let pixels = image.cgImage,
                  pixels.width == 2800, pixels.height == 1668
            else { return nil }
            images[plate.file] = image
        }
        self.init(manifest: manifest, paths: paths, images: images)
    }

    func paths(item id: String) -> [Path] { itemPaths[id] ?? [] }
    func plateImage(_ file: String) -> UIImage? { plateImages[file] }
}

enum PetVetFlat {
    static var isAvailable: Bool { PetVetFlatArt.shared != nil }

    static func plateImage(_ key: String, art: PetVetFlatArt? = .shared) -> UIImage? {
        guard let art, let plate = art.manifest.plates[key] else { return nil }
        return art.plateImage(plate.file)
    }

    /// The caller already applied the same center-crop as the vector room.
    @discardableResult
    static func drawRoom(_ name: String, in ctx: GraphicsContext,
                         art: PetVetFlatArt? = .shared) -> Bool {
        guard let image = plateImage(name, art: art) else { return false }
        let plate = Image(uiImage: image)
        let room = CGRect(origin: .zero, size: VetArt.shared.roomSize)
        ctx.draw(plate, in: room)

        // Both 1400 × 834 plates bake the same jars into the window, 10pt apart.
        // Restore the pane and jamb from their clear band above the lids, and
        // the repeating wall from below. Keep this in room space before cropping.
        var pane = ctx
        // Feather the cut along the distant hill's contour below the old left foot.
        var opening = Path()
        opening.move(to: CGPoint(x: 966, y: 180))
        opening.addLine(to: CGPoint(x: 1228, y: 180))
        opening.addLine(to: CGPoint(x: 1228, y: 318))
        opening.addLine(to: CGPoint(x: 1088, y: 318))
        opening.addQuadCurve(to: CGPoint(x: 966, y: 294), control: CGPoint(x: 1010, y: 318))
        opening.closeSubpath()
        pane.clip(to: opening)
        pane.translateBy(x: 0, y: 180)
        pane.scaleBy(x: 1, y: 6)
        pane.draw(plate, in: room.offsetBy(dx: 0, dy: -154))
        var wall = ctx
        wall.clip(to: Path(CGRect(x: 1227, y: 180, width: 100, height: 132)))
        wall.draw(plate, in: room.offsetBy(dx: 0, dy: -140))

        let rail = CGRect(x: 563, y: 232, width: 252, height: 38)
        ctx.fill(Path(roundedRect: rail, cornerRadius: 7), with: .color(Theme.timber))
        draw("roomProp:shelf_jars", in: ctx, rect: CGRect(x: 545, y: 125, width: 288, height: 149), art: art)
        return true
    }

    @discardableResult
    static func drawExamTable(in ctx: GraphicsContext, size: CGSize,
                              art: PetVetFlatArt? = .shared) -> Bool {
        draw("roomProp:exam_table", in: ctx, rect: examTableRect(in: size), art: art)
    }

    // Room art fills and crops, while the patient lives on the *fitted*
    // stage. Keep the tabletop at y=728…777 in stage units on every aspect,
    // beneath the visible paw range (740…759) and the contact shadow.
    static func examTableRect(in size: CGSize) -> CGRect {
        let stage = GameStageMap(size: size)
        return CGRect(origin: stage.screen(CGPoint(x: 206, y: 708)),
                      size: CGSize(width: 612 * stage.scale, height: 250 * stage.scale))
    }

    // Patient-space paint only; neither puddles nor animation use this
    // offset. The transparent source margins end above the y=640 pivot.
    static let examContactShadow = CGRect(x: 110, y: 600, width: 380, height: 30)

    @discardableResult
    static func drawClinicMark(in rect: CGRect, ctx: GraphicsContext,
                               art: PetVetFlatArt? = .shared) -> Bool {
        // The staged kit trace obscures its cross. Use the complete authored
        // heart-cross on the existing lobby sign, without altering the trace.
        draw("code:heart_cross", in: ctx, rect: rect, art: art)
    }

    @discardableResult
    static func drawTool(_ tool: VetTool, in ctx: GraphicsContext,
                         art: PetVetFlatArt? = .shared) -> Bool {
        draw("tool:" + tool.rawValue, in: ctx, art: art)
    }

    @discardableResult
    static func drawFind(_ find: PetVetFind, in ctx: GraphicsContext,
                         art: PetVetFlatArt? = .shared) -> Bool {
        draw("find:" + find.rawValue, in: ctx, art: art)
    }

    @discardableResult
    static func drawProp(_ name: String, opacity: Double = 1, in ctx: GraphicsContext,
                         art: PetVetFlatArt? = .shared) -> Bool {
        var g = ctx
        g.opacity *= opacity
        return draw("prop:" + name, in: g, art: art)
    }

    // Exam FX use the original snowflake and foam silhouettes, with a slim
    // sky-shade edge so they remain legible on cream fur and the mint wall.
    static func chillRects(eyeY: CGFloat) -> [CGRect] {
        [CGFloat(119), 481].map { CGRect(x: $0 - 27, y: eyeY - 45, width: 54, height: 54) }
    }

    @discardableResult
    static func drawChill(eyeY: CGFloat, t: Double, in ctx: GraphicsContext,
                          art: PetVetFlatArt? = .shared) -> Bool {
        guard let art else { return false }
        var g = ctx
        g.opacity *= 0.76 + 0.16 * sin(t * 4)
        for rect in chillRects(eyeY: eyeY) {
            draw("prop:chill", in: g, rect: rect, rim: 2, art: art)
        }
        return true
    }

    @discardableResult
    static func drawBubbles(at center: CGPoint, scale: CGFloat, in ctx: GraphicsContext,
                            art: PetVetFlatArt? = .shared) -> Bool {
        var g = ctx
        g.translateBy(x: center.x, y: center.y)
        g.scaleBy(x: scale, y: scale)
        g.opacity *= 0.9
        return draw("prop:bubbles", in: g, rim: 3.5, art: art)
    }

    /// Keep source paint order, including paths that share a color or group.
    /// Only panda eyes reverse ink and catch-dot on the dark patches.
    @discardableResult
    private static func draw(_ id: String, in ctx: GraphicsContext,
                             rect: CGRect? = nil, rim: CGFloat? = nil, reverseInk: Bool = false,
                             browsOnly: Bool = false, puppyPatchOnly: Bool = false,
                             art: PetVetFlatArt?) -> Bool {
        guard let art, let item = art.manifest.items[id] else { return false }
        let source = item.artRect.vetRect
        var dest = rect ?? item.repoRect
        if item.fit == "contain" {
            let k = min(dest.width / source.width, dest.height / source.height)
            let w = source.width * k, h = source.height * k
            dest = CGRect(x: dest.midX - w / 2, y: dest.midY - h / 2, width: w, height: h)
        }
        var g = ctx
        g.translateBy(x: dest.minX, y: dest.minY)
        g.scaleBy(x: dest.width / source.width, y: dest.height / source.height)
        g.translateBy(x: -source.minX, y: -source.minY)

        func paint(_ hex: String) -> Color {
            if reverseInk {
                if hex == "#2E4057" { return Color(hex: 0xFDF8EE) }
                if hex == "#FDF8EE" { return Color(hex: 0x2E4057) }
            }
            return RGB(hex: hex).color
        }
        for (index, (part, path)) in zip(item.parts, art.paths(item: id)).enumerated() {
            if puppyPatchOnly && index != 1 && index != 3 { continue }
            if browsOnly && part.stroke == nil { continue }
            var layer = g
            layer.opacity *= part.opacity ?? 1
            if let fill = part.fill { layer.fill(path, with: .color(paint(fill))) }
            if let rim {
                let width = 2 * rim / (dest.width / source.width + dest.height / source.height)
                layer.stroke(path, with: .color(Color(hex: 0x4E8EC0)),
                             style: StrokeStyle(lineWidth: width, lineJoin: .round))
            }
            if let stroke = part.stroke {
                let style = StrokeStyle(lineWidth: CGFloat(part.strokeWidth ?? 1),
                                        lineCap: .round, lineJoin: .round)
                layer.stroke(path, with: .color(paint(stroke)), style: style)
            }
        }
        return true
    }

    static let blushScale: CGFloat = 0.65
    static let blushOpacity: Double = 0.65

    @discardableResult
    static func drawPatient(_ animal: VetAnimal, face: VetFace, look: CGVector = .zero,
                            in ctx: GraphicsContext, exam: Bool = false,
                            overlay: ((GraphicsContext) -> Void)? = nil,
                            top: ((GraphicsContext) -> Void)? = nil,
                            art: PetVetFlatArt? = .shared) -> Bool {
        let id = "patient:" + animal.id
        guard let art, let mask = art.manifest.items[id]?.face,
              draw(id, in: ctx, art: art) else { return false }
        overlay?(ctx)

        // Cheek centers are at 55,245 in the 300-wide artwork; map to the
        // original cheek anchors (196,322) and (404,322).
        let left = VetAnchors.point("cheekL"), right = VetAnchors.point("cheekR")
        let cheekScale = (right.x - left.x) / 190 * (exam ? blushScale : 1)
        if let cheeks = art.manifest.items["code:cheeks"] {
            let paths = art.paths(item: "code:cheeks")
            for (index, anchor) in [left, right].enumerated() {
                let part = cheeks.parts[index]
                guard let fill = part.fill else { continue }
                var blush = ctx
                blush.opacity *= (part.opacity ?? 1) * (exam ? blushOpacity : 1)
                blush.translateBy(x: anchor.x, y: anchor.y)
                blush.scaleBy(x: cheekScale, y: cheekScale)
                blush.translateBy(x: index == 0 ? -55 : -245, y: -40)
                blush.fill(paths[index], with: .color(RGB(hex: fill).color))
            }
        }

        // Clear even calm/open, so look, blinking and tool holds never
        // expose a second eye. Eye masks stay still as expressions move.
        func clear(_ rect: CGRect, color: String, crossesPatch: Bool) {
            let ellipse = Path(ellipseIn: rect)
            // The puppy's right eye and mouth each straddle two fur colors.
            // Restore the original traced tan patch only inside these masks.
            let restore = animal.id == "puppy" && crossesPatch
            ctx.fill(ellipse, with: .color(RGB(hex: restore ? mask.cover : color).color))
            if restore {
                var clipped = ctx
                clipped.clip(to: ellipse)
                draw(id, in: clipped, puppyPatchOnly: true, art: art)
            }
        }
        let scale = (600 - 2 * animal.eye.x) / 124
        for (index, eye) in mask.eyes.enumerated() {
            let x = index == 0 ? animal.eye.x : 600 - animal.eye.x
            let target = CGRect(x: x - 19 * scale, y: animal.eye.y - 24 * scale,
                                width: 38 * scale, height: 48 * scale)
            let r = eye.vetRect.union(target)
            let ellipse = r.insetBy(dx: -r.width * 0.13, dy: -r.height * 0.13)
            let cover = index == 0 ? mask.cover : mask.rightCover
            clear(ellipse, color: cover, crossesPatch: index == 1)
        }
        clear(mask.mouth.vetRect, color: mask.mouthCover, crossesPatch: true)
        // The fox has a second smile-shaped notch in the underlying oat muzzle.
        if let extra = mask.underlayCover {
            ctx.fill(Path(ellipseIn: extra.vetRect), with: .color(Color(hex: 0xF4EBD9)))
        }

        let reverse = mask.ink == "#FDF8EE"
        var pair = ctx
        pair.translateBy(x: 300, y: animal.eye.y)
        pair.scaleBy(x: scale, y: scale)
        pair.translateBy(x: -124, y: -62)
        var eyes = pair
        if face.eyes == "open" || face.eyes == "sad" || face.eyes == "sparkle" {
            eyes.translateBy(x: look.dx / scale, y: look.dy / scale)
        }
        draw("code:eyes_" + face.eyes, in: eyes, reverseInk: reverse, art: art)
        if face.brows && face.eyes != "sad" {
            // Also retained through the exam's forced-open and blink states.
            draw("code:eyes_sad", in: pair, reverseInk: reverse, browsOnly: true, art: art)
        }
        var mouth = ctx
        mouth.translateBy(x: animal.mouth.x, y: animal.mouth.y)
        draw("code:mouth_" + face.mouth, in: mouth, art: art)
        top?(ctx)
        return true
    }
}
