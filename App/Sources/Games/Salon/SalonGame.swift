import SwiftUI

// MARK: - Hair Salon (a game in the drawer)
//
// A client sits in the salon chair with messy hair (sometimes with a leaf or a twig in it). She can
// comb it, wash it (shampoo foam and a shower), towel it, blow-dry it, straighten it, curl it, cut it
// (the pieces fall and pile up on the floor), dye it (14 colors, rainbow, or back to natural), add
// glitter, grow it back with a magic potion, and put in bows, clips, flowers, scrunchies (which
// gather the hair into ponytails, braids, and buns) and Dress Up hats and crowns. The camera puts the
// look on the photo wall (the last 30); tapping a photo brings that client back. Everything is open; no words.
//
// The hair is a physics simulation (SalonHair.swift) drawn as fine strands (SalonPaint.swift); the
// client's face is the Dress Up art.
// Sounds: tools/salon/sounds.py -> App/Resources/Games/Salon/*.wav.

enum SalonGame {
    static let id = "salon"
    static let entry = GameEntry(
        id: id,
        title: "Salon",
        tint: Color(hex: 0xD4829C),
        icon: { AnyView(SalonTileIcon()) },
        play: { exit in AnyView(SalonView(exit: exit)) },
        stickers: SalonFind.stickers
    )
}

// MARK: - Saves

final class SalonStore: ObservableObject {
    static let maxPhotos = 30
    static func wallHasSpace(_ count: Int) -> Bool { count >= 0 && count < maxPhotos }
    @Published private(set) var photos: [SalonVisit]

    init() {
        photos = GameStorage.load([SalonVisit].self, game: SalonGame.id, file: "photos.json") ?? []
    }

    static func loadCurrent() -> SalonVisit? {
        GameStorage.load(SalonVisit.self, game: SalonGame.id, file: "current.json")
    }

    @discardableResult
    static func saveCurrent(_ v: SalonVisit) -> Bool {
        var c = v
        c.saved = Date()
        return GameStorage.save(c, game: SalonGame.id, file: "current.json")
    }

    @discardableResult
    func addPhoto(_ v: SalonVisit) -> Bool {
        var p = v
        p.id = UUID()
        p.pendingCredit = nil
        p.saved = Date()
        guard Self.wallHasSpace(photos.count) else { return false }
        let next = [p] + photos
        guard GameStorage.save(next, game: SalonGame.id, file: "photos.json") else { return false }
        photos = next
        return true
    }

    @discardableResult
    func deletePhoto(id: UUID) -> Bool {
        let next = photos.filter { $0.id != id }
        guard GameStorage.save(next, game: SalonGame.id, file: "photos.json") else { return false }
        photos = next
        SalonPortrait.evict(id: id)
        return true
    }
}

// MARK: - Portraits (photo wall and drawer tile)

enum SalonPortrait {
    private static var sims: [UUID: HairSim] = [:]

    static func sim(for v: SalonVisit) -> HairSim {
        if let s = sims[v.id] { return s }
        if sims.count > 40 { sims.removeAll() }
        let s = HairSim(save: v.hair, palette: SalonWorld.hairPalette)
        sims[v.id] = s
        return s
    }

    static func evict(id: UUID) {
        sims.removeValue(forKey: id)
    }

    /// Draws a client with her hair, standing still, into `ctx` (already in doll coordinates).
    static func paint(look: Look, sim: HairSim, cape: Int, in ctx: GraphicsContext) {
        paint(look: look, e: .normal, sim: sim, cape: cape, t: 0.3, client: ctx, art: ctx, foam: false)
    }

    /// Her, the chair, the cape and her hair, turned however far she is turned. `client` hops with her,
    /// `art` doesn't (cut hair on the floor).
    static func paint(look: Look, e: Expression, sim: HairSim, cape: Int, t: Double, client: GraphicsContext,
                      art: GraphicsContext, foam: Bool) {
        let yaw = sim.yaw
        SalonFurniture.drawChairBack(yaw: yaw, in: client)
        ClientPainter.drawTurned(look, e, z: 0...9, yaw: yaw, in: client)
        HairPainter.drawBack(sim, in: client)
        for p in sim.pieces where !p.front { HairPainter.draw(p, in: art) }
        // The legacy client omits the DressUp body. Bridge chin and collar
        // behind the shared face, using this look's exact skin swatch.
        if SalonFlat.isAvailable, let skin = DressUpArt.shared.skin[safe: look.skin] {
            let width = 52 * SalonBody.bodyScale(yaw)
            client.fill(Path(CGRect(x: 300 - width / 2, y: 387, width: width, height: 59)),
                        with: .color(skin.color))
        }
        ClientPainter.drawTurned(look, e, z: 10...45, yaw: yaw, scalp: sim, in: client)
        SalonFurniture.drawCape(color: ClipPainter.clipColor(cape), yaw: yaw, in: client)
        HairPainter.drawFront(sim, in: client)
        ClientPainter.drawTurned(look, e, z: 46...200, yaw: yaw, in: client)
        ClipPainter.drawAll(sim, in: client)
        if foam { HairPainter.drawFoam(sim, in: client) }
        HairPainter.drawFlakes(sim, t: t, in: client)
        SalonFlat.shared?.arms(yaw: yaw, in: client)
        for p in sim.pieces where p.front { HairPainter.draw(p, in: art) }
    }

    static func lookWithHat(_ v: SalonVisit) -> Look {
        var l = v.look
        l.picks["hat"] = v.hat
        return l
    }
}

struct SalonPortraitView: View {
    let visit: SalonVisit
    var box = CGRect(x: 60, y: 70, width: 480, height: 560)

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            ArtPainter.fit(&g, box: box, into: size)
            SalonPortrait.paint(look: SalonPortrait.lookWithHat(visit), sim: SalonPortrait.sim(for: visit), cape: visit.cape, in: g)
        }
    }
}

/// The drawer tile shows her latest client with a crisp miniature pink scissors & sparkle badge
/// so Hair Salon immediately stands out from Dress Up.
struct SalonTileIcon: View {
    private static var cached: (key: String, look: Look, sim: HairSim, cape: Int)?

