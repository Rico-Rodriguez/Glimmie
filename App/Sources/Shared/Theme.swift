import SwiftUI

extension Color {
    /// `Color(hex: 0xFF8FC4)`
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// Glimmie's storybook palette: warm uncoated paper, honey timber, sun-baked pastels and a soft
/// story-navy ink (never black). The original token names are kept so every game picks the palette up;
/// `pink` is now terracotta rose, `lilac` periwinkle, `mint` veranda mint and `lemon` buttercup.
/// See docs/art/glimmie-storybook-design.md.
enum Theme {
    // Ink and paper
    static let ink = Color(hex: 0x2E4057)
    static let cocoa = Color(hex: 0x5B534C)
    static let cream = Color(hex: 0xFDF8EE)
    static let oat = Color(hex: 0xF4EBD9)
    /// Soft card edges and strokes (was candy blush).
    static let blush = Color(hex: 0xE6D7BC)
    /// The solid printed-card ledge under buttons, tiles and trays.
    static let ledge = Color(hex: 0xD8C5A3)
    static let timber = Color(hex: 0xC9A47A)
    static let timberShade = Color(hex: 0xA8825A)

    // Sun-baked pastels (base, plus a shade plane for ledges and pressed states)
    static let pink = Color(hex: 0xE2857E)
    static let pinkShade = Color(hex: 0xC2655E)
    static let pinkWash = Color(hex: 0xF9DCD9)
    static let lilac = Color(hex: 0x8E9ED6)
    static let lilacShade = Color(hex: 0x6B7BB5)
    static let lilacWash = Color(hex: 0xE3E8F8)
    static let mint = Color(hex: 0x8EC7BA)
    static let mintShade = Color(hex: 0x66A395)
    static let mintWash = Color(hex: 0xDCF2EC)
    static let sky = Color(hex: 0x74B3E0)
    static let skyShade = Color(hex: 0x4E8EC0)
    static let skyWash = Color(hex: 0xDCEEFB)
    static let lemon = Color(hex: 0xF4CF65)
    static let lemonShade = Color(hex: 0xD9AE3B)
    static let lemonWash = Color(hex: 0xFDF2CC)
    static let peach = Color(hex: 0xF3B397)
    static let peachShade = Color(hex: 0xD78F71)
    static let peachWash = Color(hex: 0xFCE5DA)
    static let eucalyptus = Color(hex: 0x8CB88E)
    static let eucalyptusShade = Color(hex: 0x67946A)
    static let eucalyptusWash = Color(hex: 0xDDF0DE)
    static let apricot = Color(hex: 0xF2A45A)
    static let apricotShade = Color(hex: 0xD6833A)
    static let apricotWash = Color(hex: 0xFCE8D2)
    static let berry = Color(hex: 0xD4829C)
    static let berryShade = Color(hex: 0xB2607A)
    static let berryWash = Color(hex: 0xF6DEE6)
}

extension View {
    /// A crisp printed-card ledge: a solid offset shadow instead of a soft blur.
    func paperLedge(_ color: Color = Theme.ledge, depth: CGFloat = 4) -> some View {
        shadow(color: color, radius: 0, x: 0, y: depth)
    }
}

extension Font {
    /// Fredoka Bold — display headings and chapter titles (docs/art/glimmie-storybook-design.md §4).
    static func storyDisplay(_ size: CGFloat) -> Font { .custom("FredokaLight-Bold", size: size) }
    /// Fredoka SemiBold — tile labels, prices, counters.
    static func storyLabel(_ size: CGFloat) -> Font { .custom("FredokaLight-SemiBold", size: size) }
    /// Fredoka Medium — softer labels where SemiBold is too heavy.
    static func storyMedium(_ size: CGFloat) -> Font { .custom("FredokaLight-Medium", size: size) }
    /// Patrick Hand — handwritten bookplate accents, parent/decorative headers only.
    static func storyAccent(_ size: CGFloat) -> Font { .custom("PatrickHand-Regular", size: size) }
}

/// Lays a screen out at an iPad-sized design height (834 pt) and scales it to fit,
/// so one layout works on every iPad and on iPhones in landscape.
private enum PlayCanvasScale: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

extension EnvironmentValues {
    var playCanvasScale: CGFloat {
        get { self[PlayCanvasScale.self] }
        set { self[PlayCanvasScale.self] = newValue }
    }
}

struct DesignCanvas<Content: View>: View {
    static var designHeight: CGFloat { 834 }
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geo in
            let h = Self.designHeight
            let scale = max(0.1, geo.size.height / h)
            let w = max(1024, geo.size.width / scale)
            let s = min(scale, geo.size.width / w)
            content()
                .environment(\.playCanvasScale, s)
                .frame(width: w, height: h)
                .scaleEffect(s)
                .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

/// The round "back to the drawer" button every game shows in its top-left corner.
struct HomeButton: View {
    var size: CGFloat = 72
    let action: () -> Void
    @Environment(\.playCanvasScale) private var canvasScale
    var body: some View {
        let side = GameChromeLayout.controlSide(size, scale: canvasScale, minimum: 48)
        Button {
            action()
            Sound.shared.play(.whoosh, volume: 0.6)
            Sound.shared.tap()
        } label: {
            ChromeIcon(name: "house.fill", size: side * 0.52)
                .foregroundStyle(Theme.cream)
                .frame(width: side, height: side)
                .background(Circle().fill(Theme.ink))
                .overlay(Circle().stroke(Theme.cream, lineWidth: 4))
                .paperLedge(Theme.pinkShade)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Home")
        .accessibilityAction(named: Text("Toggle game sound")) { Sound.shared.toggleMuted() }
    }
}

/// Buttons shrink a little while pressed.
struct Squish: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .offset(y: configuration.isPressed ? 2 : 0)
            // Press at contact, not one spring later. Only spring on release.
            .animation(configuration.isPressed || reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.78),
                       value: configuration.isPressed)
    }
}

