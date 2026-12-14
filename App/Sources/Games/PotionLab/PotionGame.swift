import AVFoundation
import SwiftUI

// MARK: - Game Entry & Storybook Tile Icon

enum PotionGame {
    static let entry = GameEntry(
        id: PotionSim.gameID,
        title: "Potions",
        tint: Color(hex: 0x8E9ED6),
        icon: { AnyView(PotionTileIcon()) },
        play: { exit in AnyView(PotionLabView(exit: exit)) },
        stickers: PotionFind.stickers
    )
}

private struct PotionTileIcon: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tl in
            Canvas { ctx, size in
                let t = CGFloat(tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000))
                var g = ctx
                let k = min(size.width, size.height) / 300
                g.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 300 * k) / 2)
                g.scaleBy(x: k, y: k)

                if let flat = PotionLabFlat.shared {
                    flat.tile(g, time: t)
                    return
                }
                // Soft magical aura behind the flask.
                g.fill(
                    Path(ellipseIn: CGRect(x: 44, y: 58, width: 212, height: 212)),
                    with: .radialGradient(
                        Gradient(colors: [Color(hex: 0xFFB8E8).opacity(0.65), Color(hex: 0xC9A6FF).opacity(0.25), .clear]),
                        center: CGPoint(x: 150, y: 164),
                        startRadius: 20,
                        endRadius: 106
                    )
                )

                // Storybook round magic flask with warm tinted outline.
                let wobble = sin(t * 1.4) * 0.06
                var f = g
                f.translateBy(x: 150, y: 170)
                f.rotate(by: .radians(Double(wobble)))

                let bulb = Path(ellipseIn: CGRect(x: -74, y: -56, width: 148, height: 146))
                let neck = Path(roundedRect: CGRect(x: -26, y: -112, width: 52, height: 68), cornerRadius: 12)
                let lip = Path(roundedRect: CGRect(x: -36, y: -120, width: 72, height: 18), cornerRadius: 9)
                let cork = Path(roundedRect: CGRect(x: -20, y: -144, width: 40, height: 30), cornerRadius: 8)

                // Wooden cork & glass silhouette.
                StorybookArt.shape(f, cork, hex: 0xD29A6A, width: 5)
                StorybookArt.fillAndStroke(f, neck, fill: Color(hex: 0xF8F2FF).opacity(0.88), stroke: StorybookArt.outline(for: 0xB898F0), width: 6)
                StorybookArt.fillAndStroke(f, bulb, fill: Color(hex: 0xF8F2FF).opacity(0.9), stroke: StorybookArt.outline(for: 0xB898F0), width: 6)

                // Luminous pink-to-lilac swirling magic brew inside.
                var inner = f
                inner.clip(to: Path(ellipseIn: CGRect(x: -66, y: -48, width: 132, height: 130)))
                var wave = Path()
                wave.move(to: CGPoint(x: -72, y: -6))
                for x in stride(from: CGFloat(-72), through: 72, by: 8) {
                    let y = -6 + sin(x * 0.08 + t * 3.2) * 5
                    wave.addLine(to: CGPoint(x: x, y: y))
                }
                wave.addLine(to: CGPoint(x: 72, y: 92))
                wave.addLine(to: CGPoint(x: -72, y: 92))
                wave.closeSubpath()
                inner.fill(
                    wave,
                    with: .linearGradient(
                        Gradient(colors: [Color(hex: 0xFF78C2), Color(hex: 0xC678FF), Color(hex: 0x7E68F4)]),
                        startPoint: CGPoint(x: 0, y: -10),
                        endPoint: CGPoint(x: 0, y: 84)
                    )
                )
                StorybookArt.sparkle(inner, at: CGPoint(x: 18, y: 24), radius: 16, color: Theme.lemon, opacity: 0.95)
                StorybookArt.sparkle(inner, at: CGPoint(x: -24, y: 42), radius: 10, color: .white, opacity: 0.9)

                // Glossy crescent highlight & glass rim lip.
                StorybookArt.highlight(f, in: CGRect(x: -50, y: -28, width: 22, height: 54), opacity: 0.58)
                StorybookArt.fillAndStroke(f, lip, fill: Color(hex: 0xFAF6FF), stroke: StorybookArt.outline(for: 0xB898F0), width: 5)

                // Gently rising soap bubbles & outer sparkles.
                for i in 0..<3 {
                    let prog = ((t * 0.42 + CGFloat(i) * 0.34).truncatingRemainder(dividingBy: 1))
                    let bx = 150 + sin(t * 2.6 + CGFloat(i) * 2) * 20 + CGFloat(i - 1) * 18
                    let by = 66 - prog * 54
                    let r: CGFloat = 7 + CGFloat(i % 2) * 4
                    let rect = CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)
                    g.fill(Path(ellipseIn: rect), with: .color(.white.opacity(Double(1 - prog) * 0.35)))
                    g.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(Double(1 - prog) * 0.92)), lineWidth: 2.5)
                }
                StorybookArt.sparkle(g, at: CGPoint(x: 224, y: 86), radius: 15 * (0.85 + 0.15 * sin(t * 4)), color: Theme.lemon)
                StorybookArt.sparkle(g, at: CGPoint(x: 72, y: 112), radius: 11 * (0.85 + 0.15 * cos(t * 3.5)), color: .white)
            }
        }
    }
}

