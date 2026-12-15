import SwiftUI

struct PuffyStickerRoom: View {
    let exit: () -> Void
    var body: some View {
        GeometryReader { geo in
            let safe = geo.safeAreaInsets
            let book = PuffyBookLayout(size: geo.size, left: safe.leading, right: safe.trailing,
                                       top: safe.top, bottom: safe.bottom)
            PuffyWorkspace(exit: exit, book: book)
        }
    }
}

private struct PuffyWorkspace: View {
    let exit: () -> Void
    let baseBook: PuffyBookLayout
    init(exit: @escaping () -> Void, book: PuffyBookLayout) { self.exit = exit; self.baseBook = book }
    private var book: PuffyBookLayout {
        var layout = baseBook
        layout.mannequin = PuffyMannequinSnap.target(stickerID: 0, boardID: page.rawValue) != nil
        if (page.sheet?.board.stickers.count ?? 0) >= 15 { layout.denseCount = page.order.count }
        layout.stockFolded = layout.dense && stockFolded
        return layout
    }
    @State private var art: PuffyRasterArt.Page?
    @State private var atlas = false
    @State private var studioPage: PuffyStickerPage?
    @State private var wholeStock = false
    @AccessibilityFocusState private var sheetFocus: Bool
    @State private var stockFolded = true
    @State private var bank = 0
    @StateObject private var store = PuffyStickerStore()
    @AppStorage("puffy-stickers.v2.lastPage") private var page: PuffyStickerPage = .princess
    @State private var selected: Int?
    @State private var drag: PuffyContact?
    // Keep per-frame changes local to the flying face and return marker.
    @State private var flight = PuffyFlight()
    @State private var pressed: Int?
    @State private var settling: Int?
    @State private var landingKey = UUID()
    @State private var feedback = PuffyStickerFeedback()
    @State private var sparkle: Int?
    @State private var tapLift: LiftReplay?
    @State private var travelling: Int?
    @State private var arrival = CGSize.zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            ZStack(alignment: .topLeading) {
                if let art, art.id == page {
                    playable(art)
                } else if page.sheet != nil {
                    ProgressView().position(x: book.spread.midX, y: book.spread.midY)
                }
                chrome.disabled(drag != nil && !book.dense).zIndex(6)
                if page.sheet == nil {
                    Label("Sticker art isn’t available", systemImage: "photo.badge.exclamationmark")
                        .font(.headline)
                        .foregroundStyle(Theme.ink)
                        .position(x: book.spread.midX, y: book.spread.midY)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: book.size.width, height: book.size.height)
            .allowsHitTesting(!wholeStock && studioPage == nil)
        }
        .accessibilityHidden(atlas || wholeStock || studioPage != nil)
        .overlay { if atlas { chooser } }
        .overlay { if wholeStock { wholeSheet } }
        .overlay {
            if let studioPage {
                PuffyPrincessStudio(page: studioPage) {
                    self.studioPage = nil
                    atlas = true
                }
            }
        }
        .onChange(of: book) { _ in cancelDrag(); clearEffects() }
        .task(id: page) {
            let requested = page
            let ready = await PuffyRasterArt.prepare(requested)
            guard !Task.isCancelled, page == requested else { return }
            art = ready
        }
        .onAppear { PuffyStickerPlayer.shared.prepare() }
        .onDisappear {
            clearEffects()
            cancelDrag()
            PuffyStickerPlayer.shared.stop()
        }
        .onChange(of: page) { _ in selected = nil; bank = 0; stockFolded = true; wholeStock = false; clearEffects(); cancelDrag() }
        .onChange(of: scenePhase) { phase in if phase != .active { clearEffects(); cancelDrag() } }
    }

    @ViewBuilder private func playable(_ images: PuffyRasterArt.Page) -> some View {
        spread
        if !book.stockFolded { sheet }
        ForEach(store.board.placements(on: page)) { p in
            piece(p.stickerID, point: book.center(p, page: page),
                  scale: book.visualScale(p.scale, page: page, id: p.id), rotation: p.rotation, placed: true)
        }
        PuffyTouchSurface(begin: begin, update: update, cancel: cancelDrag)
            .frame(width: book.size.width, height: book.size.height)
            .accessibilityHidden(true)
        if let lift = tapLift, images.id == page, page.keys.indices.contains(lift.id) {
            let key = page.keys[lift.id]
            PuffyTapLift(key: key, art: images.faces[key], side: book.stickerSide * lift.scale,
                         axis: lift.axis - lift.rotation * .pi / 180)
                .rotationEffect(.degrees(lift.rotation))
                .id(landingKey)
                .position(lift.point)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .zIndex(4)
        }
        PuffyFlyingFace(flight: flight, book: book, images: images)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .zIndex(5)
    }

    @ViewBuilder private var spread: some View {
        let r = book.scenery
        let panel = book.mannequin ? book.spread : r
        if book.mannequin {
            Color(hex: page.dock).frame(width: r.width, height: r.height)
                .position(x: r.midX, y: r.midY).allowsHitTesting(false)
        }
        PuffyScenery(art: art?.plate).equatable()
            .frame(width: panel.width, height: panel.height)
            .position(x: panel.midX, y: panel.midY)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }

    private var order: [Int] { page.order }
    private var bankCount: Int { book.dense ? 1 : (page.sheet?.bankCount ?? 1) }

    private var returning: Int? {
        guard let drag, drag.page == page, drag.lifted,
              store.placement(page: page, stickerID: drag.id) != nil else { return nil }
        return drag.id
    }

    private var shownBank: Int {
        if book.dense { return 0 }
        guard let returning, let index = order.firstIndex(of: returning) else { return bank }
        return index / 4
    }

    private var visible: [Int] {
        if book.stockFolded { return [] }
        return book.dense ? order : Array(order.dropFirst(shownBank * 4).prefix(4))
    }

    private func slot(_ id: Int) -> CGPoint { book.slot(order.firstIndex(of: id) ?? 0) }

    private var sheet: some View {
        let r = book.sheet
        return ZStack(alignment: .topLeading) {
            ZStack(alignment: .leading) {
                Color(hex: page.dock)
                LinearGradient(
                    stops: [
                        .init(color: .white.opacity(0.24), location: 0.0),
                        .init(color: .white.opacity(0.05), location: 0.25),
                        .init(color: .clear, location: 0.46),
                        .init(color: .white.opacity(0.14), location: 0.64),
                        .init(color: .clear, location: 0.80)
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                Color.white.opacity(0.92).frame(width: 4)
                if book.dense {
                    VStack(spacing: max(18, r.height / 14)) {
                        ForEach(0..<10, id: \.self) { _ in
                            Capsule()
                                .fill(Color.white)
                                .overlay(Capsule().strokeBorder(Theme.ink.opacity(0.45), lineWidth: 1.4))
                                .frame(width: 14, height: 6)
                                .offset(x: -5)
                        }
                    }
                }
            }
            .frame(width: r.width + book.right, height: r.height + book.top + book.bottom)
            .offset(x: r.minX, y: -book.top)
            .shadow(color: Color.black.opacity(0.22), radius: 7, x: -3, y: 0)
            ForEach(visible, id: \.self) { id in
                let point = slot(id)
                let onSheet = store.placement(page: page, stickerID: id) == nil
                if !onSheet || (drag?.id == id && drag?.lifted == true) {
                    stickerFace(id, silhouette: true)
                        .opacity(0.42)
                        .position(point)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
                if returning == id {
                    PuffyReturnTarget(flight: flight, book: book)
                        .position(point)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
                if onSheet { piece(id, point: point, placed: false) }
            }
        }
        .frame(width: book.size.width, height: book.size.height, alignment: .topLeading)
    }

    private func tool(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: book.button * 0.46, weight: .bold))
                .foregroundStyle(Theme.ink)
                .frame(width: book.button, height: book.button)
                .background(Theme.cream, in: Circle())
                .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
    }

    private var wholeSheet: some View {
        let layout = book.stockSpread
        return ZStack(alignment: .topLeading) {
            Color(hex: page.dock).ignoresSafeArea()
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.24), location: 0.0),
                    .init(color: .white.opacity(0.05), location: 0.28),
                    .init(color: .clear, location: 0.50),
                    .init(color: .white.opacity(0.14), location: 0.70),
                    .init(color: .clear, location: 0.88)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
            RoundedRectangle(cornerRadius: 17)
                .strokeBorder(Color.white.opacity(0.88), lineWidth: 3)
                .frame(width: layout.rect.width + 8, height: layout.rect.height + 8)
                .position(x: layout.rect.midX, y: layout.rect.midY)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
            ForEach(order.indices, id: \.self) { index in
                wholeStockSticker(order[index], at: layout.slot(index), pitch: layout.pitch)
            }
            VStack(spacing: book.gap) {
                tool("rectangle.landscape", "Back to the sticker board") {
                    closeWholeSheet()
                }
                tool("rectangle.split.2x1", "See board and sheet together to drag stickers") {
                    closeWholeSheet()
                    stockFolded = false
                }
            }
            .padding(.top, 3)
            .padding(.leading, 6)
        }
        .frame(width: book.size.width, height: book.size.height)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { closeWholeSheet() }
        .accessibilityIdentifier("puffy.wholeSheet")
    }

    private func wholeStockSticker(_ id: Int, at origin: CGPoint, pitch: CGFloat) -> some View {
        let key = page.keys[id]
        let onBoard = store.placement(page: page, stickerID: id) != nil
        let side = pitch * 0.98
        return Button {
            guard wholeStock, !onBoard else { return }
            placeFromSheet(id, stockOrigin: origin, stockSide: side)
        } label: {
            PuffyFace(key: key, silhouette: onBoard, art: art?.faces[key]).equatable()
                .frame(width: side, height: side)
                .shadow(color: Theme.ink.opacity(onBoard ? 0 : 0.20), radius: 2, y: 3)
                .opacity(onBoard ? 0.56 : 1)
                .frame(width: pitch, height: pitch)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(onBoard || store.status == .protected || art?.id != page)
        .accessibilityLabel((page.sheet?.sticker(id)?.label ?? AccessColor.words(key)) + " sticker")
        .accessibilityValue(onBoard ? "Already on the board" : "On the sheet")
        .accessibilityHint(onBoard ? "" : "Peel and place on the board")
        .position(origin)
    }

    private func closeWholeSheet() {
        wholeStock = false
        sheetFocus = true
        Sound.shared.play(.flip, volume: 0.18)
    }

    private var chrome: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: book.gap) {
                tool("house.fill", "Home") {
                    cancelDrag()
                    clearEffects()
                    exit()
                    Sound.shared.play(.flip, volume: 0.18)
                }
                .disabled(drag != nil)
                Button {
                    cancelDrag()
                    clearEffects()
                    Sound.shared.play(.flip, volume: 0.18)
                    atlas = true
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11).fill(Theme.ink).rotationEffect(.degrees(-8))
                        RoundedRectangle(cornerRadius: 11).fill(Theme.cream).padding(2)
                        if let art, art.id == page, let id = order.first, page.keys.indices.contains(id) {
                            PuffyFace(key: page.keys[id], art: art.faces[page.keys[id]]).equatable().padding(3)
                        } else {
                            Image(systemName: "photo.on.rectangle").foregroundStyle(Theme.ink)
                        }
                    }
                    .frame(width: book.button, height: book.button)
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Choose a scene")
                .disabled(drag != nil)
                if book.dense {
                    tool(stockFolded ? "square.grid.3x3.fill" : "arrow.right.to.line",
                         stockFolded ? "Open the whole sticker sheet" : "Fold sticker sheet") {
                        cancelDrag()
                        clearEffects()
                        if stockFolded { wholeStock = true }
                        else { stockFolded = true }
                        Sound.shared.play(.flip, volume: 0.18)
                    }
                    .accessibilityValue(stockFolded ? "Board focused" : "Sheet open")
                    .accessibilityIdentifier("puffy.foldSheet")
                    .accessibilityFocused($sheetFocus)
                } else if book.showsNext {
                    tool("chevron.right", "Next scene") {
                        let pages = PuffyStickerPage.allCases
                        let index = pages.firstIndex(of: page) ?? 0
                        cancelDrag()
                        clearEffects()
                        Sound.shared.play(.flip, volume: 0.18)
                        page = pages[(index + 1) % pages.count]
                    }
                }
                Spacer(minLength: 0)
                if store.canUndo(on: page) {
                    tool("arrow.uturn.backward", "Undo last change") {
                        guard drag == nil, store.undo(on: page) else { return }
                        clearEffects()
                        selected = nil
                    }
                    .disabled(drag != nil)
                }
                if let selected, store.placement(page: page, stickerID: selected) != nil {
                    tool("arrow.clockwise", "Turn sticker") { edit(selected, turn: 30) }
                        .disabled(drag != nil)
                    tool("arrow.up.left.and.arrow.down.right", "Change size") { edit(selected, resize: true) }
                        .disabled(drag != nil)
                    tool("tray.and.arrow.down.fill", "Return to sheet") { returnPiece(selected) }
                        .disabled(drag != nil)
                }
            }
            .padding(.vertical, 3)
            .padding(.leading, 6)
            .frame(height: book.size.height)
            .padding(.trailing, 6)
            .background(Theme.cream.opacity(0.86))
            if !book.dense {
            Button {
                guard drag == nil else { return }
                clearEffects()
                Sound.shared.play(.flip, volume: 0.18)
                bank = (bank + 1) % bankCount
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: returning == nil ? "chevron.down" : "tray.and.arrow.down.fill").font(.system(size: book.button * 0.44, weight: .heavy))
                    HStack(spacing: 4) {
                        ForEach(0..<bankCount, id: \.self) { index in
                            Circle().fill(index == shownBank ? Theme.ink : Theme.ink.opacity(0.28))
                                .frame(width: book.dotSide, height: book.dotSide)
                        }
                    }
                }
                .foregroundStyle(Theme.ink)
                .frame(width: book.dockWidth, height: book.button)
                .contentShape(Rectangle())
            }
            .buttonStyle(Squish())
            .accessibilityLabel("More stickers")
            .accessibilityValue("Sheet \(bank + 1) of \(bankCount)")
            .disabled(bankCount == 1)
            .position(x: book.sheet.midX, y: book.size.height - book.button / 2 - 4)
            }
        }
    }

    private var chooser: some View {
        let pages = PuffyStickerPage.allCases
        let columns = min(5, pages.count)
        let width = book.chooserCardWidth(count: pages.count, columns: columns)
        return ZStack(alignment: .topLeading) {
            Theme.cream.ignoresSafeArea()
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 10), count: columns), spacing: 10) {
                ForEach(pages) { value in
                    Button {
                        cancelDrag()
                        clearEffects()
                        Sound.shared.play(.flip, volume: 0.18)
                        page = value
                        atlas = false
                    } label: {
                        PuffySceneCard(page: value, width: width)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(
                                page == value ? Theme.ink : Theme.blush, lineWidth: 4))
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(sceneName(value))
                }
            }
            .frame(width: book.size.width, height: book.size.height - book.button - 12)
            .offset(y: book.button + 8)
            tool("xmark", "Close scenes") { atlas = false; Sound.shared.play(.flip, volume: 0.18) }.padding(6)
            HStack(spacing: 8) {
                studioDoor(.sunCourt, icon: "crown.fill", label: "Sun princess studio")
                studioDoor(.moonCourt, icon: "moon.stars.fill", label: "Moon princess studio")
                studioDoor(.roseCourt, icon: "flower.fill", label: "Rose princess studio")
            }
            .padding(6)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func studioDoor(_ value: PuffyStickerPage, icon: String, label: String) -> some View {
        tool(icon, label) {
            cancelDrag()
            clearEffects()
            atlas = false
            studioPage = value
            Sound.shared.play(.flip, volume: 0.18)
        }
        .accessibilityHint("Dress a princess, then take her onto a scene as one sticker")
    }

    private func sceneName(_ page: PuffyStickerPage) -> String {
        switch page {
        case .princessGarden: return "Princess garden"
        case .unicornCloud: return "Unicorn clouds"
        case .sunCourt: return "Sun Court Princess"
        case .moonCourt: return "Moon Court Princess"
        case .moonlitLibrary: return "Moonlit Library"
        default: return AccessColor.words(page.rawValue)
        }
    }

    private func stickerFace(_ id: Int, silhouette: Bool = false) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        return PuffyFace(key: key, silhouette: silhouette, art: art?.faces[key]).equatable()
            .frame(width: book.stickerSide, height: book.stickerSide)
    }

    private func piece(_ id: Int, point: CGPoint, scale: Double = 1, rotation: Double = 0, placed: Bool) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        let face = stickerFace(id)
        let landing: CGFloat = settling == id ? 0 : 1
        let active = drag?.id == id && drag?.lifted == true
        let movingFace = face
            .shadow(color: Theme.ink.opacity(0.33), radius: 0, y: min(4, book.stickerSide * 0.026))
            .shadow(color: Theme.ink.opacity(0.21), radius: 2, y: 3)
            .overlay {
                if selected == id && placed && drag == nil && travelling != id {
                    Circle().strokeBorder(Theme.cream, lineWidth: 3)
                        .overlay(Circle().strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 1.6, dash: [5, 6])))
                        .padding(-5)
                }
            }
            .rotationEffect(.degrees(rotation))
            .scaleEffect(CGFloat(scale))
            .modifier(PuffyPress(progress: landing, touching: pressed == id, reduced: reduceMotion))
            .offset(travelling == id ? arrival : .zero)
            .opacity(active || tapLift?.id == id ? 0 : 1)
            .overlay {
                if placed && sparkle == id && !reduceMotion {
                    PuffyGlints(side: book.stickerSide * CGFloat(scale)).id(landingKey)
                }
            }
        let control = movingFace
            .frame(width: book.targetSide, height: book.targetSide)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel((page.sheet?.sticker(id)?.label ?? AccessColor.words(key)) + " sticker")
            .accessibilityValue(placed ? "On the page" : "On the sheet")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                guard drag == nil else { return }
                if placed { select(id) }
                else { placeFromSheet(id) }
            }
        return stickerActions(control, id: id, placed: placed).position(point)
    }

    @ViewBuilder
    private func stickerActions<Content: View>(_ content: Content, id: Int, placed: Bool) -> some View {
        if placed {
            let movement = content
            .accessibilityAction(named: Text("Move left")) { edit(id, dx: -0.06) }
            .accessibilityAction(named: Text("Move right")) { edit(id, dx: 0.06) }
            .accessibilityAction(named: Text("Move up")) { edit(id, dy: -0.06) }
            .accessibilityAction(named: Text("Move down")) { edit(id, dy: 0.06) }
            let editActions = movement
                .accessibilityAction(named: Text("Turn")) { edit(id, turn: 30) }
                .accessibilityAction(named: Text("Change size")) { edit(id, resize: true) }
                .accessibilityAction(named: Text("Return to sheet")) { returnPiece(id) }
            if book.mannequin {
                editActions.accessibilityAction(named: Text("Fit onto princess")) { fitAccessible(id) }
            } else {
                editActions
            }
        } else if book.mannequin {
            content.accessibilityAction(named: Text("Fit onto princess")) { fitAccessible(id) }
        } else {
            content
        }
    }

    private func begin(_ point: CGPoint) -> UUID? {
        guard scenePhase == .active, !wholeStock, drag == nil, store.status != .protected else { return nil }
        guard let session = book.contact(at: point, page: page, board: store.board, visible: visible) else {
            selected = nil
            return nil
        }
        clearEffects()
        drag = session
        pressed = session.id
        feedback.begin(id: session.token)
        let token = session.token
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            guard var held = drag, held.token == token, !held.lifted else { return }
            held.holdEdge()
            drag = held
            flight.contact = held
            pressed = nil
            feedback.emit(.lift, for: token)
        }
        return token
    }

    private func update(_ token: UUID, _ translation: CGSize, _ previous: CGSize?, _ current: CGSize?, _ ended: Bool) {
        guard var session = flight.contact ?? drag, session.token == token, session.page == page, scenePhase == .active else { return }
        let wasLifted = session.lifted
        let wasDetached = session.detached
        session.follow(translation)
        if let previous, let current, previous != current {
            session.transform(from: previous, to: current)
        }
        // A coalesced end sample can cross lift without presenting it.
        // Replay the visible peel only if a real placement/return succeeds.
        if session.lifted && !wasLifted && !ended {
            feedback.emit(.lift, for: session.token)
            pressed = nil
        }
        if session.detached && !wasDetached && (!ended || wasLifted) {
            feedback.emit(.stickyRelease, for: session.token)
        }
        if !ended {
            if session.lifted { flight.contact = session }
            if !wasLifted { drag = session }
            return
        }
        defer { cancelDrag() }
        let id = session.id
        let original = store.placement(page: page, stickerID: id)
        let placed = original != nil
        let destination = session.destination(placed: placed, in: book)
        let replay = session.needsReleaseReplay(wasLifted: wasLifted, reduceMotion: reduceMotion)
            ? LiftReplay(id: id, point: session.origin,
                         scale: CGFloat(original.map { book.visualScale($0.scale, page: page, id: id) } ?? 1),
                         rotation: original?.rotation ?? 0, axis: session.edgeAngle)
            : nil
        switch destination {
        case .tap:
            if placed { select(id) }
            else { placeFromSheet(id, token: session.token, lifted: wasLifted) }
        case .sheet:
            returnPiece(id, token: session.token, from: replay?.point ?? session.point, replay: replay)
        case .page(let p):
            let target = session.detached ? book.mannequinAnchor(id: id, page: page, at: session.point) : nil
            let factor = session.scale / book.scaleBasis(page: page, id: id)
            let range = PuffyStickerPlacement.scaleRange(on: page)
            if store.place(page: page, stickerID: id, x: target?.x ?? Double(p.x), y: target?.y ?? Double(p.y),
                           scale: target == nil ? min(range.upperBound, max(range.lowerBound, factor)) : 1,
                           rotation: target == nil ? session.rotation : 0) {
                seat(id, from: replay?.point ?? session.point, token: session.token, replay: replay)
            }
        case .cancel:
            break
        }
    }

    private func select(_ id: Int) { selected = id }

    private func placeFromSheet(_ id: Int, token: UUID? = nil, lifted: Bool = false,
                                stockOrigin: CGPoint? = nil, stockSide: CGFloat? = nil) {
        guard scenePhase == .active, token != nil || drag == nil,
              store.placement(page: page, stickerID: id) == nil else { return }
        let p = book.suggestion(page: page, id: id)
        let scale = book.suggestedScale(page: page, id: id)
        let home = book.normalized(p, scale: scale)
        if store.place(page: page, stickerID: id, x: Double(home.x), y: Double(home.y), scale: book.mannequin ? 1 : scale) {
            if stockOrigin != nil {
                wholeStock = false
                sheetFocus = true
            }
            let start = stockOrigin ?? slot(id)
            let replayScale = stockSide.map { $0 / max(1, book.stickerSide) } ?? 1
            let replay = lifted ? nil : LiftReplay(id: id, point: start, scale: replayScale, rotation: 0, axis: .pi)
            seat(id, from: start, token: token, replay: replay)
        }
    }

    private func fitAccessible(_ id: Int) {
        guard drag == nil, let target = PuffyMannequinSnap.target(stickerID: id, boardID: page.rawValue) else { return }
        let current = store.placement(page: page, stickerID: id)
        let start = current.map { book.center($0, page: page) } ?? slot(id)
        if store.place(page: page, stickerID: id, x: target.x, y: target.y, scale: 1, rotation: 0) {
            let lift = current == nil ? LiftReplay(id: id, point: start, scale: 1, rotation: 0, axis: .pi) : nil
            seat(id, from: start, token: nil, replay: lift)
        }
    }

    private func returnPiece(_ id: Int, token: UUID? = nil, from: CGPoint? = nil, replay: LiftReplay? = nil) {
        guard token != nil || drag == nil else { return }
        guard let piece = store.placement(page: page, stickerID: id),
              store.returnToSheet(page: page, stickerID: id) else { return }
        selected = nil
        bank = (order.firstIndex(of: id) ?? 0) / 4
        if book.stockFolded {
            // The persisted return is already complete. Reveal its physical
            // slot without attempting a flight between two layout planes.
            cancelDrag()
            clearEffects()
            stockFolded = false
            signal(.return)
            return
        }
        let destination = slot(id)
        let origin = from ?? book.center(piece, page: page)
        settle(id, offset: CGSize(width: origin.x - destination.x, height: origin.y - destination.y), phase: .return, token: token, replay: replay)
    }

    private func seat(_ id: Int, from start: CGPoint, token: UUID?, replay: LiftReplay? = nil) {
        selected = id
        guard let p = store.placement(page: page, stickerID: id) else { return }
        let center = book.center(p, page: page)
        settle(id, offset: CGSize(width: start.x - center.x, height: start.y - center.y),
               phase: .press, token: token, replay: replay)
    }

    private func clearEffects() {
        if tapLift != nil {
            feedback.end(id: landingKey)
            PuffyStickerPlayer.shared.fadeLift()
        }
        tapLift = nil
        landingKey = UUID()
        travelling = nil
        settling = nil
        sparkle = nil
    }

    private func settle(_ id: Int, offset: CGSize, phase: PuffyStickerFeedback.Phase,
                        token: UUID?, replay: LiftReplay? = nil) {
        clearEffects()
        guard !reduceMotion else { signal(phase, token: token); return }
        let key = landingKey
        let timing = PuffyLanding(automatic: replay != nil, distance: hypot(offset.width, offset.height),
                                  side: book.stickerSide, reduced: reduceMotion)
        let travel = timing.travelDuration > 0
        if timing.peelDuration > 0 {
            tapLift = replay
            feedback.begin(id: key)
            feedback.emit(.lift, for: key)
        }
        arrival = offset
        travelling = id
        if !travel {
            settling = id
            signal(phase, token: token)
        }
        // Always commit before animating. A page change, interruption or a new
        // touch invalidates both the delayed sound and the remaining animation.
        DispatchQueue.main.asyncAfter(deadline: .now() + timing.departure) {
            guard landingKey == key else { return }
            if tapLift?.id == id {
                tapLift = nil
                feedback.emit(.stickyRelease, for: key, separateImpact: timing.travelDuration >= 0.075)
                feedback.end(id: key)
            }
            let easing: Animation = travel ? .easeOut(duration: timing.travelDuration) : .spring(response: 0.21, dampingFraction: 0.82)
            withAnimation(easing) { travelling = nil }
        }
        let delay = timing.impact
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard landingKey == key, drag == nil else { return }
            if travel {
                settling = id
                signal(phase)
            }
            if phase == .press { sparkle = id }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.032) {
            guard landingKey == key, settling == id else { return }
            withAnimation(.linear(duration: 0.25)) { settling = nil }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.39) {
            if landingKey == key { sparkle = nil }
        }
    }

    private func edit(_ id: Int, dx: Double = 0, dy: Double = 0, turn: Double = 0, resize: Bool = false) {
        guard drag == nil else { return }
        guard let p = store.placement(page: page, stickerID: id) else { return }
        clearEffects()
        let scale = resize ? (p.scale > 1.15 ? 0.8 : p.scale < 0.9 ? 1 : 1.24) : p.scale
        let point = book.normalized(book.point(x: p.x + dx, y: p.y + dy),
                                    scale: book.visualScale(scale, page: page, id: id))
        let angle = (p.rotation + turn + 540).truncatingRemainder(dividingBy: 360) - 180
        if store.place(page: page, stickerID: id, x: Double(point.x), y: Double(point.y), scale: scale, rotation: angle) {
            selected = id
        }
    }

    private func signal(_ phase: PuffyStickerFeedback.Phase, token: UUID? = nil) {
        if let token { feedback.emit(phase, for: token); return }
        let next = UUID()
        feedback.begin(id: next)
        feedback.emit(phase, for: next)
        feedback.end(id: next)
    }

    private func cancelDrag() {
        if let drag {
            feedback.end(id: drag.token)
            if drag.lifted { PuffyStickerPlayer.shared.fadeLift() }
        }
        flight.contact = nil
        drag = nil
        pressed = nil
    }
}

