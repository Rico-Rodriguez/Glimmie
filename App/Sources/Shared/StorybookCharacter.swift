import Foundation
import SwiftUI

// MARK: - Storybook part manifests (glimmie.storybook-parts.v1)
//
// The shared Sunlit Storybook character system. Flat art is generated,
// keyed, traced with vtracer and grouped into named parts by
// tools/storybook/storybook_pipeline.py, which emits a JSON manifest of
// SVG path data (M/C/Z) per part. This file is the runtime: it parses
// that path data into SwiftUI Paths (no third-party SVG renderer) and
// draws the part stack with expression visibility, tint binding, blink /
// wink scaleY about each eye anchor, hair sway rotation about the hair
// anchor, and stacked-silhouette clip regions. Paint order is the
// manifest order and is frequently non-contiguous (hair-back, face,
// dress, hair-top) — it is never sorted or regrouped here.
//
// First consumer: the storybook girl companion on the DressUp stage.
// Salon / Spa heroes reuse this same view when their manifests land.

struct StorybookPart: Decodable, Identifiable, Equatable {
    let id: String
    let role: String
    /// Traced fill, "#RRGGBB".
    let fill: String
    let fillToken: String
    let paletteDistance: Double
    let paintOrder: Int
    /// [x, y, width, height] in viewBox coordinates.
    let bbox: [Double]
    /// [x, y] in viewBox coordinates: blink/sway pivot for this part.
    let anchor: [Double]
    /// "always", "neutral", "neutral+closed", or an expression name.
    let visibility: String
    /// Tint binding key ("dress", "hair", ...); nil means fixed fill.
    let tintRole: String?
    /// [x, y, width, height] clip rect for stacked silhouettes.
    let clip: [Double]?
    /// Affine [a, b, c, d, tx, ty] correction from expression tracing.
    let transform: [Double]?
    /// SVG path data (M/C/L/H/V/Z, absolute or relative).
    let d: String

    var anchorPoint: CGPoint {
        CGPoint(x: anchor.first ?? 0, y: anchor.count > 1 ? anchor[1] : 0)
    }

    func isVisible(expression: String) -> Bool {
        switch visibility {
        case "always": return true
        case "neutral+closed": return expression == "neutral" || expression == "closed"
        default: return visibility == expression
        }
    }
}

struct StorybookManifest: Decodable, Equatable {
    static let schemaID = "glimmie.storybook-parts.v1"

    let schema: String
    let id: String
    /// [x, y, width, height]
    let viewBox: [Double]
    let expressions: [String]
    let parts: [StorybookPart]

    var viewBoxRect: CGRect {
        guard viewBox.count == 4 else { return CGRect(x: 0, y: 0, width: 1024, height: 1024) }
        return CGRect(x: viewBox[0], y: viewBox[1], width: viewBox[2], height: viewBox[3])
    }

    func part(_ id: String) -> StorybookPart? { parts.first { $0.id == id } }

    /// Parts shown for an expression, in authored paint order.
    func visibleParts(expression: String, hiddenPartIDs: Set<String> = []) -> [StorybookPart] {
        parts
            .sorted { $0.paintOrder < $1.paintOrder }
            .filter { !hiddenPartIDs.contains($0.id) && $0.isVisible(expression: expression) }
    }

    /// Tint binding wins over the traced fill; otherwise the traced fill.
    func fillColor(for part: StorybookPart, tints: [String: Color]) -> Color {
        if let role = part.tintRole, let tint = tints[role] { return tint }
        return Color(storybookHex: part.fill) ?? Theme.ink
    }

    /// Structural QA mirroring tools/storybook validate_manifest. A manifest
    /// with errors must not render; hosts fall back to their existing art.
    func validationErrors() -> [String] {
        var errors: [String] = []
        if schema != Self.schemaID { errors.append("schema \(schema)") }
        if parts.isEmpty { errors.append("no parts") }
        if Set(parts.map(\.id)).count != parts.count { errors.append("duplicate part ids") }
        let orders = parts.map(\.paintOrder)
        if orders != orders.sorted() || Set(orders).count != orders.count {
            errors.append("paintOrder not unique and increasing")
        }
        for part in parts {
            if Color.isNearBlack(storybookHex: part.fill) {
                errors.append("\(part.id): near-black fill \(part.fill)")
            }
            if StorybookPathParser.path(part.d) == nil {
                errors.append("\(part.id): unparseable path data")
            }
            if part.visibility != "always" && part.visibility != "neutral+closed"
                && !expressions.contains(part.visibility) {
                errors.append("\(part.id): unknown visibility \(part.visibility)")
            }
        }
        return errors
    }
}