    var body: some View {
        let t = SalonTileIcon.current()
        ZStack {
            Canvas { ctx, size in
                var g = ctx
                ArtPainter.fit(&g, box: CGRect(x: 96, y: 96, width: 408, height: 440), into: size)
                SalonPortrait.paint(look: t.look, sim: t.sim, cape: t.cape, in: g)
            }
            .padding(-16)

            Canvas { ctx, size in
                let side = min(size.width, size.height)
                let r = side * 0.21
                let center = CGPoint(x: size.width - r - side * 0.04, y: size.height - r - side * 0.04)
                let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))

                var badgeCtx = ctx
                badgeCtx.addFilter(.shadow(color: Theme.ink.opacity(0.24), radius: SalonFlat.isAvailable ? 0 : side * 0.03, x: 0, y: side * 0.02))
                StorybookArt.fillAndStroke(badgeCtx, circle, fill: SalonFlat.isAvailable ? Theme.cream : .white, stroke: Theme.pink, width: max(2.2, side * 0.028))

                var sc = ctx
                sc.translateBy(x: center.x, y: center.y)
                sc.rotate(by: .degrees(-20))
                let scScale = (r * 1.48) / 100
                sc.scaleBy(x: scScale, y: scScale)
                sc.translateBy(x: -50, y: -50)
                SalonToolArt.draw(.scissors, dye: RGB(1, 0.56, 0.72), open: 0.72, in: sc)

                StorybookArt.sparkle(
                    ctx,
                    at: CGPoint(x: center.x - r * 0.92, y: center.y - r * 0.72),
                    radius: max(3.5, side * 0.055),
                    color: Theme.lemon
                )
                StorybookArt.sparkle(
                    ctx,
                    at: CGPoint(x: center.x + r * 0.78, y: center.y - r * 0.92),
                    radius: max(2.8, side * 0.04),
                    color: Theme.pink
                )
            }
            .allowsHitTesting(false)
        }
    }

    static func current() -> (look: Look, sim: HairSim, cape: Int) {
        let v = SalonStore.loadCurrent()
        let key = v.map { "\($0.id)-\($0.saved.timeIntervalSince1970)" } ?? "starter"
        if let c = cached, c.key == key { return (c.look, c.sim, c.cape) }
        let made: (Look, HairSim, Int)
        if let v {
            made = (SalonPortrait.lookWithHat(v), HairSim(save: v.hair, palette: SalonWorld.hairPalette), v.cape)
        } else {
            let c = SalonWorld.makeClient(seed: 21)
            made = (c.0, c.1, 15)
        }
        cached = (key, made.0, made.1, made.2)
        return made
    }
}

// MARK: - The salon

struct SalonLayout {
    static let bottomInset: CGFloat = 44
    let width: CGFloat
    let toolSize: CGFloat
    let columns: Int
    let headerScale: CGFloat
    let trayScale: CGFloat

    init(viewport: CGSize) {
        let scale = GameStageMap(size: viewport).scale
        width = max(GameChromeLayout.width, viewport.width / scale)
        let target = ceil(48 / scale)
        toolSize = max(86, target)
        headerScale = max(1, target / 64)
        trayScale = max(1, target / 68)
        columns = 6 * toolSize + 70 <= 834 - 94 * headerScale - Self.bottomInset ? 2 : 3
    }

    var top: CGFloat { 94 * headerScale }
    var height: CGFloat { 834 - top - Self.bottomInset }
    var margin: CGFloat { (width - 1024) / 2 }
    var shelfRight: CGFloat { 14 - margin + CGFloat(columns) * (toolSize + 10) + 10 }
    var trayLeft: CGFloat { 1024 + margin - 14 - 258 * trayScale }
    var wishSize: CGFloat { max(98, toolSize) }
}

enum SalonContact: String, CaseIterable {
    case left = "left side", crown = "crown", right = "right side"
    var point: HairV {
        switch self {
        case .left: return HairV(187, 226)
        case .crown: return HairV(300, 146)
        case .right: return HairV(413, 226)
        }
    }
}

struct SalonView: View {
    let exit: () -> Void
    @StateObject private var store = SalonStore()
    @State private var world: SalonWorld
    @State private var tool: SalonTool?
    @State private var dye = 0
    @State private var glitter = 0
    @State private var hat: String?
    @State private var showPhotos = false
    @State private var showBook = false
    @State private var flash = 0.0
    @State private var burstID = 0
    @State private var pressStart: (tool: SalonTool, wasSelected: Bool)?
    @State private var sideTie = 0
    @State private var draggingFromHair = false
    @State private var overReturnBadge = false
    @State private var carryingFromTray = false
    @State private var suppressClipTapUntil = Date.distantPast
    @State private var canUndo = false
    @State private var isTurned = false
    /// A quick tap on her hair with a tool picked: the tool does that spot by itself (see `ToolTap`).
    @State private var auto = AutoTool()
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var saveNotice: String?

    private let autosave = Timer.publish(every: 8, on: .main, in: .common).autoconnect()

    init(exit: @escaping () -> Void) {
        self.exit = exit
        let w = SalonWorld(visit: SalonStore.loadCurrent())
        _world = State(initialValue: w)
        _hat = State(initialValue: w.hat)
        _canUndo = State(initialValue: w.canUndo)
        _isTurned = State(initialValue: w.isTurnedFromFront)
    }

    private func syncUI() {
        canUndo = world.canUndo
        isTurned = world.isTurnedFromFront
    }

    static let trayBottomInset = SalonLayout.bottomInset
    static let returnDropPoint = CGPoint(x: SalonWorld.defaultCenterX, y: GameChromeLayout.dockY)

    static func turnButtonY(floorDesign: CGFloat) -> CGFloat {
        min(726, floorDesign - 46)
    }

