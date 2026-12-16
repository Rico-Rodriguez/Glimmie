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
    // Dense boards open with the whole sheet visible; folding is opt-in.
    @State private var stockFolded = false
    @State private var bank = 0
    @StateObject private var store = PuffyStickerStore()
    @AppStorage("puffy-stickers.v2.lastPage") private var page: PuffyStickerPage = .princess
    @State private var selected: Int?
    @State private var drag: PuffyContact?
    // Keep per-frame changes local to the flying face and return marker.
    @State private var flight = PuffyFlight()
    @State private var pressed: Int?
    @State private var settling: Int?
    @State private var squishing: Int?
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
                    // Back returns to the board she came from, not the atlas.
                    self.studioPage = nil
                    atlas = false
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
        .onAppear { store.seedFirstOpenIfEmpty(); PuffyStickerPlayer.shared.prepare() }
        .onDisappear {
            clearEffects()
            cancelDrag()
            PuffyStickerPlayer.shared.stop()
        }
        .onChange(of: page) { _ in selected = nil; bank = 0; wholeStock = false; clearEffects(); cancelDrag() }
        .onChange(of: scenePhase) { phase in if phase != .active { clearEffects(); cancelDrag() } }
    }

    @ViewBuilder private func playable(_ images: PuffyRasterArt.Page) -> some View {
        spread
        if !book.stockFolded { sheet }
        if book.dense && book.stockFolded, let retID = returning, drag?.detached == true {
            foldedReturnDock(retID)
        }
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
        return index / PuffySheet.bankSize
    }

    private var visible: [Int] {
        if book.stockFolded { return [] }
        return book.dense ? order : Array(order.dropFirst(shownBank * PuffySheet.bankSize).prefix(PuffySheet.bankSize))
    }

    private func slot(_ id: Int) -> CGPoint { book.slot(order.firstIndex(of: id) ?? 0) }

    private var sheetBackingGradient: some View {
        ZStack(alignment: .leading) {
            Color(hex: page.dock)
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.32), location: 0.0),
                    .init(color: .white.opacity(0.08), location: 0.24),
                    .init(color: .clear, location: 0.45),
                    .init(color: .white.opacity(0.20), location: 0.65),
                    .init(color: .white.opacity(0.04), location: 0.84),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            Rectangle().fill(Color.white.opacity(0.94)).frame(width: 4)
            Rectangle().fill(Color(hex: 0xD9C8C0).opacity(0.55)).frame(width: 1.5).offset(x: 4)
        }
    }

    private func recessedDieCutSlot(_ id: Int) -> some View {
        // White die-cut rim ghost with a recessed inner shadow, drawn from
        // the sticker's own alpha (see PuffyRasterArt.drawSticker).
        stickerFace(id, slotGhost: true)
    }

    private func foldedReturnDock(_ id: Int) -> some View {
        let dockW: CGFloat = 84
        let overDock = (flight.contact?.point.x ?? 0) >= book.size.width - dockW
            || (flight.contact?.finger.x ?? 0) >= book.size.width - 74
        let targetSide = min(68, book.targetSide * 0.92)
        return ZStack(alignment: .leading) {
            sheetBackingGradient
            VStack(spacing: max(18, book.size.height / 14)) {
                ForEach(0..<10, id: \.self) { _ in
                    Capsule()
                        .fill(Color.white)
                        .overlay(Capsule().strokeBorder(Theme.ink.opacity(0.45), lineWidth: 1.4))
                        .frame(width: 14, height: 6)
                        .offset(x: -5)
                }
            }
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill((overDock ? Theme.lemon : Theme.cream).opacity(overDock ? 0.92 : 0.65))
                        .frame(width: targetSide + 12, height: targetSide + 12)
                    Circle()
                        .strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: overDock ? 3 : 2, dash: overDock ? [] : [5, 4]))
                        .frame(width: targetSide + 12, height: targetSide + 12)
                    stickerFace(id, slotGhost: true)
                        .frame(width: targetSide * 0.82, height: targetSide * 0.82)
                    Image(systemName: overDock ? "checkmark" : "tray.and.arrow.down.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Theme.ink)
                }
            }
            .frame(width: dockW, height: book.size.height)
        }
        .frame(width: dockW + book.right, height: book.size.height + book.top + book.bottom)
        .offset(x: book.size.width - dockW, y: -book.top)
        .shadow(color: Color.black.opacity(0.24), radius: 8, x: -3, y: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var sheet: some View {
        let r = book.sheet
        return ZStack(alignment: .topLeading) {
            ZStack(alignment: .leading) {
                sheetBackingGradient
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
            .frame(width: r.width + book.right, height: r.height + book.top + book.bottom)
            .offset(x: r.minX, y: -book.top)
            .shadow(color: Color.black.opacity(0.22), radius: 7, x: -3, y: 0)
            ForEach(visible, id: \.self) { id in
                let point = slot(id)
                let onSheet = store.placement(page: page, stickerID: id) == nil
                if !onSheet || (drag?.id == id && drag?.lifted == true) {
                    recessedDieCutSlot(id)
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

    private func tool(_ symbol: String, _ label: String, tint: Color = Theme.cream,
                      foreground: Color = Theme.ink, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: book.button * 0.46, weight: .bold))
                .foregroundStyle(foreground)
                .frame(width: book.button, height: book.button)
                .background(tint, in: Circle())
                .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2))
                .shadow(color: Theme.ink.opacity(0.18), radius: 0, y: 2)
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
                    .init(color: .white.opacity(0.30), location: 0.0),
                    .init(color: .white.opacity(0.07), location: 0.28),
                    .init(color: .clear, location: 0.50),
                    .init(color: .white.opacity(0.18), location: 0.70),
                    .init(color: .clear, location: 0.88)
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
            RoundedRectangle(cornerRadius: 17)
                .strokeBorder(Color.white.opacity(0.90), lineWidth: 3)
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
            PuffyFace(key: key, slotGhost: onBoard, art: art?.faces[key]).equatable()
                .frame(width: side, height: side)
                .shadow(color: Theme.ink.opacity(onBoard ? 0 : 0.24), radius: 2.5, y: 3)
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
        PuffyStickerPlayer.shared.playSheetFlip()
    }

    private var defaultStudioTarget: PuffyStickerPage {
        switch page {
        case .moonCourt: return .moonCourt
        case .roseCourt, .princessGarden: return .roseCourt
        default: return .sunCourt
        }
    }

    private var chrome: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: book.gap) {
                tool("house.fill", "Home", tint: Color(hex: 0xFFF3DC)) {
                    cancelDrag()
                    clearEffects()
                    exit()
                    PuffyStickerPlayer.shared.playSheetFlip()
                }
                .disabled(drag != nil)
                Button {
                    cancelDrag()
                    clearEffects()
                    PuffyStickerPlayer.shared.playSheetFlip()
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
                // Princess dress-up is a headline mode, not a hidden extra:
                // a big princess portrait button, always visible in the rail.
                Button {
                    cancelDrag()
                    clearEffects()
                    studioPage = defaultStudioTarget
                    PuffyStickerPlayer.shared.playSheetFlip()
                } label: {
                    ZStack {
                        Circle().fill(Color(hex: 0xF66FA4))
                        if let portrait = PuffyPrincessComposite.image(studio: defaultStudioTarget, wearing: [0, 2], dieCut: true) {
                            Image(uiImage: portrait).resizable().scaledToFit()
                                .padding(book.button * 0.06)
                                .clipShape(Circle())
                        } else {
                            Image(systemName: "crown.fill")
                                .font(.system(size: book.button * 0.5, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Image(systemName: "crown.fill")
                            .font(.system(size: book.button * 0.30, weight: .heavy))
                            .foregroundStyle(Color(hex: 0xF4CF65))
                            .shadow(color: Theme.ink.opacity(0.35), radius: 0, y: 1)
                            .offset(y: -book.button * 0.42)
                    }
                    .frame(width: book.button * 1.18, height: book.button * 1.18)
                    .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2.5))
                    .shadow(color: Theme.ink.opacity(0.20), radius: 0, y: 2)
                }
                .buttonStyle(Squish())
                .disabled(drag != nil)
                .accessibilityLabel("Princess dress-up studio")
                .accessibilityHint("Dress a princess with sticker clothes, then take her onto a scene as one sticker")
                .accessibilityIdentifier("puffy.railPrincessStudio")
                if book.dense {
                    tool(stockFolded ? "square.grid.3x3.fill" : "arrow.right.to.line",
                         stockFolded ? "Open the whole sticker sheet" : "Fold sticker sheet",
                         tint: Color(hex: 0xE7F3FE)) {
                        cancelDrag()
                        clearEffects()
                        if stockFolded { wholeStock = true }
                        else { stockFolded = true }
                        PuffyStickerPlayer.shared.playSheetFlip()
                    }
                    .accessibilityValue(stockFolded ? "Board focused" : "Sheet open")
                    .accessibilityIdentifier("puffy.foldSheet")
                    .accessibilityFocused($sheetFocus)
                } else if book.showsNext {
                    tool("chevron.right", "Next scene", tint: Color(hex: 0xE7F3FE)) {
                        let pages = PuffyStickerPage.allCases
                        let index = pages.firstIndex(of: page) ?? 0
                        cancelDrag()
                        clearEffects()
                        PuffyStickerPlayer.shared.playSheetFlip()
                        page = pages[(index + 1) % pages.count]
                    }
                }
                Spacer(minLength: 0)
                if store.canUndo(on: page) {
                    tool("arrow.uturn.backward", "Undo last change", tint: Color(hex: 0xFFF0D4)) {
                        guard drag == nil, store.undo(on: page) else { return }
                        clearEffects()
                        selected = nil
                    }
                    .disabled(drag != nil)
                }
                if let selected, store.placement(page: page, stickerID: selected) != nil {
                    tool("arrow.clockwise", "Turn sticker", tint: Color(hex: 0xFBE7F1)) { edit(selected, turn: 30) }
                        .disabled(drag != nil)
                    tool("arrow.up.left.and.arrow.down.right", "Change size", tint: Color(hex: 0xEAF6EA)) { edit(selected, resize: true) }
                        .disabled(drag != nil)
                    tool("tray.and.arrow.down.fill", "Return to sheet", tint: Color(hex: 0xFFE9DB)) { returnPiece(selected) }
                        .disabled(drag != nil)
                }
            }
            .padding(.vertical, 3)
            .padding(.leading, 6)
            .frame(height: book.size.height)
            .padding(.trailing, 6)
            .background(Theme.cream)
            .overlay(alignment: .trailing) {
                Rectangle()
                    .fill(Color(hex: 0xE5D2B5))
                    .frame(width: 2)
            }
            .shadow(color: Theme.ink.opacity(0.12), radius: 4, x: 2, y: 0)
            if !book.dense {
            Button {
                guard drag == nil else { return }
                clearEffects()
                PuffyStickerPlayer.shared.playSheetFlip()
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
                        PuffyStickerPlayer.shared.playSheetFlip()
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
            tool("xmark", "Close scenes") { atlas = false; PuffyStickerPlayer.shared.playSheetFlip() }.padding(6)
            HStack(spacing: 8) {
                studioDoor(.sunCourt, icon: "crown.fill", label: "Sun princess studio", tint: Color(hex: 0xFF7CA8))
                studioDoor(.moonCourt, icon: "moon.stars.fill", label: "Moon princess studio", tint: Color(hex: 0x8F6AE0))
                studioDoor(.roseCourt, icon: "flower.fill", label: "Rose princess studio", tint: Color(hex: 0xEE5E9E))
            }
            .padding(6)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func studioDoor(_ value: PuffyStickerPage, icon: String, label: String, tint: Color) -> some View {
        Button {
            cancelDrag()
            clearEffects()
            atlas = false
            studioPage = value
            PuffyStickerPlayer.shared.playSheetFlip()
        } label: {
            ZStack {
                Circle().fill(tint).frame(width: book.button, height: book.button)
                    .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2))
                if let portrait = PuffyPrincessComposite.image(studio: value, wearing: [0, 2], dieCut: true) {
                    Image(uiImage: portrait).resizable().scaledToFit()
                        .frame(width: book.button * 0.86, height: book.button * 0.86)
                        .clipShape(Circle())
                } else {
                    Image(systemName: icon)
                        .font(.system(size: book.button * 0.44, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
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

    private func stickerFace(_ id: Int, silhouette: Bool = false, slotGhost: Bool = false,
                             pressCompression: CGFloat = 0) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        return PuffyFace(key: key, silhouette: silhouette, slotGhost: slotGhost, art: art?.faces[key],
                         pressCompression: pressCompression).equatable()
            .frame(width: book.stickerSide, height: book.stickerSide)
    }

    private func piece(_ id: Int, point: CGPoint, scale: Double = 1, rotation: Double = 0, placed: Bool) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        let isPressing = pressed == id || squishing == id
        let face = stickerFace(id, pressCompression: (isPressing || settling == id) ? 1 : 0)
        let landing: CGFloat = settling == id ? 0 : 1
        let active = drag?.id == id && drag?.lifted == true
        let sh = PuffyPeelProfile.dynamicShadow(rise: 0, side: book.stickerSide * CGFloat(scale), pressing: isPressing)
        let movingFace = face
            .shadow(color: Theme.ink.opacity(placed ? 0.30 : 0.24), radius: 0, y: isPressing ? 1 : min(4, book.stickerSide * 0.026))
            .shadow(color: Theme.ink.opacity(sh.opacity), radius: sh.radius, x: sh.dx, y: sh.dy)
            .overlay {
                if selected == id && placed && drag == nil && travelling != id {
                    Circle().strokeBorder(Theme.cream, lineWidth: 3)
                        .overlay(Circle().strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 1.6, dash: [5, 6])))
                        .padding(-5)
                }
            }
            .rotationEffect(.degrees(rotation))
            .scaleEffect(CGFloat(scale))
            .modifier(PuffyPress(progress: landing, touching: isPressing, reduced: reduceMotion))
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
        flight.resetTracking()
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
        flight.recordSample(translation: translation, detached: session.detached)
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
        let foldedReturn = placed && book.dense && book.stockFolded && session.detached
            && (session.point.x >= book.size.width - 84 || session.finger.x >= book.size.width - 74)
        let destination: PuffyContact.Destination = foldedReturn ? .sheet : session.destination(placed: placed, in: book)
        let replay = session.needsReleaseReplay(wasLifted: wasLifted, reduceMotion: reduceMotion)
            ? LiftReplay(id: id, point: session.origin,
                         scale: CGFloat(original.map { book.visualScale($0.scale, page: page, id: id) } ?? 1),
                         rotation: original?.rotation ?? 0, axis: session.edgeAngle)
            : nil
        switch destination {
        case .tap:
            if placed {
                select(id)
                squishPlaced(id)
            } else {
                placeFromSheet(id, token: session.token, lifted: wasLifted)
            }
        case .sheet:
            returnPiece(id, token: session.token, from: replay?.point ?? session.point, replay: replay)
        case .page(let p):
            let target = session.detached ? book.mannequinAnchor(id: id, page: page, at: session.point) : nil
            let factor = session.scale / book.scaleBasis(page: page, id: id)
            let range = PuffyStickerPlacement.scaleRange(on: page)
            if store.place(page: page, stickerID: id, x: target?.x ?? Double(p.x), y: target?.y ?? Double(p.y),
                           scale: target == nil ? min(range.upperBound, max(range.lowerBound, factor)) : 1,
                           rotation: target == nil ? session.rotation : 0) {
                seat(id, from: replay?.point ?? session.point, token: session.token, replay: replay,
                     princessSnap: target != nil)
            }
        case .cancel:
            break
        }
    }

    private func select(_ id: Int) { selected = id }

    private func squishPlaced(_ id: Int) {
        PuffyStickerPlayer.shared.playSquish()
        guard !reduceMotion else { return }
        let key = landingKey
        squishing = id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.045) {
            guard landingKey == key, squishing == id else { return }
            withAnimation(.spring(response: 0.24, dampingFraction: 0.58)) {
                squishing = nil
            }
        }
    }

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
            seat(id, from: start, token: nil, replay: lift, princessSnap: true)
        }
    }

    private func returnPiece(_ id: Int, token: UUID? = nil, from: CGPoint? = nil, replay: LiftReplay? = nil) {
        guard token != nil || drag == nil else { return }
        guard let piece = store.placement(page: page, stickerID: id),
              store.returnToSheet(page: page, stickerID: id) else { return }
        selected = nil
        bank = (order.firstIndex(of: id) ?? 0) / PuffySheet.bankSize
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

    private func seat(_ id: Int, from start: CGPoint, token: UUID?, replay: LiftReplay? = nil,
                      princessSnap: Bool = false) {
        selected = id
        guard let p = store.placement(page: page, stickerID: id) else { return }
        let center = book.center(p, page: page)
        settle(id, offset: CGSize(width: start.x - center.x, height: start.y - center.y),
               phase: .press, token: token, replay: replay, princessSnap: princessSnap)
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
        squishing = nil
        sparkle = nil
    }

    private func settle(_ id: Int, offset: CGSize, phase: PuffyStickerFeedback.Phase,
                        token: UUID?, replay: LiftReplay? = nil, princessSnap: Bool = false) {
        clearEffects()
        guard !reduceMotion else {
            signal(phase, token: token)
            if princessSnap { PuffyStickerPlayer.shared.playPrincessSnap() }
            return
        }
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
            if princessSnap { PuffyStickerPlayer.shared.playPrincessSnap() }
        }
        // Always commit before animating. A page change, interruption or a new
        // touch invalidates both the delayed sound and the remaining animation.
        DispatchQueue.main.asyncAfter(deadline: .now() + timing.departure) {
            guard landingKey == key else { return }
            if tapLift?.id == id {
                tapLift = nil
                feedback.emit(.stickyRelease, for: key)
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
                if princessSnap { PuffyStickerPlayer.shared.playPrincessSnap() }
            }
            if phase == .press { sparkle = id }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.032) {
            guard landingKey == key, settling == id else { return }
            withAnimation(.linear(duration: 0.26)) { settling = nil }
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
            squishPlaced(id)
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
        flight.resetTracking()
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
        let poke = PuffyPeelProfile.seatedPokeScale(pressing: touching, reduced: reduced)
        content.scaleEffect(x: size.width * poke.width, y: size.height * poke.height)
    }
}

private final class PuffyFlight: ObservableObject {
    @Published var contact: PuffyContact?
    var velocity: CGSize = .zero
    var detachTime: TimeInterval?
    private var prevTranslation: CGSize = .zero
    private var prevSampleTime: TimeInterval = ProcessInfo.processInfo.systemUptime

    func resetTracking() {
        velocity = .zero
        detachTime = nil
        prevTranslation = .zero
        prevSampleTime = ProcessInfo.processInfo.systemUptime
    }

    func recordSample(translation: CGSize, detached: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = max(0.004, min(0.08, now - prevSampleTime))
        let vx = (translation.width - prevTranslation.width) / CGFloat(dt)
        let vy = (translation.height - prevTranslation.height) / CGFloat(dt)
        velocity = CGSize(
            width: velocity.width * 0.45 + vx * 0.55,
            height: velocity.height * 0.45 + vy * 0.55
        )
        prevTranslation = translation
        prevSampleTime = now
        if detached && detachTime == nil {
            detachTime = now
        }
    }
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
            if drag.detached && !reduced, let detachTime = flight.detachTime {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { _ in
                    let sinceDetach = max(0, ProcessInfo.processInfo.systemUptime - detachTime)
                    PuffyLift(
                        drag: drag,
                        side: book.stickerSide,
                        reduced: reduced,
                        art: images.faces[key],
                        velocity: flight.velocity,
                        secondsSinceDetach: sinceDetach
                    )
                    .id(drag.token)
                }
            } else {
                PuffyLift(
                    drag: drag,
                    side: book.stickerSide,
                    reduced: reduced,
                    art: images.faces[key],
                    velocity: flight.velocity,
                    secondsSinceDetach: 0
                )
                .id(drag.token)
            }
        }
    }
}
