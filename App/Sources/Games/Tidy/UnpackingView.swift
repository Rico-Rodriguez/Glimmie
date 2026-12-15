import SwiftUI

/// Unpacking alone fills the landscape viewport. The room and its input use
/// the same affine map, so furniture and touch anchors never diverge.
struct UnpackingViewportMap {
    let sx: CGFloat
    let sy: CGFloat
    let controlSide: CGFloat
    var railHeight: CGFloat { controlSide + 12 }

    // The first interactive surface starts at y=116. Keep six design
    // points of clearance and only compress the scene on short phones.
    var fieldScale: CGFloat {
        let height = GameChromeLayout.height
        let available = height - railHeight / sy
        return max(0.01, min(1, available / (height - 110)))
    }

    var fieldAspect: CGSize {
        let vertical = sy * fieldScale
        let scale = min(sx, vertical)
        return CGSize(width: scale / sx, height: scale / vertical)
    }

    func fieldPoint(_ point: CGPoint) -> CGPoint {
        let local = room(point)
        let height = GameChromeLayout.height
        return CGPoint(x: local.x, y: height - (height - local.y) / fieldScale)
    }

    func fieldScreen(_ point: CGPoint) -> CGPoint {
        let height = GameChromeLayout.height
        let y = height - (height - point.y) * fieldScale
        return screen(CGPoint(x: point.x, y: y))
    }

    /// The pinned rail and system-adjacent edges are not drop surfaces.
    /// Measure this in the outer gesture space before converting to room units.
    func acceptsFieldContact(_ screenPoint: CGPoint) -> Bool {
        let width = GameChromeLayout.width * sx
        let height = GameChromeLayout.height * sy
        return screenPoint.x >= 0 && screenPoint.x < width
            && screenPoint.y >= railHeight && screenPoint.y < height
    }

    init(size: CGSize) {
        controlSide = size.width >= 900 && size.height >= 560 ? 64 : 48
        sx = max(0.01, size.width / GameChromeLayout.width)
        sy = max(0.01, size.height / GameChromeLayout.height)
    }

    var controlScale: CGFloat { min(sx, sy) }
    var propAspect: CGSize { CGSize(width: controlScale / sx, height: controlScale / sy) }

    func screen(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * sx, y: p.y * sy) }
    func room(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x / sx, y: p.y / sy) }
}

private struct UnpackingViewport<Content: View>: View {
    @ViewBuilder var content: (UnpackingViewportMap) -> Content

    var body: some View {
        GeometryReader { geometry in
            let map = UnpackingViewportMap(size: geometry.size)
            content(map)
                .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
                .environment(\.playCanvasScale, map.controlScale)
                .scaleEffect(x: map.sx, y: map.sy, anchor: .topLeading)
                .position(x: GameChromeLayout.width / 2, y: GameChromeLayout.height / 2)
        }
        .coordinateSpace(name: "unpacking-viewport")
        .defersSystemGestures(on: .bottom)
    }
}

// MARK: - Full-bleed Unpacking room backdrop

struct UnpackingRoomBackdrop: View {
    let roomID: UnpackingRoomID

    var body: some View {
        Canvas { ctx, size in
            let map = GameStageMap(size: size)
            var g = ctx
            g.scaleBy(x: map.scale, y: map.scale)
            let logical = CGSize(width: size.width / map.scale, height: size.height / map.scale)
            let floorLineY = (map.origin.y / map.scale) + 626
            let plate: UIImage? = UnpackingPlateCache.shared.plate(for: roomID)
                ?? TidyFlatArt.shared.flatMap { art in
                    art.manifest.rooms[roomID.rawValue].flatMap { art.plateImage($0.file) }
                }
            if let image = plate {
                // Continue the narrow edge of the room into the side margins.
                // Never move furniture or alter room-space drop coordinates.
                let origin = map.origin.x / map.scale
                let panel = CGRect(x: origin, y: map.origin.y / map.scale, width: 1024, height: 834)
                for edge in [panel.minX, panel.maxX] {
                    var margin = g
                    margin.translateBy(x: edge, y: 0)
                    margin.scaleBy(x: -4, y: 1)
                    margin.draw(Image(uiImage: image), in: panel.offsetBy(dx: -edge, dy: 0))
                }
            } else {
                UnpackingRoomArt.backdrop(roomID, g, size: logical, floorLineY: floorLineY)
            }
        }
    }
}

// MARK: - Pictorial Box + Sparkle Mode Icon

struct UnpackingModeIcon: View {
    let selected: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ChromeIcon(name: "shippingbox.fill", size: 56)
                .accessibilityLabel("Unpacking")
                .foregroundStyle(selected ? .white : Theme.ink.opacity(0.68))
            ChromeIcon(name: "sparkle", size: 24)
                .foregroundStyle(selected ? Theme.lemon : Theme.pink)
                .offset(x: 6, y: -5)
        }
    }
}

// MARK: - Room Picker Card (3 x 2 Grid)

struct UnpackingRoomCard: View {
    let roomID: UnpackingRoomID
    let saved: SavedUnpackingRoom?
    let done: Bool
    let glow: Bool
    var cardWidth: CGFloat = 294
    var cardHeight: CGFloat = 238
    let tap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bob = false