    var body: some View {
        ZStack {
            GeometryReader { viewport in
                salon(SalonLayout(viewport: viewport.size))
            }
            .accessibilityHidden(showBook || showPhotos)

            if showPhotos {
                SalonPhotoWall(
                    store: store,
                    onPick: { v in
                        guard backupStyledClientIfNeeded() else { return }
                        SalonSound.shared.play(.chime, volume: 0.6)
                        select(nil)
                        world.load(v)
                        hat = world.hat
                        syncUI()
                        withAnimation(.easeInOut(duration: 0.3)) { showPhotos = false }
                    },
                    onDelete: { id in
                        Sound.shared.play(.whoosh, volume: 0.45)
                        Sound.shared.tap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                            if !store.deletePhoto(id: id) {
                                saveNotice = "The picture is still on the wall. Check free space and try again."
                            }
                        }
                    },
                    onClose: {
                        withAnimation(.easeInOut(duration: 0.3)) { showPhotos = false }
                    }
                )
                .transition(.opacity)
                .zIndex(4)
            }

            if showBook {
                StickerBookView(game: SalonGame.id) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .ignoresSafeArea(.container, edges: .vertical)
        .transaction { if reduceMotion { $0.animation = nil } }
        .alert("Salon save needs attention", isPresented: Binding(
            get: { saveNotice != nil }, set: { if !$0 { saveNotice = nil } }
        )) { Button("Keep playing", role: .cancel) { saveNotice = nil } } message: {
            Text(saveNotice ?? "")
        }
        .onAppear {
            if world.hasPendingCredit { creditStyledVisit() }
        }
        .onDisappear {
            auto.cancel()
            SalonSound.shared.stopAll()
            saveCurrent()
        }
        .onReceive(autosave) { _ in
            if world.changed {
                world.changed = !saveCurrent()
            }
        }
        .onChange(of: phase) { p in
            if p != .active {
                auto.cancel()
                SalonSound.shared.stopAll()
                saveCurrent()
            }
        }
    }

    private func salon(_ layout: SalonLayout) -> some View {
        GameStage(background: { SalonBackdropView() }) {
            ZStack {
                stage(layout)
                HStack(alignment: .top, spacing: 0) {
                    TimelineView(.periodic(from: .now, by: 0.25)) { _ in
                        shelf(layout)
                    }
                    Spacer(minLength: 0)
                    if let t = tool, t.hasTray {
                        tray(t, layout: layout)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .frame(width: layout.width - 28, height: layout.height, alignment: .top)
                .position(x: 512, y: layout.top + layout.height / 2)

                turnButtons(size: layout.toolSize)

                visitorShelf
                    .scaleEffect(layout.wishSize / 82)
                    .position(x: max(180, layout.shelfRight + layout.wishSize * 0.65),
                              y: layout.top + layout.wishSize / 2 + 8)

                if draggingFromHair {
                    ReturnDropBadge(hovered: overReturnBadge)
                        .position(SalonView.returnDropPoint)
                        .transition(.scale.combined(with: .opacity))
                        .allowsHitTesting(false)
                }

                GameTopBar(
                    gameID: SalonGame.id,
                    showStickerBook: true,
                    showCoins: true,
                    onExit: {
                        auto.cancel()
                        SalonSound.shared.stopAll()
                        if saveCurrent() { exit() }
                        else { saveNotice = "Keep the salon open and check free space before leaving." }
                    },
                    onStickerBook: {
                        auto.cancel()
                        SalonSound.shared.stopAll()
                        saveCurrent()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            showBook = true
                        }
                    },
                    trailing: {
                        HStack(spacing: 12) {
                            RoundButton(
                                symbol: "arrow.uturn.backward",
                                tint: Theme.sky,
                                size: GameChromeLayout.buttonSize
                            ) {
                                _ = world.undo()
                                syncUI()
                            }

                            .disabled(!canUndo)
                            .accessibilityLabel("Undo")

                            SalonMyDollButton(size: GameChromeLayout.buttonSize) {
                                switchToMyDoll()
                            }
                            .accessibilityLabel("My Doll")

                            RoundButton(
                                symbol: "person.crop.circle.badge.plus",
                                tint: Theme.lilac,
                                size: GameChromeLayout.buttonSize
                            ) {
                                switchToNewClient()
                            }
                            .accessibilityLabel("New Client")

                            RoundButton(
                                symbol: "camera.fill",
                                tint: Theme.pink,
                                size: GameChromeLayout.buttonSize
                            ) {
                                snap()
                            }
                            .accessibilityLabel("Take Photo")

                            ZStack(alignment: .topTrailing) {
                                RoundButton(
                                    symbol: "photo.on.rectangle.angled",
                                    tint: Theme.mintShade,
                                    size: GameChromeLayout.buttonSize
                                ) {
                                    Sound.shared.play(.pop)
                                    Sound.shared.tap()
                                    auto.cancel()
                                    withAnimation(.easeInOut(duration: 0.3)) { showPhotos = true }
                                }
                                .accessibilityLabel("Photo Wall")

                                if !store.photos.isEmpty {
                                    Text("\(store.photos.count)")
                                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(minWidth: 26, minHeight: 26)
                                        .background(Circle().fill(Theme.pink))
                                        .overlay(Circle().stroke(.white, lineWidth: 2))
                                        .offset(x: 6, y: -5)
                                        .allowsHitTesting(false)
                                }
                            }
                        }
                    }
                )
                .frame(width: layout.width / layout.headerScale)
                .environment(\.playCanvasScale, 0.75) // Header already scales its 64-point buttons to at least 48 screen points.
                .scaleEffect(layout.headerScale, anchor: .top)

                if burstID > 0 && !reduceMotion {
                    SparkleBurst(colors: [.white, Theme.lemon, Theme.pink, Theme.lilac], count: 16, radius: 240)
                        .id(burstID)
                        .position(world.toDesign(HairV(300, 300)))
                }

                Color.white.opacity(flash).allowsHitTesting(false)

                StickerToast(game: SalonGame.id, target: CGPoint(
                    x: GameChromeLayout.stickerTarget.x * layout.headerScale - layout.margin,
                    y: GameChromeLayout.stickerTarget.y * layout.headerScale))
            }
            .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
            .coordinateSpace(name: "salon")
            .coinPurse(game: SalonGame.id)
            .onAppear {
                world.centerX = SalonWorld.defaultCenterX
                _ = SalonSound.shared
                applyLaunchArguments()
                syncUI()
            }
        }
    }

    @discardableResult
    private func saveCurrent() -> Bool {
        SalonStore.saveCurrent(world.visit(positions: true))
    }

    private func storePortrait() -> Bool {
        guard SalonStore.wallHasSpace(store.photos.count) else {
            saveNotice = "The wall is full. Open the photo wall and choose a picture to remove before saving another."
            return false
        }
        guard store.addPhoto(world.visit(positions: true)) else {
            saveNotice = "Your hairstyle is still in the chair. Check free space and try again."
            return false
        }
        return true
    }

    /// Auto-saves an edited client to the photo wall before switching away so no hairstyle is ever lost.
    private func backupStyledClientIfNeeded() -> Bool {
        if world.hasBeenStyled && !world.savedSinceStyle {
            guard storePortrait() else { return false }
            world.markSavedToWall()
        }
        return creditStyledVisit()
    }

    @discardableResult
    private func creditStyledVisit() -> Bool {
        guard world.requestCredit() else { return true }
        let visit = world.visit(positions: true)
        guard SalonStore.saveCurrent(visit),
              Coins.shared.earnOnce(4, receipt: visit.id, game: SalonGame.id, from: CGPoint(x: 512, y: 360)) else {
            saveNotice = "Your hairstyle is still here. Try saving again to collect the coins."
            return false
        }
        _ = world.consumeCoinReward()
        saveCurrent()
        return true
    }

    private func switchToNewClient() {
        auto.cancel()
        select(nil)
        SalonSound.shared.play(.chime, volume: 0.6)
        Sound.shared.play(.whoosh, volume: 0.5)
        Sound.shared.tap()
        guard backupStyledClientIfNeeded() else { return }
        saveCurrent()
        world.newClient()
        hat = nil
        syncUI()
        saveCurrent()
    }

    private func switchToMyDoll() {
        auto.cancel()
        select(nil)
        SalonSound.shared.play(.chime, volume: 0.65)
        Sound.shared.play(.sparkle, volume: 0.55)
        Sound.shared.tap()
        guard backupStyledClientIfNeeded() else { return }
        saveCurrent()
        world.loadMyDoll()
        hat = nil
        world.cheer()
        burstID += 1
        syncUI()
        saveCurrent()
    }

    private func isOverReturnDrop(finger p: CGPoint) -> Bool {
        let badge = SalonView.returnDropPoint
        if hypot(p.x - badge.x, p.y - badge.y) < 76 { return true }
        if let item = world.draggedItemDesignPoint, hypot(item.x - badge.x, item.y - badge.y) < 76 { return true }
        return false
    }

    private func isOverRightTray(_ p: CGPoint, layout: SalonLayout) -> Bool {
        guard let t = tool, t.hasTray else { return false }
        return p.x >= layout.trayLeft
    }

    // MARK: Stage

    private func stage(_ layout: SalonLayout) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: showPhotos || showBook || phase != .active)) { tl in
            Canvas { ctx, s in
                world.frame(at: tl.date)
                ctx.translateBy(x: layout.margin, y: 0)
                world.draw(ctx, size: s, now: tl.date)
            }
        }
        .frame(width: layout.width, height: GameChromeLayout.height)
        .accessibilityChildren {
            if let t = tool, t != .clips {
                ForEach(SalonContact.allCases, id: \.rawValue) { spot in
                    Button(AccessColor.words(t.rawValue) + " " + spot.rawValue) {
                        guard !auto.running, world.finger == nil else { return }
                        let p = world.toDesign(spot.point)
                        if t == .scissors { world.tapSnip(at: p); syncUI() }
                        else { autoDo(at: p) }
                    }
                    .accessibilityIdentifier("salon.contact." + spot.rawValue)
                }
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("salon"))
                .onChanged { v in
                    if auto.running { auto.cancel() }
                    if world.finger == nil { world.press(v.location) } else { world.move(v.location) }
                    let dragging = world.isDraggingFromHair
                    if dragging != draggingFromHair {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                            draggingFromHair = dragging
                        }
                    }
                    let hovered = dragging && (isOverReturnDrop(finger: v.location) || isOverRightTray(v.location, layout: layout))
                    if hovered != overReturnBadge {
                        overReturnBadge = hovered
                    }
                }
                .onEnded { v in
                    let wasTap = !world.exceededTapSlop && ToolTap.isTap(v.translation)
                    let discard = draggingFromHair && (isOverReturnDrop(finger: v.location) || isOverRightTray(v.location, layout: layout))
                    world.finishGesture(at: v.location, discarding: discard, tap: wasTap)
                    if draggingFromHair || overReturnBadge {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                            draggingFromHair = false
                            overReturnBadge = false
                        }
                    }
                    if let t = tool, t != .clips, wasTap {
                        if t == .scissors {
                            world.tapSnip(at: v.location)
                        } else {
                            autoDo(at: v.location)
                        }
                    }
                    syncUI()
                }
        )
    }

    /// The picked tool does the spot she tapped by itself: a little rub there, through the same hands.
    private func autoDo(at spot: CGPoint) {
        let f = world.fingerFor(tip: spot)
        let w = world
        auto.run(from: CGPoint(x: f.x + 70, y: f.y + 90), to: f,
                 step: { q in if w.finger == nil { w.press(q) } else { w.move(q) } },
                 end: { _ in w.release(); syncUI() })
    }

    // MARK: Turning the chair

    /// Arrows on each side of the chair base spin her around, so she can do the back and sides too.
    private func turnButtons(size: CGFloat) -> some View {
        let y = SalonView.turnButtonY(floorDesign: world.floorDesign)
        return ZStack {
            RoundButton(symbol: "arrow.counterclockwise", tint: Theme.lilac, size: size) {
                Sound.shared.tap()
                world.turn(-1)
                syncUI()
            }
            .position(x: world.centerX - 200, y: y)
            .accessibilityLabel("Turn chair left")
            if isTurned {
                RoundButton(symbol: "face.smiling.inverse", tint: Theme.pink, size: size) {
                    Sound.shared.tap()
                    world.faceFront()
                    syncUI()
                }
                .position(x: world.centerX, y: y)
                .accessibilityLabel("Face Front")
                .transition(.scale.combined(with: .opacity))
            }
            RoundButton(symbol: "arrow.clockwise", tint: Theme.lilac, size: size) {
                Sound.shared.tap()
                world.turn(1)
                syncUI()
            }
            .position(x: world.centerX + 200, y: y)
            .accessibilityLabel("Turn chair right")
        }
    }

    // MARK: Camera snap

    private func snap() {
        guard storePortrait() else { return }
        SalonSound.shared.play(.shutter, volume: 0.8)
        Sound.shared.play(.sparkle, volume: 0.6)
        Sound.shared.tap()
        world.cheer()

        world.markSavedToWall()
        SalonFind.salonStar.unlock()
        _ = creditStyledVisit()
        burstID += 1
        flash = reduceMotion ? 0 : 0.9
        withAnimation(.easeOut(duration: 0.5)) { flash = 0 }
    }

    // The request is supported by a timber shelf beside the chair, never over her face.
    private var visitorShelf: some View {
        TimelineView(.periodic(from: .now, by: 0.16)) { _ in
            let action = world.visitorAction
            if action != nil || world.visitorDelighted {
                Button {
                    if world.visitorDelighted {
                        switchToNewClient()
                    } else if let action {
                        guide(action)
                    }
                } label: {
                    VStack(spacing: 3) {
                        if let action {
                            if action == .clip {
                                Canvas { ctx, size in
                                    var g = ctx
                                    g.translateBy(x: size.width / 2, y: size.height / 2)
                                    g.scaleBy(x: 0.9, y: 0.9)
                                    ClipPainter.draw(.bow, color: 3, in: g)
                                }
                                .frame(width: 60, height: 50)
                            } else {
                                SalonToolPicture(tool: action.tool, dye: naturalHairColor, rainbow: false, open: 0.6)
                                    .frame(width: 61, height: 54)
                            }
                            HStack(spacing: 7) {
                                ForEach(world.routine.tasks.indices, id: \.self) { index in
                                    Circle().fill(index < world.routine.progress ? Theme.eucalyptusShade :
                                                    (index == world.routine.progress ? Theme.lemonShade : Theme.ledge))
                                        .frame(width: 7, height: 7)
                                }
                            }
                        } else {
                            ChromeIcon(name: "arrow.right", size: 37).foregroundStyle(Theme.eucalyptusShade)
                        }
                    }
                    .frame(width: 92, height: 82)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Theme.cream))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.ink, lineWidth: 3))
                    .overlay(alignment: .topTrailing) {
                        if action != nil {
                            ChromeIcon(name: "chevron.right", size: 15)
                                .foregroundStyle(Theme.ink)
                                .padding(5)
                                .accessibilityHidden(true)
                                .allowsHitTesting(false)
                        }
                    }
                    .background(alignment: .bottom) {
                        Capsule().fill(Theme.timberShade).frame(width: 103, height: 9).offset(y: 5)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(Squish())
                .accessibilityIdentifier("salon.visitorWish")
                .accessibilityLabel(action?.label ?? "Next salon client")
            }
        }
    }

    // A second tap demonstrates the tool through the same contact path as free play.
    private func guide(_ action: SalonVisitorAction) {
        guard !auto.running, world.finger == nil else { return }
        if tool != action.tool { select(action.tool) }
        switch action {
        case .clip:
            placeForHer(.clip(.bow, 3))
            syncUI()
        case .comb: autoDo(at: world.toDesign(HairV(413, 226)))
        case .rinse: autoDo(at: world.toDesign(HairV(300, 80)))
        }
    }

    // MARK: Tool shelf

    private var naturalHairColor: RGB {
        SalonWorld.hairPalette[safe: world.look.hair] ?? RGB(0.42, 0.27, 0.2)
    }

    private func shelf(_ layout: SalonLayout) -> some View {
        let tools = SalonTool.allCases
        let columns = layout.columns
        let rows = (tools.count + columns - 1) / columns
        return GameTrayCard(cornerRadius: 28, paddingH: 10, paddingV: 10) {
            VStack(spacing: 10) {
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: 10) {
                        ForEach(tools[(row * columns)..<min(tools.count, (row + 1) * columns)]) { t in
                            toolButton(t, layout: layout)
                        }
                    }
                }
            }
        }
    }

    private func toolButton(_ t: SalonTool, layout: SalonLayout) -> some View {
        let on = tool == t
        let isRainbowDye = t == .dye && dye == SalonWorld.rainbowIndex
        let brushColor = SalonView.swatch(dye, natural: naturalHairColor)
        return GameDockTile(size: layout.toolSize, selected: on,
                            tint: SalonFlat.isAvailable ? Theme.cream : .white,
                            cornerRadius: 22) {
            SalonToolPicture(tool: t, dye: brushColor, rainbow: isRainbowDye, open: 0.6)
                .padding(8)
        }
        .contentShape(Rectangle())
        .accessibilityElement()
        .accessibilityLabel(t.rawValue)
        .accessibilityIdentifier("salon.tool." + t.rawValue)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityHint(t == .clips ? "Choose an accessory to put it in the hair." : "Choose a hair area to use this tool.")
        .accessibilityAction { select(on ? nil : t) }
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .named("salon"))
                .onChanged { v in
                    if pressStart == nil {
                        pressStart = (t, tool == t)
                        if tool != t { select(t) }
                    }
                    // dragging a tool off the shelf uses it straight away
                    if v.location.x > layout.shelfRight + 10 {
                        if world.finger == nil { world.press(v.location) } else { world.move(v.location) }
                    }
                }
                .onEnded { v in
                    let start = pressStart
                    pressStart = nil
                    if world.finger != nil { world.finishGesture(at: v.location); syncUI(); return }
                    let tapped = abs(v.translation.width) < 12 && abs(v.translation.height) < 12
                    if tapped, let s = start, s.wasSelected, s.tool == t { select(nil) }
                }
        )
    }

    private func select(_ t: SalonTool?) {
        Sound.shared.play(.pop, volume: 0.6)
        Sound.shared.tap()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { tool = t }
        world.tool = t
        world.dyeColor = dye
        world.glitterColor = glitter
    }

    // MARK: Trays

    static func swatch(_ i: Int, natural: RGB = RGB(0.42, 0.27, 0.2)) -> RGB {
        if i < SalonWorld.dyeColors.count { return SalonWorld.dyeColors[i] }
        if i == SalonWorld.naturalIndex { return natural }
        return SalonWorld.dyeColors[0]
    }

    @ViewBuilder
    private func tray(_ t: SalonTool, layout: SalonLayout) -> some View {
        let height = layout.height / layout.trayScale
        return GameTrayCard(cornerRadius: 28, paddingH: 12, paddingV: 12) {
            Group {
                if t == .clips {
                    clipTray(layout)
                } else {
                    ScrollView(.vertical) {
                        if t == .dye { dyeTray } else { glitterTray }
                    }
                }
            }
            .frame(width: 234, height: height - 24)
        }
        .scaleEffect(layout.trayScale)
        .frame(width: 258 * layout.trayScale, height: layout.height)
    }

    private var dyeTray: some View {
        let n = SalonWorld.dyeColors.count + 2
        let cols = Array(repeating: GridItem(.fixed(68), spacing: 10), count: 3)
        return LazyVGrid(columns: cols, spacing: 10) {
            ForEach(0..<n, id: \.self) { i in
                Button {
                    dye = i
                    world.dyeColor = i
                    Sound.shared.play(.pop, volume: 0.5)
                    Sound.shared.tap()
                } label: {
                    DyeSwatch(index: i, natural: naturalHairColor, on: dye == i)
                        .frame(width: 68, height: 68)
                }
                .buttonStyle(Squish())
                .accessibilityLabel(i == SalonWorld.rainbowIndex ? "Rainbow dye" :
                                    (i == SalonWorld.naturalIndex ? "Natural hair" : AccessColor.name(rgb: SalonView.swatch(i)) + " dye, shade " + String(i + 1)))
                .accessibilityAddTraits(dye == i ? .isSelected : [])
            }
        }
    }

    private var glitterTray: some View {
        let cols = Array(repeating: GridItem(.fixed(96), spacing: 12), count: 2)
        return LazyVGrid(columns: cols, spacing: 12) {
            ForEach(0..<SalonWorld.glitterColors.count, id: \.self) { i in
                Button {
                    glitter = i
                    world.glitterColor = i
                    Sound.shared.play(.sparkle, volume: 0.4)
                    Sound.shared.tap()
                } label: {
                    GlitterSwatch(color: SalonWorld.glitterColors[i], on: glitter == i)
                        .frame(width: 96, height: 96)
                }
                .buttonStyle(Squish())
                .accessibilityLabel(AccessColor.name(rgb: SalonWorld.glitterColors[i]) + " glitter, shade " + String(i + 1))
                .accessibilityAddTraits(glitter == i ? .isSelected : [])
            }
        }
    }

    static let clipChoices: [SalonCarry] = [
        .clip(.daenggi, 5), .clip(.pastelBow, 2), .clip(.heartJewel, 4),
        .clip(.bow, 4), .clip(.bow, 16), .clip(.ribbon, 19), .clip(.flower, 3), .clip(.daisy, 0), .clip(.star, 9),
        .clip(.heart, 5), .clip(.butterfly, 15), .clip(.pearl, 0), .scrunchie(3), .scrunchie(18), .scrunchie(11),
    ]

    static var availableClipChoices: [SalonCarry] {
        ClipPainter.hasRoyalDaenggi ? [.clip(.royalDaenggi, 5)] + clipChoices : clipChoices
    }

    static let hats = ["h_crown", "h_tiara", "h_bigbow", "h_twobows", "h_flowers", "h_headband",
                       "h_unicorn", "h_cat", "h_bunny", "h_starcrown", "h_halo", "h_sunflower"]

    private func clipTray(_ layout: SalonLayout) -> some View {
        let cols = Array(repeating: GridItem(.fixed(68), spacing: 10), count: 3)
        let choices = SalonView.availableClipChoices
        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 12) {
                // Direct 1-tap Updo buttons (Ponytail, Braid, Bun) in addition to scrunchie tap-cycle
                HStack(spacing: 8) {
                    styleChoiceButton(.pony, tint: Theme.pink) {
                        SalonStyleIcon(style: .pony)
                    }
                    styleChoiceButton(.braid, tint: Theme.lilac) {
                        SalonStyleIcon(style: .braid)
                    }
                    styleChoiceButton(.bun, tint: Theme.mintShade) {
                        SalonStyleIcon(style: .bun)
                    }
                }
                Capsule().fill(Theme.pink.opacity(0.32)).frame(width: 170, height: 5)
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(0..<choices.count, id: \.self) { i in
                        clipChoice(choices[i], layout: layout)
                    }
                }
                Capsule().fill(Theme.pink.opacity(0.32)).frame(width: 170, height: 5)
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(SalonView.hats, id: \.self) { h in
                        Button {
                            Sound.shared.play(.pop, volume: 0.6)
                            Sound.shared.play(.sparkle, volume: 0.3)
                            Sound.shared.tap()
                            world.wearHat(h)
                            hat = world.hat
                            world.sparkle(at: HairV(300, 170), count: 6)
                        } label: {
                            ItemThumb(item: h, look: world.look)
                                .padding(6)
                                .frame(width: 68, height: 68)
                                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(hat == h ? Theme.blush : .white))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(hat == h ? Theme.pink : Theme.blush, lineWidth: hat == h ? 4 : 2.2))
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(DressingRoom.itemLabel(h, category: "hat"))
                        .accessibilityAddTraits(hat == h ? .isSelected : [])
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .scrollDisabled(carryingFromTray)
        .frame(maxHeight: 648)
    }

    private func styleChoiceButton<Icon: View>(_ style: HairTie.Style, tint: Color, @ViewBuilder icon: () -> Icon) -> some View {
        let active = world.sim.ties.contains { $0.style == style }
        return Button {
            Sound.shared.play(.pop, volume: 0.6)
            Sound.shared.tap()
            world.applyTieStyle(style)
            syncUI()
        } label: {
            icon()
                .frame(width: 68, height: 68)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(active ? Theme.blush : .white))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(active ? Theme.pink : tint.opacity(0.65), lineWidth: active ? 4 : 2.5))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(AccessColor.words(style.rawValue))
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func clipName(_ c: SalonCarry) -> String {
        switch c {
        case .clip(let kind, let color):
            return AccessColor.name(rgb: ClipPainter.clipColor(color)) + " " + AccessColor.words(kind.rawValue) + " clip"
        case .scrunchie(let color):
            return AccessColor.name(rgb: ClipPainter.clipColor(color)) + " scrunchie"
        }
    }

    private func clipChoice(_ c: SalonCarry, layout: SalonLayout) -> some View {
        let isRoyalTreasure: Bool = {
            if case .clip(.royalDaenggi, _) = c { return true }
            return false
        }()
        return Button {
            guard Date() > suppressClipTapUntil else { return }
            Sound.shared.play(.pop, volume: 0.5)
            Sound.shared.tap()
            placeForHer(c)
            syncUI()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(isRoyalTreasure ? (SalonFlat.isAvailable ? Theme.lemonWash : Color(hex: 0xFFFDF0)) : (SalonFlat.isAvailable ? Theme.cream : .white))
                Canvas { ctx, size in
                    var g = ctx
                    g.translateBy(x: size.width / 2, y: size.height / 2)
                    g.scaleBy(x: 1.05, y: 1.05)
                    switch c {
                    case .clip(let kind, let color): ClipPainter.draw(kind, color: color, in: g)
                    case .scrunchie(let color):
                        g.scaleBy(x: 1.3, y: 1.3)
                        ClipPainter.drawScrunchie(color: color, in: g)
                    }
                }
            }
            .frame(width: 68, height: 68)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isRoyalTreasure ? (SalonFlat.isAvailable ? Theme.lemon : Color(hex: 0xFFD966)) : Theme.blush, lineWidth: isRoyalTreasure ? 3 : 2.2)
            )
        }
        .buttonStyle(Squish())
        .accessibilityLabel(clipName(c))
        .accessibilityHint("Adds this accessory to the hair.")
        .simultaneousGesture(
            DragGesture(minimumDistance: 10, coordinateSpace: .named("salon"))
                .onChanged { v in
                    if world.carry == nil {
                        let pullingLeft = v.translation.width < -10 && abs(v.translation.width) >= abs(v.translation.height) * 0.65
                        let outsideTray = v.location.x < layout.trayLeft + 8
                        guard pullingLeft || outsideTray else { return }
                        carryingFromTray = true
                        world.startCarry(c, at: v.location, fromHair: false, initialOffset: .zero)
                        Sound.shared.play(.pop, volume: 0.5)
                        Sound.shared.tap()
                    }
                    world.moveCarry(to: v.location)
                }
                .onEnded { v in
                    guard carryingFromTray || world.carry != nil else { return }
                    carryingFromTray = false
                    suppressClipTapUntil = Date().addingTimeInterval(0.18)
                    if v.location.x < layout.trayLeft {
                        world.pushUndo()
                        world.dropCarry(at: v.location)
                        syncUI()
                    } else {
                        world.cancelCarry()
                    }
                }
        )
    }

    /// A tap on a clip puts it somewhere pretty by itself.
    private func placeForHer(_ c: SalonCarry) {
        world.pushUndo()
        switch c {
        case .clip:
            let spots: [HairV] = [HairV(392, 196), HairV(208, 196), HairV(300, 160), HairV(432, 290), HairV(168, 290),
                                  HairV(350, 170), HairV(250, 170), HairV(440, 360), HairV(160, 360)]
            for s in spots.shuffled() {
                let taken = world.sim.clips.contains { cl in world.sim.clipPosition(cl).map { $0.dist(s) < 30 } ?? false }
                if taken { continue }
                world.carry = c
                world.carryPoint = nil
                world.dropCarry(at: SalonWorld.carrying(to: world.toDesign(s)))
                return
            }
            world.carry = c
            world.carryPoint = nil
            world.dropCarry(at: SalonWorld.carrying(to: world.toDesign(HairV(300, 170))))
        case .scrunchie(let color):
            sideTie += 1
            let left = sideTie % 2 == 1
            let ys: [CGFloat] = [400, 440, 360, 480, 520]
            for y in ys where world.tryTie(at: HairV(left ? 168 : 432, y), color: color) { return }
            for y in ys where world.tryTie(at: HairV(left ? 432 : 168, y), color: color) { return }
        }
    }

    // MARK: Screenshot hooks

    /// `-salonDemo wash | dry | cut | curl | style | photos` sets up a moment for simulator screenshots.
    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-salonDemo"), i + 1 < args.count else { return }
        Coins.shared.demo = true
        StickerBook.shared.demo = true
        let name = args[i + 1]
        if name == "photos" {
            for k in 0..<6 {
                let w = SalonWorld(visit: nil)
                SalonDemo.style(w, variant: k)
                store.addPhoto(w.visit(positions: true))
            }
            showPhotos = true
            return
        }
        let t = SalonDemo.run(name, in: world)
        tool = t
        hat = world.hat
        if t == .dye { dye = SalonWorld.rainbowIndex }
    }
}

