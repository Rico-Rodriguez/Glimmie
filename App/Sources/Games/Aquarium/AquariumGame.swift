import AVFoundation
import SwiftUI

enum AquariumGame {
    static let entry = GameEntry(
        id: AquariumSim.gameID,
        title: "Aquarium",
        tint: Color(hex: 0x8EC7BA),
        icon: { AnyView(AquariumTileIcon()) },
        play: { exit in AnyView(AquariumView(exit: exit)) },
        stickers: AquaFind.stickers
    )
}

struct AquariumTileIcon: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { tl in
            Canvas { ctx, size in
                let t = CGFloat(tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000))
                var g = ctx
                let k = min(size.width, size.height) / 300
                g.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 300 * k) / 2)
                g.scaleBy(x: k, y: k)

                if let flat = AquariumFlat.shared { return flat.tile(g, time: t) }
                // Soft luminous water shimmer behind the fish.
                g.fill(
                    Path(ellipseIn: CGRect(x: 34, y: 24, width: 232, height: 196)),
                    with: .radialGradient(
                        Gradient(colors: [Color(hex: 0xD8F8FF).opacity(0.45), .clear]),
                        center: CGPoint(x: 150, y: 112),
                        startRadius: 12,
                        endRadius: 116
                    )
                )

                var sand = Path()
                sand.move(to: CGPoint(x: -10, y: 310))
                sand.addQuadCurve(to: CGPoint(x: 310, y: 310), control: CGPoint(x: 150, y: 214))
                sand.closeSubpath()
                StorybookArt.fillAndStroke(
                    g, sand,
                    fill: StorybookArt.color(0xF5E0B4),
                    stroke: StorybookArt.outline(for: 0xE2C182),
                    width: 6
                )
                StorybookArt.highlight(g, in: CGRect(x: 92, y: 258, width: 116, height: 12), opacity: 0.36)

                var sw = g
                sw.translateBy(x: 64, y: 294)
                sw.scaleBy(x: 0.56, y: 0.56)
                AquaDecorPainter.seaweed(sw, t: t, sway: 0, seed: 1)

                var sh = g
                sh.translateBy(x: 234, y: 288)
                sh.scaleBy(x: 0.56, y: 0.56)
                AquaDecorPainter.shell(sh)

                var f = g
                f.translateBy(x: 156, y: 140 + sin(t * 1.3) * 6)
                f.scaleBy(x: 1.88, y: 1.88)
                AquaFishPainter.drawLocal(f, kind: .goldfish, variant: 0, phase: t * 6, amp: 0.25, gulp: 0, puff: 0, time: t)

                for i in 0..<4 {
                    let y = 200 - (t * 40 + CGFloat(i) * 50).truncatingRemainder(dividingBy: 185)
                    let x = 244 + sin(t * 3 + CGFloat(i) * 1.4) * 6 - CGFloat(i % 2) * 12
                    let r: CGFloat = 8 + CGFloat(i % 2) * 4.5
                    let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
                    g.fill(Path(ellipseIn: rect), with: .color(StorybookArt.color(0xD8F8FF, alpha: 0.42)))
                    g.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.92)), lineWidth: 3)
                    StorybookArt.highlight(g, in: CGRect(x: x - r * 0.55, y: y - r * 0.58, width: r * 0.52, height: r * 0.34), opacity: 0.92)
                }

                StorybookArt.sparkle(g, at: CGPoint(x: 232, y: 64), radius: 15 * (0.85 + 0.15 * sin(t * 3.8)), color: Theme.lemon)
                StorybookArt.sparkle(g, at: CGPoint(x: 68, y: 82), radius: 10 * (0.85 + 0.15 * cos(t * 3.2)), color: .white)
            }
        }
    }
}

// MARK: - Sounds

enum AquaSFX: String, CaseIterable {
    case bloop, pop, plop, splash, splish, gulp, squeak, tink, thud, shake, puff, swish, chime, blub, creak, bag, pick, click, boing
    case hum, pump
}

final class AquaSound {
    static let shared = AquaSound()
    static let looping: Set<AquaSFX> = [.hum, .pump]
    private static let maxPoolSize = 2

    private var players: [AquaSFX: [AVAudioPlayer]] = [:]
    private var loops: [AquaSFX: AVAudioPlayer] = [:]
    private var missing: Set<AquaSFX> = []
    private var last: [AquaSFX: TimeInterval] = [:]
    private var recentSeeks: [TimeInterval] = []
    private let queue = DispatchQueue(label: "aquarium.sound", qos: .userInitiated)
    private let loopLock = NSLock()
    private var loopLevel: [AquaSFX: Float] = [:]
    private var loopSent: [AquaSFX: Float] = [:]

    private init() {
        _ = Sound.shared
    }

    static func minimumGap(for s: AquaSFX) -> Double {
        switch s {
        case .chime: return 0.25
        case .plop: return 0.14
        case .gulp: return 0.14
        case .bloop: return 0.16
        case .pop: return 0.14
        case .shake: return 0.14
        default: return 0.05
        }
    }

