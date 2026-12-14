import SwiftUI

// MARK: - The sticker book
//
// One book for the whole app, opened from the home screen (and from inside a game, at that game's page). Each
// game that has surprises gives its `GameEntry` a list of stickers: rare things she can come across by playing,
// like a pink sunflower or a frog that hops in when it rains. Nothing is locked or bought, nothing is a task:
// she finds a surprise, its sticker pops up and flies into the book, and the book shows the ones still to find
// as soft tinted mystery shapes. Nothing to read.
//
// Saves live in their own folder (`stickers`), so a game never touches another game's saves. A game only calls
// `StickerBook.shared.find(game:id:)`, which is cheap to call again and again.

/// One sticker. `draw` paints it centered in a square of the given side (any size; drawn for 100).
struct Sticker: Identifiable {
    let id: String
    let draw: (GraphicsContext, CGFloat) -> Void
}

enum CollectionSpeech {
    static func name(_ id: String) -> String {
        var key = String(id.split(separator: "/").last ?? "")
        if key.hasPrefix("h_") || key.hasPrefix("p_") { key.removeFirst(2) }
        return key.replacingOccurrences(of: "([a-z0-9])([A-Z])", with: "$1 $2", options: .regularExpression)
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
    }
}

final class StickerBook: ObservableObject {
    static let shared = StickerBook()
    static let folder = "stickers"
    static let buttonBumpDuration = 0.6
    static var landingWindow: Double { StickerToast.flight + buttonBumpDuration + 0.05 }

    struct PageProgress: Equatable {
        let found: Int
        let total: Int
        var isComplete: Bool { total > 0 && found >= total }
    }

    private struct Save: Codable {
        var found: [String]
        var unseen: [String]
    }

    /// "<game id>/<sticker id>" for each sticker she has found.
    @Published private(set) var found: Set<String>
    /// Found but not yet looked at in the book: the book button sparkles while there are any.
    @Published private(set) var unseen: Set<String>
    /// The latest find, for the pop-up that flies into the book.
    @Published private(set) var lastFind: (game: String, id: String, at: Date)?
    @Published private(set) var isToastActive = false
    @Published private(set) var isButtonBumping = false
    /// Screenshots and demos don't keep their finds.
    var demo = false

    private var toastWorkItem: DispatchWorkItem?
    private var bumpWorkItem: DispatchWorkItem?
    private var toastQueue: [(game: String, id: String)] = []

    private init() {
        let s = GameStorage.load(Save.self, game: StickerBook.folder, file: "stickers.json")
        let savedFound = Set(s?.found ?? [])
        let savedUnseen = Set(s?.unseen ?? [])
        found = savedFound.filter { !GameStorage.isRetiredGameRecord($0) }
        unseen = savedUnseen.intersection(savedFound).filter { !GameStorage.isRetiredGameRecord($0) }
        if found != savedFound || unseen != savedUnseen { save() }
    }

    static func key(_ game: String, _ id: String) -> String { "\(game)/\(id)" }

    func has(game: String, id: String) -> Bool { found.contains(StickerBook.key(game, id)) }

    /// She found it. Returns true the first time (when the sticker pops up and flies into the book).
    @discardableResult
    func find(game: String, id: String) -> Bool {
        guard !has(game: game, id: id) else { return false }
        return checkpoint(game: game, ids: [id])
    }

    /// Commit all finds before any toast. A replay must not re-mark viewed stickers.
    @discardableResult
    func checkpoint(game: String, ids: [String]) -> Bool {
        var added = Set<String>()
        let fresh = ids.filter { !has(game: game, id: $0) && added.insert($0).inserted }
        guard !fresh.isEmpty else { return true }
        let keys = fresh.map { Self.key(game, $0) }
        let nextFound = found.union(keys)
        let nextUnseen = unseen.union(keys)
        let snapshot = Save(found: nextFound.sorted(), unseen: nextUnseen.sorted())
        guard demo || GameStorage.save(snapshot, game: Self.folder, file: "stickers.json") else { return false }
        found = nextFound
        unseen = nextUnseen
        for id in fresh {
            if isToastActive { toastQueue.append((game, id)) }
            else { presentFind(game: game, id: id) }
        }
        return true
    }

    private func presentFind(game: String, id: String) {
        let now = Date()
        lastFind = (game, id, now)
        isToastActive = true
        isButtonBumping = true
        scheduleFindSettle(at: now)
        Sound.shared.play(.fanfare, volume: 0.5)
    }