// MARK: - Bundled Potion Lab Audio

enum PotionSFX: String, CaseIterable {
    case glug, splash, plop, drip, tink, clink, cork, pop, bloop, fizz, frost, chime, magic, poof, heart, boing, hiccup
    case shakeOff, yawn, shake, knob, click, whoosh, gurgle, tap
    case boil, sizzle, fire, stir
}

final class PotionSound {
    static let shared = PotionSound()
    static let looping: Set<PotionSFX> = [.boil, .sizzle, .fire, .stir]
    private var players: [PotionSFX: [AVAudioPlayer]] = [:]
    private var loops: [PotionSFX: AVAudioPlayer] = [:]
    private var missingLoops: Set<PotionSFX> = []
    private let queue = DispatchQueue(label: "potion.sound", qos: .userInitiated)
    private var loopLevel: [PotionSFX: Float] = [:]
    private var loopSent: [PotionSFX: Float] = [:]

    private init() {
        _ = Sound.shared
    }

    private func audioURL(for s: PotionSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "PotionLab")
            ?? GameFiles.url(s.rawValue, "wav", game: "PotionLab")
    }

    private func playerPool(for s: PotionSFX) -> [AVAudioPlayer] {
        if let existing = players[s] { return existing }
        guard let url = audioURL(for: s) else {
            players[s] = []
            return []
        }
        let pool: [AVAudioPlayer] = (0..<3).compactMap { _ in
            let p = try? AVAudioPlayer(contentsOf: url)
            p?.enableRate = true
            p?.prepareToPlay()
            return p
        }
        players[s] = pool
        return pool
    }

    private func loopPlayer(for s: PotionSFX) -> AVAudioPlayer? {
        if let existing = loops[s] { return existing }
        if missingLoops.contains(s) { return nil }
        guard let url = audioURL(for: s), let p = try? AVAudioPlayer(contentsOf: url) else {
            missingLoops.insert(s)
            return nil
        }
        p.numberOfLoops = -1
        p.volume = 0
        p.prepareToPlay()
        loops[s] = p
        return p
    }

    func play(_ s: PotionSFX, volume: Float = 0.85) {
        let v = volume * Float.random(in: 0.82...1.0)
        let watery: Set<PotionSFX> = [.plop, .drip, .pop, .bloop, .splash, .glug, .tink, .clink]
        let rate: Float = watery.contains(s) ? Float.random(in: 0.88...1.14) : 1
        queue.async {
            guard !Sound.isMuted else { return }
            let pool = self.playerPool(for: s)
            guard !pool.isEmpty else { return }
            let p = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            p.volume = v
            p.rate = rate
            p.currentTime = 0
            p.play()
        }
    }

    func setLoop(_ s: PotionSFX, volume: Float) {
        guard PotionSound.looping.contains(s) else { return }
        let old = loopLevel[s] ?? 0
        let v = Sound.isMuted ? 0 : old + (volume - old) * 0.12
        loopLevel[s] = v
        let sent = loopSent[s] ?? 0
        let on = v > 0.01
        guard abs(v - sent) > 0.01 || (on != (sent > 0.01)) else { return }
        loopSent[s] = on ? v : 0
        queue.async {
            if on && !Sound.isMuted {
                guard let p = self.loopPlayer(for: s) else { return }
                p.volume = v
                if !p.isPlaying { p.play() }
            } else if let p = self.loops[s] {
                p.volume = 0
                if p.isPlaying { p.pause() }
            }
        }
    }

    func stopLoops() {
        for s in PotionSound.looping {
            loopLevel[s] = 0
            loopSent[s] = 0
        }
        queue.async {
            for p in self.loops.values {
                p.pause()
                p.volume = 0
            }
        }
    }
}

// MARK: - Stage Gesture Tracking

private enum StageTouch {
    case none
    case stir
    case dial
    case valve
    case creature
    case standBottle(Int)
}

private final class StageHand {
    var active = false
    var grab: StageTouch = .none
    var start = CGPoint.zero
    var ingredientFinger: CGPoint?
}

// MARK: - Main Potion Lab Screen

struct PotionLabView: View {
    let exit: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSize
    private var compact: Bool { verticalSize == .compact }
    private var dockPitch: CGFloat { compact ? 110 : 94 }
    private var covered: Bool { showStickerBook || showSpellbook || replacement != nil }
    @StateObject private var sim = PotionSim()
    @State private var liquid = PotionLiquid()
    @State private var hand = StageHand()
    @State private var started = false
    @State private var showStickerBook = false
    @State private var showSpellbook = false
    @State private var replacement: PotionBottle?
    @State private var bottlingFailed = false
    @State private var draggedDockKind: PIngredient? = nil

