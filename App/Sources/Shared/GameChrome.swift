import SwiftUI

enum GameChromeLayout {
    static let width: CGFloat = 1024
    static let height: CGFloat = 834
    static let topBarY: CGFloat = 50
    static let homeCenter = CGPoint(x: 54, y: 50)
    static let stickerTarget = CGPoint(x: 132, y: 50)
    static let buttonSize: CGFloat = 64
    static let dockY: CGFloat = 740

    /// Allocate the actual size in the stack; an enlarged hit shape alone
    /// would steal touches from the next control on small landscape devices.
    static func controlSide(_ authored: CGFloat, scale: CGFloat, minimum: CGFloat = 44) -> CGFloat {
        max(authored, ceil(minimum / max(scale, 0.1)))
    }

    static func controlGap(scale: CGFloat) -> CGFloat {
        max(14, ceil(7 / max(scale, 0.1)))
    }

    static func spokenAction(_ symbol: String) -> String {
        switch symbol {
        case "xmark": return "Close"
        case "checkmark", "checkmark.circle.fill": return "Done"
        case "arrow.uturn.backward": return "Undo"
        case "trash.fill": return "Remove"
        case "square.grid.2x2.fill": return "Choose a room"
        case "arrow.left", "chevron.backward": return "Back"
        case "bell.fill": return "Ring bell"
        case "arrow.counterclockwise": return "Start over"
        case "arrow.clockwise": return "Redo"
        case "arrow.triangle.2.circlepath": return "Change"
        case "arrow.left.and.right": return "Flip"
        case "tshirt.fill": return "Choose outfit"
        case "figure.walk": return "Walk"
        case "camera.fill": return "Take picture"
        case "play.fill": return "Play"
        case "die.face.5.fill": return "Shuffle"
        case "hand.thumbsup.fill": return "Keep"
        case "music.note": return "Music"
        case "speaker.slash.fill": return "Unmute"
        default: return AccessColor.words(symbol.replacingOccurrences(of: ".fill", with: ""))
        }
    }
}

/// A flat, drawn chrome glyph in the storybook language: chunky rounded shapes, no gloss, no
/// gradients. The names are also used by the coloring-page import format.
struct ChromeIcon: View {
    let name: String
    var size: CGFloat = 24

    var body: some View {
        glyph
            .frame(width: size, height: size)
            // Preserve the localized VoiceOver semantics of system images for icon-only controls.
            .accessibilityRepresentation { Image(systemName: name) }
    }

    @ViewBuilder private var glyph: some View {
        switch name {
        case "dice.fill", "die.face.5.fill": die
        case "music.note": musicNote
        case "square.grid.2x2.fill": grid
        case "arrow.counterclockwise": resetArrow
        case "arrow.clockwise": resetArrow.scaleEffect(x: -1, y: 1)
        case "camera.fill": camera
        case "arrow.uturn.backward": undoArrow
        case "wind": breeze
        case "paintpalette.fill": palette
        case "drop.fill": drop
        case "shippingbox.fill": parcel
        case "house.fill": house
        case "gift.fill": gift
        case "xmark": xmark
        case "checkmark": checkmark
        case "checkmark.circle.fill": checkmarkCircle
        case "chevron.left", "chevron.backward": chevron([(0.66, 0.16), (0.34, 0.50), (0.66, 0.84)])
        case "chevron.right", "chevron.forward": chevron([(0.34, 0.16), (0.66, 0.50), (0.34, 0.84)])
        case "chevron.up", "chevron.compact.up": chevron([(0.16, 0.66), (0.50, 0.34), (0.84, 0.66)])
        case "chevron.down", "chevron.compact.down": chevron([(0.16, 0.34), (0.50, 0.66), (0.84, 0.34)])
        case "play.fill": play
        case "star.fill": shape { Self.starPath(in: $0) }
        case "star": strokeShape(width: 0.11) { Self.starPath(in: $0) }
        case "sparkle": Twinkle().fill(.foreground).padding(size * 0.05)
        case "sparkles": sparkles
        case "crown.fill": crown
        case "speaker.wave.2.fill": speakerWave
        case "speaker.slash.fill": speakerSlash
        case "book.closed.fill": book
        case "magnifyingglass": magnifyingGlass
        case "tray.and.arrow.down.fill", "square.and.arrow.down.fill": tray
        default:
            if let drawing = ChromeDrawing.named[name] {
                drawing
            } else {
                // An imported coloring category may specify a symbol outside the bundled catalog.
                Image(systemName: name)
                    .font(.system(size: size * 0.92, weight: .bold))
            }
        }
    }

    // MARK: Glyphs (drawn in a unit square, chunky enough to read at 16 pt)