    /// Defers `find(game:id:)` to the next main run-loop turn for callers running inside SwiftUI render passes.
    func findDeferred(game: String, id: String) {
        let k = StickerBook.key(game, id)
        guard !found.contains(k) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.find(game: game, id: id)
        }
    }

    private func scheduleFindSettle(at foundAt: Date) {
        toastWorkItem?.cancel()
        let toastWork = DispatchWorkItem { [weak self] in
            guard let self = self, self.lastFind?.at == foundAt else { return }
            if !self.toastQueue.isEmpty {
                let next = self.toastQueue.removeFirst()
                self.presentFind(game: next.game, id: next.id)
            } else {
                self.isToastActive = false
            }
        }
        toastWorkItem = toastWork
        DispatchQueue.main.asyncAfter(deadline: .now() + StickerToast.flight + 0.05, execute: toastWork)

        bumpWorkItem?.cancel()
        let bumpWork = DispatchWorkItem { [weak self] in
            guard let self = self, self.lastFind?.at == foundAt else { return }
            if !self.isToastActive {
                self.isButtonBumping = false
            }
        }
        bumpWorkItem = bumpWork
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.landingWindow, execute: bumpWork)
    }

    func count(game: String) -> Int { found.filter { $0.hasPrefix(game + "/") }.count }

    func progress(game: String, stickers: [Sticker]) -> PageProgress {
        let foundCount = stickers.filter { has(game: game, id: $0.id) }.count
        return PageProgress(found: foundCount, total: stickers.count)
    }

    func isPageComplete(game: String, stickers: [Sticker]) -> Bool {
        progress(game: game, stickers: stickers).isComplete
    }

    func hasUnseen(game: String? = nil) -> Bool {
        guard let game else { return !unseen.isEmpty }
        return unseen.contains { $0.hasPrefix(game + "/") }
    }

    /// Returns the full sticker keys (`"<game>/<id>"`) currently unseen for `game`.
    func unseenKeys(game: String) -> Set<String> {
        unseen.filter { $0.hasPrefix(game + "/") }
    }

    /// Snapshots unseen sticker keys for `game` before marking that game's stickers as seen.
    @discardableResult
    func consumeUnseen(game: String) -> Set<String> {
        let snapshot = unseenKeys(game: game)
        if !snapshot.isEmpty {
            markSeen(game: game)
        }
        return snapshot
    }

    /// She opened this game's page: its new stickers aren't new anymore.
    func markSeen(game: String) {
        let before = unseen.count
        unseen = unseen.filter { !$0.hasPrefix(game + "/") }
        if unseen.count != before { save() }
    }

    func isToastAnimating(for game: String, at now: Date = Date()) -> Bool {
        guard isToastActive, let f = lastFind, f.game == game else { return false }
        let a = now.timeIntervalSince(f.at)
        return a >= 0 && a < StickerToast.flight
    }

    func isLandingBumpActive(for game: String?, at now: Date = Date()) -> Bool {
        guard isButtonBumping, let f = lastFind, game == nil || f.game == game else { return false }
        let a = now.timeIntervalSince(f.at)
        return a >= 0 && a < Self.landingWindow
    }

    private func save() {
        guard !demo else { return }
        GameStorage.saveAsync(Save(found: found.sorted(), unseen: unseen.sorted()), game: StickerBook.folder, file: "stickers.json")
    }

    /// Which games have stickers, in drawer order.
    static var pages: [GameEntry] { GameRegistry.all.filter { !$0.stickers.isEmpty } }

    static func sticker(game: String, id: String) -> Sticker? {
        GameRegistry.all.first { $0.id == game }?.stickers.first { $0.id == id }
    }

    #if DEBUG
    /// Tests only: an empty sticker book that never saves.
    func resetForTests() {
        toastWorkItem?.cancel()
        toastWorkItem = nil
        bumpWorkItem?.cancel()
        bumpWorkItem = nil
        toastQueue = []
        isToastActive = false
        isButtonBumping = false
        demo = true
        found = []
        unseen = []
        lastFind = nil
    }
    #endif
}

// MARK: - Drawing one sticker

/// A sticker in color with a white die-cut edge, or (not found yet) a softly tinted silhouette of it.
struct StickerArt: View {
    let sticker: Sticker
    let found: Bool
    var tint: Color? = nil