    var body: some View {
        ZStack {
            GameStage {
                PotionBackdropView(moonlit: sim.moonlit)
                    .overlay {
                        if let flat = PotionLabFlat.shared {
                            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: scenePhase != .active || covered || reduceMotion)) { _ in
                                Canvas { ctx, size in
                                    let (g, rect) = PotionBackdropView.stage(ctx, size)
                                    flat.lights(g, rect: rect, sim: sim)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                    }
            } content: {
                ZStack {
                    TimelineView(.animation(minimumInterval: 1.0 / 60, paused: scenePhase != .active || showStickerBook || showSpellbook || replacement != nil)) { tl in
                        Canvas { ctx, _ in
                            sim.step(tl.date)
                            playSounds()
                            PotionPainter.drawStage(ctx, sim: sim, liquid: liquid, drawsBackground: false,
                                                    ingredientFinger: hand.ingredientFinger)
                        }
                    }
                    .frame(width: PotionGeometry.stageWidth, height: PotionGeometry.stageHeight)
                    .contentShape(Rectangle())
                    .gesture(stageGesture)
                    .accessibilityRepresentation { stageActions }

                    waterReset
                    bottleFillButton
                    GameTrayCard(cornerRadius: 25, paddingH: 9, paddingV: 7) {
                        HStack(spacing: 12) {
                            Button {
                                Sound.shared.play(.flip, volume: 0.6)
                                PotionSound.shared.stopLoops()
                                showSpellbook = true
                            } label: {
                                GameDockTile(size: 94, tint: Theme.lilacWash) {
                                    ChromeIcon(name: "book.fill", size: 52).foregroundStyle(Theme.lilacShade)
                                }
                            }
                            .buttonStyle(Squish())
                            .accessibilityLabel("Spellbook")
                            benchAction
                                .accessibilitySortPriority(5)
                        }
                    }
                    .position(x: 185, y: compact ? 292 : 270)
                    Button {
                        cancelInput()
                        showSpellbook = true
                        PotionSound.shared.stopLoops()
                    } label: {
                        HStack(spacing: 4) {
                            ChromeIcon(name: sim.benchDelight != nil ? "checkmark.seal.fill" :
                                       (sim.pinnedBenchRecipe == nil ? "heart.fill" : "pin.fill"), size: 22)
                                .foregroundStyle(sim.benchDelight != nil ? Theme.eucalyptusShade : Theme.pink)
                            PotionRecipeCard(kind: sim.benchRecipe, showBottle: true)
                                .frame(width: 380)
                        }
                        .scaleEffect(0.86)
                        .frame(width: 352, height: 81)
                        .background(alignment: .bottom) {
                            Capsule().fill(Theme.timberShade).frame(width: 288, height: 10).offset(y: 7)
                        }
                    }
                    .buttonStyle(Squish())
                    .position(x: 194, y: compact ? 180 : 156)
                    .accessibilityLabel("Choose a brewing recipe")
                    .accessibilityValue(sim.benchRecipe.spokenRecipe)
                    ingredientDock

                    GameTopBar(
                        gameID: PotionSim.gameID,
                        showStickerBook: true,
                        showCoins: true,
                        onExit: {
                            sim.save()
                            PotionSound.shared.stopLoops()
                            exit()
                        },
                        onStickerBook: {
                            cancelInput()
                            PotionSound.shared.stopLoops()
                            withAnimation(.easeOut(duration: 0.2)) { showStickerBook = true }
                        },
                        trailing: {
                            RoundButton(
                                symbol: sim.moonlit ? "moon.stars.fill" : "sun.max.fill",
                                tint: sim.moonlit ? Theme.lilac : Theme.lemon,
                                size: GameChromeLayout.buttonSize
                            ) {
                                Sound.shared.tap()
                                sim.toggleMoonlit()
                            }
                            .accessibilityLabel("Moonlight")
                            .accessibilityValue(sim.moonlit ? "On" : "Off")
                            .accessibilityHint("Switch between daylight and moonlight")
                        }
                    )

                    StickerToast(game: PotionSim.gameID, target: GameChromeLayout.stickerTarget)
                }
                .coordinateSpace(name: "potionStage")
                .coinPurse(game: PotionSim.gameID)
            }
            .accessibilityHidden(covered)

            creatureRail
                .accessibilityHidden(covered)

            if let bottle = replacement {
                replacementPrompt(bottle).zIndex(12)
            }

            if showSpellbook {
                PotionSpellbookView(pin: { kind in
                    sim.chooseBenchRecipe(kind)
                    showSpellbook = false
                }) {
                    Sound.shared.play(.flip, volume: 0.6)
                    withAnimation(.easeOut(duration: 0.2)) { showSpellbook = false }
                }
                .transition(.identity)
                .zIndex(8)
            }

            if showStickerBook {
                StickerBookView(game: PotionSim.gameID) {
                    withAnimation(.easeOut(duration: 0.2)) { showStickerBook = false }
                }
                .transition(.identity)
                .zIndex(10)
            }
        }
        .ignoresSafeArea()
        .onAppear(perform: start)
        .alert("Could not save the bottle", isPresented: $bottlingFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your brew and bottles are still here. Check free space and try again.")
        }
        .alert("Could not save the wish", isPresented: $sim.servingSaveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your potion is still on the stand. Check free space and try again.")
        }
        .onReceive(NotificationCenter.default.publisher(for: Sound.pauseLoopsNotification)) { _ in
            PotionSound.shared.stopLoops()
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                replacement = nil
                cancelInput()
                sim.save()
                PotionSound.shared.stopLoops()
            }
        }
        .onDisappear {
            cancelInput()
            sim.save()
            PotionSound.shared.stopLoops()
        }
    }