// MARK: - My Doll button (pictorial mini portrait tinted from UserDefaults snapshot)

private struct SalonMyDollButton: View {
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        let palette = SalonDollDefaults.colors()
        return Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                Canvas { ctx, s in
                    let r = min(s.width, s.height)
                    let cx = s.width * 0.5
                    let cy = s.height * 0.52

                    // Hair silhouette behind head
                    let backHair = Path(ellipseIn: CGRect(x: cx - r * 0.34, y: cy - r * 0.34, width: r * 0.68, height: r * 0.72))
                    ctx.fill(backHair, with: .color(palette.hair.color))
                    ctx.stroke(backHair, with: .color(Shades.outline(palette.hair).color), lineWidth: 2)

                    // Face oval
                    let face = Path(ellipseIn: CGRect(x: cx - r * 0.25, y: cy - r * 0.21, width: r * 0.50, height: r * 0.50))
                    ctx.fill(face, with: .color(palette.skin.color))
                    ctx.stroke(face, with: .color(Shades.outline(palette.skin).color), lineWidth: 1.8)

                    // Cute bangs fringe arc
                    var bangs = Path()
                    bangs.move(to: CGPoint(x: cx - r * 0.25, y: cy - r * 0.04))
                    bangs.addQuadCurve(to: CGPoint(x: cx, y: cy - r * 0.27), control: CGPoint(x: cx - r * 0.2, y: cy - r * 0.26))
                    bangs.addQuadCurve(to: CGPoint(x: cx + r * 0.25, y: cy - r * 0.04), control: CGPoint(x: cx + r * 0.2, y: cy - r * 0.26))
                    bangs.addQuadCurve(to: CGPoint(x: cx, y: cy - r * 0.09), control: CGPoint(x: cx + r * 0.1, y: cy - r * 0.03))
                    bangs.addQuadCurve(to: CGPoint(x: cx - r * 0.25, y: cy - r * 0.04), control: CGPoint(x: cx - r * 0.1, y: cy - r * 0.03))
                    bangs.closeSubpath()
                    ctx.fill(bangs, with: .color(palette.hair.color))
                    ctx.stroke(bangs, with: .color(Shades.outline(palette.hair).color), lineWidth: 1.6)

                    // Eyes & sparkle dots
                    for side in [-1.0, 1.0] {
                        let ex = cx + CGFloat(side) * r * 0.10
                        let ey = cy + r * 0.04
                        ctx.fill(Path(ellipseIn: CGRect(x: ex - 3.2, y: ey - 3.6, width: 6.4, height: 7.2)), with: .color(palette.eye.color))
                        ctx.fill(Path(ellipseIn: CGRect(x: ex - 1.6, y: ey - 2.4, width: 2.4, height: 2.4)), with: .color(.white))
                    }

                    // Rosy cheeks + happy smile
                    ctx.fill(Path(ellipseIn: CGRect(x: cx - r * 0.19, y: cy + r * 0.09, width: 6, height: 4)), with: .color(Theme.pink.opacity(0.45)))
                    ctx.fill(Path(ellipseIn: CGRect(x: cx + r * 0.19 - 6, y: cy + r * 0.09, width: 6, height: 4)), with: .color(Theme.pink.opacity(0.45)))
                    var smile = Path()
                    smile.move(to: CGPoint(x: cx - 4.5, y: cy + r * 0.15))
                    smile.addQuadCurve(to: CGPoint(x: cx + 4.5, y: cy + r * 0.15), control: CGPoint(x: cx, y: cy + r * 0.22))
                    ctx.stroke(smile, with: .color(Shades.ink.color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
                }
                .frame(width: size, height: size)
                .background {
                    if SalonFlat.isAvailable {
                        Circle().fill(Color(hex: 0xF6DEE6))
                    } else {
                        Circle().fill(
                            LinearGradient(
                                colors: [Color(hex: 0xFFE5F2), Color(hex: 0xFFC5E1)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                }
                .clipShape(Circle())
                .overlay(Circle().stroke(.white, lineWidth: 4.5))
                .shadow(color: Theme.ink.opacity(0.24), radius: SalonFlat.isAvailable ? 0 : 6, y: 4)

                ChromeIcon(name: "heart.fill", size: 13)
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Theme.pink))
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .offset(x: 4, y: 4)
            }
        }
        .buttonStyle(Squish())
    }
}

// MARK: - Swatches

struct DyeSwatch: View {
    let index: Int
    let natural: RGB
    let on: Bool