    var body: some View {
        let art = Canvas { ctx, size in
            var g = ctx
            let side = min(size.width, size.height)
            g.translateBy(x: size.width / 2, y: size.height / 2)
            g.scaleBy(x: side / 100, y: side / 100)
            sticker.draw(g, 100)
        }
        if found {
            art
                .shadow(color: .white, radius: 0, x: 2.5, y: 0)
                .shadow(color: .white, radius: 0, x: -2.5, y: 0)
                .shadow(color: .white, radius: 0, x: 0, y: 2.5)
                .shadow(color: .white, radius: 0, x: 0, y: -2.5)
                .paperLedge(depth: 2.5)
        } else {
            let accent = tint ?? Theme.timberShade
            art
                .saturation(0.14)
                .brightness(0.12)
                .opacity(0.42)
                .overlay {
                    accent.opacity(0.24).mask { art }
                }
        }
    }
}

// MARK: - The book's button

/// A round book button. It sparkles while there are new stickers to look at, and bounces when one flies in.
struct StickerBookButton: View {
    @Environment(\.playCanvasScale) private var canvasScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var game: String?
    var size: CGFloat = 72
    let action: () -> Void
    @ObservedObject private var book = StickerBook.shared

    init(game: String? = nil, size: CGFloat = 72, action: @escaping () -> Void) {
        self.game = game
        self.size = size
        self.action = action
    }

    var body: some View {
        let side = max(size, 44 / max(canvasScale, 0.1))
        let fresh = book.hasUnseen(game: game)
        let bumping = book.isLandingBumpActive(for: game)
        let animating = !reduceMotion && (fresh || bumping)
        Button {
            Sound.shared.play(.flip, volume: 0.7)
            Sound.shared.tap()
            action()
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animating)) { tl in
                let now = tl.date
                // a sticker lands in the book about 1.7 s after it is found
                let landed = bumping ? (book.lastFind.map { now.timeIntervalSince($0.at) - StickerToast.flight } ?? -10) : -10
                let bump = CGFloat(landed > 0 && landed < StickerBook.buttonBumpDuration
                                   ? sin(landed / StickerBook.buttonBumpDuration * .pi) * 0.3 : 0)
                let t = now.timeIntervalSinceReferenceDate
                ZStack {
                    Circle().fill(Theme.lilac)
                    ChromeIcon(name: "book.closed.fill", size: size * 0.42)
                        .foregroundStyle(Theme.cream)
                    if fresh {
                        ChromeIcon(name: "sparkle", size: size * 0.3)
                            .foregroundStyle(Theme.lemon)
                            .rotationEffect(.radians(t * 1.5))
                            .scaleEffect(CGFloat(0.8 + 0.25 * sin(t * 5)))
                            .offset(x: size * 0.36, y: -size * 0.36)
                    }
                }
                .frame(width: side, height: side)
                .overlay(Circle().stroke(Theme.cream, lineWidth: 4.5))
                .paperLedge(Theme.lilacShade, depth: 4)
                .scaleEffect(reduceMotion ? 1 : 1 + bump)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Sticker Book")
        .accessibilityValue(fresh ? "New stickers" : "")
    }
}

// MARK: - A new sticker pops up and flies into the book

/// Put over a game (in its 1024 x 834 controls layer). When she finds something, its sticker pops up big in the
/// middle with a burst of stars, then shrinks and flies into the book button at `target`.
struct StickerToast: View {
    let game: String
    let target: CGPoint
    let center: CGPoint
    let arcHeight: CGFloat
    @ObservedObject private var book = StickerBook.shared

    static let flight = 1.7
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(game: String, target: CGPoint, center: CGPoint = CGPoint(x: 512, y: 330), arcHeight: CGFloat = 120) {
        self.game = game
        self.target = target
        self.center = center
        self.arcHeight = arcHeight
    }