    private var undoArrow: some View {
        strokeShape(width: 0.13) { r in
            var p = Self.poly(r, [(0.36, 0.10), (0.12, 0.33), (0.36, 0.56)], close: false)
            p.move(to: Self.pt(r, 0.13, 0.33))
            p.addLine(to: Self.pt(r, 0.58, 0.33))
            p.addQuadCurve(to: Self.pt(r, 0.86, 0.85), control: Self.pt(r, 0.93, 0.33))
            return p
        }
    }

    private var breeze: some View {
        strokeShape(width: 0.11) { r in
            var p = Path()
            p.move(to: Self.pt(r, 0.09, 0.38))
            p.addLine(to: Self.pt(r, 0.65, 0.38))
            p.addCurve(to: Self.pt(r, 0.58, 0.17), control1: Self.pt(r, 0.97, 0.38), control2: Self.pt(r, 0.78, -0.05))
            p.move(to: Self.pt(r, 0.19, 0.62))
            p.addLine(to: Self.pt(r, 0.74, 0.62))
            p.addCurve(to: Self.pt(r, 0.67, 0.83), control1: Self.pt(r, 1.02, 0.62), control2: Self.pt(r, 0.86, 1.05))
            return p
        }
    }

    private var palette: some View {
        cutoutShape { r in
            var p = Path(ellipseIn: Self.rect(r, 0.04, 0.08, 0.92, 0.84))
            for (x, y) in [(0.20, 0.39), (0.39, 0.22), (0.63, 0.28)] as [(CGFloat, CGFloat)] {
                p.addEllipse(in: Self.rect(r, x, y, 0.15, 0.15))
            }
            p.addEllipse(in: Self.rect(r, 0.53, 0.55, 0.25, 0.21))
            return p
        }
    }

    private var drop: some View {
        shape { r in
            var p = Path()
            p.move(to: Self.pt(r, 0.50, 0.04))
            p.addCurve(to: Self.pt(r, 0.50, 0.95), control1: Self.pt(r, 0.35, 0.27), control2: Self.pt(r, -0.19, 0.94))
            p.addCurve(to: Self.pt(r, 0.50, 0.04), control1: Self.pt(r, 1.19, 0.94), control2: Self.pt(r, 0.65, 0.27))
            return p
        }
    }

    private var parcel: some View {
        cutoutShape { r in
            var p = Path(roundedRect: Self.rect(r, 0.06, 0.14, 0.88, 0.72), cornerRadius: r.width * 0.09)
            p.addRect(Self.rect(r, 0.41, 0.14, 0.18, 0.28))
            p.addRect(Self.rect(r, 0.18, 0.64, 0.27, 0.09))
            return p
        }
    }

    private var die: some View {
        cutoutShape { r in
            var p = Path(roundedRect: Self.rect(r, 0.06, 0.06, 0.88, 0.88), cornerRadius: r.width * 0.18)
            let dots: [(CGFloat, CGFloat)] = [(0.28, 0.28), (0.72, 0.28), (0.50, 0.50), (0.28, 0.72), (0.72, 0.72)]
            for (x, y) in dots {
                p.addEllipse(in: Self.rect(r, x - 0.075, y - 0.075, 0.15, 0.15))
            }
            return p
        }
    }

    private var grid: some View {
        shape { r in
            var p = Path()
            for x: CGFloat in [0.06, 0.55] {
                for y: CGFloat in [0.06, 0.55] {
                    p.addPath(Path(roundedRect: Self.rect(r, x, y, 0.39, 0.39), cornerRadius: r.width * 0.07))
                }
            }
            return p
        }
    }

    private var musicNote: some View {
        shape { r in
            var p = Path(ellipseIn: Self.rect(r, 0.13, 0.60, 0.46, 0.32))
            p.addPath(Self.poly(r, [(0.46, 0.76), (0.46, 0.14), (0.86, 0.06), (0.86, 0.30), (0.59, 0.36), (0.59, 0.76)]))
            return p
        }
    }

    private var camera: some View {
        cutoutShape { r in
            var p = Path(roundedRect: Self.rect(r, 0.04, 0.25, 0.92, 0.57), cornerRadius: r.width * 0.12)
            p.addPath(Self.poly(r, [(0.28, 0.25), (0.36, 0.12), (0.64, 0.12), (0.72, 0.25)]))
            p.addEllipse(in: Self.rect(r, 0.36, 0.39, 0.28, 0.28))
            return p
        }
    }

    private var resetArrow: some View {
        strokeShape(width: 0.12) { r in
            var p = Path()
            p.move(to: Self.pt(r, 0.22, 0.34))
            p.addQuadCurve(to: Self.pt(r, 0.84, 0.48), control: Self.pt(r, 0.70, -0.05))
            p.addQuadCurve(to: Self.pt(r, 0.27, 0.77), control: Self.pt(r, 0.94, 1.04))
            p.addPath(Self.poly(r, [(0.22, 0.12), (0.20, 0.37), (0.46, 0.38)], close: false))
            return p
        }
    }