    var body: some View {
        Canvas { ctx, size in
            let r = CGRect(origin: .zero, size: size).insetBy(dx: 6, dy: 6)
            let blob = Path(ellipseIn: r)
            if let flat = SalonFlat.shared {
                if index == SalonWorld.rainbowIndex {
                    flat.stripes(blob, in: ctx)
                } else {
                    let tint = SalonView.swatch(index, natural: natural)
                    ctx.fill(blob, with: .color(tint.color))
                    var shade = ctx
                    shade.clip(to: blob)
                    shade.fill(Path(CGRect(x: r.midX + r.width * 0.2, y: r.minY, width: r.width, height: r.height)),
                               with: .color((flat.dyes[safe: index] ?? tint).mul(0.82, 0.82, 0.82).color))
                    if index == SalonWorld.naturalIndex {
                        naturalReturn(in: ctx, swatch: r)
                    }
                }
                ctx.stroke(blob, with: .color(Theme.ink.opacity(0.42)), lineWidth: 2)
                if on { ctx.stroke(Path(ellipseIn: r.insetBy(dx: -4, dy: -4)), with: .color(Theme.pink), lineWidth: 4) }
                return
            }
            if index == SalonWorld.rainbowIndex {
                ctx.fill(blob, with: .conicGradient(Gradient(colors: [.red, .orange, .yellow, .green, .blue, .purple, .red]),
                                                    center: CGPoint(x: r.midX, y: r.midY)))
                ctx.stroke(blob, with: .color(.white), lineWidth: 3)
            } else {
                let c = SalonView.swatch(index, natural: natural)
                ctx.fill(blob, with: .color(c.color))
                ctx.stroke(blob, with: .color(Shades.outline(c).color), lineWidth: 3)
                if index == SalonWorld.naturalIndex {
                    naturalReturn(in: ctx, swatch: r)
                }
            }
            var s = ctx
            s.opacity = 0.6
            s.fill(Path(ellipseIn: CGRect(x: r.minX + r.width * 0.2, y: r.minY + r.height * 0.15, width: r.width * 0.3, height: r.height * 0.2)),
                   with: .color(.white))
            if on {
                ctx.stroke(Path(ellipseIn: CGRect(origin: .zero, size: size).insetBy(dx: 1.5, dy: 1.5)), with: .color(Theme.pink), lineWidth: 4)
            }
        }
    }