    private func soundURL(for s: AquaSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "Aquarium")
            ?? GameFiles.url(s.rawValue, "wav", game: "Aquarium")
    }

    private func makePlayer(for s: AquaSFX) -> AVAudioPlayer? {
        guard !missing.contains(s), let url = soundURL(for: s),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            missing.insert(s)
            return nil
        }
        player.prepareToPlay()
        return player
    }

    /// Lazily pre-warms only the 4 feeding cues (1 player each) on the audio queue so first feed has zero init hitch.
    func prewarmFeedingCues() {
        queue.async {
            for cue in [AquaSFX.shake, .plop, .gulp, .bloop] {
                if self.players[cue] == nil, let player = self.makePlayer(for: cue) {
                    self.players[cue] = [player]
                }
            }
        }
    }

    private func playerForPlay(_ s: AquaSFX) -> AVAudioPlayer? {
        guard !missing.contains(s) else { return nil }
        let pool = players[s] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) { return idle }
        if pool.count < Self.maxPoolSize {
            if let created = makePlayer(for: s) {
                players[s] = pool + [created]
                return created
            }
        }
        if let oldest = pool.max(by: { $0.currentTime < $1.currentTime }), oldest.currentTime > 0.08 {
            return oldest
        }
        return nil
    }

    private func ensureLoop(for s: AquaSFX) -> AVAudioPlayer? {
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

    func play(_ s: AquaSFX, volume: Float = 0.9, gap: Double = 0) {
        let minGap = max(gap, Self.minimumGap(for: s))
        let v = volume * Float.random(in: 0.85...1)
        queue.async {
            guard !Sound.isMuted else { return }
            let now = ProcessInfo.processInfo.systemUptime
            if let prev = self.last[s], now - prev < minGap { return }
            self.recentSeeks.removeAll { now - $0 > 0.15 }
            if self.recentSeeks.count >= 4 && s != .chime { return }
            guard let p = self.playerForPlay(s) else { return }
            self.last[s] = now
            self.recentSeeks.append(now)
            p.volume = v
            p.currentTime = 0
            p.play()
        }
    }

    func setLoop(_ s: AquaSFX, volume: Float) {
        loopLock.lock()
        let old = loopLevel[s] ?? 0
        let v = Sound.isMuted ? 0 : old + (volume - old) * 0.08
        loopLevel[s] = v
        let sent = loopSent[s] ?? 0
        let on = v > 0.01
        let shouldDispatch = abs(v - sent) > 0.01 || (on != (sent > 0.01))
        if shouldDispatch {
            loopSent[s] = on ? v : 0
        }
        loopLock.unlock()
        guard shouldDispatch else { return }
        queue.async {
            if on && !Sound.isMuted {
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
        loopLock.lock()
        for s in AquaSound.looping {
            loopLevel[s] = 0
            loopSent[s] = 0
        }
        loopLock.unlock()
        queue.async {
            for p in self.loops.values {
                p.pause()
                p.volume = 0
            }
        }
    }
}

// MARK: - Dock & Catalog Model

enum AquaCatalogTab: Equatable { case fish, decor }

enum AquaSlot: String, CaseIterable {
    case food, wiper, hoop, sub, net, drawer

    // The treat switch precedes the six tools. 115 design units yield a
    // 44pt target at the supported compact 320/834 stage scale.
    static let catalogY: CGFloat = min(AGeo.drawerY, AGeo.dockY - 158)
    static let dockCenterX: CGFloat = 512

    var spot: CGPoint {
        let i = CGFloat(AquaSlot.allCases.firstIndex(of: self) ?? 0)
        return CGPoint(x: Self.dockCenterX + (i - 2) * 125, y: GameChromeLayout.dockY)
    }

    var tileTint: Color {
        switch self {
        case .food: return Color(hex: AquariumFlat.isAvailable ? 0xFCE8D2 : 0xFFF5E6)
        case .wiper: return Color(hex: AquariumFlat.isAvailable ? 0xDCF2EC : 0xE6FAF8)
        case .hoop: return Color(hex: AquariumFlat.isAvailable ? 0xDCEEFB : 0xEEF4FF)
        case .sub: return Color(hex: AquariumFlat.isAvailable ? 0xFDF2CC : 0xFFF7D6)
        case .net: return Color(hex: AquariumFlat.isAvailable ? 0xDDF0DE : 0xEBFAF2)
        case .drawer: return Theme.peachWash
        }
    }

    var tool: AquaTool? {
        switch self {
        case .food: return .food
        case .wiper: return .wiper
        case .hoop: return .hoop
        case .sub: return nil
        case .net: return .net
        case .drawer: return nil
        }
    }

    var accessibilityName: String {
        switch self {
        case .food: return "Fish Food"
        case .wiper: return "Glass Wiper"
        case .hoop: return "Bubble Hoop"
        case .sub: return "Yellow Submarine"
        case .net: return "Fish Net"
        case .drawer: return "Fish and Decor"
        }
    }
}

struct AquaSlotIcon: View {
    let slot: AquaSlot
    let treatMode: AquaTreatMode

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            g.translateBy(x: size.width / 2, y: size.height / 2)
            if let flat = AquariumFlat.shared { return flat.dock(g, slot: slot, mode: treatMode) }
            switch slot {
            case .food:
                g.translateBy(x: 0, y: -26)
                g.scaleBy(x: 0.62, y: 0.62)
                AquaDecorPainter.shaker(g, mode: treatMode)
            case .wiper:
                g.rotate(by: .radians(-0.18))
                g.scaleBy(x: 0.72, y: 0.72)
                AquaDecorPainter.wiper(g)
            case .hoop:
                g.scaleBy(x: 0.95, y: 0.95)
                AquaDecorPainter.hoopIcon(g, time: 0.4)
            case .sub:
                AquaDecorPainter.submarineIcon(g)
            case .net:
                g.rotate(by: .radians(0.55))
                g.translateBy(x: 0, y: -32)
                g.scaleBy(x: 0.46, y: 0.46)
                AquaDecorPainter.netFront(g)
            case .drawer:
                AquaDecorPainter.catalogIcon(g, time: 0.5)
            }
        }
        .allowsHitTesting(false)
    }
}

final class AquaHandState {
    var lastAt = Date()
    var startAt = Date()
    var active = false
}

// MARK: - Aquarium View

struct AquariumView: View {
    let exit: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var sim = AquariumSim()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("aquarium.calmTank") private var calmTank = false
    @State private var drawerOpen = false
    @State private var catalogTab: AquaCatalogTab = .fish
    @State private var lightsOn = true
    @State private var pump = true
    @State private var carrying: String?
    @State private var hidden: String?
    @State private var hand = AquaHandState()
    @GestureState private var directContact = false
    @State private var started = false
    @State private var book = false
    @State private var hasHungryFish = false
    @State private var hasDirtyGlass = false
    @State private var showReturnZone = false
    @State private var hoveringReturnZone = false
    @State private var subActive = false
    @State private var treatMode: AquaTreatMode = .flakes