    private var house: some View {
        cutoutShape { r in
            var p = Self.poly(r, [(0.50, 0.06), (0.94, 0.44), (0.81, 0.44), (0.81, 0.90),
                                  (0.19, 0.90), (0.19, 0.44), (0.06, 0.44)])
            p.addPath(Path(roundedRect: Self.rect(r, 0.42, 0.60, 0.16, 0.30), cornerRadius: r.width * 0.07))
            return p
        }
    }

    private var gift: some View {
        ZStack {
            shape { r in
                var p = Path()
                // Bow: two flat leaf loops meeting at the knot.
                p.move(to: Self.pt(r, 0.50, 0.28))
                p.addQuadCurve(to: Self.pt(r, 0.16, 0.12), control: Self.pt(r, 0.30, 0.00))
                p.addQuadCurve(to: Self.pt(r, 0.50, 0.28), control: Self.pt(r, 0.22, 0.32))
                p.move(to: Self.pt(r, 0.50, 0.28))
                p.addQuadCurve(to: Self.pt(r, 0.84, 0.12), control: Self.pt(r, 0.70, 0.00))
                p.addQuadCurve(to: Self.pt(r, 0.50, 0.28), control: Self.pt(r, 0.78, 0.32))
                p.closeSubpath()
                return p
            }
            shape { r in Path(roundedRect: Self.rect(r, 0.16, 0.42, 0.68, 0.48), cornerRadius: r.width * 0.06) }
            shape { r in Path(roundedRect: Self.rect(r, 0.09, 0.28, 0.82, 0.18), cornerRadius: r.width * 0.06) }
            shadeShape { r in Self.rectPath(r, 0.44, 0.28, 0.12, 0.62) }
            shadeShape { r in Path(ellipseIn: Self.rect(r, 0.43, 0.20, 0.14, 0.14)) }
        }
    }

    private var xmark: some View {
        strokeShape(width: 0.17) { r in
            var p = Path()
            p.move(to: Self.pt(r, 0.24, 0.24))
            p.addLine(to: Self.pt(r, 0.76, 0.76))
            p.move(to: Self.pt(r, 0.76, 0.24))
            p.addLine(to: Self.pt(r, 0.24, 0.76))
            return p
        }
    }

    private var checkmark: some View {
        strokeShape(width: 0.18) { r in
            Self.poly(r, [(0.16, 0.56), (0.42, 0.78), (0.86, 0.24)], close: false)
        }
    }

    private var checkmarkCircle: some View {
        cutoutShape { r in
            var p = Path(ellipseIn: Self.rect(r, 0.05, 0.05, 0.90, 0.90))
            p.addPath(Self.poly(r, [(0.24, 0.48), (0.45, 0.68), (0.76, 0.32),
                                    (0.83, 0.40), (0.45, 0.80), (0.17, 0.56)]))
            return p
        }
    }

    private func chevron(_ points: [(CGFloat, CGFloat)]) -> some View {
        strokeShape(width: 0.19) { r in Self.poly(r, points, close: false) }
    }

    private var play: some View {
        shape { r in
            var p = Path()
            p.move(to: Self.pt(r, 0.32, 0.20))
            p.addLine(to: Self.pt(r, 0.32, 0.74))
            p.addQuadCurve(to: Self.pt(r, 0.45, 0.84), control: Self.pt(r, 0.32, 0.87))
            p.addLine(to: Self.pt(r, 0.77, 0.59))
            p.addQuadCurve(to: Self.pt(r, 0.77, 0.41), control: Self.pt(r, 0.89, 0.50))
            p.addLine(to: Self.pt(r, 0.45, 0.16))
            p.addQuadCurve(to: Self.pt(r, 0.32, 0.20), control: Self.pt(r, 0.32, 0.13))
            p.closeSubpath()
            return p
        }
    }

    private var sparkles: some View {
        ZStack {
            Twinkle().fill(.foreground)
                .frame(width: size * 0.64, height: size * 0.64)
                .offset(x: -size * 0.14, y: -size * 0.14)
            Twinkle().fill(.foreground)
                .frame(width: size * 0.36, height: size * 0.36)
                .offset(x: size * 0.27, y: size * 0.25)
            Circle().fill(.foreground)
                .frame(width: size * 0.10, height: size * 0.10)
                .offset(x: size * 0.31, y: -size * 0.29)
        }
    }

    private var crown: some View {
        ZStack {
            shape { r in
                Self.poly(r, [(0.11, 0.76), (0.06, 0.28), (0.32, 0.50), (0.50, 0.20),
                              (0.68, 0.50), (0.94, 0.28), (0.89, 0.76)])
            }
            shape { r in Path(roundedRect: Self.rect(r, 0.14, 0.82, 0.72, 0.10), cornerRadius: r.width * 0.05) }
        }
    }