    var body: some View {
        let active = book.isToastAnimating(for: game)
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !active)) { tl in
            if active, let f = book.lastFind, f.game == game, let s = StickerBook.sticker(game: f.game, id: f.id) {
                let a = tl.date.timeIntervalSince(f.at)
                if a >= 0 && a < StickerToast.flight {
                    toast(s, reduceMotion ? 1.05 : CGFloat(a))
                }
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder private func toast(_ s: Sticker, _ a: CGFloat) -> some View {
        // pop in (0...0.35), hold and wiggle (...1.05), fly into the book (...1.7)
        let pop = min(1, a / 0.35)
        let popScale = 1 + 0.09 * sin(pop * .pi)
        let fly = max(0, min(1, (a - 1.05) / CGFloat(StickerToast.flight - 1.05)))
        let e = fly * fly * (3 - 2 * fly)
        let x = center.x + (target.x - center.x) * e
        let y = center.y + (target.y - center.y) * e - arcHeight * sin(e * .pi)
        let scale = (pop < 1 ? pop * popScale : 1) * (1 - 0.8 * e)
        let wiggle = a > 0.35 && a < 1.05 ? sin((a - 0.35) * 12) * 0.065 * (1 - (a - 0.35) / 0.7) : 0
        ZStack {
            // a burst of stars behind it
            ForEach(0..<10, id: \.self) { i in
                let ang = CGFloat(i) / 10 * 2 * .pi
                let r = 40 + 120 * min(1, a / 0.7)
                ChromeIcon(name: "star.fill", size: 26)
                    .foregroundStyle(i % 2 == 0 ? Theme.lemon : Theme.pink)
                    .offset(x: cos(ang) * r, y: sin(ang) * r)
                    .scaleEffect(max(0, 1 - a / 0.9))
            }
            Circle()
                .fill(RadialGradient(colors: [.white, .white.opacity(0)], center: .center, startRadius: 30, endRadius: 140))
                .frame(width: 280, height: 280)
                .scaleEffect(1 - e)
            StickerArt(sticker: s, found: true)
                .frame(width: 190, height: 190)
                .rotationEffect(.radians(Double(wiggle)))
        }
        .scaleEffect(max(0.01, scale))
        .position(x: x, y: y)
    }
}

// MARK: - Decorative book badges

private struct TabUnseenBadge: View {
    var active: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !active)) { tl in
            let t = active ? tl.date.timeIntervalSinceReferenceDate : 0
            ZStack {
                Circle()
                    .fill(Theme.lilac)
                    .overlay(Circle().stroke(.white, lineWidth: 2.5))
                ChromeIcon(name: "star.fill", size: 13)
                    .foregroundStyle(Theme.lemon)
                    .rotationEffect(.radians(active ? sin(t * 2.4) * 0.18 : 0))
                    .scaleEffect(CGFloat(active ? 0.88 + 0.18 * sin(t * 5) : 1))
            }
            .frame(width: 26, height: 26)
            .paperLedge(Theme.lilacShade, depth: 2)
        }
        .allowsHitTesting(false)
    }
}

/// Plump storybook golden crown with three pastel jewels, drawn vector-crisp at any size.
private struct StorybookCrown: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height
            var crown = Path()
            crown.move(to: CGPoint(x: w * 0.14, y: h * 0.82))
            crown.addLine(to: CGPoint(x: w * 0.08, y: h * 0.34))
            crown.addLine(to: CGPoint(x: w * 0.32, y: h * 0.56))
            crown.addLine(to: CGPoint(x: w * 0.50, y: h * 0.18))
            crown.addLine(to: CGPoint(x: w * 0.68, y: h * 0.56))
            crown.addLine(to: CGPoint(x: w * 0.92, y: h * 0.34))
            crown.addLine(to: CGPoint(x: w * 0.86, y: h * 0.82))
            crown.addQuadCurve(to: CGPoint(x: w * 0.14, y: h * 0.82), control: CGPoint(x: w * 0.50, y: h * 0.92))
            crown.closeSubpath()

            ctx.fill(crown, with: .color(Theme.lemon))
            var band = ctx
            band.clip(to: crown)
            band.fill(Path(CGRect(x: 0, y: h * 0.68, width: w, height: h * 0.32)), with: .color(Theme.lemonShade))
            let strokeWidth = max(1.5, min(w, h) * 0.065)
            ctx.stroke(crown, with: .color(Theme.timberShade),
                       style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round))

            // Peak pearls
            let tipR = min(w, h) * 0.075
            for pt in [CGPoint(x: w * 0.08, y: h * 0.30), CGPoint(x: w * 0.50, y: h * 0.14), CGPoint(x: w * 0.92, y: h * 0.30)] {
                let circle = Path(ellipseIn: CGRect(x: pt.x - tipR, y: pt.y - tipR, width: tipR * 2, height: tipR * 2))
                ctx.fill(circle, with: .color(Theme.cream))
                ctx.stroke(circle, with: .color(Theme.timberShade), lineWidth: max(1, strokeWidth * 0.7))
            }

            // Three pastel crown jewels along the band
            let gemR = min(w, h) * 0.075
            let gems: [(CGPoint, Color)] = [
                (CGPoint(x: w * 0.30, y: h * 0.71), Theme.mint),
                (CGPoint(x: w * 0.50, y: h * 0.68), Theme.pink),
                (CGPoint(x: w * 0.70, y: h * 0.71), Theme.sky),
            ]
            for (pt, color) in gems {
                let gem = Path(ellipseIn: CGRect(x: pt.x - gemR, y: pt.y - gemR, width: gemR * 2, height: gemR * 2))
                ctx.fill(gem, with: .color(color))
                ctx.stroke(gem, with: .color(.white.opacity(0.85)), lineWidth: max(1, strokeWidth * 0.45))
            }
        }
    }
}