/// A four-point twinkle star.
struct Twinkle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let R = min(r.width, r.height) / 2, k = R * 0.22
        p.move(to: CGPoint(x: c.x, y: c.y - R))
        p.addQuadCurve(to: CGPoint(x: c.x + R, y: c.y), control: CGPoint(x: c.x + k, y: c.y - k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + R), control: CGPoint(x: c.x + k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x - R, y: c.y), control: CGPoint(x: c.x - k, y: c.y + k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - R), control: CGPoint(x: c.x - k, y: c.y - k))
        return p
    }
}

/// A one-shot burst of sparkles. Give it a new `.id` to play it again.
struct SparkleBurst: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var colors: [Color] = [Theme.cream, Theme.lemon, Theme.peach]
    var count = 12
    var radius: CGFloat = 170
    @State private var go = false

    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                let a = Double(i) / Double(count) * 2 * .pi + Double(i % 3) * 0.2
                let r = radius * (0.7 + 0.3 * CGFloat(i % 3) / 2)
                Twinkle()
                    .fill(colors[i % colors.count])
                    .frame(width: CGFloat(18 + (i % 3) * 8), height: CGFloat(18 + (i % 3) * 8))
                    .scaleEffect(go ? 0 : 1.1)
                    .offset(x: go || reduceMotion ? cos(a) * r : 0, y: go || reduceMotion ? sin(a) * r : 0)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            if reduceMotion {
                try? await Task.sleep(nanoseconds: 300_000_000)
                guard !Task.isCancelled else { return }
                go = true
            } else {
                withAnimation(.easeOut(duration: 0.65)) { go = true }
            }
        }
    }
}

/// A round white button with a symbol, for top-bar actions.
struct RoundButton: View {
    let symbol: String
    var tint: Color = Theme.pink
    var size: CGFloat = 72
    let action: () -> Void
    @Environment(\.playCanvasScale) private var canvasScale
    @Environment(\.colorSchemeContrast) private var contrast
    var body: some View {
        let side = GameChromeLayout.controlSide(size, scale: canvasScale)
        Button(action: action) {
            ChromeIcon(name: symbol, size: side * 0.46)
                .accessibilityLabel(GameChromeLayout.spokenAction(symbol))
                .foregroundStyle(Theme.ink)
                .frame(width: side, height: side)
                .background(Circle().fill(Theme.cream))
                .overlay(Circle().strokeBorder(contrast == .increased ? Theme.ink : tint, lineWidth: 3))
                .paperLedge()
        }
        .buttonStyle(Squish())
    }
}