    private var speakerWave: some View {
        ZStack {
            shape { r in
                Self.poly(r, [(0.08, 0.40), (0.26, 0.40), (0.50, 0.18),
                              (0.50, 0.82), (0.26, 0.60), (0.08, 0.60)])
            }
            strokeShape(width: 0.11) { r in
                var p = Path()
                for radius in [0.19, 0.33] as [CGFloat] {
                    let center = Self.pt(r, 0.50, 0.50)
                    let start = Angle.degrees(-48)
                    p.move(to: CGPoint(x: center.x + r.width * radius * CGFloat(cos(start.radians)),
                                       y: center.y + r.width * radius * CGFloat(sin(start.radians))))
                    p.addArc(center: center, radius: r.width * radius,
                             startAngle: start, endAngle: .degrees(48), clockwise: false)
                }
                return p
            }
        }
    }

    private var speakerSlash: some View {
        ZStack {
            shape { r in
                Self.poly(r, [(0.08, 0.40), (0.26, 0.40), (0.50, 0.18),
                              (0.50, 0.82), (0.26, 0.60), (0.08, 0.60)])
            }
            strokeShape(width: 0.14) { r in
                Self.poly(r, [(0.60, 0.30), (0.90, 0.72)], close: false)
            }
        }
    }

    private var book: some View {
        ZStack {
            shape { r in Path(roundedRect: Self.rect(r, 0.24, 0.08, 0.58, 0.84), cornerRadius: r.width * 0.09) }
            shadeShape { r in Path(roundedRect: Self.rect(r, 0.32, 0.14, 0.06, 0.72), cornerRadius: r.width * 0.03) }
            shadeShape { r in Path(roundedRect: Self.rect(r, 0.47, 0.32, 0.24, 0.08), cornerRadius: r.width * 0.04) }
            shadeShape { r in Path(roundedRect: Self.rect(r, 0.47, 0.52, 0.24, 0.08), cornerRadius: r.width * 0.04) }
        }
    }

    private var magnifyingGlass: some View {
        strokeShape(width: 0.15) { r in
            var p = Path(ellipseIn: Self.rect(r, 0.12, 0.12, 0.58, 0.58))
            p.move(to: Self.pt(r, 0.60, 0.60))
            p.addLine(to: Self.pt(r, 0.87, 0.87))
            return p
        }
    }

    private var tray: some View {
        ZStack {
            shape { r in
                Self.poly(r, [(0.43, 0.06), (0.57, 0.06), (0.57, 0.34), (0.72, 0.34),
                              (0.50, 0.56), (0.28, 0.34), (0.43, 0.34)])
            }
            shape { r in Self.poly(r, [(0.06, 0.60), (0.94, 0.60), (0.85, 0.90), (0.15, 0.90)]) }
            shadeShape { r in Path(roundedRect: Self.rect(r, 0.20, 0.68, 0.60, 0.08), cornerRadius: r.width * 0.04) }
        }
    }

    // MARK: Drawing helpers

    private func shape(_ make: @escaping (CGRect) -> Path) -> some View {
        ChromeGlyphPath(make: make).fill(.foreground)
    }

    /// Like `shape`, but subpaths punch holes (even-odd), e.g. the house door.
    private func cutoutShape(_ make: @escaping (CGRect) -> Path) -> some View {
        ChromeGlyphPath(make: make).fill(.foreground, style: FillStyle(eoFill: true))
    }

    /// The darker second plane: a flat shade laid over the foreground colour.
    private func shadeShape(_ make: @escaping (CGRect) -> Path) -> some View {
        ChromeGlyphPath(make: make).fill(Theme.ink.opacity(0.16))
    }

    private func strokeShape(width: CGFloat, _ make: @escaping (CGRect) -> Path) -> some View {
        ChromeGlyphPath(make: make)
            .stroke(.foreground, style: StrokeStyle(lineWidth: size * width, lineCap: .round, lineJoin: .round))
    }

    private static func pt(_ r: CGRect, _ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: r.minX + r.width * x, y: r.minY + r.height * y)
    }

    private static func rect(_ r: CGRect, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: r.minX + r.width * x, y: r.minY + r.height * y, width: r.width * w, height: r.height * h)
    }

    private static func rectPath(_ r: CGRect, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(rect(r, x, y, w, h))
    }

    private static func poly(_ r: CGRect, _ points: [(CGFloat, CGFloat)], close: Bool = true) -> Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: pt(r, first.0, first.1))
        for point in points.dropFirst() {
            p.addLine(to: pt(r, point.0, point.1))
        }
        if close { p.closeSubpath() }
        return p
    }

    private static func starPath(in r: CGRect) -> Path {
        let center = pt(r, 0.50, 0.52)
        let outer = min(r.width, r.height) * 0.47
        let inner = outer * 0.44
        var p = Path()
        for i in 0..<10 {
            let radius = i % 2 == 0 ? outer : inner
            let angle = -Double.pi / 2 + Double(i) * Double.pi / 5
            let point = CGPoint(x: center.x + radius * CGFloat(cos(angle)),
                                y: center.y + radius * CGFloat(sin(angle)))
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        p.closeSubpath()
        return p
    }
}

