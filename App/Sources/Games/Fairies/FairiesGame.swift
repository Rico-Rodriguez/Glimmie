import SwiftUI

enum FairiesGame {
    static let entry = GameEntry(
        id: FairiesSim.gameID,
        title: "Fairies",
        tint: Color(hex: 0xD4829C),
        icon: { AnyView(FairiesTileIcon()) },
        play: { exit in AnyView(FairiesView(exit: exit)) },
        stickers: FairiesFind.stickers
    )
}

private struct FairiesTileIcon: View {
    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            let k = min(size.width, size.height) / 300
            g.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 300 * k) / 2)
            g.scaleBy(x: k, y: k)
            FairiesArt.drawTileIcon(g)
        }
    }
}

private struct FairiesBackdropFill: View {
    let station: FairyStation
    let isNightMode: Bool
    let hasHanbokTea: Bool

    var body: some View {
        let colors: [Color] = {
            switch station {
            case .stage:
                if isNightMode {
                    return [Color(hex: 0x243447), Color(hex: 0x2E4057), Color(hex: 0x1F2E40)]
                }
                return [Theme.cream, Theme.peachWash, Theme.berryWash]
            case .salon:
                return [Theme.cream, Theme.oat, Theme.berryWash]
            case .teaTable:
                if hasHanbokTea {
                    return [Theme.eucalyptusWash, Theme.cream, Theme.lemonWash]
                }
                return [Theme.peachWash, Theme.cream, Theme.skyWash]
            }
        }()
        LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            .animation(.easeInOut(duration: 0.35), value: isNightMode)
    }
}

/// One camera transform and inverse for the compact room, including its drags.
enum FairyRoomFraming {
    static let stage = CGAffineTransform(translationX: FGeo.compactCenter.x, y: FGeo.compactCenter.y)
        .scaledBy(x: 1.16, y: 1.16)
        .translatedBy(x: -FGeo.compactCenter.x, y: -FGeo.compactCenter.y)
    static func scene(_ point: CGPoint, station: FairyStation) -> CGPoint {
        station == .stage ? point.applying(stage.inverted()) : point
    }
}

/// Extend the wallpaper and controls to the screen edges. Keep all play
/// coordinates relative to the center of the original illustrated room.
struct FairyPlayLayout {
    let width: CGFloat
    let screenScale: CGFloat
    let stationSize: CGFloat
    let dockScale: CGFloat
    let headerScale: CGFloat

    init(viewport: CGSize) {
        let scale = GameStageMap(size: viewport).scale
        screenScale = scale
        width = max(GameChromeLayout.width, viewport.width / scale)
        stationSize = max(84, ceil(50 / scale))
        dockScale = min(width / 1024, 1.45)
        headerScale = max(1, ceil(48 / scale) / 64)
    }

    var margin: CGFloat { (width - 1024) / 2 }
    var railX: CGFloat { 1024 + margin - stationSize / 2 - 18 }
}

private final class FairiesSimHolder: ObservableObject {
    let sim = FairiesSim()
}

struct FairiesView: View {
    let exit: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var holder = FairiesSimHolder()
    @State private var uiState: FairiesUIState?
    @State private var showBook = false
    @State private var lastBrushColor: WingBrushColor = .rosePearl
    @State private var lastGlitterHex: UInt32 = FairySalonTool.glitterPalette[0]
    @State private var lastStampKind: WingStampKind = .dewdrop
    @State private var trayDragFairy: FairyKind?
    @State private var dockSugarDrag: SugarStarKind?
    @State private var dockSugarStarted = false
    @State private var dockTreatDrag: FairyTeaTreatKind?
    @State private var dockTreatStarted = false

    private var sim: FairiesSim { holder.sim }
    private var state: FairiesUIState { uiState ?? holder.sim.currentUIState() }

