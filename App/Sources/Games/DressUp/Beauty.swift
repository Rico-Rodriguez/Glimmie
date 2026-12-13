import AVFoundation
import SwiftUI

// MARK: - Makeup and nails (saved on the look)
//
// Makeup is what she painted in the makeup studio: soft blush and eyeshadow strokes, lipstick inside
// the lips, and glitter flecks where they landed, all in doll art coordinates (600x900). Nails are the
// polish on each of her five fingers (both hands match): which cells of the nail she covered, its
// color, coats, a glitter top coat and any gems or stickers. Saves stay lenient: only add fields.

struct BeautyStroke: Codable, Equatable {
    /// "blush", "shadow", "lip" or "glitter" (glitter points are single flecks, not a line).
    var tool: String
    /// "#RRGGBB", or "rainbow" for glitter.
    var color: String
    /// x, y pairs in doll art coordinates.
    var pts: [Float]

    init(tool: String, color: String, pts: [Float] = []) { self.tool = tool; self.color = color; self.pts = pts }

    enum CodingKeys: String, CodingKey { case tool, color, pts }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        tool = (try? c.decodeIfPresent(String.self, forKey: .tool)) ?? ""
        color = (try? c.decodeIfPresent(String.self, forKey: .color)) ?? ""
        pts = (try? c.decodeIfPresent([Float].self, forKey: .pts)) ?? []
    }

    static let tools = ["blush", "shadow", "lip", "glitter"]

    var hasPoints: Bool { pts.count >= 2 }

    var points: [CGPoint] {
        stride(from: 0, to: pts.count - 1, by: 2).map { CGPoint(x: CGFloat(pts[$0]), y: CGFloat(pts[$0 + 1])) }
    }
}

struct NailGem: Codable, Equatable {
    /// A gem ("g_round", "g_heart", "g_star", "g_pearl") with a color, or a sticker ("s_" + SF Symbol).
    var kind: String
    var color: String = "#FFFFFF"
    /// Nail coordinates: u across (-1...1), v from the cuticle (0) to the tip (1).
    var u: Float = 0
    var v: Float = 0.5
    var turn: Float = 0

    init(kind: String, color: String, u: Float, v: Float, turn: Float = 0) {
        self.kind = kind; self.color = color; self.u = u; self.v = v; self.turn = turn
    }

    enum CodingKeys: String, CodingKey { case kind, color, u, v, turn }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = (try? c.decodeIfPresent(String.self, forKey: .kind)) ?? ""
        color = (try? c.decodeIfPresent(String.self, forKey: .color)) ?? "#FFFFFF"
        u = (try? c.decodeIfPresent(Float.self, forKey: .u)) ?? 0
        v = (try? c.decodeIfPresent(Float.self, forKey: .v)) ?? 0.5
        turn = (try? c.decodeIfPresent(Float.self, forKey: .turn)) ?? 0
    }

    static let gems = ["g_round", "g_heart", "g_star", "g_pearl"]
    static let stickers = ["s_heart.fill", "s_star.fill", "s_sparkle", "s_moon.fill", "s_camera.macro", "s_bolt.fill"]
    static func isKnown(_ k: String) -> Bool { gems.contains(k) || stickers.contains(k) }
}

struct NailPaint: Codable, Equatable {
    var color: String?
    /// Covered cells of the nail grid, as hex bits (see `NailGrid`).
    var mask: String = ""
    var coats = 0
    var glitter = false
    var gems: [NailGem] = []

    init() {}

    enum CodingKeys: String, CodingKey { case color, mask, coats, glitter, gems }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        color = try? c.decodeIfPresent(String.self, forKey: .color)
        mask = (try? c.decodeIfPresent(String.self, forKey: .mask)) ?? ""
        coats = (try? c.decodeIfPresent(Int.self, forKey: .coats)) ?? 0
        glitter = (try? c.decodeIfPresent(Bool.self, forKey: .glitter)) ?? false
        gems = (try? c.decodeIfPresent([NailGem].self, forKey: .gems)) ?? []
    }

    var painted: Bool { color != nil && NailGrid.decode(mask).contains(true) }
    var hasArt: Bool { painted || glitter || !gems.isEmpty }
}

/// The coverage grid on a nail: `cols` across by `rows` from cuticle to tip.
enum NailGrid {
    static let cols = 8, rows = 12
    static var count: Int { cols * rows }

    static func center(_ i: Int) -> (u: Double, v: Double) {
        let c = i % cols, r = i / cols
        return (-1 + (Double(c) + 0.5) * 2 / Double(cols), (Double(r) + 0.5) / Double(rows))
    }

    /// Cells inside the rounded nail outline (the corners of the grid are outside it).
    static let inside: [Bool] = (0..<count).map { i in
        let (u, v) = center(i)
        // rounded at the cuticle and at the free edge, like the nail bed
        let e = v < 0.22 ? (v - 0.22) / 0.22 : (v > 0.8 ? (v - 0.8) / 0.2 * 0.85 : 0)
        return u * u + e * e <= 1.02
    }

    static func encode(_ bits: [Bool]) -> String {
        var s = ""
        for k in stride(from: 0, to: count, by: 4) {
            var n = 0
            for j in 0..<4 where k + j < bits.count && bits[k + j] { n |= 1 << (3 - j) }
            s += String(n, radix: 16)
        }
        return s
    }