private struct ChromeGlyphPath: Shape {
    let make: (CGRect) -> Path
    func path(in rect: CGRect) -> Path { make(rect) }
}

enum StorybookArt {
    private static func rgb(_ hex: UInt32) -> (Double, Double, Double) {
        (
            Double((hex >> 16) & 0xFF) / 255,
            Double((hex >> 8) & 0xFF) / 255,
            Double(hex & 0xFF) / 255
        )
    }

    static func color(_ hex: UInt32, alpha: Double = 1) -> Color {
        Color(hex: hex, alpha: alpha)
    }

    /// Derives a darker, sun-baked sRGB outline from `hex` so outlines stay storybook-soft and never black.
    static func outline(for hex: UInt32, factor: Double = 0.66) -> Color {
        let (r, g, b) = rgb(hex)
        let k = max(0, min(1, factor))
        return Color(
            .sRGB,
            red: min(1, max(0.20, r * k + 0.03)),
            green: min(1, max(0.19, g * k * 0.94 + 0.02)),
            blue: min(1, max(0.18, b * k * 0.86 + 0.02)),
            opacity: 1
        )
    }

    static func shade(for hex: UInt32, factor: Double = 0.88) -> Color {
        let (r, g, b) = rgb(hex)
        let k = max(0, min(1, factor))
        return Color(.sRGB, red: r * k, green: g * k * 0.96, blue: b * k * 0.90, opacity: 1)
    }

    static func tint(for hex: UInt32, amount: Double = 0.32) -> Color {
        let (r, g, b) = rgb(hex)
        let a = max(0, min(1, amount))
        return Color(
            .sRGB,
            red: r + (1 - r) * a,
            green: g + (1 - g) * a,
            blue: b + (1 - b) * a,
            opacity: 1
        )
    }