    var body: some View {
        Button(action: tap) {
            ZStack(alignment: .topTrailing) {
                Canvas { ctx, size in
                    let scale = max(size.width / GameChromeLayout.width, size.height / GameChromeLayout.height)
                    var c = ctx
                    c.translateBy(x: (size.width - GameChromeLayout.width * scale) / 2,
                                  y: (size.height - GameChromeLayout.height * scale) / 2)
                    c.scaleBy(x: scale, y: scale)
                    UnpackingRenderer.thumbnail(roomID: roomID, saved: saved, in: c)
                }
                .frame(width: cardWidth, height: cardHeight)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(glow ? Theme.pink : .white, lineWidth: glow ? 5.5 : 4.5)
                )
                .paperLedge(Theme.ledge, depth: 4)

                // Cute pictorial room icon badge in bottom-left
                VStack {
                    Spacer()
                    HStack {
                        ChromeIcon(name: roomID.badgeSymbol, size: 18)
                            .accessibilityLabel(roomID.rawValue)
                            .foregroundStyle(.white)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color(hex: roomID.accentHex)))
                            .overlay(Circle().stroke(.white, lineWidth: 3))
                            .paperLedge(Theme.ledge, depth: 4)
                        Spacer()
                    }
                }
                .padding(12)
                .frame(width: cardWidth, height: cardHeight)

                if done {
                    ChromeIcon(name: "star.fill", size: 24)
                        .foregroundStyle(Theme.lemon)
                        .shadow(color: Theme.ink.opacity(0.35), radius: 0, y: 2)
                        .padding(9)
                        .background(Circle().fill(.white))
                        .overlay(Circle().stroke(Theme.blush, lineWidth: 2.5))
                        .offset(x: 9, y: -9)
                }
            }
            .scaleEffect(!reduceMotion && glow && bob ? 1.035 : 1)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Unpack " + roomID.rawValue)
        .accessibilityValue(done ? "Completed" : (glow ? "Next room" : "Not completed"))
        .onAppear {
            if glow && !reduceMotion {
                withAnimation(.easeInOut(duration: 0.95).repeatForever(autoreverses: true)) {
                    bob = true
                }
            }
        }
    }
}

// MARK: - Unpacking Gameplay View

struct UnpackingPlayView: View {
    let roomID: UnpackingRoomID
    @ObservedObject var tidyStore: TidyStore
    @ObservedObject var unpackingStore: UnpackingStore
    let nextRoom: () -> Void
    let levels: () -> Void
    let exit: () -> Void

    @StateObject private var world: UnpackingWorld
    @State private var touching = false
    @GestureState private var contactActive = false
    @State private var showDone = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showBook = false
    @State private var stayed = false

    init(
        roomID: UnpackingRoomID,
        tidyStore: TidyStore,
        unpackingStore: UnpackingStore,
        nextRoom: @escaping () -> Void,
        levels: @escaping () -> Void,
        exit: @escaping () -> Void
    ) {
        self.roomID = roomID
        self.tidyStore = tidyStore
        self.unpackingStore = unpackingStore
        self.nextRoom = nextRoom
        self.levels = levels
        self.exit = exit
        _world = StateObject(wrappedValue: UnpackingWorld(roomID: roomID, store: unpackingStore))
    }