    static func decode(_ s: String) -> [Bool] {
        var out = [Bool](repeating: false, count: count)
        for (k, ch) in s.prefix(count / 4).enumerated() {
            guard let n = Int(String(ch), radix: 16) else { continue }
            for j in 0..<4 where k * 4 + j < count { out[k * 4 + j] = n & (1 << (3 - j)) != 0 }
        }
        return out
    }

    static func isMask(_ s: String) -> Bool { s.count == count / 4 && s.allSatisfy { $0.isHexDigit } }
}

// MARK: - Colors

enum BeautyColors {
    static let blush = ["#FF8FA8", "#FF9E7A", "#F56C8E", "#E58FC9", "#FFB0C4", "#D9776B"]
    static let shadow = ["#B48BE8", "#7FB8F0", "#F2C14E", "#FF8FB8", "#7DD8B5", "#A0715A", "#6E5BD0", "#F4A6E0"]
    static let lip = ["#E8475A", "#F45C9A", "#B0306A", "#FF7F66", "#D98B86", "#9B3FBF", "#FF5FA2", "#C8102E"]
    static let glitter = ["#F2C14E", "#E8E8F4", "#FF8FB8", "#8FD8FF", "rainbow"]
    static let polish = ["#E8475A", "#F45C9A", "#FF8FB8", "#FFB0C4", "#FF9E5A", "#FFE27A", "#7DD8B5", "#7FB8F0",
                         "#6E5BD0", "#B48BE8", "#2E2A3A", "#FFFFFF", "#C9A0DC", "#36B5A8"]

    static func rgb(_ hex: String, _ i: Int = 0) -> RGB {
        if hex == "rainbow" {
            let hues = ["#FF6F91", "#FFA24C", "#FFE27A", "#6CCB8B", "#6FB6F0", "#9B79E0"]
            return RGB(hex: hues[((i % hues.count) + hues.count) % hues.count])
        }
        return RGB(hex: hex)
    }

    static func isColor(_ s: String) -> Bool { s == "rainbow" || Look.isHex(s) }
}

// MARK: - Sounds

enum BeautySFX: String, CaseIterable {
    case brush = "b_brush", sponge = "b_sponge", lipstick = "b_lipstick", shake = "b_shake", tinkle = "b_tinkle"
    case wipe = "b_wipe", cap = "b_cap", dip = "b_dip", polish = "b_polish", drip = "b_drip", dryer = "b_dryer"
    case clink = "b_clink", compact = "b_compact", dry = "b_dry"
}

final class BeautySound {
    static let shared = BeautySound()
    private static let maxPoolSize = 3

    private let queue = DispatchQueue(label: "glimmie.dressup.beautySound", qos: .userInitiated)
    private var players: [BeautySFX: [AVAudioPlayer]] = [:]
    private var missing: Set<BeautySFX> = []
    private var last: [BeautySFX: Date] = [:]

    static func url(for s: BeautySFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "DressUp") ?? GameFiles.url(s.rawValue, "wav", game: "DressUp")
    }

    private init() {
        _ = Sound.shared
    }

    /// Plays `s`, at most once every `gap` seconds (for sounds repeated while a finger moves).
    func play(_ s: BeautySFX, volume: Float = 0.8, gap: Double = 0) {
        guard !Sound.isMuted else { return }
        let now = Date()
        queue.async {
            guard !Sound.isMuted else { return }
            if gap > 0, let t = self.last[s], now.timeIntervalSince(t) < gap { return }
            self.last[s] = now
            guard let p = self.player(for: s) else { return }
            p.volume = volume
            p.currentTime = 0
            p.play()
        }
    }

    private func player(for s: BeautySFX) -> AVAudioPlayer? {
        guard !missing.contains(s) else { return nil }
        let pool = players[s] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) { return idle }
        if pool.count < Self.maxPoolSize {
            if let created = makePlayer(for: s) {
                players[s] = pool + [created]
                return created
            }
            if pool.isEmpty { missing.insert(s) }
        }
        return pool.max(by: { $0.currentTime < $1.currentTime }) ?? pool.first
    }

    private func makePlayer(for s: BeautySFX) -> AVAudioPlayer? {
        guard let url = Self.url(for: s),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.prepareToPlay()
        return player
    }
}

// MARK: - Drawing makeup and nails on the doll

enum BeautyPainter {
    /// Where each pass goes among the doll's layers: skin makeup and nails over the skin (under hair,
    /// eyes and clothes), lipstick under the mouth line, glitter over the eye makeup.
    static let skinZ = 20.5, lipZ = 40.5, glitterZ = 42.5, heldHandZ = 70.5

    static let lipsCenter = CGPoint(x: 300, y: 368)
    static let lipsSize = CGSize(width: 64, height: 30)
    static var lipsPath: Path { Path(ellipseIn: CGRect(x: lipsCenter.x - lipsSize.width / 2, y: lipsCenter.y - lipsSize.height / 2,
                                                       width: lipsSize.width, height: lipsSize.height)) }
    static let eyes = [CGPoint(x: 240, y: 318), CGPoint(x: 360, y: 318)]
    static let hands = [CGPoint(x: 221, y: 548), CGPoint(x: 379, y: 548)]

    /// Draws every pass whose place lies in (from, to].
    static func passes(_ look: Look, from a: Double, to b: Double, t: Double = 0, in ctx: GraphicsContext) {
        guard !look.makeup.isEmpty || !look.nails.isEmpty else { return }
        func hit(_ z: Double) -> Bool { a < z && z <= b }
        if hit(skinZ) {
            skin(look, in: ctx)
            dollNails(look, hands: [0, 1], in: ctx)
        }
        if hit(lipZ) { lips(look, in: ctx) }
        if hit(glitterZ) { glitter(look.makeup, t: t, in: ctx) }
        if hit(heldHandZ), look.picks["hold"] != nil { dollNails(look, hands: [1], in: ctx) }
    }