    var body: some View {
        ZStack {
            GameStage {
                AquariumRoomBackdrop(lightsOn: lightsOn)
            } content: {
                ZStack {
                    // Cached static tank backdrop (cabinet, sand, 90 pebbles, 240 grains) rendered once via Metal texture.
                    AquaStaticTankBackdrop(isNight: false)
                    AquaStaticTankBackdrop(isNight: true)
                        .opacity(lightsOn ? 0 : 1)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.65), value: lightsOn)

                    TimelineView(.animation(minimumInterval: (calmTank || reduceMotion) ? 1.0 / 30 : 1.0 / 60, paused: book || scenePhase != .active)) { tl in
                        Canvas { ctx, _ in
                            guard !book, scenePhase == .active else { return }
                            sim.step(tl.date)
                            AquaPainter.draw(ctx, sim: sim)
                            sim.schedulePostFrameFlush()
                        }
                        .accessibilityChildren { tankActions }
                    }
                    .contentShape(Rectangle())
                    .gesture(handGesture)

                    topBar

                    dockLayer
                    if !drawerOpen && carrying == nil && !subActive {
                        aquariumWishShelf.position(x: 123, y: 214)
                        Button {
                            calmTank.toggle()
                        } label: {
                            Image(systemName: calmTank || reduceMotion ? "tortoise.fill" : "tortoise")
                                .font(.system(size: 48)).foregroundStyle(Theme.ink)
                                .frame(width: 112, height: 112)
                                .background(Theme.cream, in: Circle())
                                .overlay(Circle().stroke(Theme.ink, lineWidth: 3))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Calm tank and larger taps")
                        .accessibilityValue(calmTank || reduceMotion ? "On" : "Off")
                        .disabled(reduceMotion)
                        .accessibilityIdentifier("aquarium.calmTank")
                        .position(x: 895, y: 214)
                    }

                    if drawerOpen {
                        catalogDrawer
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    returnZoneOverlay

                    StickerToast(game: AquariumSim.gameID, target: GameChromeLayout.stickerTarget)
                }
                .coordinateSpace(name: "aquarium")
                .coinPurse(game: AquariumSim.gameID)
                .accessibilityHidden(book)
                .transaction { if reduceMotion { $0.disablesAnimations = true } }
            }

            if book {
                StickerBookView(game: AquariumSim.gameID) {
                    withAnimation(.easeOut(duration: 0.2)) { book = false }
                }
                .transition(.opacity)
                .zIndex(2)
            }
        }
        .ignoresSafeArea()
        .defersSystemGestures(on: .bottom)
        .onAppear(perform: start)
        .onChange(of: directContact) { active in
            guard !active, hand.active else { return }
            let started = hand.startAt
            // Let a normal onEnded finish first. Ignore stale cancellation
            // callbacks if a new contact has already started.
            DispatchQueue.main.async {
                if !directContact && hand.startAt == started { cancelDirectContact() }
            }
        }
        .onChange(of: book) { open in if open { cancelDirectContact() } }
        .onChange(of: calmTank || reduceMotion) { sim.calmTank = $0 }
        .onReceive(NotificationCenter.default.publisher(for: Sound.pauseLoopsNotification)) { _ in
            AquaSound.shared.stopLoops()
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                cancelDirectContact()
                sim.checkpoint()
                AquaSound.shared.stopLoops()
            }
        }
        .onDisappear {
            sim.onUIStateChange = nil
            cancelDirectContact()
            sim.checkpoint()
            AquaSound.shared.stopLoops()
        }
    }

    private func cancelDirectContact() {
        guard hand.active else { return }
        hand.active = false
        sim.cancelDirectHand()
    }

    private func start() {
        guard !started else { return }
        started = true
        AquaSound.shared.prewarmFeedingCues()
        sim.calmTank = calmTank || reduceMotion
        lightsOn = sim.lightsOn
        pump = sim.pump
        hasHungryFish = sim.anyHungry
        hasDirtyGlass = sim.dirtiness > 0.3
        subActive = sim.submarine.active
        treatMode = sim.treatMode
        sim.onUIStateChange = { state in
            if hasHungryFish != state.hasHungryFish { hasHungryFish = state.hasHungryFish }
            if hasDirtyGlass != state.hasDirtyGlass { hasDirtyGlass = state.hasDirtyGlass }
            if showReturnZone != state.isCarryingReturnable {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                    showReturnZone = state.isCarryingReturnable
                }
            }
            if hoveringReturnZone != state.isHoveringReturnZone {
                hoveringReturnZone = state.isHoveringReturnZone
            }
            if subActive != state.submarineActive { subActive = state.submarineActive }
            if treatMode != state.treatMode { treatMode = state.treatMode }
        }
        applyLaunchArguments()
        if !sim.demo { sim.reconcileAwards() }
        if !ProcessInfo.processInfo.arguments.contains(where: { $0.hasPrefix("-aqua") }) {
            sim.beginGuidedPlayWishes()
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        GameTopBar(
            gameID: AquariumSim.gameID,
            showStickerBook: true,
            showCoins: true,
            onExit: {
                sim.checkpoint()
                AquaSound.shared.stopLoops()
                exit()
            },
            onStickerBook: {
                AquaSound.shared.stopLoops()
                withAnimation(.easeOut(duration: 0.2)) { book = true }
            },
            trailing: {
                HStack(spacing: 12) {
                    TimelineView(.periodic(from: .now, by: 0.4)) { _ in
                        if sim.canUndoReturn {
                            RoundButton(symbol: "arrow.uturn.backward", tint: Theme.eucalyptusShade) {
                                sim.undoReturn()
                            }
                            .accessibilityLabel("Bring the last fish or decoration back")
                        }
                    }

                    AquaDayNightButton(lightsOn: lightsOn, size: 115) {
                        Sound.shared.tap()
                        lightsOn.toggle()
                        sim.setLights(lightsOn)
                    }

                    RoundButton(
                        symbol: "bubbles.and.sparkles.fill",
                        tint: pump ? Color(hex: AquariumFlat.isAvailable ? 0x4E8EC0 : 0x3FA9E0) : Theme.ink.opacity(0.35),
                        size: GameChromeLayout.buttonSize
                    ) {
                        Sound.shared.tap()
                        pump.toggle()
                        sim.setPump(pump)
                    }
                    .opacity(pump ? 1 : 0.72)
                    .accessibilityLabel(pump ? "Bubbler On" : "Bubbler Off")
                }
            }
        )
    }

    private var aquariumWishShelf: some View {
        TimelineView(.periodic(from: .now, by: 0.19)) { _ in
            if let egg = sim.focusEgg {
                RoomPictureShelf(label: "Tap the egg to help it hatch", width: 120, height: 112, action: {
                    sim.tapFocusedEgg(id: egg.id)
                }) {
                    Canvas { ctx, size in
                        ctx.translateBy(x: size.width / 2, y: size.height / 2 + 22)
                        AquaDecorPainter.egg(ctx, palette: egg.palette, taps: egg.taps, time: 0, species: egg.species)
                    }.frame(width: 78, height: 78)
                }
                .accessibilityIdentifier("aquarium.hatchEgg")
            } else if sim.wishDelighted {
                RoomPictureShelf(label: "Next aquarium wish", width: 112, height: 96, isNext: true, action: { sim.nextGuidedWish() }) {
                    ChromeIcon(name: "arrow.right", size: 51).foregroundStyle(Theme.eucalyptusShade)
                }
                .accessibilityIdentifier("aquarium.nextWish")
            } else if sim.guidedPlayWishes && sim.fish.isEmpty {
                RoomPictureShelf(label: "Choose a fish", width: 112, height: 96, action: {
                    Sound.shared.tap()
                    catalogTab = .fish
                    withAnimation(.easeOut(duration: 0.2)) { drawerOpen = true }
                }) {
                    AquaSlotIcon(slot: .drawer, treatMode: treatMode).frame(width: 82, height: 82)
                }
                .accessibilityIdentifier("aquarium.chooseFish")
            } else if sim.guidedPlayWishes, let wish = sim.activeWish {
                let task = wish.kind
                RoomPictureShelf(label: aquariumWishLabel(task), width: 112, height: 96, action: { tryAquariumWish(task) }) {
                    switch task {
                    case .pearlPellet:
                        AquaSlotIcon(slot: .food, treatMode: .pearls).frame(width: 67, height: 64)
                    case .glassPolish:
                        AquaSlotIcon(slot: .wiper, treatMode: treatMode).frame(width: 67, height: 64)
                    case .hoopTrick:
                        AquaSlotIcon(slot: .hoop, treatMode: treatMode).frame(width: 67, height: 64)
                    case .nightGlow:
                        ChromeIcon(name: "moon.stars.fill", size: 36).foregroundStyle(Theme.lilacShade)
                    case .ribbonDance:
                        ChromeIcon(name: "music.note", size: 40).foregroundStyle(Theme.skyShade)
                    case .decorPlay(let kind, _):
                        Canvas { ctx, size in
                            var g = ctx
                            g.translateBy(x: size.width / 2, y: size.height * 0.88)
                            let scale = min(58 / kind.size.width, 54 / kind.size.height)
                            g.scaleBy(x: scale, y: scale)
                            AquaDecorPainter.drawKind(g, kind, time: 0, sway: 0, open: 0, seed: 1)
                        }.frame(width: 72, height: 66).accessibilityHidden(true)
                    }
                }
                .accessibilityIdentifier("aquarium.wishShelf")
            }
        }
    }

    private func aquariumWishLabel(_ task: AquaPlayWishKind) -> String {
        switch task {
        case .pearlPellet: return "Feed pearl pellets"
        case .glassPolish: return "Polish the tank"
        case .hoopTrick: return "Give the fish a hoop"
        case .nightGlow: return "Turn off the tank light"
        case .ribbonDance: return "Play with the fish"
        case .decorPlay(let kind, let role):
            return (role == .swimThrough ? "Swim through " : "Peek inside ") + kind.rawValue
        }
    }

    private func tryAquariumWish(_ task: AquaPlayWishKind) {
        Sound.shared.tap()
        switch task {
        case .pearlPellet:
            if sim.treatMode != .pearls { sim.toggleTreatMode(); treatMode = sim.treatMode }
            sim.tapDockFood(from: AquaSlot.food.spot)
        case .glassPolish:
            sim.tapDockWiper(from: AquaSlot.wiper.spot)
        case .hoopTrick:
            sim.tapDockHoop()
        case .nightGlow:
            lightsOn = false
            sim.setLights(false)
        case .ribbonDance:
            if !sim.isRibbonDanceActive { sim.triggerRibbonDance() }
        case .decorPlay(let kind, _):
            sim.assistDecorationWish(kind)
        }
    }

    // MARK: - Bottom Dock

    var dockLayer: some View {
        let canPulse = !sim.guidedPlayWishes && carrying == nil && !drawerOpen && !subActive && !book
        let foodPulse = canPulse && hasHungryFish
        let wiperPulse = canPulse && !foodPulse && hasDirtyGlass

        return GameTrayCard(cornerRadius: 30, paddingH: 14, paddingV: 10) {
            HStack(spacing: 10) {
                Button {
                    Sound.shared.tap()
                    sim.toggleTreatMode()
                    treatMode = sim.treatMode
                } label: {
                    ZStack {
                        Circle().fill(Theme.cream)
                        Canvas { ctx, size in
                            var g = ctx
                            g.translateBy(x: size.width / 2, y: size.height / 2 - 6)
                            g.scaleBy(x: 1.06, y: 1.06)
                            AquaDecorPainter.treatToggleIcon(g, mode: treatMode == .pearls ? .flakes : .pearls, time: 0)
                        }
                        .allowsHitTesting(false)
                        ChromeIcon(name: "arrow.left.and.right", size: 26)
                            .foregroundStyle(Theme.ink)
                            .offset(y: 22)
                            .accessibilityHidden(true)
                    }
                    .frame(width: 115, height: 115)
                    .overlay(Circle().stroke(Theme.blush, lineWidth: 3))
                    .paperLedge()
                }
                .buttonStyle(Squish())
                .frame(width: 115, height: 115).contentShape(Rectangle())
                .accessibilityLabel(treatMode == .pearls ? "Switch to rainbow flakes" : "Switch to pearl pellets")

                ForEach(AquaSlot.allCases, id: \.rawValue) { slot in
                    let isHidden = hidden == slot.rawValue
                    let pulsing = (slot == .food && foodPulse) || (slot == .wiper && wiperPulse)
                    let selected = (slot == .drawer && drawerOpen) || (slot == .sub && subActive)
                    GameDockTile(
                        size: 115,
                        selected: selected,
                        pulsing: pulsing && !reduceMotion,
                        tint: slot == .food && treatMode == .pearls ? Color(hex: AquariumFlat.isAvailable ? 0xE3E8F8 : 0xEFEAFF) : slot.tileTint,
                        cornerRadius: 22
                    ) {
                        if !isHidden {
                            AquaSlotIcon(slot: slot, treatMode: treatMode)
                        }
                    }
                    .opacity(isHidden ? 0.32 : 1)
                    .contentShape(Rectangle())
                    .gesture(dockGesture(slot))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(slot.accessibilityName)
                    .accessibilityValue(slot == .food ? (treatMode == .pearls ? "Pearl pellets" : "Rainbow flakes") : "")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityHint(slot == .drawer ? "Show or close the catalog." : "Use without dragging.")
                    .accessibilityAction { activateDock(slot) }
                    .accessibilityIdentifier("aquarium.tool." + slot.rawValue)
                }
            }
        }
        .position(x: AquaSlot.dockCenterX, y: GameChromeLayout.dockY)
    }

    private func activateDock(_ slot: AquaSlot) {
        guard carrying == nil else { return }
        Sound.shared.tap()
        if slot == .drawer {
            drawerOpen.toggle()
            return
        }
        drawerOpen = false
        switch slot {
        case .food: sim.tapDockFood(from: slot.spot)
        case .wiper: sim.tapDockWiper(from: slot.spot)
        case .hoop: sim.tapDockHoop()
        case .net: sim.tapDockNet(from: slot.spot)
        case .sub:
            sim.toggleSubmarine()
            subActive = sim.submarine.active
        case .drawer: break
        }
    }

    private var tankActions: some View {
        ZStack {
            ForEach(sim.fish.filter { !$0.caught }, id: \.id) { f in
                Button("Play with " + f.kind.rawValue) {
                    if let i = sim.fish.firstIndex(where: { $0.id == f.id }) { sim.tapFish(i) }
                }
                .accessibilityAction(named: Text("Return fish to catalog")) { _ = sim.returnResident(id: f.id) }
                .accessibilityIdentifier("aquarium.fish.\(f.id)")
                .frame(width: 96, height: 88).position(f.p)
            }
            ForEach(sim.decor, id: \.id) { d in
                Button("Play with " + d.kind.rawValue) {
                    if let i = sim.decorIndex(d.id) { sim.pokeDecor(i) }
                }
                .accessibilityAction(named: Text("Move left")) { sim.moveDecoration(id: d.id, by: -72) }
                .accessibilityAction(named: Text("Move right")) { sim.moveDecoration(id: d.id, by: 72) }
                .accessibilityAction(named: Text("Return decoration to catalog")) { _ = sim.returnResident(id: d.id) }
                .frame(width: 92, height: 86).position(x: d.x, y: d.y - d.kind.size.height / 2)
            }
            ForEach(sim.clams.indices, id: \.self) { i in
                let clam = sim.clams[i]
                Button("Play clam \(i + 1)") { sim.singClam(atIndex: i) }
                    .frame(width: 86, height: 86).position(x: clam.x, y: clam.y - 12)
            }
            ForEach(sim.floatingGifts, id: \.id) { gift in
                Button("Collect floating gift") {
                    if let i = sim.floatingGifts.firstIndex(where: { $0.id == gift.id }) {
                        _ = sim.collectFloatingGift(atIndex: i)
                    }
                }.frame(width: 88, height: 88).position(gift.p)
            }
            if subActive {
                ForEach(sim.hiddenSpots, id: \.id) { spot in
                    Button(spot.pop > 0.25 ? "Play with reef friend" : "Explore this hiding place") {
                        if !sim.tapHiddenSpot(spot.p) { sim.steerSubmarine(to: spot.p) }
                    }.frame(width: 92, height: 90).position(spot.p)
                }
            }
        }
    }

    private func dockGesture(_ slot: AquaSlot) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("aquarium"))
            .onChanged { v in
                if slot == .sub {
                    guard !ToolTap.isTap(v.translation) else { return }
                    if drawerOpen {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { drawerOpen = false }
                    }
                    sim.steerSubmarineFromFinger(v.location)
                    subActive = sim.submarine.active
                    return
                }
                guard slot.tool != nil else { return }
                guard !ToolTap.isTap(v.translation) else { return }
                useTool(slot, v.location)
            }
            .onEnded { v in
                switch slot {
                case .drawer:
                    Sound.shared.tap()
                    Sound.shared.play(.pop, volume: 0.6)
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.76)) {
                        drawerOpen.toggle()
                    }
                case .sub:
                    if ToolTap.isTap(v.translation) {
                        Sound.shared.tap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { drawerOpen = false }
                        sim.toggleSubmarine()
                        subActive = sim.submarine.active
                    }
                case .food, .wiper, .hoop, .net:
                    if carrying != nil {
                        useTool(slot, v.location)
                        endTool(slot)
                    } else if ToolTap.isTap(v.translation) {
                        Sound.shared.tap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { drawerOpen = false }
                        switch slot {
                        case .food: sim.tapDockFood(from: slot.spot)
                        case .wiper: sim.tapDockWiper(from: slot.spot)
                        case .hoop: sim.tapDockHoop()
                        case .net: sim.tapDockNet(from: slot.spot)
                        case .sub, .drawer: break
                        }
                    }
                }
            }
    }

    private func useTool(_ slot: AquaSlot, _ p: CGPoint) {
        guard let tool = slot.tool else { return }
        if carrying == nil {
            carrying = slot.rawValue
            hidden = slot.rawValue
            if drawerOpen {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { drawerOpen = false }
            }
            Sound.shared.tap()
            sim.pickUp(tool, at: AquariumView.lifted(p, tool))
        }
        if let tl = sim.tool {
            sim.carry(to: AquariumView.lifted(p, tl), hand: p)
        }
    }

    private func endTool(_ slot: AquaSlot) {
        sim.release(home: slot.spot)
        finishCarry(slot.rawValue)
    }

    private func finishCarry(_ key: String) {
        carrying = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            if carrying != key && hidden == key { hidden = nil }
        }
    }

    // MARK: - Single-Row Catalog Drawer

    private var catalogDrawer: some View {
        let fishList = FishKind.classicCases
        let decorList = AquaDecorKind.available
        let itemCount = catalogTab == .fish ? fishList.count + 1 : decorList.count
        let stripWidth: CGFloat = 318
        let overflows = CGFloat(itemCount * 125) > stripWidth

        return GameTrayCard(cornerRadius: 28, paddingH: 14, paddingV: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    catalogTabButton(.fish)
                    catalogTabButton(.decor)
                }

                Capsule()
                    .fill(Theme.blush)
                    .frame(width: 3, height: 64)

                ScrollViewReader { proxy in
                    HStack(spacing: 4) {
                        if overflows {
                            drawerChevron(systemName: "chevron.left") {
                                Sound.shared.tap()
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                                    proxy.scrollTo(0, anchor: .leading)
                                }
                            }
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                if catalogTab == .fish {
                                    catalogEggTile(key: "egg_0")
                                        .id(0)
                                    ForEach(Array(fishList.enumerated()), id: \.offset) { idx, kind in
                                        catalogFishTile(kind, key: "fish_\(idx)")
                                            .id(idx + 1)
                                    }
                                } else {
                                    ForEach(Array(decorList.enumerated()), id: \.offset) { idx, kind in
                                        catalogDecorTile(kind, key: "decor_\(idx)")
                                            .id(idx)
                                    }
                                }
                            }
                            .padding(.vertical, 2)
                            .padding(.horizontal, 2)
                        }
                        .frame(width: overflows ? stripWidth : 318, height: 120)
                        .scrollDisabled(carrying != nil)

                        if overflows {
                            drawerChevron(systemName: "chevron.right") {
                                Sound.shared.tap()
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                                    proxy.scrollTo(max(0, itemCount - 1), anchor: .trailing)
                                }
                            }
                        }
                    }
                }

                Button {
                    Sound.shared.tap()
                    Sound.shared.play(.pop, volume: 0.5)
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { drawerOpen = false }
                } label: {
                    ChromeIcon(name: "xmark", size: 31)
                        .foregroundStyle(.white)
                        .frame(width: 115, height: 115)
                        .background(Circle().fill(Theme.pink))
                        .overlay(Circle().stroke(.white, lineWidth: 3.5))
                        .shadow(color: Theme.ink.opacity(0.18), radius: AquariumFlat.isAvailable ? 0 : 5, y: 3)
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Close")
            }
        }
        .position(x: 512, y: min(AquaSlot.catalogY, AGeo.dockY - 158))
        .opacity(carrying?.hasPrefix("cat_") == true ? 0.25 : 1)
    }

    private func drawerChevron(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: systemName, size: 28)
                .foregroundStyle(Theme.pinkShade)
                .frame(width: 115, height: 115)
                .background(
                    Capsule()
                        .fill(Theme.blush.opacity(0.38))
                )
        }
        .buttonStyle(Squish())
        .accessibilityLabel(systemName == "chevron.left" ? "First catalog items" : "Last catalog items")
    }

    func catalogTabButton(_ tab: AquaCatalogTab) -> some View {
        let selected = catalogTab == tab
        return Button {
            Sound.shared.tap()
            Sound.shared.play(.pop, volume: 0.5)
            withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) { catalogTab = tab }
        } label: {
            GameDockTile(
                size: 115,
                selected: selected,
                tint: tab == .fish ? Color(hex: AquariumFlat.isAvailable ? 0xDCEEFB : 0xDCF4FF) : Color(hex: AquariumFlat.isAvailable ? 0xFCE8D2 : 0xFFF2DE),
                cornerRadius: 20
            ) {
                Canvas { ctx, size in
                    var g = ctx
                    g.translateBy(x: size.width / 2, y: size.height / 2)
                    if let flat = AquariumFlat.shared {
                        return flat.sprite(tab == .fish ? "tools/fish" : "tools/decor", g, 68, 68)
                    }
                    if tab == .fish {
                        g.scaleBy(x: 0.56, y: 0.56)
                        AquaDecorPainter.bag(g, kind: .goldfish, time: 0)
                    } else {
                        var c = g
                        c.translateBy(x: -6, y: 24)
                        c.scaleBy(x: 0.27, y: 0.27)
                        AquaDecorPainter.castle(c)
                        var s = g
                        s.translateBy(x: 16, y: 24)
                        s.scaleBy(x: 0.42, y: 0.42)
                        AquaDecorPainter.shell(s)
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(tab == .fish ? "Fish" : "Decorations")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    func catalogEggTile(key: String) -> some View {
        let dragKey = "cat_\(key)"
        return RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color(hex: AquariumFlat.isAvailable ? 0xF6DEE6 : 0xFFF3F8))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.lemon, lineWidth: 3.5))
            .overlay {
                Canvas { ctx, size in
                    var g = ctx
                    if let flat = AquariumFlat.shared {
                        return flat.sprite("tools/egg", g, 50, 56, at: CGPoint(x: size.width / 2, y: size.height / 2))
                    }
                    g.translateBy(x: size.width / 2, y: size.height / 2 + 24)
                    g.scaleBy(x: 1.05, y: 1.05)
                    AquaDecorPainter.egg(g, palette: .pinkSpeckle, taps: 0, time: 0.5)
                }
                .allowsHitTesting(false)
            }
            .frame(width: 115, height: 115)
            .opacity(hidden == dragKey ? 0.25 : 1)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Add a mystery reef egg")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { _ = sim.dropEgg(at: 512, y: AGeo.waterY - 12) }
            .onTapGesture {
                Sound.shared.tap()
                let x = CGFloat.random(in: 220...800)
                _ = sim.dropEgg(at: x, y: AGeo.waterY - 12)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .named("aquarium"))
                    .onChanged { v in
                        if carrying == nil {
                            guard v.translation.height < -10, abs(v.translation.height) >= abs(v.translation.width) * 0.45 else { return }
                            carrying = dragKey
                            hidden = dragKey
                            Sound.shared.tap()
                            let tool = AquaTool.egg
                            sim.pickUp(tool, at: AquariumView.lifted(v.location, tool))
                        }
                        guard carrying == dragKey, let tl = sim.tool else { return }
                        sim.carry(to: AquariumView.lifted(v.location, tl), hand: v.location)
                    }
                    .onEnded { v in
                        guard carrying == dragKey else { return }
                        if let tool = sim.tool {
                            sim.carry(to: AquariumView.lifted(v.location, tool), hand: v.location)
                        }
                        sim.release(home: AquaSlot.drawer.spot)
                        carrying = nil
                        hidden = nil
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { drawerOpen = false }
                    }
            )
    }

    func catalogFishTile(_ kind: FishKind, key: String) -> some View {
        let dragKey = "cat_\(key)"
        return RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(Color(hex: AquariumFlat.isAvailable ? 0xDCEEFB : 0xDCF4FF))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.blush, lineWidth: 2.5))
            .overlay {
                Canvas { ctx, size in
                    var g = ctx
                    g.translateBy(x: size.width / 2, y: size.height / 2)
                    if let flat = AquariumFlat.shared { return flat.sprite("fish/" + kind.rawValue, g, 66, 66) }
                    let s = min(1.12, 66 / (kind.length + kind.tailLength))
                    if kind == .seahorse {
                        g.scaleBy(x: 0.9, y: 0.9)
                    } else {
                        g.translateBy(x: kind.tailLength * s * 0.34, y: 0)
                        g.scaleBy(x: s, y: s)
                    }
                    AquaFishPainter.drawLocal(g, kind: kind, variant: 0, phase: 1, amp: 0.2, gulp: 0, puff: 0, time: 0)
                }
                .allowsHitTesting(false)
            }
            .frame(width: 115, height: 115)
        .overlay(alignment: .bottomTrailing) {
            if !sim.hasRoom(for: kind) {
                ChromeIcon(name: "xmark", size: 22).foregroundStyle(Theme.cream)
                    .padding(6).background(Circle().fill(Theme.ink))
                    .allowsHitTesting(false)
            }
        }
        .accessibilityValue(sim.hasRoom(for: kind) ? "Add fish" : "Tank full")
            .opacity(hidden == dragKey ? 0.25 : 1)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Add " + kind.rawValue)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { sim.addFish(kind, x: 512, y: AGeo.waterY - 18) }
            .onTapGesture {
                Sound.shared.tap()
                let x = CGFloat.random(in: 220...800)
                sim.addFish(kind, x: x, y: AGeo.waterY - 18)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .named("aquarium"))
                    .onChanged { v in
                        if carrying == nil {
                            guard v.translation.height < -10, abs(v.translation.height) >= abs(v.translation.width) * 0.45 else { return }
                            carrying = dragKey
                            hidden = dragKey
                            Sound.shared.tap()
                            let tool = AquaTool.fish(kind)
                            sim.pickUp(tool, at: AquariumView.lifted(v.location, tool))
                        }
                        guard carrying == dragKey, let tl = sim.tool else { return }
                        sim.carry(to: AquariumView.lifted(v.location, tl), hand: v.location)
                    }
                    .onEnded { v in
                        guard carrying == dragKey else { return }
                        if let tool = sim.tool {
                            sim.carry(to: AquariumView.lifted(v.location, tool), hand: v.location)
                        }
                        sim.release(home: AquaSlot.drawer.spot)
                        carrying = nil
                        hidden = nil
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { drawerOpen = false }
                    }
            )
    }

    func catalogDecorTile(_ kind: AquaDecorKind, key: String) -> some View {
        let dragKey = "cat_\(key)"
        let isTreasure = kind.treasure != nil
        return RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(isTreasure ? Color(hex: AquariumFlat.isAvailable ? 0xFDF2CC : 0xFFF5D8) : Color(hex: AquariumFlat.isAvailable ? 0xFCE8D2 : 0xFFF4E4))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(isTreasure ? Theme.lemon : Theme.blush, lineWidth: isTreasure ? 3.5 : 2.5))
            .overlay {
                Canvas { ctx, size in
                    var g = ctx
                    g.translateBy(x: size.width / 2, y: size.height / 2)
                    if let flat = AquariumFlat.shared {
                        return flat.sprite("decor/" + kind.artName, g, 70, 70, bottom: false)
                    }
                    let s = min(0.78, 72 / max(kind.size.height, kind.size.width))
                    g.translateBy(x: 0, y: kind.size.height * s * 0.5)
                    g.scaleBy(x: s, y: s)
                    AquaDecorPainter.drawKind(g, kind, time: 0, sway: 0, open: 0, seed: 1)
                }
                .allowsHitTesting(false)
            }
            .frame(width: 115, height: 115)
            .opacity(hidden == dragKey ? 0.25 : 1)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Add " + kind.rawValue)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { _ = sim.addDecor(kind, x: 512, falling: true, y: AGeo.waterY) }
            .onTapGesture {
                Sound.shared.tap()
                let x = CGFloat.random(in: 170...850)
                sim.addDecor(kind, x: x, falling: true, y: AGeo.waterY)
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .named("aquarium"))
                    .onChanged { v in
                        if carrying == nil {
                            guard v.translation.height < -10, abs(v.translation.height) >= abs(v.translation.width) * 0.45 else { return }
                            carrying = dragKey
                            hidden = dragKey
                            Sound.shared.tap()
                            let tool = AquaTool.decor(kind)
                            sim.pickUp(tool, at: AquariumView.lifted(v.location, tool))
                        }
                        guard carrying == dragKey, let tl = sim.tool else { return }
                        sim.carry(to: AquariumView.lifted(v.location, tl), hand: v.location)
                    }
                    .onEnded { v in
                        guard carrying == dragKey else { return }
                        if let tool = sim.tool {
                            sim.carry(to: AquariumView.lifted(v.location, tool), hand: v.location)
                        }
                        sim.release(home: AquaSlot.drawer.spot)
                        carrying = nil
                        hidden = nil
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { drawerOpen = false }
                    }
            )
    }

    // MARK: - Explicit Return Zone Overlay

    @ViewBuilder
    private var returnZoneOverlay: some View {
        if showReturnZone {
            ReturnDropBadge(hovered: hoveringReturnZone)
                .position(AGeo.returnBadgeCenter)
                .transition(.scale.combined(with: .opacity))
                .allowsHitTesting(false)
        }
    }

    // MARK: - Direct Hand Gesture

    private var handGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("aquarium"))
            .updating($directContact) { _, active, _ in active = true }
            .onChanged { v in
                guard !book, scenePhase == .active else { return }
                let p = v.location
                let now = Date()
                if !hand.active {
                    hand.active = true
                    hand.startAt = now
                    hand.lastAt = now
                    if drawerOpen {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { drawerOpen = false }
                    }
                    sim.handBegan(p)
                } else {
                    let dt = CGFloat(max(1.0 / 120, now.timeIntervalSince(hand.lastAt)))
                    hand.lastAt = now
                    sim.handMoved(p, dt: dt)
                }
            }
            .onEnded { v in
                guard hand.active else { return }
                let p = v.location
                let moved = hypot(v.location.x - v.startLocation.x, v.location.y - v.startLocation.y)
                let tap = moved < 14 && Date().timeIntervalSince(hand.startAt) < 0.45
                if tap && sim.hitsFocus(p) && !showReturnZone {
                    let eggID = sim.focusEgg?.id
                    let task = sim.activeWish?.kind
                    sim.handEnded(p, tap: false)
                    if let eggID { sim.tapFocusedEgg(id: eggID) }
                    else if let task { tryAquariumWish(task) }
                } else {
                    sim.handEnded(p, tap: tap)
                }
                hand.active = false
            }
    }

    // MARK: - FingerLift Mapping

    static func lifted(_ p: CGPoint, _ tool: AquaTool) -> CGPoint {
        FingerLift.point(p, lift: lift(tool), top: AGeo.rimY - 30, bottom: GameChromeLayout.height, width: GameChromeLayout.width)
    }

    static func lift(_ tool: AquaTool) -> CGFloat {
        switch tool {
        case .net: return FingerLift.tool
        case .wiper: return FingerLift.grip
        case .food: return FingerLift.pour
        case .hoop: return FingerLift.tool
        case .egg: return FingerLift.carry(below: 32)
        case .fish: return FingerLift.carry(below: 50)
        case .decor(let k): return FingerLift.carry(below: k.size.height * 0.5)
        }
    }

    // MARK: - Launch Arguments

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-aquaDemo") || args.contains("-aquaNight") || args.contains("-aquaTray") || args.contains("-aquaTool") {
            sim.demo = true
            Coins.shared.demo = true
            StickerBook.shared.demo = true
        }
        if args.contains("-aquaDemo") {
            sim.showcase()
        }
        if args.contains("-aquaNight") {
            lightsOn = false
            sim.lightsOn = false
            sim.night = 1
        }
        if let i = args.firstIndex(of: "-aquaTray"), i + 1 < args.count {
            drawerOpen = true
            catalogTab = args[i + 1] == "decor" ? .decor : .fish
        }
        if let i = args.firstIndex(of: "-aquaTool"), i + 1 < args.count {
            switch args[i + 1] {
            case "wiper":
                sim.pickUp(.wiper, at: CGPoint(x: 260, y: 440))
                sim.carry(to: CGPoint(x: 260, y: 440), hand: CGPoint(x: 286, y: 504))
                hidden = AquaSlot.wiper.rawValue
            case "hoop":
                sim.pickUp(.hoop, at: CGPoint(x: 520, y: 360))
                sim.carry(to: CGPoint(x: 520, y: 360), hand: CGPoint(x: 560, y: 456))
                hidden = AquaSlot.hoop.rawValue
            case "net":
                sim.pickUp(.net, at: CGPoint(x: 560, y: 420))
                sim.carry(to: CGPoint(x: 560, y: 420), hand: CGPoint(x: 600, y: 516))
                hidden = AquaSlot.net.rawValue
            default:
                sim.pickUp(.food, at: CGPoint(x: 520, y: 120))
                sim.carry(to: CGPoint(x: 520, y: 120), hand: CGPoint(x: 566, y: 230))
                sim.shake = 1.5
                hidden = AquaSlot.food.rawValue
            }
        }
    }
}