    private func naturalReturn(in ctx: GraphicsContext, swatch r: CGRect) {
        let radius = min(r.width, r.height) * 0.30
        let center = CGPoint(x: r.midX, y: r.midY)
        let tip = CGPoint(x: center.x - radius, y: center.y)
        var arrow = Path()
        arrow.addArc(center: center, radius: radius, startAngle: .degrees(-90),
                     endAngle: .degrees(180), clockwise: false)
        arrow.move(to: CGPoint(x: tip.x - radius * 0.28, y: tip.y + radius * 0.36))
        arrow.addLine(to: tip)
        arrow.addLine(to: CGPoint(x: tip.x + radius * 0.32, y: tip.y + radius * 0.20))
        ctx.stroke(arrow, with: .color(Theme.ink), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
        ctx.stroke(arrow, with: .color(Theme.cream), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
    }
}

struct GlitterSwatch: View {
    let color: RGB
    let on: Bool

    var body: some View {
        Canvas { ctx, size in
            let r = CGRect(origin: .zero, size: size).insetBy(dx: 8, dy: 8)
            let jar = Path(roundedRect: r, cornerRadius: 22, style: .continuous)
            ctx.fill(jar, with: .color(SalonFlat.isAvailable ? Theme.cream : .white))
            for i in 0..<18 {
                let x = r.minX + 10 + CGFloat((i * 37) % 60)
                let y = r.minY + 12 + CGFloat((i * 53) % 56)
                let s: CGFloat = i % 3 == 0 ? 7 : 4
                ctx.fill(ClipPainter.star(s, points: 4, inner: 0.35).applying(CGAffineTransform(translationX: x, y: y)),
                         with: .color((i % 2 == 0 ? color : color.mix(Shades.white, 0.5)).color))
            }
            ctx.stroke(jar, with: .color(on ? Theme.pink : Theme.blush), lineWidth: on ? 5 : 2.5)
        }
    }
}

struct SalonStyleIcon: View {
    let style: HairTie.Style

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            g.translateBy(x: size.width / 2, y: size.height / 2)
            let hair = SalonFlat.isAvailable ? Theme.timberShade : Color(hex: 0xA86E48)
            let outline = SalonFlat.isAvailable ? Theme.cocoa : Color(hex: 0x5B3520)
            switch style {
            case .pony:
                var tail = Path()
                tail.move(to: CGPoint(x: -4, y: -12))
                tail.addCurve(to: CGPoint(x: 10, y: 18), control1: CGPoint(x: 16, y: -10), control2: CGPoint(x: 18, y: 10))
                tail.addCurve(to: CGPoint(x: -10, y: 10), control1: CGPoint(x: 2, y: 20), control2: CGPoint(x: -6, y: 16))
                tail.closeSubpath()
                g.fill(tail, with: .color(hair))
                g.stroke(tail, with: .color(outline), lineWidth: 2)
                g.fill(Path(ellipseIn: CGRect(x: -10, y: -18, width: 14, height: 10)), with: .color(Theme.pink))
            case .braid:
                for i in 0..<3 {
                    let y = CGFloat(i) * 11 - 12
                    let r1 = Path(ellipseIn: CGRect(x: -11, y: y - 4, width: 12, height: 10))
                    let r2 = Path(ellipseIn: CGRect(x: -1, y: y - 1, width: 12, height: 10))
                    g.fill(r1, with: .color(hair)); g.stroke(r1, with: .color(outline), lineWidth: 1.8)
                    g.fill(r2, with: .color(hair)); g.stroke(r2, with: .color(outline), lineWidth: 1.8)
                }
                g.fill(Path(ellipseIn: CGRect(x: -6, y: 15, width: 12, height: 6)), with: .color(Theme.pink))
            case .bun:
                let topBun = Path(ellipseIn: CGRect(x: -14, y: -18, width: 28, height: 22))
                let head = Path(ellipseIn: CGRect(x: -13, y: -2, width: 26, height: 22))
                g.fill(topBun, with: .color(hair)); g.stroke(topBun, with: .color(outline), lineWidth: 2)
                g.fill(head, with: .color(hair)); g.stroke(head, with: .color(outline), lineWidth: 2)
                g.fill(Path(roundedRect: CGRect(x: -9, y: -4, width: 18, height: 6), cornerRadius: 3), with: .color(Theme.pink))
            }
        }
    }
}

// MARK: - Photo wall

private struct SalonPhotoWall: View {
    @ObservedObject var store: SalonStore
    let onPick: (SalonVisit) -> Void
    let onDelete: (UUID) -> Void
    let onClose: () -> Void
    @State private var exportRequest: CaregiverPhotoGate.Request?
    @State private var exportResult: PhotoExportResult?
    @State private var exporting: Set<UUID> = []
    @State private var savedToPhotos: Set<UUID> = []