extension Color {
    /// "#RRGGBB" (the manifest fill format).
    init?(storybookHex: String) {
        let hex = storybookHex.hasPrefix("#") ? String(storybookHex.dropFirst()) : storybookHex
        guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return nil }
        self.init(hex: value)
    }

    /// Zero black ink: every channel < 40. Story navy #2E4057 passes.
    static func isNearBlack(storybookHex: String) -> Bool {
        let hex = storybookHex.hasPrefix("#") ? String(storybookHex.dropFirst()) : storybookHex
        guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return true }
        return max((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF) < 40
    }
}

// MARK: - Path parsing

/// Parses vtracer path data (M/C/Q/Z with relative c/q, plus L/H/V) into a
/// SwiftUI Path in viewBox coordinates. Returns nil on anything else.
enum StorybookPathParser {
    private final class Geometry {
        let value: Path
        init(_ value: Path) { self.value = value }
    }

    // Validation and room construction traverse the same traces. Cache only the
    // immutable authored path, never the per-frame blink, placement or tint.
    private static let traces: NSCache<NSString, Geometry> = {
        let cache = NSCache<NSString, Geometry>()
        // Eviction hints for temporary vector geometry, not a measured RSS cap.
        // Do not change sprite/texture budgets without device profiling.
        cache.countLimit = 2_048
        cache.totalCostLimit = 8 * 1_024 * 1_024
        return cache
    }()

    static func path(_ d: String) -> Path? {
        let key = d as NSString
        if let hit = traces.object(forKey: key) { return hit.value }
        var scanner = Scanner(d)
        var path = Path()
        var command: Character?
        var current = CGPoint.zero
        var start = CGPoint.zero
        var sawMove = false

        while let token = scanner.next() {
            switch token {
            case .command(let c):
                command = c
                if c == "Z" || c == "z" {
                    path.closeSubpath()
                    current = start
                    command = nil
                }
            case .number(let first):
                guard let cmd = command else { return nil }
                let relative = cmd.isLowercase
                func point(_ x: Double, _ y: Double) -> CGPoint {
                    relative
                        ? CGPoint(x: current.x + x, y: current.y + y)
                        : CGPoint(x: x, y: y)
                }
                switch cmd.uppercased() {
                case "M":
                    guard let y = scanner.number() else { return nil }
                    current = point(first, y)
                    start = current
                    path.move(to: current)
                    sawMove = true
                    command = relative ? "l" : "L"
                case "L":
                    guard let y = scanner.number() else { return nil }
                    current = point(first, y)
                    path.addLine(to: current)
                case "H":
                    current = CGPoint(x: relative ? current.x + first : first, y: current.y)
                    path.addLine(to: current)
                case "V":
                    current = CGPoint(x: current.x, y: relative ? current.y + first : first)
                    path.addLine(to: current)
                case "C":
                    guard let y1 = scanner.number(), let x2 = scanner.number(),
                          let y2 = scanner.number(), let x = scanner.number(),
                          let y = scanner.number() else { return nil }
                    let c1 = point(first, y1)
                    let c2 = point(x2, y2)
                    let end = point(x, y)
                    path.addCurve(to: end, control1: c1, control2: c2)
                    current = end
                case "Q":
                    guard let qy = scanner.number(), let x = scanner.number(),
                          let y = scanner.number() else { return nil }
                    let q = point(first, qy)
                    let end = point(x, y)
                    let c1 = CGPoint(x: current.x + (q.x - current.x) * (2.0 / 3.0),
                                     y: current.y + (q.y - current.y) * (2.0 / 3.0))
                    let c2 = CGPoint(x: end.x + (q.x - end.x) * (2.0 / 3.0),
                                     y: end.y + (q.y - end.y) * (2.0 / 3.0))
                    path.addCurve(to: end, control1: c1, control2: c2)
                    current = end
                default:
                    return nil
                }
            }
        }
        guard sawMove, !scanner.invalidToken else { return nil }
        traces.setObject(Geometry(path), forKey: key, cost: 128 + d.utf8.count * 4)
        return path
    }