private struct TabCompleteBadge: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.lemonWash)
                .overlay(Circle().stroke(Theme.cream, lineWidth: 2))
            StorybookCrown()
                .frame(width: 17, height: 15)
        }
        .frame(width: 26, height: 26)
        .paperLedge(depth: 2)
        .allowsHitTesting(false)
    }
}

private struct NewStickerHalo: View {
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(RadialGradient(
                    colors: [Theme.lemonWash.opacity(pulse ? 0.95 : 0.6), Theme.lemon.opacity(0)],
                    center: .center,
                    startRadius: 10,
                    endRadius: 88
                ))
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Theme.lemonShade, lineWidth: pulse ? 5.5 : 4)
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

private struct NewStickerBadge: View {
    let key: String
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if !reduceMotion {
                SparkleBurst(colors: [Theme.lemon, Theme.peach, Theme.cream], count: 8, radius: 66)
                    .id("new-\(key)")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topTrailing) {
            ZStack {
                Circle()
                    .fill(Theme.lemon)
                    .overlay(Circle().stroke(Theme.cream, lineWidth: 2.5))
                ChromeIcon(name: "star.fill", size: 13)
                    .foregroundStyle(Theme.cream)
            }
            .frame(width: 28, height: 28)
            .scaleEffect(pulse ? 1.14 : 0.94)
            .paperLedge(Theme.lemonShade, depth: 2)
            .offset(x: 6, y: -6)
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

private struct LockedHintBadge: View {
    let tint: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.85))
            Circle()
                .fill(tint.opacity(0.32))
            Circle()
                .stroke(.white, lineWidth: 2)
            ChromeIcon(name: "magnifyingglass", size: 13)
                .foregroundStyle(Theme.ink.opacity(0.55))
        }
        .frame(width: 28, height: 28)
        .overlay(alignment: .topTrailing) {
            Twinkle()
                .fill(Theme.lemon)
                .frame(width: 11, height: 11)
                .shadow(color: Theme.ink.opacity(0.25), radius: 1)
                .offset(x: 2, y: -2)
        }
        .shadow(color: tint.opacity(0.25), radius: 2, y: 1)
        .allowsHitTesting(false)
    }
}

// MARK: - The book itself

/// The open book: a tab for each game down the side, that game's stickers on the page.
struct StickerBookView: View {
    let onOpenGame: ((String) -> Void)?
    let close: () -> Void
    @ObservedObject private var book = StickerBook.shared
    @State private var page: String
    @State private var poke: [String: Date] = [:]
    @State private var clue: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSize
    private var compact: Bool { verticalSize == .compact }
    @State private var highlighted: Set<String> = []
    @State private var shown = false