    static func fillAndStroke(
        _ g: GraphicsContext,
        _ path: Path,
        fill: Color,
        stroke: Color,
        width: CGFloat = 3
    ) {
        g.fill(path, with: .color(fill))
        g.stroke(path, with: .color(stroke), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    static func shape(_ g: GraphicsContext, _ path: Path, hex: UInt32, width: CGFloat = 3) {
        fillAndStroke(g, path, fill: color(hex), stroke: outline(for: hex), width: width)
    }

    static func highlight(_ g: GraphicsContext, in rect: CGRect, opacity: Double = 0.45) {
        g.fill(Path(ellipseIn: rect), with: .color(Theme.cream.opacity(opacity)))
    }

    static func sparkle(
        _ g: GraphicsContext,
        at center: CGPoint,
        radius: CGFloat,
        color: Color = Theme.lemon,
        opacity: Double = 1
    ) {
        var p = Path()
        let k = radius * 0.22
        p.move(to: CGPoint(x: center.x, y: center.y - radius))
        p.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: CGPoint(x: center.x + k, y: center.y - k))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: CGPoint(x: center.x + k, y: center.y + k))
        p.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: CGPoint(x: center.x - k, y: center.y + k))
        p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: CGPoint(x: center.x - k, y: center.y - k))
        p.closeSubpath()
        g.fill(p, with: .color(color.opacity(opacity)))
    }

    static func heart(
        _ g: GraphicsContext,
        at center: CGPoint,
        size: CGFloat,
        color: Color = Theme.pink,
        opacity: Double = 1
    ) {
        let r = size * 0.5
        let cx = center.x, cy = center.y
        var p = Path()
        p.move(to: CGPoint(x: cx, y: cy - r * 0.25))
        p.addCurve(
            to: CGPoint(x: cx + r, y: cy - r * 0.15),
            control1: CGPoint(x: cx + r * 0.35, y: cy - r * 1.05),
            control2: CGPoint(x: cx + r * 1.08, y: cy - r * 0.82)
        )
        p.addCurve(
            to: CGPoint(x: cx, y: cy + r * 0.88),
            control1: CGPoint(x: cx + r * 0.96, y: cy + r * 0.35),
            control2: CGPoint(x: cx + r * 0.35, y: cy + r * 0.65)
        )
        p.addCurve(
            to: CGPoint(x: cx - r, y: cy - r * 0.15),
            control1: CGPoint(x: cx - r * 0.35, y: cy + r * 0.65),
            control2: CGPoint(x: cx - r * 0.96, y: cy + r * 0.35)
        )
        p.addCurve(
            to: CGPoint(x: cx, y: cy - r * 0.25),
            control1: CGPoint(x: cx - r * 1.08, y: cy - r * 0.82),
            control2: CGPoint(x: cx - r * 0.35, y: cy - r * 1.05)
        )
        p.closeSubpath()
        g.fill(p, with: .color(color.opacity(opacity)))
    }

    static func thoughtBubble(
        _ g: GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        tailToward: CGPoint
    ) {
        // Stroke all overlapping puffs at 2x width first, then fill white on top so the outer contour stays crisp with zero inner seams.
        var puffs: [Path] = []
        let count = 6
        let ring = radius * 0.44
        let puffR = radius * 0.54
        for i in 0..<count {
            let a = CGFloat(i) / CGFloat(count) * 2 * .pi - .pi / 6
            let px = center.x + cos(a) * ring * 1.05
            let py = center.y + sin(a) * ring * 0.94
            puffs.append(Path(ellipseIn: CGRect(x: px - puffR, y: py - puffR, width: puffR * 2, height: puffR * 2)))
        }
        let coreR = radius * 0.78
        puffs.append(Path(ellipseIn: CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)))

        let outlineStyle = StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round)
        for p in puffs {
            g.stroke(p, with: .color(Theme.blush), style: outlineStyle)
        }
        for p in puffs {
            g.fill(p, with: .color(Theme.cream))
        }

        let dx = tailToward.x - center.x
        let dy = tailToward.y - center.y
        let dist = hypot(dx, dy)
        let ux: CGFloat = dist > 1 ? dx / dist : 0
        let uy: CGFloat = dist > 1 ? dy / dist : 1

        let r1 = max(6, radius * 0.18)
        let r2 = max(4.5, radius * 0.12)
        let d1 = radius * 1.2
        let d2 = d1 + r1 + r2 + max(4, radius * 0.08)

        let dot1Center = CGPoint(x: center.x + ux * d1, y: center.y + uy * d1)
        let dot2Center = CGPoint(x: center.x + ux * d2, y: center.y + uy * d2)
        let dot1 = Path(ellipseIn: CGRect(x: dot1Center.x - r1, y: dot1Center.y - r1, width: r1 * 2, height: r1 * 2))
        let dot2 = Path(ellipseIn: CGRect(x: dot2Center.x - r2, y: dot2Center.y - r2, width: r2 * 2, height: r2 * 2))
        fillAndStroke(g, dot1, fill: Theme.cream, stroke: Theme.blush, width: 3.5)
        fillAndStroke(g, dot2, fill: Theme.cream, stroke: Theme.blush, width: min(3.5, max(2.5, r2 * 0.6)))
    }
}

struct GameStageMap {
    let scale: CGFloat
    let origin: CGPoint
    let size: CGSize

    init(size: CGSize) {
        self.size = size
        let s = max(0.1, min(size.width / GameChromeLayout.width, size.height / GameChromeLayout.height))
        self.scale = s
        self.origin = CGPoint(
            x: (size.width - GameChromeLayout.width * s) / 2,
            y: (size.height - GameChromeLayout.height * s) / 2
        )
    }

    func screen(_ p: CGPoint) -> CGPoint {
        CGPoint(x: origin.x + p.x * scale, y: origin.y + p.y * scale)
    }

    func design(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (p.x - origin.x) / scale, y: (p.y - origin.y) / scale)
    }
}

struct GameStage<Background: View, Content: View>: View {
    let stageWidth: CGFloat
    let background: () -> Background
    let content: () -> Content

    init(
        stageWidth: CGFloat = GameChromeLayout.width,
        @ViewBuilder background: @escaping () -> Background,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.stageWidth = stageWidth
        self.background = background
        self.content = content
    }

    var body: some View {
        ZStack {
            background().ignoresSafeArea()
            DesignCanvas {
                content()
                    .frame(width: stageWidth, height: GameChromeLayout.height)
            }
        }
        .defersSystemGestures(on: .bottom)
    }
}

struct GameTopBar<Center: View, Trailing: View>: View {
    @Environment(\.playCanvasScale) private var scale
    let gameID: String
    let showStickerBook: Bool
    let showCoins: Bool
    let onExit: () -> Void
    let onStickerBook: (() -> Void)?
    let center: () -> Center
    let trailing: () -> Trailing