    var body: some View {
        let current = state
        let paused = showBook || scenePhase != .active

        ZStack {
            GeometryReader { viewport in
                let layout = FairyPlayLayout(viewport: viewport.size)
                FairiesBackdropFill(
                    station: current.station,
                    isNightMode: current.isNightMode,
                    hasHanbokTea: current.hasHanbokTea
                )
                .ignoresSafeArea()
                DesignCanvas {
                    room(current, layout: layout, paused: paused)
                }
            }
            .accessibilityHidden(showBook)

            if showBook {
                StickerBookView(game: FairiesSim.gameID) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.identity)
                .zIndex(5)
            }
        }
        .ignoresSafeArea(.container, edges: .vertical)
        .defersSystemGestures(on: .bottom)
        .transaction { if reduceMotion { $0.animation = nil; $0.disablesAnimations = true } }
        .onChange(of: reduceMotion) { sim.reduceMotion = $0 }
        .onAppear {
            sim.reduceMotion = reduceMotion
            sim.recoverWingCoins()
            sim.onUIStateChange = { next in
                uiState = next
            }
            sim.prepareVisitorGoal()
            uiState = sim.currentUIState()
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                resetLocalDrags()
                sim.cancelTransientGestures()
                sim.save()
                sim.resetClock()
            }
        }
        .onChange(of: showBook) { open in
            if !open {
                sim.resetClock()
            }
        }
        .onDisappear {
            sim.save()
        }
    }

    private func room(_ current: FairiesUIState, layout: FairyPlayLayout, paused: Bool) -> some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: paused)) { tl in
                Canvas { ctx, size in
                    sim.step(tl.date)
                    ctx.translateBy(x: layout.margin, y: 0)
                    FairiesArt.drawScene(ctx, sim: sim, width: size.width)
                }
            }
            .frame(width: layout.width, height: GameChromeLayout.height)
            .contentShape(Rectangle())
            .gesture(sceneGesture)
            .accessibilityChildren {
                switch current.station {
                case .stage:
                    ForEach(CompactSpot.allCases) { spot in
                        Button("Move \(current.selectedFairy.rawValue) to \(AccessColor.words(spot.rawValue))") {
                            _ = sim.placeFairy(current.selectedFairy, at: spot)
                        }
                    }
                    if sim.hasChandelier { Button("Toggle night lights") { sim.toggleNightMode() } }
                    if sim.hasCarousel { Button("Spin carousel") { _ = sim.spinCompactCarousel() } }
                    Button("Pop a fairy bubble") {
                        if let bubble = sim.compactBubbles.last { _ = sim.popCompactBubble(id: bubble.id) }
                    }
                case .salon:
                    if current.salonTool == .wandBuilder {
                        Button("Wave the new wand") { sim.waveCustomWand() }
                    } else {
                        Button("Apply selected tool to wings") { sim.tapSalonQuickApply() }
                    }
                case .teaTable:
                    EmptyView()
                }
            }

            if current.station == .stage, current.draggingCompactFairy != nil, current.compactDragStartedInRoom {
                ReturnDropBadge(hovered: current.compactReturnHovered)
                    .position(FGeo.returnBadgeCenter.applying(FairyRoomFraming.stage))
                    .allowsHitTesting(false)
                    .transition(.identity)
            }

            if current.station != .stage {
                sideFairyRail(current)
                    .scaleEffect(min(layout.dockScale, 1.22))
                    .position(x: 54 - layout.margin * 0.72, y: 400)
            }

            stationRail(current, size: layout.stationSize)
                .position(x: layout.railX, y: 386)

            bottomDock(current)
                .scaleEffect(layout.dockScale)
                .position(x: GameChromeLayout.width / 2, y: GameChromeLayout.dockY)

            GameTopBar(
                gameID: FairiesSim.gameID,
                showStickerBook: true,
                showCoins: true,
                onExit: {
                    sim.save()
                    exit()
                },
                onStickerBook: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = true
                    }
                },
                center: {
                    if let goal = current.visitorGoal { visitorShelf(goal, current: current) }
                }
            )
            .frame(width: layout.width / layout.headerScale)
            .environment(\.playCanvasScale, layout.screenScale * layout.headerScale)
            .scaleEffect(layout.headerScale, anchor: .top)

            StickerToast(game: FairiesSim.gameID, target: CGPoint(
                x: GameChromeLayout.stickerTarget.x * layout.headerScale - layout.margin,
                y: GameChromeLayout.stickerTarget.y * layout.headerScale))
        }
        .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
        .coordinateSpace(name: "fairies")
        .coinPurse(game: FairiesSim.gameID)
    }

    private func visitorShelf(_ goal: FairyVisitorGoal, current: FairiesUIState) -> some View {
        let atTea = !goal.complete && goal.destination == .teaTable &&
            current.station == .teaTable && current.selectedFairy == goal.guest
        let waiting = atTea && (current.tea.stage == .pouring || current.tea.stage == .sipping)
        let label: String
        if goal.complete { label = "Next fairy visitor" }
        else if waiting { label = "The fairy is waiting for her tea" }
        else if atTea {
            if !current.tea.cupFilled { label = "Pour the requested tea" }
            else if current.tea.sugarCount == 0 { label = "Add the requested sugar star" }
            else if current.tea.platedTreat == nil { label = "Plate the requested treat" }
            else { label = "Serve the tea" }
        } else { label = "Help the fairy with " + goal.wish.rawValue }
        return Button {
            resetLocalDrags()
            if atTea {
                let tea = current.tea
                if !tea.cupFilled { _ = sim.pourTeapot(tea.wish.nectar) }
                else if tea.sugarCount == 0 { _ = sim.addSugarStar(tea.wish.sugarStar) }
                else if tea.platedTreat == nil { _ = sim.plateTreat(tea.wish.treat) }
                else if tea.canServe { _ = sim.serveTea() }
            } else { sim.guideVisitorGoal() }
        } label: {
            HStack(spacing: 2) {
                Canvas { ctx, size in
                    var g = ctx
                    g.translateBy(x: size.width / 2, y: size.height / 2)
                    FairiesArt.drawFairy(g, kind: goal.guest, mood: goal.complete ? .celebrate : .happy,
                                         accessory: sim.accessories[goal.guest], wingDesign: sim.wingDesigns[goal.guest],
                                         time: 0, scale: 0.56, blinkSeed: 0)
                }
                .frame(width: 62, height: 62)
                if waiting {
                    ChromeIcon(name: "cup.and.saucer.fill", size: 32).foregroundStyle(Theme.ink)
                        .frame(width: 58, height: 62)
                } else if goal.complete {
                    ChromeIcon(name: "arrow.right", size: 35).foregroundStyle(Theme.eucalyptusShade)
                        .frame(width: 58, height: 62)
                } else {
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2)
                        g.scaleBy(x: 1.35, y: 1.35)
                        if atTea {
                            let tea = current.tea
                            if !tea.cupFilled {
                                FairiesArt.drawWishIcon(g, wish: goal.wish, time: 0)
                            } else if tea.sugarCount == 0 {
                                FairiesArt.drawSugarStarIcon(g, star: tea.wish.sugarStar)
                            } else if tea.platedTreat == nil {
                                FairiesArt.drawTeaTreatIcon(g, treat: tea.wish.treat)
                            } else {
                                FairiesArt.drawServeBellIcon(g)
                            }
                        } else {
                            FairiesArt.drawWishIcon(g, wish: goal.wish, time: 0)
                        }
                    }
                    .frame(width: 58, height: 62)
                }
            }
            .padding(5)
            .background(RoundedRectangle(cornerRadius: 21).fill(Theme.cream))
            .overlay(RoundedRectangle(cornerRadius: 21).strokeBorder(waiting ? Theme.timber : Theme.ink, lineWidth: 3))
            .overlay(alignment: .topTrailing) {
                if !waiting && !goal.complete {
                    ChromeIcon(name: "chevron.right", size: 15)
                        .foregroundStyle(Theme.ink)
                        .padding(4)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }
            }
            .background(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 5).fill(Theme.timberShade)
                    .frame(width: 142, height: 12).offset(y: 8)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .disabled(waiting)
        .accessibilityIdentifier("fairies.visitorWish")
        .accessibilityLabel(label)
    }

    private func stationRail(_ current: FairiesUIState, size: CGFloat) -> some View {
        GameTrayCard(cornerRadius: 30, paddingH: 9, paddingV: 10) {
            VStack(spacing: 13) {
                stationButton(.stage, current, size, "Fairy room")
                stationButton(.salon, current, size, "Wing salon")
                stationButton(.teaTable, current, size, "Pixie tea")
            }
        }
    }

    private func stationButton(_ target: FairyStation, _ current: FairiesUIState,
                               _ size: CGFloat, _ label: String) -> some View {
        let selected = current.station == target
        let goal = current.visitorGoal
        let requested = goal?.complete == false && goal?.destination == target
        return Button {
            resetLocalDrags()
            if requested { sim.guideVisitorGoal() }
            else { sim.selectStation(target) }
        } label: {
            GameDockTile(size: size, selected: selected) {
                Canvas { ctx, sz in
                    var g = ctx
                    g.translateBy(x: sz.width / 2, y: sz.height / 2)
                    g.scaleBy(x: size / 62, y: size / 62)
                    FairiesArt.drawStationIcon(g, station: target)
                }
                .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
        .accessibilityIdentifier("fairies.station." + target.rawValue)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: - Left Vertical Fairy Selector (Salon & Tea Table)

    private func sideFairyRail(_ current: FairiesUIState) -> some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(spacing: 8) {
                ForEach(FairyKind.allCases) { fairy in
                    let isSelected = current.selectedFairy == fairy
                    let isPinned = current.pinnedFairy == fairy
                    Button {
                        sim.selectFairy(fairy)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(FairiesFlat.isAvailable ? Theme.berryWash : Color(hex: fairy.palette.wingInner))
                            Canvas { ctx, sz in
                                _ = current.wingDesignVersion
                                var g = ctx
                                g.translateBy(x: sz.width / 2, y: sz.height / 2 + 4)
                                FairiesArt.drawFairy(
                                    g,
                                    kind: fairy,
                                    mood: .happy,
                                    accessory: current.accessories[fairy],
                                    wingDesign: sim.wingDesigns[fairy],
                                    time: 0.2,
                                    scale: 0.56,
                                    blinkSeed: 0
                                )
                            }
                            .allowsHitTesting(false)
                        }
                        .frame(width: 54, height: 54)
                        .overlay(Circle().stroke(isSelected ? Theme.pink : Theme.blush, lineWidth: isSelected ? 4 : 2))
                        .overlay(alignment: .topTrailing) {
                            if isPinned {
                                pinCornerBadge
                            }
                        }
                        .scaleEffect(isSelected ? 1.06 : 0.94)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(fairy.rawValue)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
        }
        .frame(width: 68, height: 420)
        .background(RoundedRectangle(cornerRadius: 34, style: .continuous).fill(Theme.cream.opacity(0.92)))
        .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).stroke(Theme.blush, lineWidth: 3))
        .shadow(color: Theme.ink.opacity(0.14), radius: 8, y: 4)
    }

    // MARK: - Lifted Bottom Dock (y = 740)

    @ViewBuilder
    private func bottomDock(_ current: FairiesUIState) -> some View {
        switch current.station {
        case .stage:
            stageDock(current)
        case .salon:
            salonDock(current)
        case .teaTable:
            teaDock(current)
        }
    }

    private func stageDock(_ current: FairiesUIState) -> some View {
        GameTrayCard(cornerRadius: 34, paddingH: 14, paddingV: 10) {
            HStack(spacing: 11) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FairyKind.allCases) { fairy in
                            compactFairyTile(fairy, current: current)
                        }
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 4)
                }
                .scrollDisabled(trayDragFairy != nil)
                .frame(width: 472, height: 74)

                dockDivider

                HStack(spacing: 6) {
                    ForEach(FairyAccessory.allCases) { acc in
                        accessoryTile(acc, current: current)
                    }
                }

                dockDivider

                starPinButton(current, size: 62)
            }
        }
    }

    private func compactFairyTile(_ fairy: FairyKind, current: FairiesUIState) -> some View {
        let isSelected = current.selectedFairy == fairy
        let isDraggingThis = current.draggingCompactFairy == fairy && !current.compactDragStartedInRoom
        let isInRoom = current.activeCompactFairies.contains(fairy)
        let isPinned = current.pinnedFairy == fairy

        return GameDockTile(
            size: 64,
            selected: isSelected,
            tint: FairiesFlat.isAvailable ? Theme.berryWash : Color(hex: fairy.palette.wingInner),
            cornerRadius: 20
        ) {
            if !isDraggingThis {
                Canvas { ctx, sz in
                    _ = current.wingDesignVersion
                    var g = ctx
                    g.translateBy(x: sz.width / 2, y: sz.height / 2 + 5)
                    FairiesArt.drawFairy(
                        g,
                        kind: fairy,
                        mood: .happy,
                        accessory: current.accessories[fairy],
                        wingDesign: sim.wingDesigns[fairy],
                        transform: current.activeTransforms[fairy],
                        time: 0.25,
                        scale: 0.64,
                        blinkSeed: 0
                    )
                }
                .allowsHitTesting(false)
            }
        }
        .overlay {
            if isDraggingThis {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 3, dash: [6, 5]))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topTrailing) {
            if isPinned {
                pinCornerBadge
            }
        }
        .overlay(alignment: .bottomLeading) {
            if isInRoom {
                Circle()
                    .fill(Theme.mint)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .offset(x: 3, y: -3)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            sim.selectFairy(fairy, readyToPlace: true)
        }
        .simultaneousGesture(compactTrayFairyGesture(fairy))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AccessColor.words(fairy.rawValue))
        .accessibilityValue(isInRoom ? "On stage" : "In tray")
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityAction { sim.selectFairy(fairy, readyToPlace: true) }
        .accessibilityAction(named: "Return to tray") { sim.removeFairyFromCompact(fairy) }
    }

    private func accessoryTile(_ accessory: FairyAccessory, current: FairiesUIState) -> some View {
        let worn = current.accessories[current.selectedFairy] == accessory
        return Button {
            sim.toggleAccessory(accessory)
        } label: {
            GameDockTile(
                size: 54,
                selected: worn,
                tint: worn ? Theme.blush.opacity(0.65) : .white,
                cornerRadius: 18
            ) {
                Canvas { ctx, sz in
                    var g = ctx
                    g.translateBy(x: sz.width / 2, y: sz.height / 2)
                    FairiesArt.drawAccessoryIcon(g, accessory: accessory)
                }
                .allowsHitTesting(false)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(accessory.rawValue)
        .accessibilityAddTraits(worn ? .isSelected : [])
    }

    // MARK: - Salon Dock

    @ViewBuilder
    private func salonDock(_ current: FairiesUIState) -> some View {
        if current.salonTool == .wandBuilder {
            wandBuilderDock(current)
        } else {
            wingPainterDock(current)
        }
    }

    private func wingPainterDock(_ current: FairiesUIState) -> some View {
        let (isBrush, isGlitter, isStamp, isWipe): (Bool, Bool, Bool, Bool) = {
            switch current.salonTool {
            case .brush: return (true, false, false, false)
            case .glitter: return (false, true, false, false)
            case .stamp: return (false, false, true, false)
            case .wipe: return (false, false, false, true)
            case .wandBuilder: return (false, false, false, false)
            }
        }()

        return GameTrayCard(cornerRadius: 34, paddingH: 14, paddingV: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    salonModeButton(selected: isBrush, tint: Theme.blush.opacity(0.55), label: "Wing Brush") {
                        sim.selectSalonTool(.brush(lastBrushColor))
                    } icon: { ctx in
                        FairiesArt.drawBrushToolIcon(ctx, colorHex: lastBrushColor.baseHex)
                    }
                    salonModeButton(selected: isGlitter, tint: Theme.lemon.opacity(0.55), label: "Glitter Shaker") {
                        sim.selectSalonTool(.glitter(lastGlitterHex))
                    } icon: { ctx in
                        FairiesArt.drawGlitterToolIcon(ctx, hex: lastGlitterHex)
                    }
                    salonModeButton(selected: isStamp, tint: Theme.sky.opacity(0.45), label: "Dewdrop Stamps") {
                        sim.selectSalonTool(.stamp(lastStampKind))
                    } icon: { ctx in
                        FairyWingPainter.drawStamp(ctx, kind: lastStampKind, radius: 17)
                    }
                    salonModeButton(selected: isWipe, tint: Theme.mint.opacity(0.55), label: "Wipe") {
                        sim.selectSalonTool(.wipe)
                    } icon: { ctx in
                        FairiesArt.drawWipeToolIcon(ctx)
                    }
                    salonModeButton(selected: false, tint: Theme.lilac.opacity(0.55), label: "Wand Builder") {
                        sim.selectSalonTool(.wandBuilder)
                    } icon: { ctx in
                        FairiesArt.drawWandBuilderToolIcon(ctx)
                    }
                }

                dockDivider

                salonSubSwatches(current)

                dockDivider

                HStack(spacing: 8) {
                    Button {
                        _ = sim.undoSalonAction()
                    } label: {
                        ZStack {
                            Circle().fill(current.canUndoWingStroke ? .white : Theme.cream)
                            ChromeIcon(name: "arrow.uturn.backward", size: 22)
                                .foregroundStyle(current.canUndoWingStroke ? Theme.pink : Theme.ink.opacity(0.28))
                        }
                        .frame(width: 52, height: 52)
                        .overlay(Circle().stroke(Theme.blush, lineWidth: 3))
                    }
                    .buttonStyle(Squish())
                    .disabled(!current.canUndoWingStroke)
                    .accessibilityLabel("Undo")

                    starPinButton(current, size: 54)
                }
            }
        }
    }

    @ViewBuilder
    private func salonSubSwatches(_ current: FairiesUIState) -> some View {
        switch current.salonTool {
        case .brush(let activeColor):
            HStack(spacing: 6) {
                ForEach(WingBrushColor.allCases) { swatch in
                    let selected = activeColor == swatch
                    Button {
                        lastBrushColor = swatch
                        sim.selectSalonTool(.brush(swatch))
                    } label: {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: swatch.shimmerHex), Color(hex: swatch.baseHex)],
                                    center: UnitPoint(x: 0.35, y: 0.3),
                                    startRadius: 2,
                                    endRadius: 24
                                )
                            )
                            .frame(width: 46, height: 46)
                            .overlay(Circle().stroke(selected ? Theme.pink : .white, lineWidth: selected ? 4.5 : 3))
                            .shadow(color: Theme.ink.opacity(selected ? 0.25 : 0.12), radius: 4, y: 2)
                            .scaleEffect(selected ? 1.12 : 0.96)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(swatch.rawValue)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }

        case .glitter(let activeHex):
            HStack(spacing: 8) {
                ForEach(FairySalonTool.glitterPalette, id: \.self) { hex in
                    let selected = activeHex == hex
                    Button {
                        lastGlitterHex = hex
                        sim.selectSalonTool(.glitter(hex))
                    } label: {
                        ZStack {
                            Circle().fill(Color(hex: hex, alpha: 0.35))
                            Canvas { ctx, sz in
                                var g = ctx
                                g.translateBy(x: sz.width / 2, y: sz.height / 2)
                                StorybookArt.sparkle(g, at: .zero, radius: 15, color: Color(hex: hex))
                                StorybookArt.sparkle(g, at: .zero, radius: 7, color: .white)
                            }
                            .allowsHitTesting(false)
                        }
                        .frame(width: 52, height: 52)
                        .overlay(Circle().stroke(selected ? Theme.pink : .white, lineWidth: selected ? 4.5 : 3))
                        .scaleEffect(selected ? 1.1 : 0.96)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("\(AccessColor.name(hex: String(format: "#%06X", hex))) glitter")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }

        case .stamp(let activeKind):
            HStack(spacing: 8) {
                ForEach(WingStampKind.allCases) { kind in
                    let selected = activeKind == kind
                    Button {
                        lastStampKind = kind
                        sim.selectSalonTool(.stamp(kind))
                    } label: {
                        GameDockTile(size: 52, selected: selected, tint: .white, cornerRadius: 18) {
                            Canvas { ctx, sz in
                                var g = ctx
                                g.translateBy(x: sz.width / 2, y: sz.height / 2)
                                FairyWingPainter.drawStamp(g, kind: kind, radius: 16)
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(kind.rawValue)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }

        case .wipe:
            ProtectedResetButton(symbol: "trash.fill", tint: Theme.sky, size: 58,
                                 accessibilityLabel: "Clear wings") {
                sim.clearCurrentWings()
            }

        case .wandBuilder:
            EmptyView()
        }
    }

    private func wandBuilderDock(_ current: FairiesUIState) -> some View {
        let wand = current.currentWand
        return GameTrayCard(cornerRadius: 34, paddingH: 12, paddingV: 10) {
            HStack(spacing: 10) {
                salonModeButton(selected: false, tint: Theme.blush.opacity(0.55), label: "Wing Brush") {
                    sim.selectSalonTool(.brush(lastBrushColor))
                } icon: { ctx in
                    FairiesArt.drawBrushToolIcon(ctx, colorHex: lastBrushColor.baseHex)
                }

                dockDivider

                HStack(spacing: 5) {
                    ForEach(WandTopper.allCases) { topper in
                        Button {
                            sim.setWandTopper(topper)
                        } label: {
                            GameDockTile(size: 50, selected: wand.topper == topper, tint: .white, cornerRadius: 15) {
                                Canvas { ctx, sz in
                                    var g = ctx
                                    g.translateBy(x: sz.width / 2, y: sz.height / 2 + 1)
                                    g.scaleBy(x: 0.65, y: 0.65)
                                    FairyWingPainter.drawWandTopper(g, topper: topper)
                                }
                                .allowsHitTesting(false)
                            }
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(topper.rawValue)
                        .accessibilityAddTraits(wand.topper == topper ? .isSelected : [])
                    }
                }

                dockDivider

                HStack(spacing: 5) {
                    ForEach(WandShaft.allCases) { shaft in
                        Button {
                            sim.setWandShaft(shaft)
                        } label: {
                            GameDockTile(size: 50, selected: wand.shaft == shaft, tint: .white, cornerRadius: 15) {
                                Canvas { ctx, sz in
                                    var g = ctx
                                    g.translateBy(x: sz.width / 2, y: sz.height / 2)
                                    FairiesArt.drawWandShaftIcon(g, shaft: shaft)
                                }
                                .allowsHitTesting(false)
                            }
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(shaft.rawValue)
                        .accessibilityAddTraits(wand.shaft == shaft ? .isSelected : [])
                    }
                }

                dockDivider

                HStack(spacing: 5) {
                    ForEach(WandRibbon.allCases) { ribbon in
                        Button {
                            sim.setWandRibbon(ribbon)
                        } label: {
                            GameDockTile(size: 50, selected: wand.ribbon == ribbon, tint: .white, cornerRadius: 15) {
                                Canvas { ctx, sz in
                                    var g = ctx
                                    g.translateBy(x: sz.width / 2, y: sz.height / 2)
                                    FairiesArt.drawWandRibbonIcon(g, ribbon: ribbon)
                                }
                                .allowsHitTesting(false)
                            }
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(ribbon.rawValue)
                        .accessibilityAddTraits(wand.ribbon == ribbon ? .isSelected : [])
                    }
                }

                dockDivider

                starPinButton(current, size: 50)
            }
        }
    }

    private func salonModeButton(
        selected: Bool,
        tint: Color,
        label: String,
        action: @escaping () -> Void,
        icon: @escaping (GraphicsContext) -> Void
    ) -> some View {
        Button(action: action) {
            GameDockTile(size: 54, selected: selected, tint: selected ? tint : .white, cornerRadius: 18) {
                Canvas { ctx, sz in
                    var g = ctx
                    g.translateBy(x: sz.width / 2, y: sz.height / 2)
                    icon(g)
                }
                .allowsHitTesting(false)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: - Pixie Tea Table Dock

    private func teaDock(_ current: FairiesUIState) -> some View {
        let isTransformed = current.tea.stage == .transformed
        let busy = current.tea.stage == .pouring || current.tea.stage == .sipping
        let canTapServe = !busy && (current.tea.canServe || isTransformed)
        let guideInDock = current.visitorGoal == nil

        return GameTrayCard(cornerRadius: 34, paddingH: 14, paddingV: 10) {
            HStack(spacing: 12) {
                if busy {
                    ChromeIcon(name: "cup.and.saucer.fill", size: 39)
                        .foregroundStyle(Theme.ink)
                        .accessibilityLabel("Tea is moving")
                } else if current.tea.cupFilled && !canTapServe {
                    if current.tea.sugarCount == 0 {
                        ForEach(SugarStarKind.allCases) { star in teaSugarTile(star, current: current) }
                    } else {
                        ForEach(FairyTeaTreatKind.allCases) { treat in teaTreatTile(treat, current: current) }
                    }
                } else if !canTapServe {
                    Button { _ = sim.pourTeapot(current.tea.wish.nectar) } label: {
                        GameDockTile(size: 66, pulsing: guideInDock) {
                            ChromeIcon(name: "cup.and.saucer.fill", size: 39).foregroundStyle(Theme.ink)
                        }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Pour the requested tea")
                }

                if canTapServe {
                Button {
                    if isTransformed {
                        sim.startNextTeaOrder()
                    } else {
                        _ = sim.serveTea()
                    }
                } label: {
                    GameDockTile(
                        size: 66,
                        pulsing: guideInDock,
                        tint: .white,
                        cornerRadius: 22
                    ) {
                        Canvas { ctx, sz in
                            var g = ctx
                            g.translateBy(x: sz.width / 2, y: sz.height / 2)
                            if isTransformed {
                                StorybookArt.sparkle(g, at: .zero, radius: 18, color: .white)
                                StorybookArt.heart(g, at: CGPoint(x: 12, y: -12), size: 14, color: Theme.pink)
                            } else {
                                FairiesArt.drawServeBellIcon(g)
                            }
                        }
                        .allowsHitTesting(false)
                    }
                }
                .buttonStyle(Squish())
                .overlay {
                    if !canTapServe {
                        RoundedRectangle(cornerRadius: 22)
                            .strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 3, dash: [6, 5]))
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityLabel(isTransformed ? "Next tea guest" : "Serve Tea")
                .accessibilityValue(canTapServe ? "Ready" : "Tea not ready")
                }

                starPinButton(current, size: 58)
            }
        }
    }

    private func teaSugarTile(_ star: SugarStarKind, current: FairiesUIState) -> some View {
        let wished = current.tea.wish.sugarStar == star && !current.tea.sugarStars.contains(star)
        return GameDockTile(
            size: 62,
            pulsing: wished && current.visitorGoal == nil && current.tea.cupFilled,
            tint: FairiesFlat.isAvailable ? Theme.mintWash : Color(hex: star.colorHex, alpha: 0.18),
            cornerRadius: 20
        ) {
            Canvas { ctx, sz in
                var g = ctx
                g.translateBy(x: sz.width / 2, y: sz.height / 2)
                FairiesArt.drawSugarStarIcon(g, star: star)
            }
            .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .gesture(teaSugarGesture(star))
        .accessibilityElement()
        .accessibilityLabel(star.rawValue)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { _ = sim.addSugarStar(star) }
    }

    private func teaTreatTile(_ treat: FairyTeaTreatKind, current: FairiesUIState) -> some View {
        let wished = current.tea.wish.treat == treat && current.tea.platedTreat != treat
        return GameDockTile(
            size: 62,
            pulsing: wished && current.visitorGoal == nil && current.tea.cupFilled && current.tea.sugarCount > 0,
            tint: FairiesFlat.isAvailable ? Theme.berryWash : Color(hex: treat.accentHex, alpha: 0.18),
            cornerRadius: 20
        ) {
            Canvas { ctx, sz in
                var g = ctx
                g.translateBy(x: sz.width / 2, y: sz.height / 2)
                FairiesArt.drawTeaTreatIcon(g, treat: treat)
            }
            .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .gesture(teaTreatGesture(treat))
        .accessibilityElement()
        .accessibilityLabel(treat.rawValue)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { _ = sim.plateTreat(treat) }
    }

    // MARK: - Shared Controls

    private var dockDivider: some View {
        RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(Theme.blush)
            .frame(width: 3, height: 50)
    }

    private func starPinButton(_ current: FairiesUIState, size: CGFloat) -> some View {
        let pinned = current.pinnedFairy == current.selectedFairy
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                _ = sim.togglePin()
            }
        } label: {
            ZStack {
                Circle().fill(pinned ? Color(hex: 0xF4CF65) : Theme.cream)
                ChromeIcon(name: pinned ? "star.fill" : "star", size: size * 0.45)
                    .foregroundStyle(pinned ? Theme.ink : Theme.cocoa)
            }
            .frame(width: size, height: size)
            .overlay(Circle().stroke(pinned ? Color(hex: 0xD9AE3B) : Theme.blush, lineWidth: 3))
            .shadow(color: pinned ? Color(hex: 0xD9AE3B) : Theme.ledge, radius: 0, y: 4)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(pinned ? "Unpin fairy companion" : "Pin fairy companion")
        .accessibilityAddTraits(pinned ? .isSelected : [])
    }

    private var pinCornerBadge: some View {
        ZStack {
            Circle().fill(Color(hex: 0xFFB830))
            ChromeIcon(name: "star.fill", size: 10)
                .foregroundStyle(.white)
        }
        .frame(width: 20, height: 20)
        .overlay(Circle().stroke(.white, lineWidth: 2))
        .offset(x: 4, y: -4)
        .allowsHitTesting(false)
    }

    private func resetLocalDrags() {
        trayDragFairy = nil
        dockSugarDrag = nil
        dockSugarStarted = false
        dockTreatDrag = nil
        dockTreatStarted = false
    }

    // MARK: - Gestures

    private var sceneGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("fairies"))
            .onChanged { v in
                sim.handleSceneDragChanged(start: FairyRoomFraming.scene(v.startLocation, station: sim.station),
                                           current: FairyRoomFraming.scene(v.location, station: sim.station))
            }
            .onEnded { v in
                let moved = hypot(v.translation.width, v.translation.height)
                sim.handleSceneDragEnded(at: FairyRoomFraming.scene(v.location, station: sim.station), isTap: moved < 12)
            }
    }

    private func compactTrayFairyGesture(_ fairy: FairyKind) -> some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .named("fairies"))
            .onChanged { v in
                let p = FairyRoomFraming.scene(v.location, station: .stage)
                if trayDragFairy == nil {
                    guard v.translation.height < -10, abs(v.translation.height) >= abs(v.translation.width) * 0.45 else { return }
                    trayDragFairy = fairy
                    sim.beginDockFairyDrag(fairy, finger: p)
                }
                guard trayDragFairy == fairy else { return }
                sim.updateDockFairyDrag(finger: p)
            }
            .onEnded { v in
                guard trayDragFairy == fairy else { return }
                sim.endDockFairyDrag(finger: FairyRoomFraming.scene(v.location, station: .stage))
                trayDragFairy = nil
            }
    }

    private func teaSugarGesture(_ star: SugarStarKind) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("fairies"))
            .onChanged { v in
                let moved = hypot(v.translation.width, v.translation.height)
                if !dockSugarStarted {
                    guard moved >= 12 else { return }
                    dockSugarStarted = true
                    dockSugarDrag = star
                    sim.beginDockSugarDrag(star, finger: v.location)
                } else if dockSugarDrag == star {
                    sim.updateDockSugarDrag(finger: v.location)
                }
            }
            .onEnded { v in
                if dockSugarStarted && dockSugarDrag == star {
                    sim.endDockSugarDrag(finger: v.location)
                } else {
                    _ = sim.addSugarStar(star)
                }
                dockSugarStarted = false
                dockSugarDrag = nil
            }
    }

    private func teaTreatGesture(_ treat: FairyTeaTreatKind) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("fairies"))
            .onChanged { v in
                let moved = hypot(v.translation.width, v.translation.height)
                if !dockTreatStarted {
                    guard moved >= 12 else { return }
                    dockTreatStarted = true
                    dockTreatDrag = treat
                    sim.beginDockTreatDrag(treat, finger: v.location)
                } else if dockTreatDrag == treat {
                    sim.updateDockTreatDrag(finger: v.location)
                }
            }
            .onEnded { v in
                if dockTreatStarted && dockTreatDrag == treat {
                    sim.endDockTreatDrag(finger: v.location)
                } else {
                    _ = sim.plateTreat(treat)
                }
                dockTreatStarted = false
                dockTreatDrag = nil
            }
    }
}