    init(game: String? = nil, onOpenGame: ((String) -> Void)? = nil, close: @escaping () -> Void) {
        self.onOpenGame = onOpenGame
        self.close = close
        let pages = StickerBook.pages
        let start = game.flatMap { g in pages.first { $0.id == g } } ?? pages.first { StickerBook.shared.hasUnseen(game: $0.id) } ?? pages.first
        _page = State(initialValue: start?.id ?? "")
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: shut)
            DesignCanvas {
                ZStack(alignment: .trailing) {
                    bookSpread
                        .frame(width: 940, height: 680)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ribbonTabs
                        .padding(.top, compact ? 90 : 64)
                        .padding(.bottom, 20)
                }
                .frame(width: 980, height: 680)
                .overlay(alignment: .topTrailing) {
                    Button(action: shut) {
                        ChromeIcon(name: "xmark", size: 28)
                            .foregroundStyle(Theme.cream)
                            .frame(width: compact ? 100 : 66, height: compact ? 100 : 66)
                            .background(Circle().fill(Theme.pink))
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 4.5))
                            .paperLedge(Theme.pinkShade, depth: 4)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Close")
                    .offset(x: 18, y: -18)
                }
                .scaleEffect(shown || reduceMotion ? 1 : 0.975)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { shut() }
        .onAppear {
            openPage(page, playSparkleIfComplete: true)
            withAnimation(.easeOut(duration: 0.18)) { shown = true }
        }
    }

    private func openPage(_ gameID: String, playSparkleIfComplete: Bool) {
        let newlySeen = book.consumeUnseen(game: gameID)
        clue = nil
        if !newlySeen.isEmpty {
            highlighted.formUnion(newlySeen)
        }
        if playSparkleIfComplete,
           let entry = StickerBook.pages.first(where: { $0.id == gameID }),
           book.isPageComplete(game: entry.id, stickers: entry.stickers) {
            Sound.shared.play(.sparkle, volume: 0.45)
        }
    }

    private func triggerPoke(_ key: String) {
        let now = Date()
        poke[key] = now
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) {
            if poke[key] == now {
                poke.removeValue(forKey: key)
            }
        }
    }

    private func shut() {
        Sound.shared.play(.flip, volume: 0.6)
        close()
    }

    /// Ribbon bookmark tabs down the right edge of the cover, one per game page. The selected
    /// ribbon reaches further out; the rest sit shorter, tucked into the book.
    private var ribbonTabs: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(StickerBook.pages) { g in
                        let selected = page == g.id
                        let unseen = book.hasUnseen(game: g.id)
                        let complete = book.isPageComplete(game: g.id, stickers: g.stickers)
                        Button {
                            guard page != g.id else { return }
                            Sound.shared.tap()
                            Sound.shared.play(.flip, volume: 0.55)
                            openPage(g.id, playSparkleIfComplete: true)
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { page = g.id }
                        } label: {
                            ZStack(alignment: .leading) {
                                RibbonTabShape()
                                    .fill(g.tint)
                                    .overlay(RibbonTabShape().stroke(Theme.cream, lineWidth: 2.5))
                                    .paperLedge(Theme.timberShade.opacity(0.45), depth: 2)
                                ZStack {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Theme.cream)
                                    g.icon().padding(2)
                                }
                                .frame(width: 42, height: 42)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .padding(.leading, 5)
                                // Both discovery and completion can be true on the last find.
                                VStack(spacing: 4) {
                                    if unseen { TabUnseenBadge(active: !reduceMotion) }
                                    if complete { TabCompleteBadge() }
                                }
                                .padding(.leading, 51)
                            }
                            .frame(width: selected ? 96 : 92, height: compact ? 100 : 64)
                            .overlay(alignment: .leading) {
                                if selected {
                                    Capsule().fill(Theme.skyShade).frame(width: 4, height: 48)
                                }
                            }
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(g.title)
                        .accessibilityValue([unseen ? "New stickers" : "", complete ? "Complete" : ""].filter { !$0.isEmpty }.joined(separator: ", "))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .id(g.id)
                        .frame(width: 96, alignment: .leading)
                        .zIndex(unseen || complete ? 1 : 0)
                    }
                }
                .padding(.vertical, 10)
                .padding(.trailing, 6)
            }
            .frame(width: 102)
            .onAppear {
                proxy.scrollTo(page, anchor: .center)
            }
        }
    }

    private func starRows(for stickers: [Sticker], gameID: String) -> some View {
        let rowCount = max(1, (stickers.count + 7) / 8)
        let maxPerRow = max(1, (stickers.count + rowCount - 1) / rowCount)
        let rows: [[Sticker]] = stride(from: 0, to: stickers.count, by: maxPerRow).map {
            Array(stickers[$0..<min($0 + maxPerRow, stickers.count)])
        }
        let starSize: CGFloat = stickers.count > 14 ? 18 : 20
        let starSpacing: CGFloat = stickers.count > 14 ? 5 : 6
        return VStack(spacing: 4) {
            ForEach(0..<rows.count, id: \.self) { r in
                HStack(spacing: starSpacing) {
                    ForEach(rows[r]) { s in
                        let has = book.has(game: gameID, id: s.id)
                        ChromeIcon(name: has ? "star.fill" : "star", size: starSize)
                            .foregroundStyle(has ? Theme.lemon : Theme.ink.opacity(0.2))
                            .shadow(color: has ? Theme.ink.opacity(0.25) : .clear, radius: 1, y: 1)
                    }
                }
            }
        }
    }

    private func completionHeader(for stickers: [Sticker], gameID: String) -> some View {
        HStack(spacing: 14) {
            ZStack {
                SparkleBurst(colors: [Theme.lemon, Theme.pink, Theme.mint, Theme.lilac, .white], count: 16, radius: 135)
                    .id("complete-\(gameID)")
                HStack(spacing: 6) {
                    Twinkle()
                        .fill(Theme.pink)
                        .frame(width: 16, height: 16)
                    StorybookCrown()
                        .frame(width: 48, height: 40)
                        .paperLedge(Theme.lemonShade, depth: 2)
                    Twinkle()
                        .fill(Theme.mint)
                        .frame(width: 16, height: 16)
                }
            }
            starRows(for: stickers, gameID: gameID)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background(Capsule().fill(Theme.lemonWash))
        .overlay(Capsule().stroke(Theme.lemon, lineWidth: 3.5))
        .paperLedge(Theme.lemonShade, depth: 4)
    }

    /// The open book: timber cover edge around two cream pages, spine gutter down the middle.
    /// Left page is the chapter plate for the selected game; right page holds its stickers.
    private var bookSpread: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(Theme.timber)
                .overlay(RoundedRectangle(cornerRadius: 36, style: .continuous)
                    .stroke(Theme.timberShade, lineWidth: 3))
                .paperLedge(Theme.timberShade, depth: 8)
            pageSpread
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Theme.cream)
                        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(Theme.blush, lineWidth: 2))
                )
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(14)
        }
    }

    @ViewBuilder private var pageSpread: some View {
        if let g = StickerBook.pages.first(where: { $0.id == page }) {
            HStack(spacing: 0) {
                chapterPlate(g)
                    .frame(width: 372)
                spineGutter
                stickerPage(g)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(g.id)
            .transition(.identity)
        } else {
            Color.clear
        }
    }

    /// Soft shadow falling into the spine, narrowing to a center line.
    private var spineGutter: some View {
        ZStack {
            LinearGradient(
                colors: [.clear, Theme.timberShade.opacity(0.20), Theme.timberShade.opacity(0.34),
                         Theme.timberShade.opacity(0.20), .clear],
                startPoint: .leading, endPoint: .trailing
            )
            Rectangle()
                .fill(Theme.timberShade.opacity(0.4))
                .frame(width: 2)
        }
        .frame(width: 28)
        .allowsHitTesting(false)
    }

    private func chapterPlate(_ g: GameEntry) -> some View {
        let stickers = g.stickers
        let complete = book.isPageComplete(game: g.id, stickers: stickers)
        let progress = book.progress(game: g.id, stickers: stickers)
        return VStack(spacing: 14) {
            ZStack {
                ChapterArchShape()
                    .fill(Theme.oat)
                    .overlay(ChapterArchShape().fill(g.tint.opacity(0.32)))
                    .overlay(ChapterArchShape().stroke(Theme.timber, lineWidth: 4))
                    .paperLedge(Theme.timberShade.opacity(0.45), depth: 4)
                g.icon()
                    .padding(30)
            }
            .frame(width: 236, height: 252)
            Text(g.title)
                .font(.storyDisplay(34))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.65)
            Text("\(progress.found) / \(progress.total)")
                .font(.storyAccent(21))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .accessibilityLabel("\(progress.found) of \(progress.total) stickers collected")
                .foregroundStyle(Theme.cocoa)
            if complete {
                completionHeader(for: stickers, gameID: g.id)
            } else {
                starRows(for: stickers, gameID: g.id)
            }
            Spacer(minLength: 0)
            if let onOpenGame {
                Button {
                    Sound.shared.play(.pop, volume: 0.7)
                    Sound.shared.tap()
                    close()
                    onOpenGame(g.id)
                } label: {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(g.tint)
                            g.icon().padding(4)
                        }
                        .frame(width: 42, height: 42)
                        ChromeIcon(name: "play.fill", size: 20)
                            .foregroundStyle(Theme.eucalyptusShade)
                    }
                    .padding(.leading, 7)
                    .padding(.trailing, 20)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Theme.eucalyptusWash))
                    .overlay(Capsule().stroke(Theme.eucalyptus, lineWidth: 2.5))
                    .paperLedge(Theme.eucalyptusShade, depth: 3)
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Play \(g.title)")
            }
        }
        .padding(.top, 30)
        .padding(.horizontal, 26)
        .padding(.bottom, 28)
        .frame(maxHeight: .infinity)
    }

    private func stickerPage(_ g: GameEntry) -> some View {
        let stickers = g.stickers
        let cols = stickers.count > 12 ? 4 : 3
        return ScrollView(.vertical, showsIndicators: false) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: cols), spacing: 14) {
                ForEach(stickers) { s in
                    cell(g, s, found: book.has(game: g.id, id: s.id))
                }
            }
            .padding(.leading, 22)
            .padding(.trailing, 58)
            .padding(.top, 26)
            .padding(.bottom, 26)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func cell(_ game: GameEntry, _ s: Sticker, found: Bool) -> some View {
        let key = StickerBook.key(game.id, s.id)
        let isNew = found && highlighted.contains(key)
        let isPoked = poke[key] != nil
        return Button {
            if found {
                Sound.shared.play(.pop, volume: 0.7)
                Sound.shared.tap()
            } else {
                Sound.shared.play(.tap, volume: 0.4)
            }
            if !found, clue == key, let onOpenGame {
                close()
                onOpenGame(game.id)
                return
            }
            clue = found || clue == key ? nil : key
            triggerPoke(key)
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !isPoked)) { tl in
                let a = isPoked ? (poke[key].map { tl.date.timeIntervalSince($0) } ?? 10) : 10
                let wiggleAmp = found ? 0.085 : 0.045
                let jig = !reduceMotion && a < 0.48 ? sin(a * 19) * wiggleAmp * (1 - a / 0.48) : 0
                let scalePop: CGFloat = !reduceMotion && found && a < 0.42 ? CGFloat(0.065 * sin(a / 0.42 * .pi)) : 0
                ZStack {
                    if found {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .stroke(Theme.lemon, lineWidth: 3.5))
                            .paperLedge(depth: 3)
                    } else {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(Theme.oat)
                            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                                .stroke(Theme.timber.opacity(0.55), style: StrokeStyle(lineWidth: 3, dash: [10, 8])))
                    }
                    if isNew {
                        NewStickerHalo()
                    }
                    StickerArt(sticker: s, found: found, tint: found ? nil : Theme.timberShade)
                        .padding(14)
                        .rotationEffect(.radians(jig))
                        .scaleEffect(1 + scalePop)
                }
                .overlay {
                    if isNew {
                        NewStickerBadge(key: key)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if !found && clue == key {
                        HStack(spacing: 3) {
                            game.icon().frame(width: 46, height: 46)
                            if onOpenGame != nil {
                                ChromeIcon(name: "play.fill", size: 22).foregroundStyle(Theme.eucalyptusShade)
                            }
                        }
                        .padding(5)
                        .background(Theme.cream, in: Capsule())
                        .padding(5)
                    } else if !found {
                        LockedHintBadge(tint: game.tint)
                            .padding(8)
                    }
                }
                .frame(height: 132)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(found ? CollectionSpeech.name(s.id) : (clue == key && onOpenGame != nil ? "Play \(game.title)" : "Show a clue for \(CollectionSpeech.name(s.id))"))
        .accessibilityValue(found ? (isNew ? "New sticker" : "Collected") : (clue == key ? "Find in \(game.title)" : "Not collected"))
        .accessibilityIdentifier("sticker.\(key)")
    }
}

