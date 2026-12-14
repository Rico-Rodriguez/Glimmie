import AVFoundation
import SwiftUI

enum SpaGame {
    static let entry = GameEntry(
        id: SpaSim.gameID,
        title: "Bubble Spa",
        tint: Color(hex: 0x74B3E0),
        icon: { AnyView(SpaTileIcon()) },
        play: { exit in AnyView(SpaView(exit: exit)) },
        stickers: SpaFind.stickers
    )
}

// MARK: - Drawer tile icon (StorybookArt warm outlines & shine)

struct SpaTileIcon: View {
    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            let k = min(size.width, size.height) / 300
            g.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 300 * k) / 2)
            g.scaleBy(x: k, y: k)
            if let art = SpaFlat.shared { art.tile(g); return }

            let goldOutline = StorybookArt.outline(for: 0xD89A3C)
            let tubOutline = StorybookArt.outline(for: 0xF0ACC6)

            // Golden lion-paw claw feet
            for fx in [CGFloat(78), 222] {
                let foot = Path(roundedRect: CGRect(x: fx - 20, y: 242, width: 40, height: 28), cornerRadius: 12)
                StorybookArt.fillAndStroke(g, foot, fill: StorybookArt.color(0xF6C768), stroke: goldOutline, width: 5)
            }

            // Fluffy 3D foam mounds spilling out of the tub
            var blobs: [(CGPoint, CGFloat)] = []
            for q in 0..<15 {
                let bx = 54 + CGFloat(q) * 13.5 + (shash(q) - 0.5) * 8
                let by = 152 - shash(q + 20) * 30
                blobs.append((CGPoint(x: bx, y: by), 18 + shash(q + 40) * 14))
            }
            SpaPainter.foamBlobs(g, blobs, color: RGB(1, 1, 1))

            // Cheerful yellow rubber ducky peeking out of the bubbles
            var d = g
            d.translateBy(x: 196, y: 118)
            d.scaleBy(x: 1.12, y: 1.12)
            ThingPainter.duck(d, body: RGB(hex: "#FFD84A"), scale: 1)

            // Pastel cream-pink scalloped clawfoot tub body
            let tub = SpaPainter.tubShape(CGRect(x: 34, y: 152, width: 232, height: 104), top: 10, bottom: 46)
            g.fill(
                tub,
                with: .linearGradient(
                    Gradient(colors: [StorybookArt.color(0xFFF6FA), StorybookArt.color(0xFBD8E7), StorybookArt.color(0xF3BDD3)]),
                    startPoint: CGPoint(x: 0, y: 152),
                    endPoint: CGPoint(x: 0, y: 256)
                )
            )
            g.stroke(tub, with: .color(tubOutline), lineWidth: 7)

            // Scalloped rolled lip + porcelain shine
            let lip = Path(roundedRect: CGRect(x: 24, y: 146, width: 252, height: 22), cornerRadius: 11)
            StorybookArt.fillAndStroke(g, lip, fill: StorybookArt.color(0xFFF9FC), stroke: tubOutline, width: 5.5)
            StorybookArt.highlight(g, in: CGRect(x: 44, y: 151, width: 110, height: 7), opacity: 0.85)
            StorybookArt.heart(g, at: CGPoint(x: 150, y: 208), size: 32, color: Theme.pink.opacity(0.85))

            // Iridescent floating rainbow bubbles + sparkles
            let film = Gradient(colors: [
                Theme.pink, Theme.lemon, Theme.mint,
                Theme.sky, Theme.lilac, Theme.pink,
            ])
            let tileBubbles: [(CGFloat, CGFloat, CGFloat)] = [(82, 74, 29), (144, 44, 18), (54, 36, 12)]
            for (x, y, r) in tileBubbles {
                let c = CGPoint(x: x, y: y)
                let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                g.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.28)))
                g.stroke(Path(ellipseIn: rect), with: .conicGradient(film, center: c), lineWidth: 5)
                StorybookArt.highlight(g, in: CGRect(x: x - r * 0.58, y: y - r * 0.62, width: r * 0.52, height: r * 0.3), opacity: 0.92)
            }
            StorybookArt.sparkle(g, at: CGPoint(x: 248, y: 58), radius: 14, color: Theme.lemon)
            StorybookArt.sparkle(g, at: CGPoint(x: 114, y: 26), radius: 9, color: .white)
        }
    }
}