private struct AquaDayNightButton: View {
    let lightsOn: Bool
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill((lightsOn ? Theme.lemon : Theme.lilac).opacity(0.45))
                    .frame(width: size + 12, height: size + 12)
                    .blur(radius: AquariumFlat.isAvailable ? 0 : 4)

                ZStack {
                    // Split day/night circle so kids immediately discover Night Mode from the top bar.
                    if AquariumFlat.isAvailable {
                        Circle().fill(Color(hex: lightsOn ? 0xD6833A : 0x6B7BB5))
                    } else {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: lightsOn
                                        ? [Color(hex: 0xFFC84A), Color(hex: 0xF5A623)]
                                        : [Color(hex: 0x6C5CE7), Color(hex: 0x4834B8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }

                    Canvas { ctx, sz in
                        var corner = Path()
                        corner.move(to: CGPoint(x: sz.width * 0.22, y: sz.height))
                        corner.addLine(to: CGPoint(x: sz.width, y: sz.height * 0.22))
                        corner.addLine(to: CGPoint(x: sz.width, y: sz.height))
                        corner.closeSubpath()
                        ctx.fill(
                            corner,
                            with: .color(lightsOn ? Color(hex: AquariumFlat.isAvailable ? 0x6B7BB5 : 0x5A48C8).opacity(0.92) : Color(hex: AquariumFlat.isAvailable ? 0xD6833A : 0xFFB833).opacity(0.92))
                        )
                    }
                    .clipShape(Circle())

                    ChromeIcon(name: lightsOn ? "sun.max.fill" : "moon.stars.fill", size: size * 0.38)
                        .foregroundStyle(.white)
                        .offset(x: -size * 0.13, y: -size * 0.12)

                    ChromeIcon(name: lightsOn ? "moon.stars.fill" : "sun.max.fill", size: size * 0.23)
                        .foregroundStyle(lightsOn ? Color(hex: AquariumFlat.isAvailable ? 0xFDF2CC : 0xFFF2A8) : .white)
                        .offset(x: size * 0.20, y: size * 0.19)
                }
                .frame(width: size, height: size)
                .overlay(Circle().stroke(.white, lineWidth: 3.5))
                .shadow(color: Theme.ink.opacity(0.2), radius: AquariumFlat.isAvailable ? 0 : 6, y: 3)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(lightsOn ? "Tank Lights On" : "Tank Lights Off")
    }
}

extension AquariumSim {
    func showcase() {
        demo = true
        fish = []
        decor = []
        hoops = []
        eggs = []
        addDecor(.seaweed, x: 110)
        addDecor(.castle, x: 270)
        addDecor(.diver, x: 420)
        addDecor(.grass, x: 520)
        addDecor(.chest, x: 620)
        addDecor(.ship, x: 790)
        addDecor(.anemone, x: 930)
        addDecor(.coral, x: 360)
        addDecor(.starfish, x: 690)
        addDecor(.shell, x: 180)
        addDecor(.bubbler, x: 470)
        let kinds: [(FishKind, Int, CGPoint)] = [
            (.goldfish, 0, CGPoint(x: 300, y: 260)), (.goldfish, 1, CGPoint(x: 720, y: 330)), (.clownfish, 0, CGPoint(x: 520, y: 420)),
            (.angelfish, 0, CGPoint(x: 820, y: 230)), (.puffer, 0, CGPoint(x: 230, y: 500)), (.betta, 0, CGPoint(x: 600, y: 210)),
            (.seahorse, 0, CGPoint(x: 120, y: 420)), (.guppy, 1, CGPoint(x: 420, y: 300)), (.guppy, 2, CGPoint(x: 450, y: 320)),
        ]
        for (k, v, p) in kinds { spawn(k, variant: v, at: p) }
        for j in 0..<6 { spawn(.tetra, variant: 0, at: CGPoint(x: 640 + CGFloat(j % 3) * 26, y: 470 + CGFloat(j / 3) * 18)) }
        for i in fish.indices {
            fish[i].dir = i % 2 == 0 ? 1 : -1
            fish[i].facing = fish[i].dir
            fish[i].z = 0.4 + CGFloat(i % 4) * 0.15
        }
        spawnBubbleHoop(at: CGPoint(x: 512, y: 340))
        _ = dropEgg(at: 392, y: AGeo.sand(392), species: .narwhal)
        spawn(.axolotl, variant: 0, at: CGPoint(x: 340, y: 520), growthStage: 0)
        for k in 0..<12 {
            addFlake(at: CGPoint(x: 460 + CGFloat(k) * 9, y: AGeo.waterY + 30 + CGFloat(k * 7 % 60)), v: .zero)
            food[food.count - 1].state = .sinking
        }
        moss = AquaMossPatch.makeDefault(opacities: [0, 0, 0, 0, 0, 0.25, 0.62, 0.55, 0.4, 0.22])
        for k in 0..<28 {
            addBubble(CGPoint(x: 470 + CGFloat.random(in: -10...10), y: 600 - CGFloat(k) * 15), r: CGFloat.random(in: 2...5))
        }
        resolveSandLayout()
    }
}