    var body: some View {
        ZStack {
            UnpackingViewport { viewport in
                ZStack {
                    TimelineView(.animation(minimumInterval: 1.0 / 60, paused: showBook || scenePhase != .active)) { tl in
                        Canvas { ctx, _ in
                            let _ = tl.date
                            UnpackingRenderer.draw(world, ctx, reduceMotion: reduceMotion, propAspect: viewport.fieldAspect)
                        }
                        .accessibilityChildren { stageActions }
                        .onChange(of: tl.date) { date in
                            world.step(to: date)
                        }
                    }
                    .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .named("unpacking-viewport"))
                            .updating($contactActive) { _, active, _ in active = true }
                            .onChanged { v in
                                guard scenePhase == .active, !showBook, viewport.acceptsFieldContact(v.location) else { return }
                                let point = viewport.fieldPoint(v.location)
                                if !touching {
                                    guard viewport.acceptsFieldContact(v.startLocation) else { return }
                                    touching = true
                                    showDone = false
                                    world.beginContact(at: viewport.fieldPoint(v.startLocation), latest: point)
                                } else {
                                    world.touchMoved(point)
                                }
                            }
                            .onEnded { v in
                                guard touching else { return }
                                touching = false
                                if scenePhase == .active && viewport.acceptsFieldContact(v.location) {
                                    world.touchUp(viewport.fieldPoint(v.location))
                                } else {
                                    world.cancelTouch()
                                }
                            }
                    )
                    .scaleEffect(x: 1, y: viewport.fieldScale, anchor: .bottom)

                    // Keep controls round and in physical points even when
                    // the room fills a very wide phone, clearly separated from scenery.
                    controls(side: viewport.controlSide)
                        .environment(\.playCanvasScale, 1)
                        .frame(width: GameChromeLayout.width * viewport.sx, height: viewport.railHeight)
                        .background(Theme.cream)
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(Theme.ledge).frame(height: 2.5)
                        }
                        .scaleEffect(x: 1 / viewport.sx, y: 1 / viewport.sy)
                        .position(x: GameChromeLayout.width / 2, y: viewport.railHeight / (2 * viewport.sy))

                    StickerToast(game: TidyGame.id, target: viewport.room(bookCenter(viewport)))
                }
                .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
                .accessibilityHidden(showBook)
                .coinPurse(game: TidyGame.id)
            }

            if showBook {
                StickerBookView(game: TidyGame.id) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .background {
            // Only the paper bleed reaches the sensor inset. The playable
            // projection fills the unobstructed area and keeps chrome reachable.
            UnpackingRoomBackdrop(roomID: roomID)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .onChange(of: world.shouldShowDoneButtons) { ready in
            if ready {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                    if world.shouldShowDoneButtons, !stayed {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.62)) {
                            showDone = true
                        }
                    }
                }
            } else {
                withAnimation(.easeOut(duration: 0.2)) {
                    showDone = false
                }
            }
        }
        .onDisappear {
            world.cancelTouch()
            unpackingStore.saveSync()
        }
        .onChange(of: scenePhase) { phase in
            guard phase != .active else { return }
            touching = false
            world.cancelTouch()
            unpackingStore.saveSync()
        }
        .onChange(of: contactActive) { active in
            if !active && touching {
                DispatchQueue.main.async {
                    guard !contactActive, touching else { return }
                    touching = false
                    world.cancelTouch()
                }
            }
        }
    }

    private func bookCenter(_ viewport: UnpackingViewportMap) -> CGPoint {
        CGPoint(x: 16 + 1.5 * viewport.controlSide, y: viewport.railHeight / 2)
    }

    private func controls(side: CGFloat) -> some View {
        HStack(spacing: 8) {
            HomeButton(size: side, action: exit)
            StickerBookButton(game: TidyGame.id, size: side) {
                touching = false
                world.cancelTouch()
                withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8)) {
                    showBook = true
                }
            }
            if showDone {
                Spacer(minLength: 0)
                doneActions(side: side)
                Spacer(minLength: 0)
            } else {
                nextAction(side: side).frame(width: side + 12, height: side)
                progressTray
            }
            CoinCounter(game: TidyGame.id, height: side * 0.80)
            RoundButton(symbol: "square.grid.2x2.fill", tint: Theme.lilac, size: side) {
                Sound.shared.play(.tap, volume: 0.26)
                levels()
            }
            .accessibilityLabel("Choose a room")
            if world.canUndoReset {
                RoundButton(symbol: "arrow.uturn.backward", tint: Theme.eucalyptusShade, size: side) {
                    world.undoReset()
                }
                .accessibilityLabel("Bring back the previous layout")
            } else {
                ProtectedResetButton(tint: Theme.mintShade, size: side, accessibilityLabel: "Re-Unpack Room") {
                    showDone = false
                    stayed = false
                    world.resetRoom()
                }
            }
            TidyMusicButton(store: tidyStore, size: side)
        }
        .padding(.horizontal, 8)
    }

    @ViewBuilder private func nextAction(side: CGFloat) -> some View {
        switch world.nextAction {
        case .place(let id):
            let item = world.items.first { $0.id == id && $0.phase == .staged }
            RoomPictureShelf(label: item.map { "Put " + AccessColor.words($0.kind.rawValue) + " in its place" } ?? "Place one thing",
                             width: side + 10, height: side, isNext: true) {
                _ = world.assistPlacement(itemID: id)
            } picture: {
                if let item {
                    Canvas { ctx, _ in
                        var ink = ctx
                        ink.translateBy(x: side * 0.44, y: side * 0.55)
                        let scale = (side * 0.56) / max(item.size.width, item.size.height)
                        ink.scaleBy(x: scale, y: scale)
                        UnpackingItemArt.draw(item.kind, color: item.color, in: ink, isLit: item.isLit, time: 0)
                    }
                    .frame(width: side, height: side)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                } else {
                    ChromeIcon(name: "tray.and.arrow.down.fill", size: side * 0.54).foregroundStyle(Theme.ink)
                        .offset(x: -6, y: 4)
                }
            }
        case .box(let id, let opened):
            RoomPictureShelf(label: opened ? "Take the next item from the box" : "Open the first box",
                             width: side + 10, height: side, isNext: true, action: { _ = world.tapBox(id) }) {
                ChromeIcon(name: "shippingbox.fill", size: side * 0.61)
                    .foregroundStyle(Theme.ink)
                    .offset(x: -6, y: 4)
                    .overlay(alignment: .bottomTrailing) {
                        if opened { ChromeIcon(name: "sparkle", size: 14).foregroundStyle(Theme.pinkShade) }
                    }
            }
            .accessibilityIdentifier("tidy.unpackBox")
        case .waiting:
            Color.clear.allowsHitTesting(false)
        }
    }

    private var progressTray: some View {
        GeometryReader { geometry in
            let count = max(1, world.totalItemCount)
            let pitch = min(16, geometry.size.width / CGFloat(count))
            let diameter = max(1, pitch - 2)
            HStack(spacing: 0) {
                ForEach(0..<world.totalItemCount, id: \.self) { i in
                    Group {
                        if i < world.placedCount {
                            ChromeIcon(name: "star.fill", size: diameter).foregroundStyle(Theme.lemonShade)
                        } else {
                            Circle().fill(Theme.ink.opacity(0.24))
                                .frame(width: diameter * 0.6, height: diameter * 0.6)
                        }
                    }
                    .frame(width: pitch)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 18)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Room progress")
        .accessibilityValue("\(world.placedCount) of \(world.totalItemCount) placed")
    }

    private var stageActions: some View {
        ZStack {
            if world.hasWardrobeDoors {
                Button(world.isWardrobeOpen ? "Close wardrobe" : "Open wardrobe") {
                    world.toggleWardrobe()
                }
                .accessibilityIdentifier("unpacking.wardrobeDoors")
                .frame(width: 140, height: 100)
                .position(x: UnpackingWorld.wardrobeDoorRect.midX, y: UnpackingWorld.wardrobeDoorRect.midY)
            }
            ForEach(world.boxes.filter { !$0.isGone && !$0.isCollapsing && !$0.remaining.isEmpty }) { box in
                Button(box.isOpened ? "Unpack the next item" : "Open box") { _ = world.tapBox(box.id) }
                    .accessibilityValue("\(box.remaining.count) items left")
                    .accessibilityIdentifier("unpacking.box." + box.id)
                    .frame(width: 100, height: 88)
                    .position(x: box.spec.rect.midX, y: box.spec.rect.midY)
            }
            ForEach(world.items.filter { item in
                guard item.phase == .staged || item.phase == .placed else { return false }
                if item.phase == .placed && world.hasWardrobeDoors && !world.isWardrobeOpen
                    && UnpackingWorld.wardrobeInteriorSurfaceIDs.contains(item.surfaceID ?? "") {
                    return false
                }
                return true
            }) { item in
                let staged = item.phase == .staged
                Button((staged ? "Place " : "Play with ") + item.kind.rawValue) {
                    if item.phase == .staged { _ = world.assistPlacement(itemID: item.id) }
                    else if item.phase == .placed { world.triggerInteraction(for: item) }
                }
                .accessibilityValue(item.kind.isLighting && !staged ? (item.isLit ? "On" : "Off") : "")
                .accessibilityActions {
                    if !staged {
                        Button("Move left") { _ = world.movePlaced(item.id, right: false) }
                        Button("Move right") { _ = world.movePlaced(item.id, right: true) }
                    }
                }
                .accessibilityIdentifier("unpacking.item." + item.id)
                .frame(width: 100, height: 88)
                .position(item.pos)
            }
        }
    }

    private func doneActions(side: CGFloat) -> some View {
        HStack(spacing: 12) {
            RoomPictureShelf(label: "Stay in this room", width: side, height: side, action: {
                Sound.shared.play(.tap, volume: 0.26)
                stayed = true
                showDone = false
            }) {
                ChromeIcon(name: roomID.badgeSymbol, size: side * 0.6).foregroundStyle(Theme.ink)
            }
            RoomPictureShelf(label: "Next room: " + roomID.next.rawValue, width: side * 1.5, height: side,
                             isNext: true, action: {
                Sound.shared.play(.tap, volume: 0.26)
                nextRoom()
            }) {
                Canvas { ctx, size in
                    var scaled = ctx
                    let scale = size.height / GameChromeLayout.height
                    scaled.scaleBy(x: scale, y: scale)
                    UnpackingRenderer.thumbnail(roomID: roomID.next,
                                                saved: unpackingStore.roomSave(for: roomID.next), in: scaled)
                }
                .frame(width: side * 1.2, height: side * 0.94)
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }
        }
    }
}

// MARK: - Unpacking Canvas Renderer

enum UnpackingRenderer {
    static func draw(_ w: UnpackingWorld, _ ctx: GraphicsContext, reduceMotion: Bool = false,
                     propAspect: CGSize = CGSize(width: 1, height: 1)) {
        // 1. Cozy full-room backdrop & furniture
        UnpackingRoomArt.drawRoom(w.room.id, in: ctx, time: w.time, warmGlow: w.roomGlow)

        // 2. Soft warm surface highlights when dragging or after a gentle bounce hint
        let heldItem = w.heldID.flatMap { id in w.items.first(where: { $0.id == id }) }
        if let held = heldItem {
            drawCompatibleSurfaceHighlights(w, held: held, ctx: ctx)
        } else if let hintID = w.hintSurfaceID, w.time - w.hintAt < 2.2, let zone = w.room.surface(id: hintID) {
            if !(w.hasWardrobeDoors && !w.isWardrobeOpen && UnpackingWorld.wardrobeInteriorSurfaceIDs.contains(zone.id)) {
                let fade = 1 - (w.time - w.hintAt) / 2.2
                let pulse = reduceMotion ? 0.70 : (0.5 + 0.5 * sin(w.time * 7)) * fade
                drawSurfaceGlow(ctx, zone: zone, active: true, pulse: pulse)
            }
        }

        // 3. Placed items sorted by z (wall & wardrobe behind standing decor, grounded contact shadows under standing items)
        let placed = w.items
            .filter { $0.phase == .placed }
            .sorted { lhs, rhs in
                let lk = w.room.surface(id: lhs.surfaceID ?? "")?.kind
                let rk = w.room.surface(id: rhs.surfaceID ?? "")?.kind
                let lw = (lk == .wall || lk == .wardrobe) ? 0 : 1
                let rw = (rk == .wall || rk == .wardrobe) ? 0 : 1
                if lw != rw { return lw < rw }
                return lhs.z < rhs.z
            }

        func drawPlacedItem(_ item: UnpackingItemState, in targetCtx: GraphicsContext) {
            let surfKind = w.room.surface(id: item.surfaceID ?? "")?.kind
            if surfKind == .wall {
                // Crisp subtle storybook wall cast shadow behind framed art / clocks
                let shadowRect = CGRect(
                    x: item.pos.x - item.size.width * propAspect.width * 0.46 + 4,
                    y: item.pos.y - item.size.height * propAspect.height * 0.46 + 5,
                    width: item.size.width * propAspect.width * 0.92,
                    height: item.size.height * propAspect.height * 0.92
                )
                targetCtx.fill(Path(roundedRect: shadowRect, cornerRadius: 10), with: .color(Color(hex: 0x5B534C, alpha: 0.13)))
            } else if surfKind != .wardrobe {
                drawContactShadow(
                    targetCtx,
                    at: CGPoint(x: item.pos.x, y: item.pos.y + item.size.height * 0.5),
                    width: item.size.width * propAspect.width * 1.04,
                    height: 11,
                    alpha: item.kind.weightClass.shadowStrength
                )
            }
            drawItem(targetCtx, item, time: w.time, floatingGlow: false, reduceMotion: reduceMotion, propAspect: propAspect)
        }

        if w.hasWardrobeDoors {
            let interior = placed.filter { UnpackingWorld.wardrobeInteriorSurfaceIDs.contains($0.surfaceID ?? "") }
            let exterior = placed.filter { !UnpackingWorld.wardrobeInteriorSurfaceIDs.contains($0.surfaceID ?? "") }

            if w.wardrobeOpenProgress > 0.04 {
                var interiorCtx = ctx
                if w.wardrobeOpenProgress < 0.96 {
                    interiorCtx.clip(to: Path(UnpackingWorld.wardrobeDoorRect))
                }
                for item in interior {
                    drawPlacedItem(item, in: interiorCtx)
                }
            }

            let wantsWardrobeOpen = !w.isWardrobeOpen && (
                heldItem?.kind.hangsOnRail == true
                || w.items.contains(where: { ($0.phase == .staged || $0.phase == .emerging) && $0.kind.hangsOnRail })
                || (w.hintSurfaceID.map { UnpackingWorld.wardrobeInteriorSurfaceIDs.contains($0) } == true && w.time - w.hintAt < 2.2)
            )
            let doorPulse: Double = (!reduceMotion && wantsWardrobeOpen)
                ? (0.45 + 0.45 * (0.5 + 0.5 * sin(w.time * 4.4)))
                : (wantsWardrobeOpen ? 0.70 : 0)
            UnpackingRoomArt.drawWardrobeDoors(
                ctx,
                rect: UnpackingWorld.wardrobeDoorRect,
                open: w.wardrobeOpenProgress,
                highlightPulse: doorPulse
            )

            for item in exterior {
                drawPlacedItem(item, in: ctx)
            }
        } else {
            for item in placed {
                drawPlacedItem(item, in: ctx)
            }
        }

        // 4. Cheering Hanbok plush bear treasure in bottom-right corner if owned
        if TidyWorld.hasPlushBear {
            let bearPos = CGPoint(x: GameChromeLayout.width - 74, y: w.room.floorY - 4)
            let cheer: Double
            if w.isDone {
                cheer = 0.72 + 0.28 * sin(w.time * 6.5)
            } else if w.lastPlace >= 0 && w.time - w.lastPlace < 1.15 {
                cheer = sin((w.time - w.lastPlace) / 1.15 * .pi)
            } else {
                cheer = 0
            }
            drawContactShadow(ctx, at: CGPoint(x: bearPos.x, y: bearPos.y + 1), width: 72, height: 14, alpha: 0.24)
            TidySceneArt.hanbokPlushBear(ctx, at: bearPos, time: w.time, cheer: cheer)
        }

        // 5. Tactile containers on the floor (cardboard boxes, vintage suitcases, woven baskets)
        let firstActionableBoxID: String? = (heldItem == nil && !w.items.contains(where: { $0.phase == .staged || $0.phase == .emerging }))
            ? w.boxes.first(where: { !$0.isGone && !$0.isCollapsing && !$0.remaining.isEmpty })?.id
            : nil
        for box in w.boxes where !box.isGone {
            let r = box.spec.rect
            let shadowScale = max(0, 1 - box.collapseProgress)
            if shadowScale > 0.05 {
                drawContactShadow(
                    ctx,
                    at: CGPoint(x: r.midX, y: r.maxY + 2),
                    width: r.width * 1.12 * shadowScale,
                    height: 16 * shadowScale,
                    alpha: 0.24 * Double(shadowScale)
                )
            }
            let pulse: Double = (!reduceMotion && box.id == firstActionableBoxID)
                ? (0.35 + 0.45 * (0.5 + 0.5 * sin(w.time * 3.8)))
                : 0
            UnpackingRoomArt.drawContainer(
                ctx,
                kind: box.spec.container,
                tintHex: box.spec.tintHex,
                rect: r,
                open: box.openProgress,
                tapePeel: box.tapePeel,
                tissueRustle: box.tissueRustle,
                remainingCount: box.remaining.count,
                kick: box.kick,
                collapse: box.collapseProgress,
                highlightPulse: pulse,
                peekItem: box.isOpened ? box.remaining.first : nil
            )
        }

        // 6. Placement rings
        for r in w.rings {
            let t = CGFloat((w.time - r.born) / 0.6)
            let rad = r.size * 0.42 + 56 * t
            let p = Path(ellipseIn: CGRect(x: r.pos.x - rad, y: r.pos.y - rad, width: rad * 2, height: rad * 2))
            ctx.stroke(p, with: .color(r.color.color(Double(1 - t) * 0.85)), lineWidth: 5.0 * (1 - t) + 1)
        }

        // 7. Hover landing shadow indicator on active compatible surface (zero rigid silhouette!)
        if let held = heldItem, let preview = w.hoverPreviewPos,
           let sid = w.hoverSurfaceID, let zone = w.room.surface(id: sid) {
            if zone.kind == .wall {
                let pRect = CGRect(
                    x: preview.x - held.size.width * 0.52,
                    y: preview.y - held.size.height * 0.52,
                    width: held.size.width * 1.04,
                    height: held.size.height * 1.04
                )
                ctx.fill(Path(roundedRect: pRect, cornerRadius: 12), with: .color(Color(hex: 0xFDF2CC, alpha: 0.36)))
                ctx.stroke(Path(roundedRect: pRect, cornerRadius: 12), with: .color(.white.opacity(0.9)), style: StrokeStyle(lineWidth: 2.5, dash: [6, 5]))
            } else if zone.kind == .wardrobe {
                let rodY = zone.rect.minY + 30
                let hookDot = Path(ellipseIn: CGRect(x: preview.x - 10, y: rodY - 10, width: 20, height: 20))
                ctx.fill(hookDot, with: .color(Color(hex: 0xF4CF65, alpha: 0.82)))
                ctx.stroke(hookDot, with: .color(.white), lineWidth: 2.4)
            } else {
                let padY = preview.y + held.size.height * 0.5
                let padRect = CGRect(x: preview.x - held.size.width * 0.52, y: padY - 7, width: held.size.width * 1.04, height: 14)
                ctx.fill(Path(ellipseIn: padRect), with: .color(Color(hex: 0xF4CF65, alpha: 0.68)))
                ctx.stroke(Path(ellipseIn: padRect), with: .color(.white.opacity(0.92)), lineWidth: 2)
            }
        }

        // 8. Emerging, staged, settling, and bouncing items
        let activeItems = w.items
            .filter { $0.phase != .placed && $0.phase != .held }
            .sorted { $0.z < $1.z }
        for item in activeItems {
            drawItem(ctx, item, time: w.time, floatingGlow: item.phase == .staged, reduceMotion: reduceMotion, propAspect: propAspect)
        }

        // 9. Held item on very top with dynamic grounded surface/floor drop shadow!
        if let held = heldItem {
            let groundY = w.shadowGroundY(below: held)
            let footY = held.pos.y + held.size.height * 0.5
            let clearance = max(0, groundY - footY)
            let spread = min(1, clearance / 260)
            let shadowW = held.size.width * propAspect.width * (0.96 + 0.34 * spread)
            let shadowH = 11 + 8 * spread
            let shadowAlpha = held.kind.weightClass.shadowStrength * Double(1 - 0.52 * spread)
            drawContactShadow(ctx, at: CGPoint(x: held.pos.x, y: groundY), width: shadowW, height: shadowH, alpha: shadowAlpha)
            drawItem(ctx, held, time: w.time, floatingGlow: false, reduceMotion: reduceMotion, propAspect: propAspect)
        }

        // 10. Sparkles, puffs, tissue flakes, droplets, sun motes, confetti, hearts, steam
        if !reduceMotion { drawParticles(w, ctx) }
        if let finishedAt = w.finishedAt, w.isDone {
            let reaction = TidyRoomReaction.unpacking(w.room.id)
            if let prop = placed.first(where: { $0.kind.rawValue == reaction.prop }) ?? placed.first {
                reaction.draw(ctx, at: prop.pos, elapsed: w.time - finishedAt, reduceMotion: reduceMotion)
            }
        }
    }

    /// Flat storybook warm-cocoa grounded contact shadow (two nested ellipses for crisp softness without blur fog).
    private static func drawContactShadow(_ ctx: GraphicsContext, at point: CGPoint, width: CGFloat, height: CGFloat, alpha: Double) {
        let outer = CGRect(x: point.x - width * 0.52, y: point.y - height * 0.5, width: width * 1.04, height: height)
        let inner = CGRect(x: point.x - width * 0.36, y: point.y - height * 0.34, width: width * 0.72, height: height * 0.68)
        ctx.fill(Path(ellipseIn: outer), with: .color(Color(hex: 0x5B534C, alpha: alpha * 0.52)))
        ctx.fill(Path(ellipseIn: inner), with: .color(Color(hex: 0x5B534C, alpha: alpha * 0.75)))
    }

    private static func drawCompatibleSurfaceHighlights(_ w: UnpackingWorld, held: UnpackingItemState, ctx: GraphicsContext) {
        let pulse = 0.5 + 0.5 * sin(w.time * 5.2)
        for zone in w.room.surfaces where held.kind.allowedSurfaces.contains(zone.kind) {
            if w.hasWardrobeDoors && !w.isWardrobeOpen && UnpackingWorld.wardrobeInteriorSurfaceIDs.contains(zone.id) {
                continue
            }
            let isHovered = (w.hoverSurfaceID == zone.id)
            drawSurfaceGlow(ctx, zone: zone, active: isHovered, pulse: isHovered ? 1.0 : (0.38 + 0.22 * pulse))
        }
    }

    private static func drawSurfaceGlow(_ ctx: GraphicsContext, zone: SurfaceZone, active: Bool, pulse: Double) {
        if zone.kind == .wall {
            let p = Path(roundedRect: zone.rect, cornerRadius: 16)
            ctx.fill(p, with: .color(Color(hex: 0xFDF2CC, alpha: (active ? 0.26 : 0.12) * pulse)))
            ctx.stroke(
                p,
                with: .color(Color(hex: 0xF4CF65, alpha: (active ? 0.94 : 0.48) * pulse)),
                style: StrokeStyle(lineWidth: active ? 4 : 2.5, dash: [10, 8])
            )
        } else if zone.kind == .wardrobe {
            let rodY = zone.rect.minY + 30
            let stripRect = CGRect(x: zone.rect.minX + 6, y: rodY - 9, width: max(12, zone.rect.width - 12), height: 18)
            let p = Path(roundedRect: stripRect, cornerRadius: 9)
            ctx.fill(p, with: .color(Color(hex: 0xFDF2CC, alpha: (active ? 0.68 : 0.32) * pulse)))
            if active {
                ctx.stroke(p, with: .color(.white.opacity(0.92 * pulse)), lineWidth: 2.5)
            }
        } else {
            let stripH: CGFloat = active ? 22 : 14
            let stripRect = CGRect(
                x: zone.rect.minX + 4,
                y: min(zone.restY, 760) - stripH * 0.72,
                width: max(12, zone.rect.width - 8),
                height: stripH
            )
            let p = Path(roundedRect: stripRect, cornerRadius: stripH * 0.5)
            ctx.fill(
                p,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0xFDF2CC, alpha: (active ? 0.70 : 0.30) * pulse),
                        Color(hex: 0xF4CF65, alpha: (active ? 0.38 : 0.14) * pulse),
                    ]),
                    startPoint: CGPoint(x: stripRect.midX, y: stripRect.minY),
                    endPoint: CGPoint(x: stripRect.midX, y: stripRect.maxY)
                )
            )
            if active {
                ctx.stroke(p, with: .color(.white.opacity(0.90 * pulse)), lineWidth: 2.5)
            }
        }
    }

    private static func drawItem(_ ctx: GraphicsContext, _ item: UnpackingItemState, time: Double,
                                 floatingGlow: Bool, reduceMotion: Bool, propAspect: CGSize) {
        if floatingGlow {
            // Seat the waiting object on a cozy stitched packing-paper mat with grounded shadow!
            let width = item.size.width * propAspect.width * 1.18
            let foot = item.pos.y + item.size.height * 0.5
            drawContactShadow(ctx, at: CGPoint(x: item.pos.x, y: foot + 3), width: width * 1.06, height: 12, alpha: 0.18)
            let pad = Path(ellipseIn: CGRect(x: item.pos.x - width / 2, y: foot - 6, width: width, height: 14))
            ctx.fill(pad, with: .color(Color(hex: 0xFDF2CC)))
            ctx.stroke(pad, with: .color(Color(hex: 0xA8825A)), lineWidth: 2.0)
        }

        var c = ctx
        if item.lift > 0.02 {
            c.addFilter(.shadow(
                color: Color(hex: 0x5B534C, alpha: 0.24 * Double(item.lift)),
                radius: 3 + 7 * item.lift,
                x: 4 * item.lift,
                y: 8 + 14 * item.lift
            ))
        }

        c.drawLayer { l in
            l.translateBy(x: item.pos.x, y: item.pos.y)
            let half = item.size.height * 0.5
            // Keep the silhouette isotropic without moving its seated support edge.
            l.translateBy(x: 0, y: half * (1 - propAspect.height))
            l.scaleBy(x: propAspect.width, y: propAspect.height)
            l.rotate(by: .radians(Double(item.tilt)))
            let pose = UnpackingSeatFeedback.pose(squash: item.squash, lift: item.lift, footY: half, reduceMotion: reduceMotion)
            l.translateBy(x: 0, y: pose.offsetY)
            l.scaleBy(x: pose.scale.width, y: pose.scale.height)
            UnpackingItemArt.draw(
                item.kind,
                color: item.color,
                in: l,
                isLit: item.isLit,
                interactPhase: item.interactTimer,
                time: time
            )
        }
    }

    private static func drawParticles(_ w: UnpackingWorld, _ ctx: GraphicsContext) {
        for p in w.particles {
            let t = CGFloat((w.time - p.born) / max(0.01, p.life))
            switch p.kind {
            case .sparkle:
                let s = p.size * (1 - t * 0.65)
                var c = ctx
                c.translateBy(x: p.pos.x, y: p.pos.y)
                c.rotate(by: .radians(Double(p.rot)))
                c.opacity = Double(max(0, 1 - t))
                c.fill(Twinkle().path(in: CGRect(x: -s / 2, y: -s / 2, width: s, height: s)), with: .color(p.color.color))
            case .puff:
                let r = p.size * (0.6 + t)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: p.pos.x - r, y: p.pos.y - r, width: r * 2, height: r * 2)),
                    with: .color(p.color.color(Double(max(0, 0.55 * (1 - t)))))
                )
            case .tissue:
                var c = ctx
                c.translateBy(x: p.pos.x, y: p.pos.y)
                c.rotate(by: .radians(Double(p.rot)))
                c.scaleBy(x: max(0.35, abs(cos(p.rot * 1.4))), y: 1)
                c.opacity = Double(max(0, 1 - t))
                let tr = CGRect(x: -p.size * 0.5, y: -p.size * 0.34, width: p.size, height: p.size * 0.68)
                c.fill(Path(roundedRect: tr, cornerRadius: 3), with: .color(p.color.color))
                c.stroke(Path(roundedRect: tr, cornerRadius: 3), with: .color(Color(hex: 0xC6A984, alpha: 0.7)), lineWidth: 1.2)
            case .droplet:
                let r = p.size * (1 - t * 0.35)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: p.pos.x - r * 0.7, y: p.pos.y - r, width: r * 1.4, height: r * 2)),
                    with: .color(p.color.color(Double(max(0, 0.85 * (1 - t)))))
                )
            case .sunMote:
                let alpha = Double(sin(Double(t) * .pi)) * 0.72
                let r = p.size * (0.7 + 0.3 * sin(t * .pi))
                ctx.fill(
                    Path(ellipseIn: CGRect(x: p.pos.x - r, y: p.pos.y - r, width: r * 2, height: r * 2)),
                    with: .color(p.color.color(max(0, alpha)))
                )
            case .confetti:
                var c = ctx
                c.translateBy(x: p.pos.x, y: p.pos.y)
                c.rotate(by: .radians(Double(p.rot)))
                c.scaleBy(x: max(0.15, abs(cos(p.rot * 1.7))), y: 1)
                c.opacity = Double(min(1, max(0, (1 - t) * 3)))
                let r = CGRect(x: -p.size / 2, y: -p.size * 0.32, width: p.size, height: p.size * 0.64)
                c.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(p.color.color))
            case .heart:
                let s = p.size * (0.85 + 0.3 * CGFloat(sin(Double(t) * .pi)))
                StorybookArt.heart(ctx, at: p.pos.pt, size: s, color: p.color.color, opacity: Double(max(0, 1 - t)))
            case .steam:
                let r = p.size * (0.5 + t * 0.9)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: p.pos.x - r, y: p.pos.y - r, width: r * 2, height: r * 2)),
                    with: .color(.white.opacity(Double(max(0, 0.5 * (1 - t)))))
                )
            }
        }
    }

    /// Miniature preview for the room picker: displays HER exact saved room layout if she decorated it,
    /// or the cozy room with taped cardboard boxes, pastel suitcases & woven baskets waiting to be opened!
    static func thumbnail(roomID: UnpackingRoomID, saved: SavedUnpackingRoom?, in ctx: GraphicsContext) {
        let spec = UnpackingRooms.spec(for: roomID)
        let lit = saved?.completed == true
        UnpackingRoomArt.drawRoom(roomID, in: ctx, time: 0.4, warmGlow: lit ? 0.9 : 0)

        let hasDoors = (roomID == .cozyWardrobe)
        let doorsOpen: Bool = {
            guard hasDoors else { return false }
            if let explicit = saved?.wardrobeOpen { return explicit }
            return saved?.placed.contains { UnpackingWorld.wardrobeInteriorSurfaceIDs.contains($0.surfaceID) } ?? false
        }()

        func drawSavedItem(_ item: SavedUnpackingItem) {
            let surfKind = spec.surface(id: item.surfaceID)?.kind
            if surfKind != .wall && surfKind != .wardrobe {
                drawContactShadow(ctx, at: CGPoint(x: item.x, y: item.y + item.kind.size.height * 0.5),
                                  width: item.kind.size.width * 1.02, height: 10, alpha: 0.20)
            }
            var c = ctx
            c.translateBy(x: item.x, y: item.y)
            UnpackingItemArt.draw(item.kind, color: item.color, in: c, isLit: item.isLit, time: 0.4)
        }

        if let saved {
            let sortedPlaced = saved.placed.sorted(by: { $0.z < $1.z })
            if hasDoors {
                if doorsOpen {
                    for item in sortedPlaced where UnpackingWorld.wardrobeInteriorSurfaceIDs.contains(item.surfaceID) {
                        drawSavedItem(item)
                    }
                }
                UnpackingRoomArt.drawWardrobeDoors(ctx, rect: UnpackingWorld.wardrobeDoorRect,
                                                   open: doorsOpen ? 1 : 0, highlightPulse: 0)
                for item in sortedPlaced where !UnpackingWorld.wardrobeInteriorSurfaceIDs.contains(item.surfaceID) {
                    drawSavedItem(item)
                }
            } else {
                for item in sortedPlaced {
                    drawSavedItem(item)
                }
            }
            let placedIDs = Set(saved.placed.map(\.itemID))
            let stagedIDs = Set((saved.staged ?? []).map(\.itemID))
            for box in spec.boxes {
                let leftItems = box.items.filter { !placedIDs.contains($0.id) && !stagedIDs.contains($0.id) }
                if !leftItems.isEmpty {
                    let opened = saved.openedBoxes.contains(box.id)
                    UnpackingRoomArt.drawContainer(
                        ctx,
                        kind: box.container,
                        tintHex: box.tintHex,
                        rect: box.rect,
                        open: opened ? 1 : 0,
                        tapePeel: opened ? 1 : 0,
                        tissueRustle: 0,
                        remainingCount: leftItems.count,
                        kick: 0,
                        collapse: 0,
                        highlightPulse: 0,
                        peekItem: opened ? leftItems.first : nil
                    )
                }
            }
        } else {
            if hasDoors {
                UnpackingRoomArt.drawWardrobeDoors(ctx, rect: UnpackingWorld.wardrobeDoorRect, open: 0, highlightPulse: 0)
            }
            for box in spec.boxes {
                drawContactShadow(ctx, at: CGPoint(x: box.rect.midX, y: box.rect.maxY + 2),
                                  width: box.rect.width * 1.1, height: 14, alpha: 0.22)
                UnpackingRoomArt.drawContainer(
                    ctx,
                    kind: box.container,
                    tintHex: box.tintHex,
                    rect: box.rect,
                    open: 0,
                    tapePeel: 0,
                    tissueRustle: 0,
                    remainingCount: box.items.count,
                    kick: 0,
                    collapse: 0,
                    highlightPulse: 0,
                    peekItem: nil
                )
            }
        }
    }
}