// MARK: - Sounds

enum SpaSFX: String, CaseIterable {
    case running, drain, fizz, shower, scrub
    case splash, bigsplash, plop, drip, pop, blow, squeak, squeak2, toot, spout, glug, squish, slosh, turn, plug, chime
}

final class SpaSound {
    static let shared = SpaSound()
    private var players: [SpaSFX: [AVAudioPlayer]] = [:]
    private var loops: [SpaSFX: AVAudioPlayer] = [:]
    private var missing: Set<SpaSFX> = []
    private var last: [SpaSFX: Date] = [:]
    static let looping: Set<SpaSFX> = [.running, .drain, .fizz, .shower, .scrub]
    private let queue = DispatchQueue(label: "spa.sound", qos: .userInitiated)
    private let lock = NSLock()
    private var loopLevel: [SpaSFX: Float] = [:]
    private var loopSent: [SpaSFX: Float] = [:]
    private var pauseObserver: NSObjectProtocol?

    private init() {
        _ = Sound.shared
        pauseObserver = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.stopLoops()
        }
    }

    private func soundURL(for s: SpaSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "Spa")
            ?? GameFiles.url(s.rawValue, "wav", game: "Spa")
    }

    private func ensurePool(for s: SpaSFX) -> [AVAudioPlayer] {
        if let existing = players[s] { return existing }
        guard !missing.contains(s), let url = soundURL(for: s) else {
            missing.insert(s)
            return []
        }
        let pool = (0..<4).compactMap { _ -> AVAudioPlayer? in
            let p = try? AVAudioPlayer(contentsOf: url)
            p?.prepareToPlay()
            return p
        }
        if pool.isEmpty {
            missing.insert(s)
        } else {
            players[s] = pool
        }
        return pool
    }

    private func ensureLoop(for s: SpaSFX) -> AVAudioPlayer? {
        if let existing = loops[s] { return existing }
        guard !missing.contains(s), let url = soundURL(for: s),
              let p = try? AVAudioPlayer(contentsOf: url) else {
            missing.insert(s)
            return nil
        }
        p.numberOfLoops = -1
        p.volume = 0
        p.prepareToPlay()
        loops[s] = p
        return p
    }

    func play(_ s: SpaSFX, volume: Float = 0.9, gap: Double = 0) {
        guard !Sound.isMuted else { return }
        let now = Date()
        lock.lock()
        let tooSoon = gap > 0 && last[s].map { now.timeIntervalSince($0) < gap } ?? false
        if !tooSoon { last[s] = now }
        lock.unlock()
        if tooSoon { return }
        queue.async {
            guard !Sound.isMuted else { return }
            let pool = self.ensurePool(for: s)
            guard !pool.isEmpty else { return }
            let p = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            p.volume = volume
            p.currentTime = 0
            p.play()
        }
    }

    func setLoop(_ s: SpaSFX, volume: Float) {
        let target = Sound.isMuted ? 0 : volume
        lock.lock()
        let old = loopLevel[s] ?? 0
        let v = old + (target - old) * 0.15
        loopLevel[s] = v
        let sent = loopSent[s] ?? 0
        let on = v > 0.01 && !Sound.isMuted
        let shouldUpdate = abs(v - sent) > 0.01 || (on != (sent > 0.01))
        if shouldUpdate {
            loopSent[s] = on ? v : 0
        }
        lock.unlock()
        guard shouldUpdate else { return }
        queue.async {
            if on {
                guard let p = self.ensureLoop(for: s) else { return }
                p.volume = v
                if !p.isPlaying { p.play() }
            } else if let p = self.loops[s] {
                p.volume = 0
                if p.isPlaying { p.pause() }
            }
        }
    }

    func stopLoops() {
        lock.lock()
        for s in SpaSound.looping {
            loopLevel[s] = 0
            loopSent[s] = 0
        }
        lock.unlock()
        queue.async {
            for p in self.loops.values {
                p.pause()
                p.volume = 0
            }
        }
    }
}

// MARK: - Bottom dock item model