private struct LiftReplay {
    let id: Int
    let point: CGPoint
    let scale: CGFloat
    let rotation: Double
    let axis: Double
}

private struct PuffyTapLift: View {
    let key: String
    let art: UIImage?
    let side: CGFloat
    let axis: Double
    @State private var progress: CGFloat = 0

    var body: some View {
        let timing = PuffyLanding(automatic: true, distance: 0, side: side, reduced: false)
        PuffyRoll(key: key, art: art, progress: progress, axis: axis, side: side, pull: .zero, grip: 0.31)
            .shadow(color: Theme.ink.opacity(0.30), radius: 2 + 4 * progress, y: 3 + 8 * progress)
            .onAppear { withAnimation(.linear(duration: timing.peelDuration)) { progress = 1 } }
    }
}

private struct PuffySceneCard: View {
    let page: PuffyStickerPage
    let width: CGFloat
    @State private var art: PuffyRasterArt.Page?

    var body: some View {
        PuffyScenery(art: art?.plate).equatable()
            .frame(width: width, height: width * 0.76)
            .overlay(alignment: .bottomTrailing) {
                if let art, let id = page.order.first, page.keys.indices.contains(id) {
                    let key = page.keys[id]
                    PuffyFace(key: key, art: art.faces[key])
                        .frame(width: width * 0.49, height: width * 0.49)
                        .rotationEffect(.degrees(9))
                        .padding(5)
                }
            }
            .task(id: page) {
                let ready = await PuffyRasterArt.prepare(page, thumbnail: true)
                if !Task.isCancelled { art = ready }
            }
    }
}