    private func cancelInput() {
        hand.active = false
        hand.grab = .none
        hand.ingredientFinger = nil
        draggedDockKind = nil
        sim.draggedIngredient = nil
        sim.draggedStandBottle = nil
        sim.endStir()
    }

    private func start() {
        guard !started else { return }
        started = true
        _ = PotionSound.shared
        applyLaunchArguments()
        if !sim.demo { sim.reconcilePayouts() }
    }

    private func requestBottle() {
        guard sim.canBottle else { return }
        if sim.stand.count >= PotionGeometry.standCapacity {
            cancelInput()
            PotionSound.shared.stopLoops()
            replacement = sim.stand.first
        } else {
            if sim.bottleCurrentBrew() == nil { bottlingFailed = true }
        }
    }

    private func replacementPrompt(_ bottle: PotionBottle) -> some View {
        ZStack {
            Color.black.opacity(0.32).ignoresSafeArea().onTapGesture { replacement = nil }
            HStack(spacing: 22) {
                RoundButton(symbol: "xmark", tint: Theme.eucalyptus, size: 76) {
                    replacement = nil
                }
                .accessibilityLabel("Keep the bottle and the brew")
                .accessibilitySortPriority(3)
                Canvas { g, size in
                    PotionBottlePainter.draw(g, bottle: bottle,
                        center: CGPoint(x: size.width / 2, y: size.height / 2),
                        angle: 0, scale: 0.65, time: 0)
                }.frame(width: 98, height: 126)
                RoundButton(symbol: "arrow.triangle.2.circlepath", tint: Theme.pink, size: 76) {
                    guard replacement?.id == bottle.id, sim.stand.first?.id == bottle.id, sim.canBottle else { return }
                    replacement = nil
                    if sim.bottleCurrentBrew(replacingOldest: bottle.id) == nil { bottlingFailed = true }
                }
                .accessibilityLabel("Replace the oldest bottle with the new brew")
                .accessibilityValue(bottle.potion?.rawValue.capitalized ?? "Custom potion")
            }
            .padding(22)
            .background(Theme.cream, in: RoundedRectangle(cornerRadius: 28))
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape) { replacement = nil }
        }
    }

    private func playSounds() {
        let snd = PotionSound.shared
        for c in sim.cues {
            snd.play(c, volume: c == .glug ? 0.62 : 0.84)
        }
        sim.cues.removeAll(keepingCapacity: true)

        for note in sim.harpNotes {
            Sound.shared.play(note, volume: 0.52)
        }
        sim.harpNotes.removeAll(keepingCapacity: true)

        snd.setLoop(.fire, volume: sim.burner == .off ? 0 : (sim.burner == .boil ? 0.34 : 0.16))
        snd.setLoop(.boil, volume: sim.burner == .boil ? Float(sim.boiling) * 0.65 : 0)
        snd.setLoop(.stir, volume: Float(min(1, sim.stirSpeed / 580)) * 0.62)
    }

    // Native button equivalents for objects drawn on the otherwise opaque Canvas.
    private var stageActions: some View {
        ZStack {
            Button("Burner") { sim.cycleBurner() }
                .accessibilityValue(String(describing: sim.burner))
                .accessibilityHint("Change heat to " + String(describing: sim.burner.next))
                .accessibilityIdentifier("potionlab.burner")
                .position(PotionGeometry.dialCenter)
            Button(sim.draining ? "Stop draining" : "Drain the cauldron") { sim.toggleDrain() }
                .accessibilityHint(sim.draining ? "Keep the remaining brew" : "Empties this brew, but keeps bottled potions")
                .accessibilityIdentifier("potionlab.drain")
                .position(PotionGeometry.valveCenter)
            Button(sim.creature.rawValue.capitalized) { sim.tapCreature() }
                .accessibilityValue("Wants " + sim.creatureWish.rawValue)
                .accessibilityHint(!sim.stand.isEmpty ? "Offer the newest bottle" : (sim.canBottle ? "Taste the brew" : "Play together"))
                .position(PotionGeometry.cushionCenter)
            ForEach(Array(sim.stand.enumerated()), id: \.offset) { index, bottle in
                let name = bottle.potion?.rawValue.capitalized ?? "Custom"
                Button("Offer " + name + " potion") {
                    _ = sim.tasteFromStand(slot: index, expectedID: bottle.id)
                }
                .accessibilityValue("Bottle \(index + 1) of \(sim.stand.count)")
                .accessibilityHint(bottle.potion == sim.creatureWish ? "Fulfills the wish and uses this bottle" : "Taste without using up the bottle")
                .accessibilityIdentifier("potionlab.bottle.\(bottle.id)")
                .position(PotionGeometry.standSlots[index])
            }
        }
        .frame(width: PotionGeometry.stageWidth, height: PotionGeometry.stageHeight)
        .accessibilityElement(children: .contain)
    }

    private var benchAction: some View {
        TimelineView(.periodic(from: .now, by: 0.16)) { _ in
            let step = sim.benchStep
            let (symbol, label) = benchMark(step)
            if case .waiting = step {
                VStack(spacing: 2) {
                    ChromeIcon(name: "eyes", size: 32).foregroundStyle(Theme.ink)
                    ChromeIcon(name: "cup.and.saucer.fill", size: 22).foregroundStyle(Theme.lilacShade)
                }
                .frame(width: 108, height: 94)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 20))
                .accessibilityLabel("The creature is watching the brew")
            } else {
                RoomPictureShelf(label: label, width: 108, height: 94, isNext: true, action: {
                    Sound.shared.tap()
                    if step == .bottle && sim.benchStep == step {
                        requestBottle()
                    } else {
                        sim.performBenchStep(step)
                    }
                }) {
                    if case .add(let ingredient) = step {
                        IngredientIconView(kind: ingredient).frame(width: 64, height: 61)
                    } else {
                        ChromeIcon(name: symbol, size: 48).foregroundStyle(Theme.ink)
                    }
                }
                .accessibilityIdentifier("potionlab.benchAction")
            }
        }
    }

    private func benchMark(_ step: PotionSim.BenchStep) -> (String, String) {
        switch step {
        case .next: return ("arrow.right", "Next brew")
        case .add(let ingredient): return ("", "Add " + ingredient.accessibilityName)
        case .heat: return ("flame.fill", "Bring the brew to a boil")
        case .moon: return ("moon.stars.fill", "Turn on moonlight")
        case .stir: return ("arrow.clockwise", "Stir the potion")
        case .bottle: return ("drop.fill", "Bottle this brew")
        case .serve: return ("bell.fill", "Offer the bottle to the creature")
        case .waiting: return ("hourglass", "")
        }
    }

    private var creatureRail: some View {
        StationRail { side in
            ForEach(LabCreature.allCases) { kind in
                let selected = sim.creature == kind
                StationTile(side: side, selected: selected, label: kind.rawValue.capitalized, action: {
                    Sound.shared.tap()
                    sim.selectCreature(kind)
                }) {
                    ZStack {
                        if let flat = PotionLabFlat.shared {
                            Circle().fill(selected ? Theme.skyWash : Theme.lilacWash)
                            Canvas { g, size in
                                // Rounded-up radial extents about (0, -330), including ears
                                // and feet. Reserve 4pt for the ring and a paper margin.
                                let radius: CGFloat
                                switch kind {
                                case .unicorn: radius = 340
                                case .dragon: radius = 380
                                case .kitty: radius = 395
                                case .frog: radius = 424
                                }
                                let scale = (min(size.width, size.height) / 2 - 4) / radius
                                let feet = CGPoint(x: size.width/2, y: size.height/2 + 330*scale)
                                flat.creature(g, kind: kind, at: feet, scale: scale, pose: .still)
                            }
                        } else {
                            Circle().fill(kind.badgeTint.opacity(0.92))
                            PetThumb(pet: kind.petLook, box: CGRect(x: 86, y: 58, width: 428, height: 420), preferredAtlas: .potionLab)
                                .padding(4)
                        }
                    }
                }
                .accessibilityIdentifier("potionlab.creature." + kind.rawValue)
            }
        }
    }

    private var waterReset: some View {
        Button {
            Sound.shared.tap()
            sim.resetCreatureEffects()
        } label: {
            ZStack {
                if let flat = PotionLabFlat.shared {
                    Circle().fill(Color(hex: sim.hasActiveEffect ? 0xDCF2EC : 0xFDF8EE))
                    Canvas { g, _ in flat.draw("tools/waterBucket", g, CGRect(x: 7, y: 5, width: 40, height: 44)) }
                } else {
                    Circle().fill(sim.hasActiveEffect ? Color(hex: 0x76DCFF) : Color.white.opacity(0.92))
                    ChromeIcon(name: "drop.fill", size: 25)
                        .foregroundStyle(sim.hasActiveEffect ? .white : Color(hex: 0x56BFE8))
                }
            }
            .frame(width: 54, height: 54)
            .overlay(Circle().stroke(.white, lineWidth: 4))
            .shadow(color: Theme.ink.opacity(0.2), radius: 5, y: 3)
            .scaleEffect(!reduceMotion && sim.hasActiveEffect ? 1.08 : 1.0)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Rinse the creature back to normal")
        .accessibilityHint("Keeps your bottles and recipes")
        .position(PotionGeometry.waterResetCenter)
    }

    // MARK: Bottle-Fill Sparkle Button

    @ViewBuilder
    private var bottleFillButton: some View {
        if sim.canBottle {
            Button {
                Sound.shared.tap()
                requestBottle()
            } label: {
                ZStack {
                    Circle().fill(Theme.cream)
                    Canvas { ctx, size in
                        let (mc, _) = sim.meanColor()
                        let col = sim.rare?.color ?? mc
                        let preview = PotionBottle(
                            id: 0,
                            r: col.r,
                            g: col.g,
                            b: col.b,
                            fill: 0.85,
                            shape: (sim.rare?.shape ?? .round).rawValue,
                            kind: sim.rare?.rawValue,
                            magic: [:],
                            glow: 0.35,
                            sparkle: 0.7
                        )
                        PotionBottlePainter.draw(
                            ctx,
                            bottle: preview,
                            center: CGPoint(x: size.width / 2, y: size.height / 2 + 4),
                            angle: 0,
                            scale: 0.36,
                            time: 0.5
                        )
                        StorybookArt.sparkle(ctx, at: CGPoint(x: size.width - 14, y: 15), radius: 8, color: Theme.lemon)
                    }
                }
                .frame(width: compact ? 104 : 66, height: compact ? 104 : 66)
                .overlay(Circle().stroke(Theme.pink, lineWidth: 4.5))
                .shadow(color: Theme.ink.opacity(0.24), radius: 7, y: 4)
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Bottle Potion")
            .accessibilityValue(sim.rare?.rawValue.capitalized ?? "Custom potion")
            .accessibilityHint(sim.stand.count >= PotionGeometry.standCapacity ? "Stand full. Review the oldest bottle before replacing." : "Move this brew to the stand")
            .position(PotionGeometry.bottleFillCenter)
            .transition(.identity)
        } else if !sim.ingredients.isEmpty && !sim.draining {
            RoundButton(symbol: "arrow.triangle.2.circlepath", tint: Theme.lilac, size: compact ? 104 : 66) {
                sim.stir(by: 1)
                sim.save()
            }
            .accessibilityLabel("Stir potion")
            .position(PotionGeometry.bottleFillCenter)
        }
    }

    // MARK: Unified Bottom Ingredient Dock

    private var ingredientDock: some View {
        GameTrayCard(cornerRadius: 32, paddingH: 18, paddingV: 10) {
            HStack(spacing: compact ? 6 : 12) {
                ForEach(PIngredient.allCases) { kind in
                    let count = sim.ingredients[kind] ?? 0
                    let isDragging = draggedDockKind == kind
                    GameDockTile(
                        size: compact ? 104 : 82,
                        selected: count > 0 || isDragging,
                        tint: PotionLabFlat.isAvailable ? Color(hex: 0xE3E8F8) : kind.tileTint,
                        cornerRadius: 24
                    ) {
                        ZStack(alignment: .bottom) {
                            IngredientIconView(kind: kind)
                                .padding(10)
                            if count > 0 {
                                HStack(spacing: 4) {
                                    ForEach(0..<min(3, count), id: \.self) { _ in
                                        Circle()
                                            .fill(Theme.pink)
                                            .frame(width: 7, height: 7)
                                            .overlay(Circle().stroke(.white, lineWidth: 1.5))
                                    }
                                }
                                .padding(.bottom, 5)
                            }
                        }
                    }
                    .scaleEffect(isDragging ? 0.96 : 1)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .named("potionStage"))
                            .onChanged { value in
                                let moved = hypot(value.translation.width, value.translation.height)
                                if moved > 10 && (value.location.y < PotionGeometry.dockY - 12 || draggedDockKind == kind) {
                                    draggedDockKind = kind
                                    let lifted = FingerLift.point(value.location, lift: 74, bottom: PotionGeometry.stageHeight, width: PotionGeometry.stageWidth)
                                    hand.ingredientFinger = value.location
                                    sim.draggedIngredient = (kind, lifted)
                                }
                            }
                            .onEnded { value in
                                let moved = hypot(value.translation.width, value.translation.height)
                                let lifted = FingerLift.point(value.location, lift: 74, bottom: PotionGeometry.stageHeight, width: PotionGeometry.stageWidth)
                                let origin = draggedDockKind == kind ? lifted : PotionGeometry.dockSlotCenter(kind.dockIndex, pitch: dockPitch)
                                draggedDockKind = nil
                                hand.ingredientFinger = nil
                                sim.draggedIngredient = nil

                                // A short, hesitant tap and a deliberate lift each give one scoop.
                                // A lateral swipe along the tray remains a harmless cancellation.
                                if moved <= 24 || value.location.y < PotionGeometry.dockY - 34 {
                                    Sound.shared.tap()
                                    sim.addIngredient(kind, from: origin)
                                }
                            }
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Add " + kind.accessibilityName)
                    .accessibilityValue("\(count) scoops in the cauldron")
                    .accessibilityIdentifier("potionlab.scoop." + kind.rawValue)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction {
                        Sound.shared.tap()
                        sim.addIngredient(kind, from: PotionGeometry.dockSlotCenter(kind.dockIndex, pitch: dockPitch))
                    }
                }
            }
        }
        .position(x: PotionGeometry.stageWidth / 2, y: PotionGeometry.dockY)
    }

    // MARK: Interactive Stage Gesture (Direct Stir, Dial, Valve, Tasting Stand, Creature)

    private var stageGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("potionStage"))
            .onChanged { value in
                let p = value.location
                if !hand.active {
                    hand.active = true
                    hand.start = p
                    hand.grab = hitTestStage(p)
                    switch hand.grab {
                    case .stir:
                        sim.beginStir(at: p)
                    case .dial, .valve, .creature:
                        Sound.shared.tap()
                    case .standBottle:
                        Sound.shared.tap()
                    case .none:
                        break
                    }
                    return
                }
                let moved = hypot(p.x - hand.start.x, p.y - hand.start.y)
                switch hand.grab {
                case .stir:
                    sim.moveStir(to: p)
                case .standBottle(let idx):
                    if moved > 10 {
                        let lifted = FingerLift.point(p, lift: 68, bottom: PotionGeometry.stageHeight, width: PotionGeometry.stageWidth)
                        let tilt: CGFloat = lifted.x < 390 ? -1.35 : 0
                        sim.draggedStandBottle = (idx, lifted, tilt)
                    }
                default:
                    break
                }
            }
            .onEnded { value in
                guard hand.active else { return }
                let p = value.location
                let moved = hypot(p.x - hand.start.x, p.y - hand.start.y)
                switch hand.grab {
                case .stir:
                    sim.endStir()
                    if !sim.ingredients.isEmpty { sim.save() }
                case .dial:
                    if moved <= 32 || PotionGeometry.dialHit(p) { sim.cycleBurner() }
                case .valve:
                    // Sliding off the valve must not discard a brew.
                    if moved <= 24 || PotionGeometry.valveHit(p) { sim.toggleDrain() }
                case .creature:
                    if moved < 24 {
                        sim.tapCreature()
                    }
                case .standBottle(let idx):
                    let dropPos = FingerLift.point(p, lift: 68, bottom: PotionGeometry.stageHeight, width: PotionGeometry.stageWidth)
                    sim.draggedStandBottle = nil
                    if moved <= 24 {
                        sim.serveBottle(at: idx)
                    } else if PotionGeometry.creatureDropZone.insetBy(dx: -48, dy: -38).contains(dropPos) || PotionGeometry.creatureDropZone.contains(p) {
                        sim.serveBottle(at: idx, from: dropPos)
                    } else if let b = sim.stand[safe: idx] {
                        let home = PotionGeometry.standSlots[min(idx, PotionGeometry.standSlots.count - 1)]
                        sim.flyers.append(PFlyer(from: dropPos, to: home, bottle: b, standIndex: idx, spin: 0))
                    }
                case .none:
                    break
                }
                hand.active = false
                hand.grab = .none
            }
    }

    private func hitTestStage(_ p: CGPoint) -> StageTouch {
        if PotionGeometry.dialHit(p) { return .dial }
        if PotionGeometry.valveHit(p) { return .valve }
        if let idx = PotionGeometry.standSlotHit(p), sim.stand.indices.contains(idx), !sim.hiddenStandIndices.contains(idx) {
            return .standBottle(idx)
        }
        if PotionGeometry.insideCauldronTouch(p) { return .stir }
        if PotionGeometry.creatureDropZone.contains(p) { return .creature }
        return .none
    }

    // MARK: Screenshot Demo Hook

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-potionDemo") else { return }
        let mode = i + 1 < args.count ? args[i + 1] : "mix"
        StickerBook.shared.demo = true
        Coins.shared.demo = true
        sim.showcase(mode)
        if mode == "spellbook" || mode == "hint" {
            showSpellbook = true
        }
    }
}