enum SpaDockItem: Identifiable, Equatable {
    var spokenLabel: String {
        if case .mask(let kind) = self { return "\(String(describing: kind)) face mask" }
        return AccessColor.words(id)
    }

    case bomb(BombKind)
    case soap
    case sponge(FoamTint)
    case shower
    case mask(MaskKind)
    case cucumbers
    case towel
    case sheepTowel
    case mist
    case toy(ToyKind)
    case wand

    var id: String {
        switch self {
        case .bomb(let k): return "bomb_\(k.rawValue)"
        case .soap: return "soap"
        case .sponge(let t): return "sponge_\(t.rawValue)"
        case .shower: return "shower"
        case .mask(let m): return "mask_\(m.rawValue)"
        case .cucumbers: return "cucumbers"
        case .towel: return "towel"
        case .sheepTowel: return "sheepTowel"
        case .mist: return "mist"
        case .toy(let t): return "toy_\(t.rawValue)"
        case .wand: return "wand"
        }
    }

    static func items(for category: SpaCategory) -> [SpaDockItem] {
        switch category {
        case .fizz:
            return BombKind.available.map { .bomb($0) } + [.soap]
        case .wash:
            return FoamTint.allCases.map { .sponge($0) } + [.shower]
        case .pamper:
            return MaskKind.allCases.map { .mask($0) } + [.cucumbers, .towel, .sheepTowel, .mist]
        case .toys:
            return ToyKind.available.map { .toy($0) } + [.wand]
        }
    }

    var isTreasure: Bool {
        switch self {
        case .bomb(let k): return k.treasure != nil
        case .toy(let t): return t.treasure != nil
        default: return false
        }
    }

    var tool: SpaTool? {
        switch self {
        case .soap: return .soap
        case .sponge(let t): return .sponge(t)
        case .shower: return .shower
        case .mask(let m): return .mask(m)
        case .cucumbers: return .cucumbers
        case .towel: return .towel
        case .sheepTowel: return .sheepTowel
        case .mist: return .mist
        case .wand: return .wand
        case .bomb, .toy: return nil
        }
    }

    var thing: ThingKind? {
        switch self {
        case .bomb(let k): return .bomb(k)
        case .toy(let t): return .toy(t)
        default: return nil
        }
    }

    func drawIcon(in g: GraphicsContext) {
        if let art = SpaFlat.shared { art.icon(self, in: g); return }
        var c = g
        switch self {
        case .bomb(let k):
            c.scaleBy(x: 0.92, y: 0.92)
            ThingPainter.bomb(c, k, fizz: 1, fizzing: false, time: 0.3)
        case .soap:
            c.scaleBy(x: 0.52, y: 0.52)
            c.translateBy(x: 0, y: 6)
            ToolPainter.soapBottle(c)
        case .sponge(let t):
            c.scaleBy(x: 0.56, y: 0.56)
            c.translateBy(x: 0, y: 6)
            ToolPainter.sponge(c, tint: t, foam: 0.9, t: 0)
        case .shower:
            c.scaleBy(x: 0.64, y: 0.64)
            SpaIconPainter.drawShowerIcon(c)
        case .mask(let k):
            c.scaleBy(x: 0.84, y: 0.84)
            c.translateBy(x: 0, y: 3)
            SpaIconPainter.drawMaskJar(c, kind: k)
        case .cucumbers:
            var l = c; l.translateBy(x: -13, y: 2); ToolPainter.cucumber(l, r: 16)
            var r = c; r.translateBy(x: 13, y: -2); ToolPainter.cucumber(r, r: 16)
        case .towel:
            c.scaleBy(x: 0.48, y: 0.48)
            ToolPainter.towel(c)
        case .sheepTowel:
            c.scaleBy(x: 0.68, y: 0.68)
            ToolPainter.sheepTowel(c)
        case .mist:
            c.scaleBy(x: 0.64, y: 0.64)
            c.translateBy(x: 0, y: 4)
            ToolPainter.mistBottle(c)
        case .toy(let k):
            let s = min(0.76, 32 / max(k.half.width, k.half.height))
            c.scaleBy(x: s, y: s)
            var th = SThing(id: 0, kind: .toy(k), p: .zero)
            th.facing = 1
            ThingPainter.draw(c, th, time: 0)
        case .wand:
            c.scaleBy(x: 0.56, y: 0.56)
            ToolPainter.wand(c, tip: CGPoint(x: -10, y: -12), finger: CGPoint(x: 42, y: 48), v: .zero, t: 0.5)
        }
    }
}

