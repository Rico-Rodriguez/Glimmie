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
    let stationSize: CGFloat
    let dockScale: CGFloat
    let headerScale: CGFloat

    init(viewport: CGSize) {
        let scale = GameStageMap(size: viewport).scale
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
    @StateObject private var holder = FairiesSimHolder()
    @State private var uiState: FairiesUIState?
    @State private var showBook = false
    @State private var simpleMenu = 0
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

            if showBook {
                StickerBookView(game: FairiesSim.gameID) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        showBook = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .ignoresSafeArea(.container, edges: .vertical)
        .defersSystemGestures(on: .bottom)
        .onAppear {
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

            if current.station == .stage, current.draggingCompactFairy != nil, current.compactDragStartedInRoom {
                ReturnDropBadge(hovered: current.compactReturnHovered)
                    .position(FGeo.returnBadgeCenter.applying(FairyRoomFraming.stage))
                    .allowsHitTesting(false)
                    .transition(.scale.combined(with: .opacity))
            }

            simpleFairyControls(current, tile: layout.stationSize)

            StickerToast(game: FairiesSim.gameID, target: CGPoint(
                x: GameChromeLayout.stickerTarget.x * layout.headerScale - layout.margin,
                y: GameChromeLayout.stickerTarget.y * layout.headerScale))
        }
        .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
        .coordinateSpace(name: "fairies")
        .coinPurse(game: FairiesSim.gameID)
    }

    private func simpleFairyControls(_ current: FairiesUIState, tile: CGFloat) -> some View {
        let goal = current.visitorGoal
        let label = goal?.complete == true ? "Next fairy visitor" :
            (goal.map { "Help with " + $0.wish.rawValue } ?? "Meet a visitor")
        return ZStack {
            CharacterGoalChip(label: label) { fairyWishPicture(goal, small: true) }
                .position(x: 512, y: 92)
            Group {
                if simpleMenu == 0 {
                    CharacterChoiceStrip(choices: [
                        CharacterChoice(fairyNextLabel(current, fallback: label), action: { doFairyStep(current) }) {
                            fairyNextPicture(current, goal: goal)
                        },
                        CharacterChoice("Choose a room", "door.left.hand.open") { simpleMenu = 1 },
                        CharacterChoice(current.station == .stage ? "Choose a fairy" : "Pick a tool",
                                        current.station == .stage ? "person.crop.circle" : "paintbrush.fill") {
                            simpleMenu = current.station == .stage ? 2 : 3
                        },
                        CharacterChoice("Fairy options", "ellipsis") { simpleMenu = 4 }
                    ], tile: max(100, tile))
                } else {
                    CharacterChoicePage(choices: fairyPage(current), back: { simpleMenu = 0 }, tile: max(100, tile))
                        .id(simpleMenu)
                }
            }
            .position(x: 512, y: 747)
        }
        .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
    }

    private func fairyNextLabel(_ current: FairiesUIState, fallback: String) -> String {
        guard let goal = current.visitorGoal, !goal.complete, current.station == goal.destination,
              current.selectedFairy == goal.guest, current.station == .teaTable else { return fallback }
        let tea = current.tea
        if !tea.cupFilled { return "Pour tea" }
        if !tea.sugarStars.contains(tea.wish.sugarStar) { return "Add the sugar star" }
        if tea.platedTreat != tea.wish.treat { return "Plate the treat" }
        return "Serve tea"
    }

    @ViewBuilder private func fairyNextPicture(_ current: FairiesUIState, goal: FairyVisitorGoal?) -> some View {
        if let goal, !goal.complete, current.station == .teaTable,
           current.station == goal.destination, current.selectedFairy == goal.guest {
            let tea = current.tea
            if !tea.cupFilled {
                ChromeIcon(name: "cup.and.saucer.fill", size: 42)
                    .foregroundStyle(StorybookArt.color(tea.wish.nectar.flowerHex))
            } else if !tea.sugarStars.contains(tea.wish.sugarStar) {
                ChromeIcon(name: "star.fill", size: 43)
                    .foregroundStyle(StorybookArt.color(tea.wish.sugarStar.colorHex))
            } else if tea.platedTreat != tea.wish.treat {
                Canvas { ctx, size in
                    var g = ctx
                    g.translateBy(x: size.width / 2, y: size.height / 2)
                    g.scaleBy(x: 1.3, y: 1.3)
                    FairiesArt.drawTeaTreatIcon(g, treat: tea.wish.treat)
                }
            } else {
                ChromeIcon(name: "bell.fill", size: 42).foregroundStyle(Theme.lemonShade)
            }
        } else {
            fairyWishPicture(goal, small: false)
        }
    }

    private func fairyWishPicture(_ goal: FairyVisitorGoal?, small: Bool) -> some View {
        Canvas { ctx, size in
            var g = ctx
            g.translateBy(x: size.width / 2, y: size.height / 2)
            let scale: CGFloat = small ? 0.79 : 1.55
            g.scaleBy(x: scale, y: scale)
            if let goal, !goal.complete {
                FairiesArt.drawWishIcon(g, wish: goal.wish, time: 0)
            } else {
                let arrow = Path { p in
                    p.move(to: CGPoint(x: -15, y: 0))
                    p.addLine(to: CGPoint(x: 15, y: 0))
                    p.move(to: CGPoint(x: 4, y: -10))
                    p.addLine(to: CGPoint(x: 15, y: 0))
                    p.addLine(to: CGPoint(x: 4, y: 10))
                }
                g.stroke(arrow, with: .color(Theme.eucalyptusShade),
                         style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
            }
        }
    }

    private func doFairyStep(_ current: FairiesUIState) {
        Sound.shared.tap()
        guard let goal = current.visitorGoal, !goal.complete,
              current.station == goal.destination, current.selectedFairy == goal.guest else {
            sim.guideVisitorGoal()
            return
        }
        switch current.station {
        case .stage:
            if let spot = goal.wish.matchingSpot {
                sim.guideVisitorGoal()
                sim.tapCompact(at: spot.center)
            }
        case .salon:
            if case .brush = current.salonTool {
                sim.tapSalonQuickApply()
            } else {
                sim.selectSalonTool(.brush(lastBrushColor))
            }
        case .teaTable:
            let tea = current.tea
            if tea.stage == .sipping || tea.stage == .pouring { return }
            if !tea.cupFilled { _ = sim.pourTeapot(tea.wish.nectar) }
            else if !tea.sugarStars.contains(tea.wish.sugarStar) { _ = sim.addSugarStar(tea.wish.sugarStar) }
            else if tea.platedTreat != tea.wish.treat { _ = sim.plateTreat(tea.wish.treat) }
            else { _ = sim.serveTea() }
        }
    }

    private func fairyPage(_ current: FairiesUIState) -> [CharacterChoice] {
        switch simpleMenu {
        case 1:
            return [(FairyStation.stage, "Fairy room", "house.fill"), (.salon, "Wing painting", "paintbrush.fill"),
                    (.teaTable, "Tea table", "cup.and.saucer.fill")].map { station, label, symbol in
                CharacterChoice(label, symbol) { sim.selectStation(station); simpleMenu = 0 }
            }
        case 2:
            return FairyKind.allCases.map { fairy in
                CharacterChoice(fairy.rawValue.capitalized, action: {
                    sim.selectFairy(fairy, readyToPlace: current.station == .stage)
                    simpleMenu = 0
                }) {
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2)
                        FairiesArt.drawFairy(g, kind: fairy, mood: .happy, accessory: current.accessories[fairy],
                                             wingDesign: sim.wingDesigns[fairy], time: 0, scale: 0.63, blinkSeed: 0)
                    }
                }
            }
        case 3:
            if current.station == .teaTable {
                return TeaNectar.allCases.map { nectar in
                    CharacterChoice(nectar.rawValue.capitalized, "cup.and.saucer.fill", tint: StorybookArt.color(nectar.flowerHex)) { _ = sim.pourTeapot(nectar) }
                } + SugarStarKind.allCases.map { star in
                    CharacterChoice(star.rawValue.capitalized, "star.fill", tint: StorybookArt.color(star.colorHex)) { _ = sim.addSugarStar(star) }
                } + FairyTeaTreatKind.allCases.map { treat in
                    CharacterChoice(treat.rawValue.capitalized, "birthday.cake.fill", tint: StorybookArt.color(treat.accentHex)) { _ = sim.plateTreat(treat) }
                } + [CharacterChoice("Serve tea", "bell.fill") { _ = sim.serveTea() }]
            }
            return WingBrushColor.allCases.map { color in
                CharacterChoice(color.rawValue.capitalized, "paintbrush.fill", tint: StorybookArt.color(color.baseHex)) {
                    lastBrushColor = color
                    sim.selectSalonTool(.brush(color))
                    simpleMenu = 0
                }
            } + [
                CharacterChoice("Glitter", "sparkles") { sim.selectSalonTool(.glitter(lastGlitterHex)); simpleMenu = 0 },
                CharacterChoice("Stamp", "seal.fill") { sim.selectSalonTool(.stamp(lastStampKind)); simpleMenu = 0 },
                CharacterChoice("Wipe", "eraser.fill") { sim.selectSalonTool(.wipe); simpleMenu = 0 },
                CharacterChoice("Undo paint", "arrow.uturn.backward") { _ = sim.undoSalonAction() },
                CharacterChoice("Wand workshop", "wand.and.stars") { sim.selectSalonTool(.wandBuilder); simpleMenu = 5 }
            ]
        case 5:
            return WandTopper.allCases.map { topper in
                CharacterChoice("Wand topper", "star.fill") { sim.setWandTopper(topper) }
            } + WandShaft.allCases.map { shaft in
                CharacterChoice("Wand handle", "wand.and.stars") { sim.setWandShaft(shaft) }
            } + WandRibbon.allCases.map { ribbon in
                CharacterChoice("Wand ribbon", "sparkles") { sim.setWandRibbon(ribbon) }
            } + [CharacterChoice("Wave wand", "wand.and.stars") { sim.waveCustomWand() }]
        case 6:
            return FairyAccessory.allCases.map { accessory in
                CharacterChoice(accessory.rawValue.capitalized, "sparkles") { sim.toggleAccessory(accessory); simpleMenu = 0 }
            }
        default:
            return [
                CharacterChoice("Home", "house.fill") { sim.save(); exit() },
                CharacterChoice("Sticker book", "book.fill") { showBook = true },
                CharacterChoice("Choose a fairy", "person.crop.circle") { simpleMenu = 2 },
                CharacterChoice("Pin fairy", "pin.fill") { _ = sim.togglePin(); simpleMenu = 0 },
                CharacterChoice("Fairy accessories", "sparkles") { simpleMenu = 6 },
                CharacterChoice("Day or night", "moon.stars.fill") { sim.toggleNightMode(); simpleMenu = 0 }
            ]
        }
    }

    private func hintTarget(_ current: FairiesUIState) -> CGPoint? {
        guard let goal = current.visitorGoal, !goal.complete, current.station == goal.destination,
              current.draggingCompactFairy == nil else { return nil }
        if let spot = goal.wish.matchingSpot {
            return spot.center.applying(FairyRoomFraming.stage)
        }
        guard current.selectedFairy == goal.guest else { return nil }
        switch current.station {
        case .teaTable where current.tea.stage == .awaitingPour && !current.tea.cupFilled:
            return FGeo.teapotShelfCenter(for: current.tea.wish.nectar)
        case .salon where current.salonTool != .wandBuilder && current.salonTool != .wipe:
            return CGPoint(x: FGeo.salonWingCenter.x + 132, y: FGeo.salonWingCenter.y - 42)
        default: return nil
        }
    }

    private func visitorShelf(_ goal: FairyVisitorGoal) -> some View {
        Button {
            resetLocalDrags()
            sim.guideVisitorGoal()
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
                if goal.complete {
                    ChromeIcon(name: "arrow.right", size: 35).foregroundStyle(Theme.eucalyptusShade)
                        .frame(width: 58, height: 62)
                } else {
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2)
                        g.scaleBy(x: 1.35, y: 1.35)
                        FairiesArt.drawWishIcon(g, wish: goal.wish, time: 0)
                    }
                    .frame(width: 58, height: 62)
                }
            }
            .padding(5)
            .background(RoundedRectangle(cornerRadius: 21).fill(Theme.cream))
            .overlay(RoundedRectangle(cornerRadius: 21).strokeBorder(Theme.timber, lineWidth: 3))
            .background(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 5).fill(Theme.timberShade)
                    .frame(width: 142, height: 12).offset(y: 8)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .accessibilityIdentifier("fairies.visitorWish")
        .accessibilityLabel(goal.complete ? "Next fairy visitor" : "Help the fairy with " + goal.wish.rawValue)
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
            GameDockTile(size: size, selected: selected, pulsing: requested && !selected,
                         tint: requested ? Theme.lemonWash : Theme.cream) {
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
        .opacity(isDraggingThis ? 0.35 : 1)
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
                    .accessibilityLabel("Glitter")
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
    }

    // MARK: - Pixie Tea Table Dock

    private func teaDock(_ current: FairiesUIState) -> some View {
        let isTransformed = current.tea.stage == .transformed
        let canTapServe = current.tea.canServe || isTransformed

        return GameTrayCard(cornerRadius: 34, paddingH: 14, paddingV: 10) {
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(SugarStarKind.allCases) { star in
                        teaSugarTile(star, current: current)
                    }
                }

                dockDivider

                HStack(spacing: 8) {
                    ForEach(FairyTeaTreatKind.allCases) { treat in
                        teaTreatTile(treat, current: current)
                    }
                }

                dockDivider

                Button {
                    if isTransformed {
                        sim.startNextTeaOrder()
                    } else {
                        _ = sim.serveTea()
                    }
                } label: {
                    GameDockTile(
                        size: 66,
                        selected: canTapServe,
                        pulsing: canTapServe,
                        tint: canTapServe ? Theme.lemon : .white,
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
                .opacity(canTapServe ? 1 : 0.48)
                .accessibilityLabel("Serve Tea")

                starPinButton(current, size: 58)
            }
        }
    }

    private func teaSugarTile(_ star: SugarStarKind, current: FairiesUIState) -> some View {
        let wished = current.tea.wish.sugarStar == star && !current.tea.sugarStars.contains(star)
        return GameDockTile(
            size: 62,
            selected: wished && current.tea.cupFilled,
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
        .accessibilityLabel(star.rawValue)
    }

    private func teaTreatTile(_ treat: FairyTeaTreatKind, current: FairiesUIState) -> some View {
        let wished = current.tea.wish.treat == treat && current.tea.platedTreat != treat
        return GameDockTile(
            size: 62,
            selected: wished && current.tea.cupFilled && current.tea.sugarCount > 0,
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
        .accessibilityLabel(treat.rawValue)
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
        .accessibilityLabel("Pin Fairy Companion")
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