    /// A part's path with its manifest correction transform, blink scaleY
    /// and sway rotation (both about the part anchor) applied, still in
    /// viewBox coordinates.
    static func partPath(_ part: StorybookPart, blinkScaleY: Double = 1,
                         swayDegrees: Double = 0) -> Path? {
        guard var path = path(part.d) else { return nil }
        if let t = part.transform, t.count == 6 {
            path = path.applying(CGAffineTransform(
                a: t[0], b: t[1], c: t[2], d: t[3], tx: t[4], ty: t[5]))
        }
        let anchor = part.anchorPoint
        if blinkScaleY != 1 {
            path = path.applying(CGAffineTransform(
                a: 1, b: 0, c: 0, d: blinkScaleY,
                tx: 0, ty: anchor.y * (1 - blinkScaleY)))
        }
        if swayDegrees != 0 {
            let r = swayDegrees * .pi / 180
            let cosR = cos(r), sinR = sin(r)
            path = path.applying(CGAffineTransform(
                a: cosR, b: sinR, c: -sinR, d: cosR,
                tx: anchor.x - cosR * anchor.x + sinR * anchor.y,
                ty: anchor.y - sinR * anchor.x - cosR * anchor.y))
        }
        return path
    }

    private enum Token {
        case command(Character)
        case number(Double)
    }

    private struct Scanner {
        // The manifest grammar is ASCII. Avoid allocating a grapheme array
        // per path and repeatedly growing strings one digit at a time.
        private let bytes: [UInt8]
        private(set) var invalidToken = false
        private var index = 0

        init(_ d: String) { bytes = Array(d.utf8) }

        mutating func next() -> Token? {
            skipSeparators()
            guard index < bytes.count else { return nil }
            let c = bytes[index]
            if (65...90).contains(c) || (97...122).contains(c) {
                index += 1
                return .command(Character(UnicodeScalar(c)))
            }
            guard let value = number() else {
                invalidToken = true
                return nil
            }
            return .number(value)
        }

        mutating func number() -> Double? {
            skipSeparators()
            let start = index
            skipSign()
            var sawDigit = false, sawDot = false
            while index < bytes.count {
                let c = bytes[index]
                if (48...57).contains(c) {
                    sawDigit = true
                    index += 1
                } else if c == 46 && !sawDot {
                    sawDot = true
                    index += 1
                } else if (c == 101 || c == 69) && sawDigit {
                    index += 1
                    skipSign()
                } else {
                    break
                }
            }
            guard sawDigit else { return nil }
            guard let value = Double(String(decoding: bytes[start..<index], as: UTF8.self)),
                  value.isFinite else { return nil }
            return value
        }

        private mutating func skipSign() {
            if index < bytes.count, bytes[index] == 45 || bytes[index] == 43 { index += 1 }
        }

        private mutating func skipSeparators() {
            while index < bytes.count {
                switch bytes[index] {
                case 32, 44, 10, 9, 13: index += 1
                default: return
                }
            }
        }
    }
}

// MARK: - Rendering

/// One part as a Shape: viewBox coordinates mapped aspect-fit into `rect`.
struct StorybookPartShape: Shape {
    let part: StorybookPart
    let viewBox: CGRect
    var blinkScaleY: Double = 1
    var swayDegrees: Double = 0

    func path(in rect: CGRect) -> Path {
        guard let art = StorybookPathParser.partPath(
            part, blinkScaleY: blinkScaleY, swayDegrees: swayDegrees) else {
            return Path()
        }
        return art.applying(Self.mapping(viewBox: viewBox, into: rect))
    }

    static func mapping(viewBox: CGRect, into rect: CGRect) -> CGAffineTransform {
        let scale = min(rect.width / max(1, viewBox.width),
                        rect.height / max(1, viewBox.height))
        return CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale,
            tx: rect.midX - viewBox.midX * scale,
            ty: rect.midY - viewBox.midY * scale)
    }

    /// The part's clip rect mapped into view coordinates, if it has one.
    func clipRect(in rect: CGRect) -> CGRect? {
        guard let clip = part.clip, clip.count == 4 else { return nil }
        let art = CGRect(x: clip[0], y: clip[1], width: clip[2], height: clip[3])
        return art.applying(Self.mapping(viewBox: viewBox, into: rect))
    }
}

/// The shared storybook character: a manifest part stack with expression
/// feature swaps, tint binding, idle blink and hair sway. Idle motion
/// stops when paused, when `animated` is false, or under Reduce Motion.
struct StorybookCharacterView: View {
    let manifest: StorybookManifest
    var expression: String = "neutral"
    var tints: [String: Color] = [:]
    var hiddenPartIDs: Set<String> = []
    var paused: Bool = false
    var animated: Bool = true
    /// External wink: right-eye scaleY (1 = open). Tap handling is the host's.
    var winkScaleY: Double = 1
    var accessibilityLabel: String = "Storybook friend"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var blinkScaleY: Double = 1

    private var motionOn: Bool { animated && !paused && !reduceMotion && scenePhase == .active }