    init(
        gameID: String,
        showStickerBook: Bool = false,
        showCoins: Bool = false,
        onExit: @escaping () -> Void,
        onStickerBook: (() -> Void)? = nil,
        @ViewBuilder center: @escaping () -> Center,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.gameID = gameID
        self.showStickerBook = showStickerBook
        self.showCoins = showCoins
        self.onExit = onExit
        self.onStickerBook = onStickerBook
        self.center = center
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: GameChromeLayout.controlGap(scale: scale)) {
            HomeButton(size: GameChromeLayout.buttonSize, action: onExit)
            if showStickerBook, let onStickerBook {
                StickerBookButton(game: gameID, size: GameChromeLayout.buttonSize, action: onStickerBook)
            }
            Spacer()
            center()
            Spacer()
            if showCoins {
                CoinCounter(game: gameID, height: GameChromeLayout.buttonSize)
            }
            trailing()
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

extension GameTopBar where Center == EmptyView, Trailing == EmptyView {
    init(
        gameID: String,
        showStickerBook: Bool = false,
        showCoins: Bool = false,
        onExit: @escaping () -> Void,
        onStickerBook: (() -> Void)? = nil
    ) {
        self.init(
            gameID: gameID,
            showStickerBook: showStickerBook,
            showCoins: showCoins,
            onExit: onExit,
            onStickerBook: onStickerBook,
            center: { EmptyView() },
            trailing: { EmptyView() }
        )
    }
}

extension GameTopBar where Center == EmptyView {
    init(
        gameID: String,
        showStickerBook: Bool = false,
        showCoins: Bool = false,
        onExit: @escaping () -> Void,
        onStickerBook: (() -> Void)? = nil,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) {
        self.init(
            gameID: gameID,
            showStickerBook: showStickerBook,
            showCoins: showCoins,
            onExit: onExit,
            onStickerBook: onStickerBook,
            center: { EmptyView() },
            trailing: trailing
        )
    }
}

extension GameTopBar where Trailing == EmptyView {
    init(
        gameID: String,
        showStickerBook: Bool = false,
        showCoins: Bool = false,
        onExit: @escaping () -> Void,
        onStickerBook: (() -> Void)? = nil,
        @ViewBuilder center: @escaping () -> Center
    ) {
        self.init(
            gameID: gameID,
            showStickerBook: showStickerBook,
            showCoins: showCoins,
            onExit: onExit,
            onStickerBook: onStickerBook,
            center: center,
            trailing: { EmptyView() }
        )
    }
}

struct GameTrayCard<Content: View>: View {
    var cornerRadius: CGFloat = 32
    var paddingH: CGFloat = 14
    var paddingV: CGFloat = 10
    let content: () -> Content

    init(
        cornerRadius: CGFloat = 32,
        paddingH: CGFloat = 14,
        paddingV: CGFloat = 10,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.paddingH = paddingH
        self.paddingV = paddingV
        self.content = content
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content()
            .padding(.horizontal, paddingH)
            .padding(.vertical, paddingV)
            .background(shape.fill(Theme.cream))
            .overlay(shape.strokeBorder(Theme.ink, lineWidth: 3))
            .paperLedge(Theme.timberShade)
    }
}

/// A room-mounted prompt that previews a real object/action, without covering the character.
struct RoomPictureShelf<Picture: View>: View {
    let label: String
    var width: CGFloat = 100
    var height: CGFloat = 82
    var isNext = false
    let action: () -> Void
    let picture: () -> Picture

    init(label: String, width: CGFloat = 100, height: CGFloat = 82, isNext: Bool = false,
         action: @escaping () -> Void, @ViewBuilder picture: @escaping () -> Picture) {
        self.label = label
        self.width = width
        self.height = height
        self.isNext = isNext
        self.action = action
        self.picture = picture
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 19, style: .continuous)
        Button(action: action) {
            picture()
                .frame(width: width, height: height)
                .background(shape.fill(isNext ? Theme.eucalyptusWash : Theme.cream))
                .overlay(shape.strokeBorder(Theme.ink, lineWidth: isNext ? 4 : 2.5))
                .overlay(alignment: .topTrailing) {
                    if isNext {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(Theme.ink, Theme.cream)
                            .padding(3)
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }
                }
                .background(alignment: .bottom) {
                    Capsule().fill(Theme.timberShade)
                        .frame(width: width + 10, height: 10).offset(y: 5)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
        .accessibilityHint(isNext ? "Suggested next action" : "")
    }
}

struct GameDockTile<Icon: View>: View {
    var size: CGFloat = 82
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var selected: Bool = false
    var pulsing: Bool = false
    var tint: Color = Theme.cream
    var cornerRadius: CGFloat = 24
    let icon: () -> Icon

    init(
        size: CGFloat = 82,
        selected: Bool = false,
        pulsing: Bool = false,
        tint: Color = Theme.cream,
        cornerRadius: CGFloat = 24,
        @ViewBuilder icon: @escaping () -> Icon
    ) {
        self.size = size
        self.selected = selected
        self.pulsing = pulsing
        self.tint = tint
        self.cornerRadius = cornerRadius
        self.icon = icon
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !pulsing || reduceMotion)) { tl in
            let width: CGFloat = pulsing && !reduceMotion ? 4 + CGFloat(sin(tl.date.timeIntervalSinceReferenceDate * 4.5)) : 4
            let edge = selected ? Theme.ink : Theme.cocoa
            ZStack {
                shape.fill(isEnabled ? (selected ? Theme.skyWash : tint) : Theme.oat)
                icon()
            }
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay(shape.strokeBorder(isEnabled ? Theme.ink : Theme.cocoa, style: StrokeStyle(lineWidth: 2.5, dash: isEnabled ? [] : [5, 5])))
            .overlay {
                if isEnabled && (selected || pulsing) {
                    shape.strokeBorder(edge, lineWidth: width)
                        .padding(4)
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isEnabled && pulsing && !selected {
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 12, weight: .black))
                        .foregroundStyle(Theme.ink)
                        .padding(7)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .paperLedge(selected && isEnabled ? Theme.skyShade : Theme.ledge)
            .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.65), value: selected)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }
}

struct ReturnDropBadge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let hovered: Bool