extension SpaWish {
    /// Highlight one example even when many colors would satisfy the wish.
    var suggestedItem: SpaDockItem {
        switch self {
        case .bathBomb: return .bomb(.rainbow)
        case .foamHair: return .sponge(.cloud)
        case .faceMask: return .mask(.strawberry)
        case .cucumbers: return .cucumbers
        case .cozyTowel: return .towel
        case .whaleToy: return .toy(.whale)
        }
    }
}

struct SpaLayout {
    let width: CGFloat
    let screenScale: CGFloat
    let tile: CGFloat
    let headerScale: CGFloat

    init(viewport: CGSize) {
        let scale = GameStageMap(size: viewport).scale
        screenScale = scale
        width = max(GameChromeLayout.width, viewport.width / scale)
        let target = ceil(48 / scale)
        tile = max(target, min(100, floor(width / 12)))
        headerScale = max(1, target / 64)
    }

    var margin: CGFloat { (width - 1024) / 2 }
    var railX: CGFloat { 22 + tile / 2 - margin }
    var railY: CGFloat { max(386, 88 * headerScale + railHeight / 2) }
    var railHeight: CGFloat { 4 * tile + 50 }
}

private final class SpaHandState {
    var lastAt = Date()
    var startAt = Date()
    var strayed = false
    var active = false
}

// MARK: - Main Bubble Spa view

struct SpaView: View {
    let exit: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sim = SpaSim()
    @State private var beforeReset: SpaSave?
    @State private var category: SpaCategory = .fizz
    @State private var carryingID: String?
    @State private var hand = SpaHandState()
    @State private var started = false
    @State private var showBook = false

    var body: some View {
        ZStack {
            GeometryReader { viewport in
                bath(SpaLayout(viewport: viewport.size))
            }

            if showBook {
                StickerBookView(game: SpaSim.gameID) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .ignoresSafeArea(.container, edges: .vertical)
        .onAppear(perform: start)
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                cancelContact()
                sim.save()
                SpaSound.shared.stopLoops()
            }
        }
        .onDisappear {
            cancelContact()
            sim.save()
            SpaSound.shared.stopLoops()
        }
    }

    private func cancelContact() {
        carryingID = nil
        hand.active = false
        hand.strayed = false
        sim.cancelContact()
    }