private extension PIngredient {
    var accessibilityName: String {
        switch self {
        case .fairyRose: return "Fairy Rose"
        case .mermaidWave: return "Mermaid Wave"
        case .starGlitter: return "Star Glitter"
        case .rainbowMane: return "Rainbow Mane"
        case .frostFlake: return "Frost Flake"
        case .bubbleBerry: return "Bubble Berry"
        case .dragonChili: return "Dragon Chili"
        case .sleepyLavender: return "Sleepy Lavender"
        }
    }
}

private extension PotionKind {
    var spokenRecipe: String {
        var steps = recipe.ingredients.map(\.accessibilityName)
        if recipe.requiresBoil { steps.append("boil") }
        if recipe.requiresMoonlit { steps.append("moonlight") }
        return rawValue.capitalized + ": " + steps.joined(separator: ", ")
    }
}

// MARK: - Spoiler-Free Picture Spellbook Overlay (Zero English Prose)

struct PotionSpellbookView: View {
    let pin: (PotionKind) -> Void
    let close: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: close)

            DesignCanvas {
                GameTrayCard(cornerRadius: 40, paddingH: 26, paddingV: 24) {
                    VStack(spacing: 14) {
                        // Purely pictorial star progress bar (10 stars, filled for discovered potions).
                        HStack(spacing: 8) {
                            ForEach(PotionKind.allCases) { kind in
                                let found = StickerBook.shared.has(game: PotionSim.gameID, id: kind.rawValue)
                                ChromeIcon(name: found ? "star.fill" : "star", size: 22)
                                    .foregroundStyle(found ? Theme.lemon : Theme.ink.opacity(0.2))
                                    .shadow(color: found ? Theme.ink.opacity(0.22) : .clear, radius: 1, y: 1)
                            }
                        }
                        .accessibilityHidden(true)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(PotionKind.allCases) { kind in
                                Button { pin(kind) } label: { PotionRecipeCard(kind: kind) }
                                    .buttonStyle(Squish())
                                    .accessibilityLabel(kind.spokenRecipe)
                                    .accessibilityValue(StickerBook.shared.has(game: PotionSim.gameID, id: kind.rawValue) ? "Discovered" : "Not discovered")
                                    .accessibilityHint("Pin this recipe on the bench")
                            }
                        }
                    }
                    .frame(width: 840)
                }
                .overlay(alignment: .topTrailing) {
                    Button(action: close) {
                        ChromeIcon(name: "xmark", size: 26)
                            .foregroundStyle(Theme.ink)
                            .frame(width: 62, height: 62)
                            .background(Circle().fill(Theme.pink))
                            .overlay(Circle().stroke(.white, lineWidth: 5))
                            .shadow(color: Theme.ink.opacity(0.25), radius: 5, y: 3)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Close")
                    .offset(x: 18, y: -18)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { close() }
    }
}