    @MainActor
    private func askToExport(_ visit: SalonVisit) {
        guard !savedToPhotos.contains(visit.id), !exporting.contains(visit.id) else { return }
        exportRequest = CaregiverPhotoGate.Request { authorization in
            saveToPhotos(visit, authorization: authorization)
        }
    }

    @MainActor
    private func saveToPhotos(_ visit: SalonVisit, authorization: CaregiverPhotoGate.Authorization) {
        let view = SalonPortraitView(visit: visit)
            .frame(width: 900, height: 1050)
            .background {
                if SalonFlat.isAvailable { Theme.oat }
                else { LinearGradient(colors: [Theme.cream, Theme.oat], startPoint: .top, endPoint: .bottom) }
            }
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        guard let img = renderer.uiImage else { exportResult = .failed; return }
        exporting.insert(visit.id)
        PhotoSaver.save(image: img, authorization: authorization) { ok in
            exporting.remove(visit.id)
            exportResult = ok
            if ok == .saved {
                savedToPhotos.insert(visit.id)
                Sound.shared.play(.cheer, volume: 0.7)
            }
        }
    }

    var body: some View {
        ZStack {
            Theme.ink.opacity(0.35).ignoresSafeArea()
                .onTapGesture(perform: onClose)
            Group {
                VStack(spacing: 16) {
                    HStack {
                        Spacer()
                        RoundButton(symbol: "xmark", tint: Theme.pink) {
                            Sound.shared.play(.whoosh, volume: 0.5)
                            onClose()
                        }
                        .accessibilityLabel("Close")
                    }
                    if store.photos.isEmpty {
                        Spacer()
                        Button(action: onClose) {
                            ChromeIcon(name: "camera.fill", size: 64)
                                .foregroundStyle(Theme.ink)
                                .frame(width: 118, height: 118)
                                .background(Circle().fill(Theme.cream))
                                .overlay(Circle().stroke(Theme.blush, lineWidth: 4))
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel("Back to the chair to take a photo")
                        Spacer()
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 180), spacing: 18)], spacing: 20) {
                                ForEach(store.photos) { v in
                                    ZStack(alignment: .topTrailing) {
                                        Button {
                                            onPick(v)
                                        } label: {
                                            SalonPortraitView(visit: v)
                                                .frame(width: 150, height: 175)
                                                .background(RoundedRectangle(cornerRadius: 22, style: .continuous)
                                                    .fill(SalonFlat.isAvailable ? AnyShapeStyle(Theme.oat) : AnyShapeStyle(LinearGradient(colors: [Theme.cream, Theme.oat], startPoint: .top, endPoint: .bottom))))
                                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.cream, lineWidth: 6))
                                                .shadow(color: Theme.ink.opacity(0.2), radius: SalonFlat.isAvailable ? 0 : 6, y: 4)
                                        }
                                        .buttonStyle(Squish())
                                        .accessibilityLabel("Bring this hairstyle back to the chair")
                                        .accessibilityValue(v.saved.formatted(date: .abbreviated, time: .shortened))

                                        Button {
                                            Sound.shared.tap()
                                            askToExport(v)
                                        } label: {
                                            ChromeIcon(name: savedToPhotos.contains(v.id) ? "checkmark" : "lock.fill", size: 15)
                                                .foregroundStyle(.white)
                                                .frame(width: 66, height: 66)
                                                .background(Circle().fill(savedToPhotos.contains(v.id) ? Theme.eucalyptusShade : Theme.mintShade))
                                                .overlay(Circle().stroke(Theme.cream, lineWidth: 2.5))
                                                .shadow(color: Theme.ink.opacity(0.22), radius: SalonFlat.isAvailable ? 0 : 3, y: 2)
                                        }
                                        .buttonStyle(Squish())
                                        .offset(x: -70, y: -8)
                                        .accessibilityLabel(savedToPhotos.contains(v.id) ? "Copy already saved to Photos" :
                                                            (exporting.contains(v.id) ? "Saving a copy" : "Grown-ups: save a copy to Photos"))
                                        .disabled(exporting.contains(v.id) || savedToPhotos.contains(v.id))

                                        ProtectedResetButton(
                                            symbol: "trash.fill",
                                            tint: Theme.pink,
                                            size: 66,
                                            requiresConfirm: true,
                                            accessibilityLabel: "Delete Photo"
                                        ) {
                                            onDelete(v.id)
                                        }
                                        .offset(x: 8, y: -8)
                                    }
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                        }
                    }
                }
                .padding(26)
                .frame(maxWidth: 900, maxHeight: 700)
                .background(RoundedRectangle(cornerRadius: 40, style: .continuous).fill(Theme.cream))
                .overlay(RoundedRectangle(cornerRadius: 40, style: .continuous).stroke(.white, lineWidth: 8))
            }
        }
        .photoExportSheet($exportRequest, result: $exportResult)
    }
}