private struct PuffyPress: AnimatableModifier {
    var progress: CGFloat
    let touching: Bool
    let reduced: Bool

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        let size = PuffyStickerMotion.landingScale(progress: progress, reduceMotion: reduced)
        let touch: CGFloat = touching && !reduced ? 0.96 : 1
        content.scaleEffect(x: size.width * touch, y: size.height * touch)
    }
}

private final class PuffyFlight: ObservableObject {
    @Published var contact: PuffyContact?
}

/// Only the return target and the floating piece subscribe to drag updates.
private struct PuffyReturnTarget: View {
    @ObservedObject var flight: PuffyFlight
    let book: PuffyBookLayout

    var body: some View {
        let ready = flight.contact?.overSheet(in: book) == true
        let side = book.targetSide
        ZStack {
            Circle().fill(Theme.cream.opacity(ready ? 0.88 : 0.38))
            Circle().strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: ready ? 3 : 2,
                                                               dash: ready ? [] : [5, 4]))
            Image(systemName: ready ? "checkmark" : "tray.and.arrow.down.fill")
                .font(.system(size: side * 0.36, weight: .bold))
                .foregroundStyle(Theme.ink)
        }
        .frame(width: side * 0.92, height: side * 0.92)
    }
}

private struct PuffyFlyingFace: View {
    @ObservedObject var flight: PuffyFlight
    let book: PuffyBookLayout
    let images: PuffyRasterArt.Page
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        if let drag = flight.contact, drag.page == images.id {
            let key = drag.page.keys[drag.id]
            if drag.detached, let anchor = book.mannequinAnchor(id: drag.id, page: drag.page, at: drag.point) {
                Circle().strokeBorder(Theme.cream, style: StrokeStyle(lineWidth: 3, dash: [5, 5]))
                    .frame(width: 34, height: 34)
                    .position(book.point(x: anchor.x, y: anchor.y))
            }
            PuffyLift(drag: drag, side: book.stickerSide, reduced: reduced, art: images.faces[key]).id(drag.token)
        }
    }
}