    private func bath(_ layout: SpaLayout) -> some View {
        GameStage(background: { SpaBackdropView() }) {
            ZStack {
                TimelineView(.animation(minimumInterval: 1.0 / 60, paused: showBook || scenePhase != .active)) { tl in
                    Canvas { ctx, _ in
                        sim.step(tl.date)
                        ctx.translateBy(x: layout.margin, y: 0)
                        SpaPainter.draw(ctx, sim: sim)
                        if sim.showsCleanBubble { drawCleanNoseBubble(ctx) }
                    }
                }
                .frame(width: layout.width, height: GameChromeLayout.height)
                .contentShape(Rectangle())
                .gesture(sceneGesture)
                .accessibilityChildren {
                    Button("Toggle faucet") { sim.toggleTap() }
                    Button("Toggle drain plug") { sim.togglePlug() }
                    Button("Tickle nose") { sim.sneezeFoam() }
                    Button("Wipe steamy mirror") {
                        sim.clearMirrorFog(at: CGPoint(x: SGeo.mirror.midX, y: SGeo.mirror.midY), radius: 170)
                    }
                    Button("Pop a floating bubble") {
                        if let bubble = sim.bubbles.last {
                            sim.handBegan(bubble.p)
                            sim.handEnded(bubble.p, tap: true)
                        }
                    }
                }

                stationRail(size: layout.tile)
                    .position(x: layout.railX, y: layout.railY)
                bottomDock(size: layout.tile)
                    .position(x: GameChromeLayout.width / 2, y: GameChromeLayout.dockY)

                GameTopBar(
                    gameID: SpaSim.gameID,
                    showStickerBook: true,
                    showCoins: true,
                    onExit: {
                        sim.save()
                        SpaSound.shared.stopLoops()
                        exit()
                    },
                    onStickerBook: {
                        cancelContact()
                        SpaSound.shared.stopLoops()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            showBook = true
                        }
                    },
                    center: { wishShelfOverlay },
                    trailing: {
                        HStack(spacing: 10) {
                            if let beforeReset {
                                RoundButton(symbol: "arrow.uturn.backward", tint: Theme.eucalyptusShade) {
                                    sim.restore(beforeReset)
                                    sim.save()
                                    category = sim.selectedCategory
                                    self.beforeReset = nil
                                }
                                .accessibilityLabel("Bring back the last bath")
                            }
                            ProtectedResetButton(
                            symbol: "arrow.counterclockwise",
                            tint: Theme.sky,
                            size: GameChromeLayout.buttonSize,
                            requiresConfirm: true,
                            accessibilityLabel: "Fresh Bath"
                        ) {
                                Sound.shared.play(.whoosh, volume: 0.6)
                                beforeReset = sim.makeSave()
                                sim.resetBath()
                            }
                        }
                    }
                )
                .frame(width: layout.width / layout.headerScale)
                .environment(\.playCanvasScale, layout.screenScale * layout.headerScale)
                .scaleEffect(layout.headerScale, anchor: .top)

                StickerToast(game: SpaSim.gameID, target: CGPoint(
                    x: GameChromeLayout.stickerTarget.x * layout.headerScale - layout.margin,
                    y: GameChromeLayout.stickerTarget.y * layout.headerScale))
            }
            .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
            .coordinateSpace(name: "spa")
            .coinPurse(game: SpaSim.gameID)
        }
    }

    private func start() {
        guard !started else { return }
        started = true
        sim.guidedWishes = true
        _ = SpaSound.shared
        if ProcessInfo.processInfo.arguments.contains("-spaDemo") {
            applyLaunchArguments()
        } else if let saved = SpaStorage.load() {
            sim.restore(saved)
            if saved.pendingBathCoins != nil { sim.save() }
            category = sim.selectedCategory
        } else {
            sim.prepareWarmBath()
        }
    }

    // MARK: - Optional Pictorial Spa Wish Shelf

    /// A silent, brief finish gag, drawn in front of both renderers without another timer.
    private func drawCleanNoseBubble(_ ctx: GraphicsContext) {
        let nose = SGeo.fromDoll(SGeo.nose)
        let radius: CGFloat = reduceMotion ? 27 : 27 + 3 * CGFloat(sin(sim.time * 5))
        let y = nose.y + sim.bob - 5
        let bubble = Path(ellipseIn: CGRect(x: nose.x - radius, y: y - radius,
                                            width: radius * 2, height: radius * 2))
        ctx.fill(bubble, with: .color(Theme.skyWash.opacity(0.92)))
        ctx.stroke(bubble, with: .color(Theme.skyShade), lineWidth: 4)
        ctx.fill(Path(ellipseIn: CGRect(x: nose.x - radius * 0.58, y: y - radius * 0.65,
                                        width: radius * 0.67, height: radius * 0.35)),
                 with: .color(.white))
        ctx.fill(Path(ellipseIn: CGRect(x: nose.x + radius * 0.37, y: y + radius * 0.22,
                                        width: radius * 0.28, height: radius * 0.28)),
                 with: .color(Theme.blush))
    }

    private var wishShelfOverlay: some View {
        TimelineView(.periodic(from: .now, by: 0.22)) { _ in
            let celebrating = sim.awaitingNextWish
            let wish = sim.activeWish
            let needsWater = !celebrating && sim.needsWaterForWish
            let waitingForWater = needsWater && sim.tapOn
            Button {
                // The periodic shelf may still be showing the previous frame.
                // A second quick touch must not perform a wish it hasn't shown.
                guard celebrating == sim.awaitingNextWish, wish == sim.activeWish,
                      needsWater == (!sim.awaitingNextWish && sim.needsWaterForWish) else { return }
                Sound.shared.play(.pop, volume: 0.55)
                Sound.shared.tap()
                if celebrating || sim.needsWaterForWish {
                    sim.openWish()
                } else {
                    sim.openWish()
                    performOneTap(wish.suggestedItem)
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                    category = sim.selectedCategory
                }
            } label: {
                HStack(spacing: 2) {
                    if celebrating {
                        ChromeIcon(name: wish.routineStep == 0 ? "arrow.counterclockwise" : "arrow.right", size: 34)
                            .foregroundStyle(Theme.eucalyptusShade)
                        ChromeIcon(name: "checkmark.circle.fill", size: 48)
                            .foregroundStyle(Theme.eucalyptusShade)
                            .frame(width: 76, height: 76)
                    } else if needsWater {
                        ChromeIcon(name: waitingForWater ? "hourglass" : "drop.fill", size: 42)
                            .foregroundStyle(Theme.ink)
                            .frame(width: 76, height: 76)
                    } else {
                        Canvas { ctx, size in
                            var g = ctx
                            g.translateBy(x: size.width / 2, y: size.height / 2)
                            SpaIconPainter.drawWish(wish, in: g)
                        }
                        .frame(width: 76, height: 76)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 7)
                .background(RoundedRectangle(cornerRadius: 18).fill(Theme.cream))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(waitingForWater ? Theme.timber : Theme.ink, lineWidth: 3))
                .overlay(alignment: .topTrailing) {
                    if !waitingForWater && !celebrating {
                        ChromeIcon(name: "chevron.right", size: 15)
                            .foregroundStyle(Theme.ink)
                            .padding(5)
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }
                }
                .background(alignment: .bottom) {
                    Capsule().fill(Theme.timberShade).frame(width: 108, height: 10).offset(y: 6)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(Squish())
            .disabled(waitingForWater)
            .accessibilityIdentifier("spa.wishShelf")
            .accessibilityLabel(celebrating ? (wish.routineStep == 0 ? "Play another bath routine" : "Next bath wish")
                                : (waitingForWater ? "The bath is filling" : (needsWater ? "Fill the bath" : "Do the pictured bath wish")))
            .overlay(alignment: .bottom) {
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { step in
                        Circle().fill(celebrating && (wish.routineStep == 0 || step < wish.routineStep)
                                          ? Theme.eucalyptusShade : (!celebrating && step == wish.routineStep ? Theme.pink : .white))
                            .frame(width: 10, height: 10)
                            .overlay(Circle().stroke(Theme.ink.opacity(0.4), lineWidth: 1))
                    }
                }
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Four always-visible stations and one row of tools

    private func stationRail(size: CGFloat) -> some View {
        GameTrayCard(cornerRadius: 30, paddingH: 10, paddingV: 10) {
            VStack(spacing: 10) {
                ForEach(SpaCategory.allCases) { tab in
                    let selected = category == tab
                    Button {
                        Sound.shared.play(.pop, volume: 0.55)
                        Sound.shared.tap()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                            category = tab
                            sim.selectedCategory = tab
                        }
                    } label: {
                        GameDockTile(size: size, selected: selected, cornerRadius: 22) {
                            Canvas { ctx, sz in
                                var g = ctx
                                g.translateBy(x: sz.width / 2, y: sz.height / 2)
                                g.scaleBy(x: size / 66, y: size / 66)
                                SpaIconPainter.drawCategory(tab, in: g)
                            }
                            .allowsHitTesting(false)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(Squish())
                    .accessibilityIdentifier("spa.station." + tab.rawValue)
                    .accessibilityLabel(tab.rawValue)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private func bottomDock(size: CGFloat) -> some View {
        GameTrayCard(cornerRadius: 32, paddingH: 14, paddingV: 10) {
            HStack(spacing: 10) {
                ForEach(SpaDockItem.items(for: category)) { item in
                    dockTile(item, size: size)
                }
            }
        }
    }

    private func dockTile(_ item: SpaDockItem, size: CGFloat) -> some View {
        let isHidden = carryingID == item.id
        let paper = SpaFlat.isAvailable ? Theme.cream : Color.white
        let treasure = SpaFlat.isAvailable ? Theme.lemonWash : Color(hex: 0xFFF7DC)
        return GameDockTile(size: size, tint: item.isTreasure ? treasure : paper, cornerRadius: 22) {
            if !isHidden {
                Canvas { ctx, sz in
                    var g = ctx
                    g.translateBy(x: sz.width / 2, y: sz.height / 2)
                    g.scaleBy(x: size / 78, y: size / 78)
                    item.drawIcon(in: g)
                }
                .allowsHitTesting(false)
            }
        }
        .accessibilityHidden(isHidden)
        .contentShape(Rectangle())
        .gesture(dockItemGesture(item))
        .accessibilityElement()
        .accessibilityLabel(item.spokenLabel)
        .accessibilityHint("Use this bath item without dragging")
        .accessibilityIdentifier("spa.tool." + item.id)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            guard carryingID == nil, !hand.active else { return }
            performOneTap(item)
            Sound.shared.tap()
        }
    }

    // MARK: - Gestures (Both Drag AND 1-Tap on Every Item!)

    enum DockRelease: Equatable { case tap, drop, ignore }

    static func dockRelease(item: String, carrying: String?, travel: CGFloat, sceneContact: Bool) -> DockRelease {
        if let carrying { return carrying == item ? .drop : .ignore }
        return !sceneContact && travel.isFinite && travel < 12 ? .tap : .ignore
    }

    private func dockItemGesture(_ item: SpaDockItem) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("spa"))
            .onChanged { v in
                let p = v.location
                let moved = hypot(v.translation.width, v.translation.height)
                guard carryingID == item.id || (carryingID == nil && !hand.active) else { return }
                if carryingID == nil {
                    guard moved.isFinite, moved >= 12 else { return }
                    carryingID = item.id
                    Sound.shared.tap()
                    if let thing = item.thing {
                        let id = sim.spawnThing(thing, at: p, held: true)
                        sim.hand = .thing(id)
                        sim.handP = p
                    } else if let tool = item.tool {
                        sim.pickUp(tool, finger: p, lifted: Self.lifted(p, tool))
                    }
                }
                if let tool = item.tool {
                    sim.carry(finger: p, lifted: Self.lifted(p, tool))
                } else {
                    sim.handMoved(p, dt: 1.0 / 60)
                }
            }
            .onEnded { v in
                let p = v.location
                switch Self.dockRelease(item: item.id, carrying: carryingID,
                                        travel: hypot(v.translation.width, v.translation.height), sceneContact: hand.active) {
                case .ignore: return
                case .tap:
                    performOneTap(item)
                    Sound.shared.tap()
                    return
                case .drop: break
                }
                if let tool = item.tool {
                    sim.carry(finger: p, lifted: Self.lifted(p, tool))
                    sim.release()
                } else {
                    sim.handEnded(p, tap: false)
                }
                carryingID = nil
            }
    }

    private func performOneTap(_ item: SpaDockItem) {
        switch item {
        case .bomb(let k):
            sim.dropIn(.bomb(k))
        case .soap:
            sim.squirtBubbleBath()
        case .sponge(let tint):
            sim.applyNextFoamStyle(tint: tint)
        case .shower:
            sim.triggerQuickShower()
        case .mask(let kind):
            sim.applyFullMask(kind)
        case .cucumbers:
            if sim.activeWish == .cucumbers && !sim.awaitingNextWish { sim.putCucumbersOn() }
            else { sim.toggleCucumbers() }
        case .towel:
            sim.applyCozyTowel()
        case .sheepTowel:
            sim.toggleSheepTowel()
        case .mist:
            sim.spritzMistBurst()
        case .toy(let k):
            sim.dropIn(.toy(k))
        case .wand:
            sim.blowWandBurst()
        }
    }

    private var sceneGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("spa"))
            .onChanged { v in
                let p = v.location
                let now = Date()
                if !hand.active {
                    guard carryingID == nil else { return }
                    hand.active = true
                    hand.strayed = false
                    hand.startAt = now
                    hand.lastAt = now
                    sim.handBegan(p)
                } else {
                    if !hand.strayed && hypot(v.translation.width, v.translation.height) >= 14 {
                        hand.strayed = true
                    }
                    let dt = CGFloat(max(1.0 / 120, now.timeIntervalSince(hand.lastAt)))
                    hand.lastAt = now
                    sim.handMoved(p, dt: dt)
                }
            }
            .onEnded { v in
                let p = v.location
                let moved = hypot(v.translation.width, v.translation.height)
                guard hand.active else { return }
                let tap = !hand.strayed && moved < 14 && Date().timeIntervalSince(hand.startAt) < 0.45
                sim.handEnded(p, tap: tap)
                hand.active = false
            }
    }

    static func lifted(_ p: CGPoint, _ tool: SpaTool) -> CGPoint {
        FingerLift.point(p, lift: lift(tool), bottom: GameChromeLayout.height, width: GameChromeLayout.width)
    }

    static func lift(_ tool: SpaTool) -> CGFloat {
        switch tool {
        case .wand, .mask: return FingerLift.tool
        case .shower: return FingerLift.pour
        case .sponge, .towel: return FingerLift.grip
        case .soap, .mist: return FingerLift.carry(below: 50)
        case .cucumbers, .sheepTowel: return FingerLift.item
        }
    }

    // MARK: - Screenshot hooks

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-spaDemo") else { return }
        Coins.shared.demo = true
        StickerBook.shared.demo = true
        let mode = i + 1 < args.count ? args[i + 1] : "bath"
        sim.showcase(mode)
    }
}

struct SpaWishBubble<Content: View>: View {
    var size: CGFloat = 86
    let content: () -> Content
    @State private var bob = false

    init(size: CGFloat = 86, @ViewBuilder content: @escaping () -> Content) {
        self.size = size
        self.content = content
    }

    var body: some View {
        ZStack {
            // Tail dots step down-left toward the doll's head instead of straight down into empty tile wall.
            Circle()
                .fill(SpaFlat.isAvailable ? Theme.cream : .white)
                .frame(width: size * 0.18, height: size * 0.18)
                .overlay(Circle().stroke(Theme.blush, lineWidth: 2.5))
                .offset(x: -size * 0.42, y: size * 0.40)

            Circle()
                .fill(SpaFlat.isAvailable ? Theme.cream : .white)
                .frame(width: size * 0.11, height: size * 0.11)
                .overlay(Circle().stroke(Theme.blush, lineWidth: 2))
                .offset(x: -size * 0.62, y: size * 0.56)

            ZStack {
                Circle()
                    .fill(SpaFlat.isAvailable ? Theme.cream : .white)
                content()
                    .padding(size * 0.14)
            }
            .frame(width: size, height: size)
            .overlay(Circle().stroke(Theme.blush, lineWidth: 3.5))
            .shadow(color: SpaFlat.isAvailable ? Color(hex: 0xD8C5A3) : Theme.ink.opacity(0.14),
                    radius: SpaFlat.isAvailable ? 0 : 8, y: 4)
        }
        .offset(y: bob ? -4 : 3)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                bob = true
            }
        }
    }
}

extension SpaSim {
    /// Sets up a bath in progress for screenshots and tests.
    func showcase(_ what: String) {
        quiet = true
        demo = true
        prepareWarmBath()
        for k in fog.indices { fog[k] = 0.78 }
        _ = spawnThing(.toy(.boat), at: CGPoint(x: 690, y: level - 16), held: false)
        switch what {
        case "bomb":
            _ = spawnThing(.bomb(.galaxy), at: CGPoint(x: 520, y: level + 28), held: false)
            if let j = things.indices.last { things[j].wetFor = 2; things[j].fizz = 0.7 }
            for _ in 0..<180 { step(dt: 1.0 / 60) }
        case "mask":
            applyFullMask(.strawberry)
            putCucumbersOn()
        case "foam":
            applyNextFoamStyle(tint: .cloud)
        case "wand":
            blowWandBurst()
            pickUp(.wand, finger: CGPoint(x: 680, y: 460), lifted: CGPoint(x: 640, y: 360))
        case "towel":
            applyCozyTowel()
        default:
            tapOn = true
            flow = 1
            handleTurn = 1
            for _ in 0..<120 { step(dt: 1.0 / 60) }
        }
        for _ in 0..<24 { step(dt: 1.0 / 60) }
    }
}