    var body: some View {
        // Expression and hidden parts change at the view boundary, not on
        // every sway tick. Keep the rendering order and motion timing intact.
        let visible = manifest.visibleParts(expression: expression, hiddenPartIDs: hiddenPartIDs)
        Group {
            if motionOn {
                TimelineView(.animation) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                    content(visible, swayDegrees: sin(t / 0.65) * 2.4)
                }
            } else {
                content(visible, swayDegrees: 0)
            }
        }
        .task(id: motionOn) { await blinkLoop() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private func content(_ visible: [StorybookPart], swayDegrees: Double) -> some View {
        GeometryReader { geo in
            ZStack {
                ForEach(visible) { part in
                    partView(part, in: geo.size, swayDegrees: swayDegrees)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    @ViewBuilder
    private func partView(_ part: StorybookPart, in size: CGSize,
                          swayDegrees: Double) -> some View {
        let isRightEye = part.id == "eye-r" || part.id == "catch-r"
        let isEye = part.role == "eye" || part.role == "catchDot"
        let shape = StorybookPartShape(
            part: part,
            viewBox: manifest.viewBoxRect,
            blinkScaleY: isEye ? min(blinkScaleY, isRightEye ? winkScaleY : 1) : 1,
            swayDegrees: part.role == "hair" ? swayDegrees : 0)
        let filled = shape.fill(manifest.fillColor(for: part, tints: tints))
        if let clip = shape.clipRect(in: CGRect(origin: .zero, size: size)) {
            filled.clipShape(StorybookClipShape(rect: clip))
        } else {
            filled
        }
    }

    private func blinkLoop() async {
        guard motionOn else { blinkScaleY = 1; return }
        while !Task.isCancelled {
            let wait = UInt64(Double.random(in: 2.4...5.2) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: wait)
            guard !Task.isCancelled, expression == "neutral" else { continue }
            withAnimation(.easeInOut(duration: 0.07)) { blinkScaleY = 0.08 }
            try? await Task.sleep(nanoseconds: 140_000_000)
            withAnimation(.easeInOut(duration: 0.07)) { blinkScaleY = 1 }
        }
    }
}

private struct StorybookClipShape: Shape {
    let rect: CGRect
    func path(in _: CGRect) -> Path { Path(rect) }
}

// MARK: - Bundled girl

private final class StorybookBundleAnchor {}

enum StorybookManifestLoader {
    /// Loads `App/Resources/Games/Storybook/<id>.json`; nil (host falls
    /// back to existing art) when missing, undecodable, or invalid.
    static func load(_ id: String) -> StorybookManifest? {
        let sub = "Games/Storybook"
        let url = Bundle.main.url(forResource: id, withExtension: "json", subdirectory: sub)
            ?? Bundle(for: StorybookBundleAnchor.self)
                .url(forResource: id, withExtension: "json", subdirectory: sub)
        guard let url, let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(StorybookManifest.self, from: data),
              manifest.validationErrors().isEmpty else { return nil }
        return manifest
    }

    static let girl: StorybookManifest? = load("storybook-girl")
}

/// The flat storybook girl as a tappable companion: tap winks and cycles
/// her dress tint through the chapter palette pairs. Renders nothing when
/// the manifest is unavailable, so the host surface is unchanged.
struct StorybookGirlView: View {
    var expression: String = "neutral"
    var paused: Bool = false

    @State private var tintIndex = 0
    @State private var winkScaleY: Double = 1

    /// Dress lit/shade pairs from the Dec 11 animation proof.
    static let dressTints: [(main: Color, shade: Color)] = [
        (Color(hex: 0xCB6E6F), Color(hex: 0xBA5F61)),  // terracotta (traced)
        (Theme.sky, Theme.skyShade),
        (Theme.eucalyptus, Theme.eucalyptusShade),
        (Theme.lemon, Theme.lemonShade),
        (Theme.berry, Theme.berryShade),
        (Theme.lilac, Theme.lilacShade),
    ]

    var body: some View {
        if let manifest = StorybookManifestLoader.girl {
            Button {
                Sound.shared.tap()
                tintIndex = (tintIndex + 1) % Self.dressTints.count
                withAnimation(.easeInOut(duration: 0.09)) { winkScaleY = 0.08 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                    withAnimation(.easeInOut(duration: 0.09)) { winkScaleY = 1 }
                }
            } label: {
                StorybookCharacterView(
                    manifest: manifest,
                    expression: expression,
                    tints: ["dress": Self.dressTints[tintIndex].main,
                            "dressShade": Self.dressTints[tintIndex].shade],
                    paused: paused,
                    winkScaleY: winkScaleY)
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Storybook friend")
            .accessibilityHint("Tap to wink and change her dress color")
        }
    }
}