private struct PotionRecipeCard: View {
    let kind: PotionKind
    var showBottle = false

    var body: some View {
        let found = StickerBook.shared.has(game: PotionSim.gameID, id: kind.rawValue)
        let recipe = kind.recipe

        HStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(Array(recipe.ingredients.enumerated()), id: \.offset) { idx, ing in
                    if idx > 0 {
                        ChromeIcon(name: "plus", size: 13)
                            .foregroundStyle(Theme.ink.opacity(0.45))
                    }
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(PotionLabFlat.isAvailable ? Color(hex: 0xE3E8F8) : ing.tileTint)
                        IngredientIconView(kind: ing)
                            .padding(4)
                    }
                    .frame(width: 44, height: 44)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.blush, lineWidth: 2))
                }

                if recipe.requiresBoil {
                    ChromeIcon(name: "plus", size: 13)
                        .foregroundStyle(Theme.ink.opacity(0.45))
                    // Two bold flames visually match the 2-tap Boil setting on the burner dial.
                    ZStack {
                        Capsule().fill(Color(hex: PotionLabFlat.isAvailable ? 0xFCE8D2 : 0xFFE3CA))
                        HStack(spacing: -2) {
                            ChromeIcon(name: "flame.fill", size: 22)
                                .foregroundStyle(Color(hex: PotionLabFlat.isAvailable ? 0xF2A45A : 0xFF6B3D))
                            ChromeIcon(name: "flame.fill", size: 25)
                                .foregroundStyle(Color(hex: PotionLabFlat.isAvailable ? 0xD6833A : 0xFF5228))
                        }
                    }
                    .frame(width: 58, height: 42)
                    .overlay(Capsule().stroke(Color(hex: PotionLabFlat.isAvailable ? 0xD6833A : 0xFF8C52), lineWidth: 2.5))
                }

                if recipe.requiresMoonlit {
                    ChromeIcon(name: "plus", size: 13)
                        .foregroundStyle(Theme.ink.opacity(0.45))
                    ZStack {
                        Circle().fill(Color(hex: PotionLabFlat.isAvailable ? 0x2E4057 : 0x2F245C))
                        ChromeIcon(name: "moon.stars.fill", size: 20)
                            .foregroundStyle(Theme.lemon)
                    }
                    .frame(width: 42, height: 42)
                    .overlay(Circle().stroke(Theme.lilac, lineWidth: 2))
                }
            }

            Spacer(minLength: 4)

            ChromeIcon(name: "arrow.right", size: 16)
                .foregroundStyle(Theme.ink.opacity(0.42))

            // Spoiler-free: unfound shows a uniform lavender mystery silhouette; found shows the gleaming bottle!
            Group {
                let t: CGFloat = 0
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2 + 4)
                    if found || showBottle {
                        let bottle = PotionBottle(
                            id: 9,
                            r: kind.color.r,
                            g: kind.color.g,
                            b: kind.color.b,
                            fill: 0.86,
                            shape: kind.shape.rawValue,
                            kind: kind.rawValue,
                            magic: [:],
                            glow: Double(kind.glow),
                            sparkle: Double(kind.sparkle)
                        )
                        PotionBottlePainter.draw(ctx, bottle: bottle, center: center, angle: sin(t * 1.4) * 0.05, scale: 0.52, time: t)
                    } else {
                        PotionBottlePainter.mysterySilhouette(ctx, shape: kind.shape, center: center, scale: 0.52, time: t)
                    }
                }
            }
            .frame(width: 72, height: 82)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(height: 94)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(found ? Color.white : Color.white.opacity(0.68))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(found ? Theme.lemon : Theme.blush, lineWidth: found ? 3.5 : 2.5)
        )
    }
}