// MARK: - Ribbon and chapter shapes

/// A ribbon bookmark: straight tab with a swallowtail notch cut into its outer end.
private struct RibbonTabShape: Shape {
    func path(in r: CGRect) -> Path {
        let notch = min(13, r.height * 0.32)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - notch, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// A picture-book arch for the chapter plate: half-ellipse dome over straight sides.
private struct ChapterArchShape: Shape {
    func path(in r: CGRect) -> Path {
        let dome = min(r.width / 2, r.height * 0.46)
        let corner: CGFloat = 14
        let k: CGFloat = 0.5523 // cubic approximation of an ellipse arc
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY - corner))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + dome))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.minY + dome * (1 - k)),
                   control2: CGPoint(x: r.midX - r.width / 2 * k, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + dome),
                   control1: CGPoint(x: r.midX + r.width / 2 * k, y: r.minY),
                   control2: CGPoint(x: r.maxX, y: r.minY + dome * (1 - k)))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - corner))
        p.addQuadCurve(to: CGPoint(x: r.maxX - corner, y: r.maxY),
                       control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + corner, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - corner),
                       control: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Twinkles

/// Little four-point stars that come and go around something rare (a special plant, a rare fish).
enum Twinkles {
    static func draw(_ g: GraphicsContext, around p: CGPoint, radius: CGFloat, time t: CGFloat, count: Int, alpha: Double) {
        for i in 0..<count {
            let ph = t * 1.4 + CGFloat(i) * 2.1
            let k = abs(sin(ph))
            let a = CGFloat(i) * 2.4 + floor(ph / .pi) * 1.3
            let c = CGPoint(x: p.x + cos(a) * radius, y: p.y + sin(a) * radius * 0.8)
            let r = 4 + 6 * k
            var s = Path()
            s.move(to: CGPoint(x: c.x, y: c.y - r))
            s.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: c)
            s.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: c)
            s.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: c)
            s.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: c)
            g.fill(s, with: .color(Color(hex: 0xF4CF65, alpha: alpha * Double(0.35 + 0.65 * k))))
        }
    }
}