    init(hovered: Bool) {
        self.hovered = hovered
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(hovered ? Theme.pink : Theme.apricot)
            ChromeIcon(name: "tray.and.arrow.down.fill", size: 34)
                .foregroundStyle(Theme.cream)
        }
        .frame(width: 72, height: 72)
        .overlay(Circle().stroke(Theme.cream, lineWidth: 4))
        .paperLedge(hovered ? Theme.pinkShade : Theme.apricotShade, depth: 4)
        .scaleEffect(hovered && !reduceMotion ? 1.16 : 1)
        .animation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.65), value: hovered)
    }
}

struct PictorialWishBubble<Content: View>: View {
    var size: CGFloat = 86
    let content: () -> Content
    @State private var bob = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(size: CGFloat = 86, @ViewBuilder content: @escaping () -> Content) {
        self.size = size
        self.content = content
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(Theme.cream)
                content()
                    .padding(size * 0.14)
            }
            .frame(width: size, height: size)
            .overlay(Circle().stroke(Theme.blush, lineWidth: 3.5))
            .paperLedge(depth: 4)

            Circle()
                .fill(Theme.cream)
                .frame(width: size * 0.18, height: size * 0.18)
                .overlay(Circle().stroke(Theme.blush, lineWidth: 2.5))
                .paperLedge(depth: 2)
                .offset(x: -size * 0.08)

            Circle()
                .fill(Theme.cream)
                .frame(width: size * 0.11, height: size * 0.11)
                .overlay(Circle().stroke(Theme.blush, lineWidth: 2))
                .paperLedge(depth: 1.5)
                .offset(x: -size * 0.17)
        }
        .offset(y: reduceMotion ? 0 : (bob ? -4 : 3))
        .task(id: reduceMotion) {
            if reduceMotion { bob = false; return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                bob = true
            }
        }
    }
}

/// Separate Keep and Reset targets. Repeated taps on the first button never delete a creation.
struct ProtectedResetButton: View {
    var symbol: String = "arrow.counterclockwise"
    var confirmSymbol: String = "checkmark"
    var tint: Color = Theme.lilacShade
    var confirmTint: Color = Theme.pinkShade
    var size: CGFloat = GameChromeLayout.buttonSize
    var requiresConfirm: Bool = true
    var accessibilityLabel: String = "Reset"
    let action: () -> Void

    @State private var confirming = false
    @AccessibilityFocusState private var keepFocused: Bool

    var body: some View {
        RoundButton(symbol: symbol, tint: tint, size: size) {
            if requiresConfirm { confirming = true }
            else { action() }
        }
        .accessibilityLabel(accessibilityLabel)
        .popover(isPresented: $confirming, attachmentAnchor: .rect(.bounds)) {
            HStack(spacing: 24) {
                RoundButton(symbol: "arrow.uturn.backward", tint: Theme.eucalyptusShade, size: 74) {
                    confirming = false
                }
                .accessibilityLabel("Keep")
                .accessibilityIdentifier("protectedReset.keep")
                .accessibilityFocused($keepFocused)
                RoundButton(symbol: confirmSymbol == "checkmark" ? symbol : confirmSymbol, tint: confirmTint, size: 74) {
                    confirming = false
                    Sound.shared.snap()
                    action()
                }
                .accessibilityLabel("Confirm " + accessibilityLabel)
                .accessibilityIdentifier("protectedReset.confirm")
                .accessibilityHint("Replaces the current work")
            }
            .padding(24)
            .environment(\.playCanvasScale, 1)
            .accessibilityAction(.escape) { confirming = false }
            .task { await Task.yield(); if !Task.isCancelled { keepFocused = true } }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(accessibilityLabel)
        }
    }
}