    /// Draws `layers` with the makeup and nail passes in between (what DollPainter does).
    static func interleave<T>(_ layers: [T], z: (T) -> Int, look: Look, t: Double = 0, in ctx: GraphicsContext, draw: (T) -> Void) {
        var prev = -Double.infinity
        for l in layers {
            let zz = Double(z(l))
            passes(look, from: prev, to: zz, t: t, in: ctx)
            prev = zz
            draw(l)
        }
        passes(look, from: prev, to: .infinity, t: t, in: ctx)
    }

    private static var faceClips: [String: Path] = [:]

    /// The skin of her face (head and ears), so makeup never lands on hair or the background.
    static func faceClip(_ look: Look) -> Path {
        let id = look.picks["face"] ?? "face_round"
        if let p = faceClips[id] { return p }
        var p = Path()
        for L in DressUpArt.shared.items[id]?.layers ?? [] {
            for s in L.shapes where s.fill != nil { p.addPath(s.path) }
        }
        if p.isEmpty { p = Path(ellipseIn: CGRect(x: 158, y: 150, width: 284, height: 274)) }
        faceClips[id] = p
        return p
    }

    static func smooth(_ pts: [CGPoint]) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: first)
        if pts.count == 1 { p.addLine(to: CGPoint(x: first.x + 0.5, y: first.y + 0.3)); return p }
        for i in 1..<pts.count {
            if i == pts.count - 1 { p.addLine(to: pts[i]); break }
            let m = CGPoint(x: (pts[i].x + pts[i + 1].x) / 2, y: (pts[i].y + pts[i + 1].y) / 2)
            p.addQuadCurve(to: m, control: pts[i])
        }
        return p
    }

    static func style(_ tool: String) -> (width: CGFloat, opacity: Double, blur: CGFloat) {
        switch tool {
        case "blush": return (34, 0.26, 9)
        case "shadow": return (20, 0.5, 3.5)
        default: return (11, 0.88, 1.0)
        }
    }

    /// Blush and eyeshadow: soft, building up stroke over stroke.
    static func skin(_ look: Look, in ctx: GraphicsContext) {
        let strokes = look.makeup.filter { $0.tool == "blush" || $0.tool == "shadow" }
        guard !strokes.isEmpty else { return }
        var g = ctx
        g.clip(to: faceClip(look))
        for tool in ["blush", "shadow"] {
            let these = strokes.filter { $0.tool == tool }
            guard !these.isEmpty else { continue }
            let st = style(tool)
            g.drawLayer { l in
                l.addFilter(.blur(radius: st.blur))
                for s in these {
                    l.stroke(smooth(s.points), with: .color(RGB(hex: s.color).color.opacity(st.opacity)),
                             style: StrokeStyle(lineWidth: st.width, lineCap: .round, lineJoin: .round))
                }
            }
            if tool == "shadow" {
                // a little shimmer in the shadow
                g.drawLayer { l in
                    l.addFilter(.blur(radius: 2))
                    for s in these {
                        l.stroke(smooth(s.points), with: .color(.white.opacity(0.12)),
                                 style: StrokeStyle(lineWidth: st.width * 0.3, lineCap: .round, lineJoin: .round))
                    }
                }
            }
        }
    }

    // Lip coordinates in saves remain centered at 388. Use the same exact
    // translation when drawing, adding points and wiping; never infer a
    // stroke's age from its position or change any stored points in place.
    static let lipOffset: CGFloat = 388 - lipsCenter.y
    static func lipLine(_ stroke: BeautyStroke) -> Path {
        smooth(stroke.points).applying(CGAffineTransform(translationX: 0, y: -lipOffset))
    }

    static func lips(_ look: Look, in ctx: GraphicsContext) {
        let strokes = look.makeup.filter { $0.tool == "lip" }
        guard !strokes.isEmpty else { return }
        var g = ctx
        g.clip(to: faceClip(look))
        g.clip(to: lipsPath)
        for stroke in strokes {
            g.stroke(lipLine(stroke), with: .color(RGB(hex: stroke.color).color.opacity(0.9)),
                     style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
        }
    }

    /// Glitter flecks, each its own little shape and color, twinkling over time.
    static func glitter(_ strokes: [BeautyStroke], t: Double, in ctx: GraphicsContext) {
        var n = 0
        for s in strokes where s.tool == "glitter" {
            for p in s.points {
                n += 1
                fleck(at: p, index: n, color: s.color, t: t, scale: 1, in: ctx)
            }
        }
    }

    static func fleck(at p: CGPoint, index n: Int, color: String, t: Double, scale: CGFloat, in ctx: GraphicsContext) {
        let h = hash(n)
        let size = (1.6 + 1.8 * CGFloat(h & 0xFF) / 255) * scale
        let base = BeautyColors.rgb(color, n)
        let c = base.mix(Shades.white, Double((h >> 8) & 0x3F) / 255)
        let tw = t > 0 ? 0.55 + 0.45 * sin(t * (2.5 + Double((h >> 14) & 7)) + Double(n)) : 1
        var g = ctx
        g.opacity = tw
        let kind = (h >> 4) % 3
        if kind == 0 {
            g.fill(Path(ellipseIn: CGRect(x: p.x - size / 2, y: p.y - size / 2, width: size, height: size)), with: .color(c.color))
        } else {
            let r = size * (kind == 1 ? 0.9 : 0.6)
            var star = Path()
            for k in 0..<8 {
                let a = Double(k) * .pi / 4 + Double(h & 3)
                let rr = k % 2 == 0 ? r : r * 0.35
                let q = CGPoint(x: p.x + CGFloat(cos(a)) * rr, y: p.y + CGFloat(sin(a)) * rr)
                if k == 0 { star.move(to: q) } else { star.addLine(to: q) }
            }
            star.closeSubpath()
            g.fill(star, with: .color(c.color))
        }
        if tw > 0.85 {
            g.fill(Path(ellipseIn: CGRect(x: p.x - size * 0.2, y: p.y - size * 0.2, width: size * 0.4, height: size * 0.4)),
                   with: .color(.white))
        }
    }

    static func hash(_ n: Int) -> Int {
        var x = UInt32(truncatingIfNeeded: n &* 2654435761)
        x ^= x >> 15; x = x &* 2246822519; x ^= x >> 13
        return Int(x & 0x7FFFFFFF)
    }

    /// Flat-doll version of interleave: makeup strokes were painted on the
    /// old face, so skin/lip/glitter passes draw under the old->flat face
    /// transform and nails land on the flat hands.
    static func interleaveFlat<T>(_ layers: [T], z: (T) -> Int, look: Look, t: Double = 0,
                                  in ctx: GraphicsContext, draw: (T) -> Void) {
        var prev = -Double.infinity
        for l in layers {
            let zz = Double(z(l))
            passesFlat(look, from: prev, to: zz, t: t, in: ctx)
            prev = zz
            draw(l)
        }
        passesFlat(look, from: prev, to: .infinity, t: t, in: ctx)
    }

    static func passesFlat(_ look: Look, from a: Double, to b: Double, t: Double = 0,
                           in ctx: GraphicsContext) {
        guard !look.makeup.isEmpty || !look.nails.isEmpty else { return }
        func hit(_ z: Double) -> Bool { a < z && z <= b }
        // The flat head sits in front of the neckline at z36. Hand and
        // nail coordinates, unlike makeup, stay in the original body rig.
        let flatSkinZ = 36.5
        if !look.makeup.isEmpty && (hit(flatSkinZ) || hit(lipZ) || hit(glitterZ)) {
            var g = ctx
            g.concatenate(DressUpFace.head)
            let face = look.picks["face"] ?? "face_round"
            if let art = DressUpFlatArt.shared,
               let i = art.manifest.items[face]?.parts.firstIndex(where: { $0.tintRole == "complexion" }),
               let contour = art.paths(item: face)[safe: i] {
                g.clip(to: contour)
            }
            if hit(flatSkinZ) { flatCosmetics(look, tools: ["blush", "shadow"], in: g) }
            if hit(lipZ) { flatCosmetics(look, tools: ["lip"], in: g) }
            if hit(glitterZ) {
                g.concatenate(DressUpFlat.faceTransform)
                glitter(look.makeup, t: t, in: g)
            }
        }
        if hit(skinZ) {
            dollNails(look, hands: [0, 1], centers: DressUpFlat.flatHands, scale: 1.7, in: ctx)
        }
        if hit(heldHandZ), look.picks["hold"] != nil {
            dollNails(look, hands: [1], centers: DressUpFlat.flatHands, scale: 1.7, in: ctx)
        }
    }

    /// Preserve every saved path and hue, but transform the points before
    /// stroking so the wide, short face mapping cannot flatten round dabs
    /// into horizontal streaks. No airbrush blur or glossy lip highlight.
    private static func flatCosmetics(_ look: Look, tools: [String], in ctx: GraphicsContext) {
        for tool in tools {
            let strokes = look.makeup.filter { $0.tool == tool && $0.hasPoints }
            guard !strokes.isEmpty else { continue }
            var g = ctx
            if tool == "lip" { g.clip(to: lipsPath.applying(DressUpFlat.faceTransform)) }
            let width: CGFloat = tool == "blush" ? 34 : (tool == "shadow" ? 16 : 11)
            g.opacity *= tool == "blush" ? 0.32 : (tool == "shadow" ? 0.38 : 0.85)
            g.drawLayer { paint in
                for stroke in strokes {
                    let line = (tool == "lip" ? lipLine(stroke) : smooth(stroke.points))
                        .applying(DressUpFlat.faceTransform)
                    paint.stroke(line, with: .color(RGB(hex: stroke.color).color),
                                 style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }

    /// Four tiny painted fingertips at the bottom of each little doll hand.
    static func dollNails(_ look: Look, hands which: [Int], centers: [CGPoint]? = nil,
                          scale: CGFloat = 1, in ctx: GraphicsContext) {
        guard look.nails.contains(where: \.painted) else { return }
        for h in which {
            let c = (centers ?? hands)[h]
            let side: CGFloat = h == 0 ? 1 : -1
            for (k, ang) in [62.0, 84.0, 106.0, 128.0].enumerated() {
                guard let nail = look.nails[safe: k + 1], nail.hasArt else { continue }
                let a = (side > 0 ? ang : 180 - ang) * .pi / 180
                let p = CGPoint(x: c.x + CGFloat(cos(a)) * 13.5 * scale,
                                y: c.y + CGFloat(sin(a)) * 13.5 * scale)
                var g = ctx
                g.translateBy(x: p.x, y: p.y)
                if scale != 1 { g.scaleBy(x: scale, y: scale) }
                g.rotate(by: .radians(a + .pi / 2))
                if nail.painted, let hex = nail.color {
                    let col = RGB(hex: hex)
                    let r = CGRect(x: -2.6, y: -3.4, width: 5.2, height: 6.8)
                    g.fill(Path(ellipseIn: r), with: .color(col.color))
                    g.stroke(Path(ellipseIn: r), with: .color(Shades.outline(col).color.opacity(0.6)), lineWidth: 0.8)
                    g.fill(Path(ellipseIn: CGRect(x: -1.4, y: -2.4, width: 1.3, height: 2.6)), with: .color(.white.opacity(0.7)))
                }
                if nail.glitter || !nail.gems.isEmpty {
                    g.fill(Path(ellipseIn: CGRect(x: 0.4, y: 0.6, width: 1.4, height: 1.4)), with: .color(.white))
                }
            }
        }
    }
}

// MARK: - The close-up hand (nail studio)

/// A big hand, back up, fingers spread: in its own 600x760 space. The studio
/// shows the 520x650 window at (40, 70) (`BeautyWorld.handBox`), so the wrist
/// runs off the bottom of the towel. One cubic silhouette with a natural
/// thumb; the nails are small and rounded, inset from every fingertip, so
/// polish (clipped to the nail) never reaches the skin. Saved nail
/// coordinates are unchanged: u -1...1 across, v 0 at the cuticle, 1 at the tip.
enum CloseHand {
    static let size = CGSize(width: 600, height: 760)

    struct Finger { let base: CGPoint; let tip: CGPoint; let width: CGFloat }

    /// Centre, width, length and rotation of each nail bed, thumb first.
    struct NailSpec { let center: CGPoint; let width: CGFloat; let length: CGFloat; let degrees: Double }
    static let nailSpecs = [
        NailSpec(center: CGPoint(x: 94, y: 330), width: 38, length: 33, degrees: -37),
        NailSpec(center: CGPoint(x: 204, y: 182), width: 40, length: 35, degrees: -6),
        NailSpec(center: CGPoint(x: 308, y: 144), width: 41, length: 36, degrees: 0),
        NailSpec(center: CGPoint(x: 406, y: 176), width: 39, length: 34, degrees: 5),
        NailSpec(center: CGPoint(x: 491, y: 247), width: 33, length: 29, degrees: 13),
    ]

    /// Cuticle centre, tip centre and nail width for each finger.
    static let fingers: [Finger] = nailSpecs.map { s in
        let a = CGFloat(s.degrees * .pi / 180)
        let dir = CGPoint(x: sin(a), y: -cos(a))
        return Finger(base: CGPoint(x: s.center.x - dir.x * s.length / 2,
                                    y: s.center.y - dir.y * s.length / 2),
                      tip: CGPoint(x: s.center.x + dir.x * s.length / 2,
                                   y: s.center.y + dir.y * s.length / 2),
                      width: s.width)
    }

    /// Maps nail coordinates (u -1...1 across, v 0...1 cuticle to tip) into hand space.
    static func nailTransform(_ i: Int) -> CGAffineTransform {
        let s = nailSpecs[i]
        let a = CGFloat(s.degrees * .pi / 180)
        // (u, v) -> centre + rotated (u * width / 2, (1 - 2v) * length / 2)
        return CGAffineTransform(a: s.width * cos(a) / 2, b: s.width * sin(a) / 2,
                                 c: s.length * sin(a), d: -s.length * cos(a),
                                 tx: s.center.x - s.length * sin(a) / 2,
                                 ty: s.center.y + s.length * cos(a) / 2)
    }

    /// The nail outline in nail coordinates: a short, broad, rounded bed.
    static let nailShape: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 1))
        p.addCurve(to: CGPoint(x: 1, y: 0.585), control1: CGPoint(x: 0.76, y: 1), control2: CGPoint(x: 1, y: 0.93))
        p.addCurve(to: CGPoint(x: 0, y: 0), control1: CGPoint(x: 1, y: 0.19), control2: CGPoint(x: 0.69, y: 0))
        p.addCurve(to: CGPoint(x: -1, y: 0.585), control1: CGPoint(x: -0.69, y: 0), control2: CGPoint(x: -1, y: 0.19))
        p.addCurve(to: CGPoint(x: 0, y: 1), control1: CGPoint(x: -1, y: 0.93), control2: CGPoint(x: -0.76, y: 1))
        p.closeSubpath()
        return p
    }()

    static func nailPath(_ i: Int) -> Path { nailShape.applying(nailTransform(i)) }

    /// Hand space -> nail coordinates.
    static func toNail(_ i: Int, _ p: CGPoint) -> (u: Double, v: Double) {
        let q = p.applying(nailTransform(i).inverted())
        return (Double(q.x), Double(q.y))
    }

    static func fromNail(_ i: Int, u: Double, v: Double) -> CGPoint {
        CGPoint(x: u, y: v).applying(nailTransform(i))
    }

    /// The nail under `p`, with `slack` (in nail units) around it. The small
    /// beds need generous slack to stay easy to touch; when the slack of two
    /// nails overlaps, the nearer bed wins.
    static func nail(at p: CGPoint, slack: Double = 0.15) -> Int? {
        var best: (dist: CGFloat, i: Int)?
        for i in nailSpecs.indices {
            let (u, v) = toNail(i, p)
            guard abs(u) <= 1 + slack, v >= -slack, v <= 1 + slack else { continue }
            let c = nailSpecs[i].center
            let dist = hypot(p.x - c.x, p.y - c.y)
            if best == nil || dist < best!.dist { best = (dist, i) }
        }
        return best?.i
    }

    /// The one-piece hand silhouette: wrist, outer thumb, web, index through
    /// little finger, heel of palm.
    static func contourPath() -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 210, y: 760))
        p.addCurve(to: CGPoint(x: 190, y: 540), control1: CGPoint(x: 213, y: 648), control2: CGPoint(x: 224, y: 587))
        p.addCurve(to: CGPoint(x: 120, y: 448), control1: CGPoint(x: 172, y: 515), control2: CGPoint(x: 141, y: 494))
        p.addCurve(to: CGPoint(x: 64, y: 351), control1: CGPoint(x: 104, y: 413), control2: CGPoint(x: 89, y: 385))
        p.addCurve(to: CGPoint(x: 70, y: 294), control1: CGPoint(x: 47, y: 328), control2: CGPoint(x: 52, y: 306))
        p.addCurve(to: CGPoint(x: 124, y: 308), control1: CGPoint(x: 89, y: 281), control2: CGPoint(x: 108, y: 288))
        p.addCurve(to: CGPoint(x: 163, y: 366), control1: CGPoint(x: 142, y: 330), control2: CGPoint(x: 148, y: 349))
        p.addCurve(to: CGPoint(x: 187, y: 353), control1: CGPoint(x: 177, y: 382), control2: CGPoint(x: 190, y: 375))
        p.addCurve(to: CGPoint(x: 163, y: 191), control1: CGPoint(x: 181, y: 303), control2: CGPoint(x: 166, y: 239))
        p.addCurve(to: CGPoint(x: 201, y: 142), control1: CGPoint(x: 163, y: 163), control2: CGPoint(x: 177, y: 144))
        p.addCurve(to: CGPoint(x: 244, y: 185), control1: CGPoint(x: 226, y: 140), control2: CGPoint(x: 241, y: 158))
        p.addCurve(to: CGPoint(x: 255, y: 289), control1: CGPoint(x: 248, y: 221), control2: CGPoint(x: 250, y: 253))
        p.addCurve(to: CGPoint(x: 266, y: 288), control1: CGPoint(x: 257, y: 302), control2: CGPoint(x: 266, y: 301))
        p.addCurve(to: CGPoint(x: 266, y: 150), control1: CGPoint(x: 267, y: 244), control2: CGPoint(x: 264, y: 191))
        p.addCurve(to: CGPoint(x: 308, y: 103), control1: CGPoint(x: 268, y: 121), control2: CGPoint(x: 283, y: 103))
        p.addCurve(to: CGPoint(x: 349, y: 151), control1: CGPoint(x: 334, y: 103), control2: CGPoint(x: 349, y: 123))
        p.addCurve(to: CGPoint(x: 348, y: 286), control1: CGPoint(x: 349, y: 201), control2: CGPoint(x: 347, y: 241))
        p.addCurve(to: CGPoint(x: 359, y: 286), control1: CGPoint(x: 348, y: 298), control2: CGPoint(x: 357, y: 300))
        p.addCurve(to: CGPoint(x: 368, y: 179), control1: CGPoint(x: 363, y: 248), control2: CGPoint(x: 365, y: 217))
        p.addCurve(to: CGPoint(x: 410, y: 136), control1: CGPoint(x: 370, y: 153), control2: CGPoint(x: 386, y: 134))
        p.addCurve(to: CGPoint(x: 445, y: 187), control1: CGPoint(x: 435, y: 138), control2: CGPoint(x: 447, y: 158))
        p.addCurve(to: CGPoint(x: 435, y: 309), control1: CGPoint(x: 442, y: 231), control2: CGPoint(x: 436, y: 266))
        p.addCurve(to: CGPoint(x: 448, y: 315), control1: CGPoint(x: 434, y: 343), control2: CGPoint(x: 443, y: 345))
        p.addCurve(to: CGPoint(x: 459, y: 246), control1: CGPoint(x: 452, y: 291), control2: CGPoint(x: 454, y: 271))
        p.addCurve(to: CGPoint(x: 498, y: 212), control1: CGPoint(x: 464, y: 221), control2: CGPoint(x: 479, y: 208))
        p.addCurve(to: CGPoint(x: 522, y: 260), control1: CGPoint(x: 519, y: 216), control2: CGPoint(x: 527, y: 234))
        p.addCurve(to: CGPoint(x: 494, y: 398), control1: CGPoint(x: 514, y: 304), control2: CGPoint(x: 500, y: 348))
        p.addCurve(to: CGPoint(x: 450, y: 522), control1: CGPoint(x: 487, y: 454), control2: CGPoint(x: 473, y: 488))
        p.addCurve(to: CGPoint(x: 427, y: 760), control1: CGPoint(x: 417, y: 571), control2: CGPoint(x: 423, y: 621))
        p.closeSubpath()
        return p
    }

    /// Warm shade planes: one along the little finger and wrist, small
    /// tapered returns under the finger pads, and the thumb's underside.
    static func planePaths() -> [Path] {
        [
            {
            var p = Path()
            p.move(to: CGPoint(x: 406, y: 762))
            p.addCurve(to: CGPoint(x: 430, y: 514), control1: CGPoint(x: 402, y: 605), control2: CGPoint(x: 394, y: 567))
            p.addCurve(to: CGPoint(x: 476, y: 382), control1: CGPoint(x: 461, y: 469), control2: CGPoint(x: 469, y: 432))
            p.addCurve(to: CGPoint(x: 500, y: 209), control1: CGPoint(x: 484, y: 321), control2: CGPoint(x: 530, y: 238))
            p.addCurve(to: CGPoint(x: 543, y: 760), control1: CGPoint(x: 560, y: 196), control2: CGPoint(x: 552, y: 484))
            p.closeSubpath()
            return p
            }(),
            {
            var p = Path()
            p.move(to: CGPoint(x: 222, y: 146))
            p.addCurve(to: CGPoint(x: 264, y: 299), control1: CGPoint(x: 245, y: 175), control2: CGPoint(x: 226, y: 270))
            p.addCurve(to: CGPoint(x: 222, y: 146), control1: CGPoint(x: 256, y: 258), control2: CGPoint(x: 252, y: 159))
            p.closeSubpath()
            return p
            }(),
            {
            var p = Path()
            p.move(to: CGPoint(x: 329, y: 107))
            p.addCurve(to: CGPoint(x: 355, y: 298), control1: CGPoint(x: 351, y: 142), control2: CGPoint(x: 316, y: 266))
            p.addCurve(to: CGPoint(x: 329, y: 107), control1: CGPoint(x: 361, y: 241), control2: CGPoint(x: 363, y: 115))
            p.closeSubpath()
            return p
            }(),
            {
            var p = Path()
            p.move(to: CGPoint(x: 430, y: 141))
            p.addCurve(to: CGPoint(x: 442, y: 337), control1: CGPoint(x: 450, y: 175), control2: CGPoint(x: 393, y: 301))
            p.addCurve(to: CGPoint(x: 430, y: 141), control1: CGPoint(x: 448, y: 268), control2: CGPoint(x: 462, y: 155))
            p.closeSubpath()
            return p
            }(),
            {
            var p = Path()
            p.move(to: CGPoint(x: 57, y: 314))
            p.addCurve(to: CGPoint(x: 123, y: 426), control1: CGPoint(x: 58, y: 345), control2: CGPoint(x: 96, y: 368))
            p.addCurve(to: CGPoint(x: 181, y: 530), control1: CGPoint(x: 150, y: 483), control2: CGPoint(x: 154, y: 492))
            p.addCurve(to: CGPoint(x: 57, y: 314), control1: CGPoint(x: 97, y: 495), control2: CGPoint(x: 27, y: 348))
            p.closeSubpath()
            return p
            }()
        ]
    }

    /// Whether `p` is on her skin (for spills and gems that miss a nail).
    static func onSkin(_ p: CGPoint) -> Bool { contourPath().contains(p) }

    static func shade(_ skin: RGB) -> RGB { skin.mul(0.92, 0.87, 0.80) }
    static func edge(_ skin: RGB) -> RGB { shade(skin).mix(RGB(hex: "#5B534C"), 0.53) }
    static func bare(_ skin: RGB) -> RGB { skin.mix(RGB(1, 209.0 / 255, 219.0 / 255), 0.55) }
    static func nailEdge(_ skin: RGB) -> RGB { edge(skin).mix(RGB(178.0 / 255, 96.0 / 255, 122.0 / 255), 0.3) }

    /// `strokeScale` thickens the outlines when the hand is drawn small
    /// (the activity-menu card), where hand-space widths would vanish.
    static func drawHand(skin: RGB, strokeScale: CGFloat = 1, in ctx: GraphicsContext) {
        let contour = contourPath()
        ctx.fill(contour, with: .color(skin.color))
        var g = ctx
        g.clip(to: contour)
        for plane in planePaths() { g.fill(plane, with: .color(shade(skin).color)) }
        ctx.stroke(contour, with: .color(edge(skin).color),
                   style: StrokeStyle(lineWidth: 3.5 * strokeScale, lineJoin: .round))
        // bare nails, inset on every fingertip
        for i in nailSpecs.indices {
            let p = nailPath(i)
            ctx.fill(p, with: .color(bare(skin).color))
            ctx.stroke(p, with: .color(nailEdge(skin).color), lineWidth: 2 * strokeScale)
        }
    }

    /// One finished or wet nail: its polish cells, gloss, glitter and gems.
    static func drawPolish(_ i: Int, cells: [Double], colors: [RGB], coats: Int, glitter: Bool, wet: Double,
                           gems: [NailGem], t: Double, skin: RGB = RGB(1, 0.86, 0.8), in ctx: GraphicsContext) {
        let path = nailPath(i)
        let tr = nailTransform(i)
        let f = fingers[i]
        let cellR = f.width * 0.15
        var g = ctx
        g.clip(to: path)
        let hasPaint = cells.contains { $0 > 0.05 }
        if hasPaint {
            g.drawLayer { l in
                l.addFilter(.blur(radius: f.width * 0.035))
                for k in cells.indices where cells[k] > 0.05 {
                    let (u, v) = NailGrid.center(k)
                    let c = CGPoint(x: u, y: v).applying(tr)
                    let amount = min(1, cells[k])
                    let op = (coats >= 2 ? 0.98 : 0.82) * min(1, 0.35 + amount)
                    let r = cellR * CGFloat(0.85 + 0.35 * amount)
                    l.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(colors[k].color.opacity(op)))
                }
            }
            if wet > 0.02 {
                // fresh polish looks thick and wet at the edges
                g.stroke(path, with: .color(.white.opacity(0.25 * wet)), lineWidth: 4)
            }
        }
        if glitter {
            for k in cells.indices where NailGrid.inside[k] && (hasPaint ? cells[k] > 0.15 : true) {
                if !hasPaint && k % 2 != 0 { continue }
                for j in 0..<2 {
                    let h = BeautyPainter.hash(i * 1000 + k * 7 + j)
                    let (u, v) = NailGrid.center(k)
                    let jit = CGPoint(x: u + Double(h & 0xFF) / 255 * 0.2 - 0.1, y: v + Double((h >> 8) & 0xFF) / 255 * 0.07 - 0.035)
                    BeautyPainter.fleck(at: jit.applying(tr), index: h, color: j == 0 ? "#FFFFFF" : "rainbow", t: t, scale: 1.6, in: g)
                }
            }
        }
        // the bed outline over the coat, so polish always reads as contained
        ctx.stroke(path, with: .color(nailEdge(skin).color), lineWidth: 2)
        for gem in gems {
            let p = CGPoint(x: Double(gem.u), y: Double(gem.v)).applying(tr)
            drawGem(gem.kind, color: RGB(hex: gem.color), at: p, size: f.width * 0.3, turn: Double(gem.turn), t: t, in: ctx)
        }
    }

    /// A rhinestone, pearl or tiny sticker.
    static func drawGem(_ kind: String, color: RGB, at p: CGPoint, size s: CGFloat, turn: Double, t: Double, in ctx: GraphicsContext) {
        var g = ctx
        g.translateBy(x: p.x, y: p.y)
        g.rotate(by: .degrees(turn))
        let r = s / 2
        if kind.hasPrefix("s_") {
            let img = g.resolve(Image(systemName: String(kind.dropFirst(2))))
            var shadow = g
            shadow.opacity = 0.9
            var w = img
            w.shading = .color(.white)
            shadow.draw(w, in: CGRect(x: -r * 1.18, y: -r * 1.18, width: r * 2.36, height: r * 2.36))
            var col = img
            col.shading = .color(color.color)
            g.draw(col, in: CGRect(x: -r, y: -r, width: r * 2, height: r * 2))
            return
        }
        let outline = Shades.outline(color).color
        let shape: Path
        switch kind {
        case "g_heart": shape = heart(r)
        case "g_star": shape = star(r)
        default: shape = Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2))
        }
        g.fill(shape.applying(CGAffineTransform(translationX: 1.5, y: 2.5)), with: .color(Theme.ink.opacity(0.18)))
        if kind == "g_pearl" {
            g.fill(shape, with: .radialGradient(Gradient(colors: [.white, color.mix(Shades.white, 0.5).color, color.mul(0.85, 0.82, 0.88).color]),
                                                center: CGPoint(x: -r * 0.35, y: -r * 0.35), startRadius: 0, endRadius: r * 1.5))
        } else {
            g.fill(shape, with: .linearGradient(Gradient(colors: [color.mix(Shades.white, 0.6).color, color.color, color.mul(0.6, 0.55, 0.7).color]),
                                                startPoint: CGPoint(x: -r, y: -r), endPoint: CGPoint(x: r, y: r)))
            // facets
            var fac = Path()
            for k in 0..<6 {
                let a = Double(k) * .pi / 3
                fac.move(to: .zero)
                fac.addLine(to: CGPoint(x: cos(a) * r * 0.8, y: sin(a) * r * 0.8))
            }
            var fg = g
            fg.clip(to: shape)
            fg.stroke(fac, with: .color(.white.opacity(0.35)), lineWidth: 1)
            fg.fill(Path(ellipseIn: CGRect(x: -r * 0.35, y: -r * 0.35, width: r * 0.7, height: r * 0.7)), with: .color(color.mix(Shades.white, 0.3).color.opacity(0.8)))
        }
        g.stroke(shape, with: .color(outline.opacity(0.7)), lineWidth: 1.2)
        // a glint that flashes now and then
        let flash = 0.5 + 0.5 * sin(t * 2.2 + Double(p.x) * 0.05)
        let gr = r * CGFloat(0.35 + 0.35 * flash)
        var glint = Path()
        glint.move(to: CGPoint(x: -r * 0.35, y: -r * 0.35 - gr)); glint.addLine(to: CGPoint(x: -r * 0.35, y: -r * 0.35 + gr))
        glint.move(to: CGPoint(x: -r * 0.35 - gr, y: -r * 0.35)); glint.addLine(to: CGPoint(x: -r * 0.35 + gr, y: -r * 0.35))
        g.stroke(glint, with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }

    static func heart(_ r: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r * 0.95))
        p.addCurve(to: CGPoint(x: -r, y: -r * 0.2), control1: CGPoint(x: -r * 0.5, y: r * 0.55), control2: CGPoint(x: -r, y: r * 0.25))
        p.addCurve(to: CGPoint(x: 0, y: -r * 0.45), control1: CGPoint(x: -r, y: -r * 0.85), control2: CGPoint(x: -r * 0.2, y: -r * 0.9))
        p.addCurve(to: CGPoint(x: r, y: -r * 0.2), control1: CGPoint(x: r * 0.2, y: -r * 0.9), control2: CGPoint(x: r, y: -r * 0.85))
        p.addCurve(to: CGPoint(x: 0, y: r * 0.95), control1: CGPoint(x: r, y: r * 0.25), control2: CGPoint(x: r * 0.5, y: r * 0.55))
        p.closeSubpath()
        return p
    }

    static func star(_ r: CGFloat) -> Path {
        var p = Path()
        for k in 0..<10 {
            let a = -Double.pi / 2 + Double(k) * .pi / 5
            let rr = k % 2 == 0 ? r : r * 0.45
            let q = CGPoint(x: cos(a) * rr, y: sin(a) * rr)
            if k == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        return p
    }
}
