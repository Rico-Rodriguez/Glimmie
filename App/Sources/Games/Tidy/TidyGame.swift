import AVFoundation
import SwiftUI
import UIKit

// MARK: - Tidy Up (a game in the drawer)
//
// A cozy put-things-away game. Each level is a piece of furniture (a fridge, a bookshelf, a cutlery drawer,
// a closet, toy cubbies, a sock drawer, a backpack, a pencil case, a pantry, a fruit crate...) and a moving
// box that tosses its things onto the floor. She drags each thing to the spot it fits: soft ghost shapes
// show where, colored ghosts mean "this color goes here", and stacks fill from the bottom. Things fall,
// bounce, roll and rest on each other (TidyWorld.swift), swing as she carries them, get pulled into a
// slot when close, and land with a squash, a click that matches what they're made of and a sparkle.
// 24 levels, all open. Calm music loops while she plays (button to turn it off). No words, no voice.
//
// Sounds and music: tools/tidy/sounds.py -> App/Resources/Games/Tidy/*.wav, calm.m4a.

enum TidyGame {
    static let id = "tidy"
    static let entry = GameEntry(
        id: id,
        title: "Tidy Up",
        tint: Color(hex: 0xC9A47A),
        icon: { AnyView(TidyTileIcon()) },
        play: { exit in AnyView(TidyGameView(exit: exit)) },
        stickers: TidyFind.stickers
    )
}

// MARK: - Saves

final class TidyStore: ObservableObject {
    struct Save: Codable {
        var done: [String]
        var music: Bool
        var placements: [String: [Int: Int]]? = nil
        var shuffledRoom: Int? = nil
        var shuffledSeed: UInt64? = nil
    }

    @Published var done: Set<String> = []
    @Published var music = true
    var placements: [String: [Int: Int]] = [:]
    var shuffledRoom: Int?
    var shuffledSeed: UInt64?

    init() {
        if let s = GameStorage.load(Save.self, game: TidyGame.id, file: "progress.json") {
            done = Set(s.done)
            music = s.music
            placements = s.placements ?? [:]
            shuffledRoom = s.shuffledRoom
            shuffledSeed = s.shuffledSeed
        }
    }

    func save() {
        GameStorage.save(Save(done: done.sorted(), music: music, placements: placements, shuffledRoom: shuffledRoom, shuffledSeed: shuffledSeed), game: TidyGame.id, file: "progress.json")
    }
}

// MARK: - Sounds

enum TidySFX: String, CaseIterable {
    case pickup, boop, pop, whoosh, chime, clink, tink, tok, thud, click, pat, plunk
}

/// Tidy Up's own effects and music, from App/Resources/Games/Tidy. Effects can be pitched (`rate`)
/// so a run of things put away climbs up a little scale.
final class TidySound {
    static let shared = TidySound()
    private let queue = DispatchQueue(label: "glimmie.tidy.sound", qos: .userInitiated)
    private var players: [TidySFX: [AVAudioPlayer]] = [:]
    private var music: AVAudioPlayer?
    private var light: UIImpactFeedbackGenerator?
    private var soft: UIImpactFeedbackGenerator?
    private var rigid: UIImpactFeedbackGenerator?
    private var note: UINotificationFeedbackGenerator?

    private init() {
        _ = Sound.shared // sets up the audio session
    }

    static func url(for s: TidySFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "Tidy") ?? GameFiles.url(s.rawValue, "wav", game: "Tidy")
    }

    func play(_ s: TidySFX, volume: Float = 1, rate: Float = 1) {
        queue.async {
            guard !Sound.isMuted else { return }
            let pool: [AVAudioPlayer]
            if let existing = self.players[s] {
                pool = existing
            } else if let url = Self.url(for: s) {
                let created: [AVAudioPlayer] = (0..<4).compactMap { _ in
                    let p = try? AVAudioPlayer(contentsOf: url)
                    p?.enableRate = true
                    p?.prepareToPlay()
                    return p
                }
                self.players[s] = created
                pool = created
            } else {
                self.players[s] = []
                return
            }
            guard !pool.isEmpty else { return }
            let p = pool.first(where: { !$0.isPlaying }) ?? pool[0]
            p.volume = volume
            p.rate = max(0.5, min(2, rate))
            p.currentTime = 0
            p.play()
        }
    }

    /// The sound of a thing landing, by what it's made of.
    func place(_ m: TidyMaterial, volume: Float = 0.85, rate: Float = 1) {
        let s: TidySFX
        switch m {
        case .ceramic, .glass: s = .clink
        case .metal: s = .tink
        case .wood: s = .tok
        case .plush: s = .thud
        case .plastic: s = .click
        case .paper: s = .pat
        case .food: s = .plunk
        }
        play(s, volume: volume, rate: rate)
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let fire = {
            switch style {
            case .soft:
                let g = self.soft ?? UIImpactFeedbackGenerator(style: .soft)
                if self.soft == nil { self.soft = g }
                g.impactOccurred()
                g.prepare()
            case .rigid:
                let g = self.rigid ?? UIImpactFeedbackGenerator(style: .rigid)
                if self.rigid == nil { self.rigid = g }
                g.impactOccurred(intensity: 0.8)
                g.prepare()
            default:
                let g = self.light ?? UIImpactFeedbackGenerator(style: .light)
                if self.light == nil { self.light = g }
                g.impactOccurred()
                g.prepare()
            }
        }
        if Thread.isMainThread { fire() } else { DispatchQueue.main.async(execute: fire) }
    }

    func success() {
        let fire = {
            let g = self.note ?? UINotificationFeedbackGenerator()
            if self.note == nil { self.note = g }
            g.notificationOccurred(.success)
            g.prepare()
        }
        if Thread.isMainThread { fire() } else { DispatchQueue.main.async(execute: fire) }
    }

    func startMusic() {
        queue.async {
            guard !Sound.isMuted else { return }
            if self.music == nil,
               let url = GameFiles.url("calm", "caf", game: "Tidy") ?? GameFiles.url("calm", "m4a", game: "Tidy") {
                self.music = try? AVAudioPlayer(contentsOf: url)
                self.music?.numberOfLoops = -1
                self.music?.prepareToPlay()
            }
            guard let m = self.music else { return }
            if !m.isPlaying {
                m.volume = 0
                m.play()
            }
            m.setVolume(0.42, fadeDuration: 1.5)
        }
    }

    func stopMusic() {
        queue.async {
            guard let m = self.music, m.isPlaying else { return }
            m.setVolume(0, fadeDuration: 0.6)
            self.queue.asyncAfter(deadline: .now() + 0.65) { [weak m] in
                if let m = m, m.volume < 0.05 { m.pause() }
            }
        }
    }
}

// MARK: - Full-bleed room wallpaper backdrop

private struct TidyRoomBackdrop: View {
    let scene: TidyScene

    var body: some View {
        Canvas { ctx, size in
            let map = GameStageMap(size: size)
            var g = ctx
            g.scaleBy(x: map.scale, y: map.scale)
            let logical = CGSize(width: size.width / map.scale, height: size.height / map.scale)
            let floorY = (map.origin.y / map.scale) + (GameChromeLayout.height - 62)
            TidySceneArt.room(scene, g, size: logical, floorY: floorY)
        }
    }
}

// MARK: - Root

enum TidyPickerMode: Int, CaseIterable {
    case unpacking = 0
    case classic = 1
}

private enum TidySession: Equatable {
    case unpacking(room: UnpackingRoomID)
    case standard(index: Int, round: Int)
    case shuffled(roomIndex: Int, seed: UInt64)

    var viewID: String {
        switch self {
        case .unpacking(let room): return "unpack-\(room.rawValue)"
        case .standard(let index, let round): return "std-\(index)-\(round)"
        case .shuffled(let roomIndex, let seed): return "shuf-\(roomIndex)-\(seed)"
        }
    }
}

struct TidyGameView: View {
    @Environment(\.scenePhase) private var scenePhase
    let exit: () -> Void
    @StateObject private var store = TidyStore()
    @StateObject private var unpackingStore = UnpackingStore()
    @State private var pickerMode: TidyPickerMode = .unpacking
    @State private var session: TidySession?
    @State private var shuffleCounter: UInt64 = 1

    var body: some View {
        ZStack {
            if let active = session {
                switch active {
                case .unpacking(let roomID):
                    UnpackingPlayView(
                        roomID: roomID,
                        tidyStore: store,
                        unpackingStore: unpackingStore,
                        nextRoom: { openUnpacking(roomID.next) },
                        levels: {
                            pickerMode = .unpacking
                            withAnimation(.easeInOut(duration: 0.35)) { session = nil }
                        },
                        exit: exit
                    )
                    .id(active.viewID)
                    .transition(.opacity)
                case .standard(let index, let round):
                    TidyPlayView(
                        level: TidyLevels.all[index],
                        roomIndex: index,
                        allowDemoPrefill: round == 0,
                        store: store,
                        next: { advanceClassic(from: active) },
                        levels: {
                            pickerMode = .classic
                            withAnimation(.easeInOut(duration: 0.35)) { session = nil }
                        },
                        replay: { replayClassic(active) },
                        shuffle: { startShuffle(roomIndex: index) },
                        exit: exit
                    )
                    .id(active.viewID)
                    .transition(.opacity)
                case .shuffled(let roomIndex, let seed):
                    TidyPlayView(
                        level: TidyLevels.shuffled(roomIndex: roomIndex, seed: seed),
                        roomIndex: roomIndex,
                        allowDemoPrefill: false,
                        store: store,
                        next: { advanceClassic(from: active) },
                        levels: {
                            pickerMode = .classic
                            withAnimation(.easeInOut(duration: 0.35)) { session = nil }
                        },
                        replay: { replayClassic(active) },
                        shuffle: { startShuffle(roomIndex: roomIndex) },
                        exit: exit
                    )
                    .id(active.viewID)
                    .transition(.opacity)
                }
            } else {
                TidyLevelPicker(
                    store: store,
                    unpackingStore: unpackingStore,
                    mode: $pickerMode,
                    exit: exit,
                    openClassic: { go(to: $0) },
                    openUnpacking: { openUnpacking($0) },
                    openShuffle: { startRandomClearedShuffle() }
                )
                .transition(.opacity)
            }
        }
        .defersSystemGestures(on: .bottom)
        .onAppear {
            applyLaunchArguments()
            if store.music { TidySound.shared.startMusic() }
        }
        .onReceive(NotificationCenter.default.publisher(for: Sound.pauseLoopsNotification)) { _ in
            TidySound.shared.stopMusic()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                if store.music { TidySound.shared.startMusic() }
            } else {
                store.save()
                unpackingStore.saveSync()
                TidySound.shared.stopMusic()
            }
        }
        .onDisappear {
            store.save()
            unpackingStore.saveSync()
            TidySound.shared.stopMusic()
        }
    }

    private func openUnpacking(_ room: UnpackingRoomID) {
        TidySound.shared.play(.whoosh, volume: 0.5)
        withAnimation(.easeInOut(duration: 0.35)) { session = .unpacking(room: room) }
    }

    private func go(to i: Int) {
        TidySound.shared.play(.whoosh, volume: 0.5)
        withAnimation(.easeInOut(duration: 0.35)) { session = .standard(index: i, round: 0) }
    }

    private func nextSeed() -> UInt64 {
        shuffleCounter &+= 1
        return UInt64.random(in: 1...UInt64.max) ^ (shuffleCounter &* 0x9E37_79B9_7F4A_7C15)
    }

    private func startShuffle(roomIndex: Int) {
        TidySound.shared.play(.whoosh, volume: 0.5)
        let seed = nextSeed()
        store.shuffledRoom = roomIndex
        store.shuffledSeed = seed
        store.save()
        withAnimation(.easeInOut(duration: 0.35)) {
            session = .shuffled(roomIndex: roomIndex, seed: seed)
        }
    }

    private func startRandomClearedShuffle() {
        if let room = store.shuffledRoom, let seed = store.shuffledSeed, TidyLevels.all.indices.contains(room) {
            session = .shuffled(roomIndex: room, seed: seed)
            return
        }
        let cleared = TidyLevels.all.indices.filter { store.done.contains(TidyLevels.all[$0].id) }
        let pick = cleared.randomElement() ?? Int.random(in: 0..<TidyLevels.all.count)
        startShuffle(roomIndex: pick)
    }

    private func replayClassic(_ active: TidySession) {
        switch active {
        case .standard(let index, let round):
            session = .standard(index: index, round: round + 1)
        case .shuffled(let roomIndex, _):
            startShuffle(roomIndex: roomIndex)
        case .unpacking:
            break
        }
    }

    private func advanceClassic(from active: TidySession) {
        switch active {
        case .standard(let index, _):
            if index + 1 < TidyLevels.all.count {
                go(to: index + 1)
            } else {
                // Past level 24: seamlessly enter endless bonus clutter shuffles!
                startShuffle(roomIndex: 0)
            }
        case .shuffled(let roomIndex, _):
            startShuffle(roomIndex: (roomIndex + 1) % TidyLevels.all.count)
        case .unpacking(let room):
            openUnpacking(room.next)
        }
    }

    /// Simulator screenshot hooks: -tidyLevel <n>, -unpackingRoom <roomID>, -tidyDemoDone.
    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-unpackingRoom"), i + 1 < args.count,
           let room = UnpackingRoomID(rawValue: args[i + 1]) {
            session = .unpacking(room: room)
            return
        }
        if let i = args.firstIndex(of: "-tidyLevel"), i + 1 < args.count, let n = Int(args[i + 1]), TidyLevels.all.indices.contains(n) {
            pickerMode = .classic
            session = .standard(index: n, round: 0)
        }
        if args.contains("-tidyDemoDone") {
            for l in TidyLevels.all.prefix(9) { store.done.insert(l.id) }
        }
    }
}

// MARK: - Level picker (two pictorial tabs: Rooms 1-12 & Rooms 13-24 + star bar)

private enum TidyPickerPage: Int, CaseIterable {
    case cozy = 0
    case sparkle = 1

    var range: Range<Int> {
        switch self {
        case .cozy: return 0..<12
        case .sparkle: return 12..<24
        }
    }

    var symbol: String {
        switch self {
        case .cozy: return "house.fill"
        case .sparkle: return "sparkles"
        }
    }
}

struct TidyLevelPicker: View {
    @ObservedObject var store: TidyStore
    @ObservedObject var unpackingStore: UnpackingStore
    @Binding var mode: TidyPickerMode
    let exit: () -> Void
    let openClassic: (Int) -> Void
    let openUnpacking: (UnpackingRoomID) -> Void
    let openShuffle: () -> Void

    @State private var page: TidyPickerPage = .cozy
    @State private var showBook = false
    @State private var shuffleBob = false

    private var nextUpClassic: Int? {
        page.range.first { !store.done.contains(TidyLevels.all[$0].id) }
    }
    private var nextUpUnpacking: UnpackingRoomID {
        UnpackingRoomID.allCases.first { !unpackingStore.isCompleted($0) } ?? .bedroom
    }
    private var allClassicCleared: Bool { TidyLevels.all.allSatisfy { store.done.contains($0.id) } }

    var body: some View {
        ZStack {
            GameStage(background: {
                if mode == .unpacking {
                    UnpackingRoomBackdrop(roomID: .bedroom)
                } else {
                    TidyRoomBackdrop(scene: .bookshelf)
                }
            }) {
                ZStack {
                    if mode == .unpacking {
                        unpackingGrid
                            .transition(.opacity)
                    } else {
                        classicGrid
                            .transition(.opacity)
                    }

                    GameTopBar(
                        gameID: TidyGame.id,
                        showStickerBook: true,
                        showCoins: true,
                        onExit: exit,
                        onStickerBook: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                showBook = true
                            }
                        },
                        center: {
                            modeSwitcherBar
                        },
                        trailing: {
                            HStack(spacing: 12) {
                                if mode == .classic && !store.done.isEmpty {
                                    RoundButton(
                                        symbol: "die.face.5.fill",
                                        tint: Theme.apricot,
                                        size: GameChromeLayout.buttonSize
                                    ) {
                                        Sound.shared.play(.sparkle, volume: 0.5)
                                        Sound.shared.tap()
                                        openShuffle()
                                    }
                                    .scaleEffect(allClassicCleared && shuffleBob ? 1.09 : 1)
                                    .accessibilityLabel("Bonus Shuffle Room")
                                }
                                TidyMusicButton(store: store, size: GameChromeLayout.buttonSize)
                            }
                        }
                    )

                    StickerToast(game: TidyGame.id, target: GameChromeLayout.stickerTarget)
                }
                .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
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
        .ignoresSafeArea()
        .onAppear {
            let cozyDone = TidyPickerPage.cozy.range.allSatisfy { store.done.contains(TidyLevels.all[$0].id) }
            if cozyDone { page = .sparkle }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                shuffleBob = true
            }
        }
    }

    private var unpackingGrid: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 132)
            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(294), spacing: 26), count: 3),
                spacing: 26
            ) {
                ForEach(UnpackingRoomID.allCases) { roomID in
                    UnpackingRoomCard(
                        roomID: roomID,
                        saved: unpackingStore.roomSave(for: roomID),
                        done: unpackingStore.isCompleted(roomID),
                        glow: roomID == nextUpUnpacking
                    ) {
                        Sound.shared.tap()
                        openUnpacking(roomID)
                    }
                }
            }
            Spacer(minLength: 74)
        }
        .padding(.horizontal, 28)
    }

    private var classicGrid: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 124)
            classicSubBar
            let indices = Array(page.range)
            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(216), spacing: 22), count: 4),
                spacing: 18
            ) {
                ForEach(indices, id: \.self) { i in
                    let level = TidyLevels.all[i]
                    TidyLevelCard(
                        level: level,
                        done: store.done.contains(level.id),
                        glow: i == nextUpClassic,
                        cardHeight: 158
                    ) {
                        Sound.shared.tap()
                        openClassic(i)
                    }
                }
            }
            .id(page)
            .transition(.opacity)
            Spacer(minLength: 36)
        }
        .padding(.horizontal, 28)
    }

    /// Bold 2-Mode Pictorial Switcher: Unpacking (box + sparkle, default) vs Classic Tidy.
    private var modeSwitcherBar: some View {
        GameTrayCard(cornerRadius: 28, paddingH: 12, paddingV: 7) {
            HStack(spacing: 12) {
                HStack(spacing: 7) {
                    modePillButton(for: .unpacking, label: "Unpacking Mode") {
                        UnpackingModeIcon(selected: mode == .unpacking)
                    }
                    modePillButton(for: .classic, label: "Classic Tidy Mode") {
                        Canvas { ctx, size in
                            let k = min(size.width / TidyScene.size.width, size.height / TidyScene.size.height)
                            ctx.scaleBy(x: k, y: k)
                            TidyRenderer.thumbnail(TidyLevels.toys1, filled: true, ctx)
                        }
                        .frame(width: 99, height: 66)
                        .clipShape(RoundedRectangle(cornerRadius: 9))
                    }
                }

                if mode == .unpacking {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(Theme.blush)
                        .frame(width: 3, height: 32)

                    HStack(spacing: 5) {
                        ForEach(UnpackingRoomID.allCases) { roomID in
                            let lit = unpackingStore.isCompleted(roomID)
                            ChromeIcon(name: lit ? "star.fill" : "star", size: 15)
                                .foregroundStyle(lit ? Theme.lemon : Theme.ink.opacity(0.22))
                                .shadow(color: lit ? Theme.ink.opacity(0.28) : .clear, radius: 1, y: 1)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(.white.opacity(0.88)))
                }
            }
        }
    }

    private func modePillButton<Icon: View>(
        for tab: TidyPickerMode,
        label: String,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        let selected = mode == tab
        return Button {
            guard mode != tab else { return }
            Sound.shared.play(.pop, volume: 0.55)
            Sound.shared.tap()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                mode = tab
            }
        } label: {
            icon()
                .frame(width: 122, height: 88)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(selected ? Theme.pink : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(selected ? Theme.pinkShade : Theme.blush, lineWidth: selected ? 5 : 2)
                )
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Classic Tidy sub-switcher: Cozy 1-12 & Sparkle 13-24 + 12 stars.
    private var classicSubBar: some View {
        let pageLevels = Array(TidyLevels.all[page.range])
        return GameTrayCard(cornerRadius: 24, paddingH: 12, paddingV: 6) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(TidyPickerPage.allCases, id: \.self) { tab in
                        let selected = page == tab
                        Button {
                            guard page != tab else { return }
                            Sound.shared.play(.pop, volume: 0.55)
                            Sound.shared.tap()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                page = tab
                            }
                        } label: {
                            ChromeIcon(name: tab.symbol, size: 40)
                                .foregroundStyle(selected ? .white : Theme.ink.opacity(0.75))
                                .frame(width: 90, height: 72)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(selected ? Theme.lilac : Color.white)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(selected ? Theme.lilac : Theme.blush, lineWidth: 2)
                                )
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(tab == .cozy ? "Cozy rooms" : "Sparkle rooms")
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }

                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Theme.blush)
                    .frame(width: 3, height: 26)

                HStack(spacing: 3) {
                    ForEach(pageLevels) { lvl in
                        let lit = store.done.contains(lvl.id)
                        ChromeIcon(name: lit ? "star.fill" : "star", size: 13)
                            .foregroundStyle(lit ? Theme.lemon : Theme.ink.opacity(0.22))
                            .shadow(color: lit ? Theme.ink.opacity(0.28) : .clear, radius: 1, y: 1)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(.white.opacity(0.85)))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Room progress")
                .accessibilityValue("\(pageLevels.filter { store.done.contains($0.id) }.count) of \(pageLevels.count) complete")
            }
        }
    }
}

private struct TidyLevelCard: View {
    let level: TidyLevel
    let done: Bool
    let glow: Bool
    var cardHeight: CGFloat = 172
    let tap: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bob = false

    var body: some View {
        Button(action: tap) {
            ZStack(alignment: .topTrailing) {
                Canvas { ctx, size in
                    let k = min(size.width / TidyScene.size.width, size.height / TidyScene.size.height)
                    var c = ctx
                    c.translateBy(x: (size.width - TidyScene.size.width * k) / 2,
                                  y: (size.height - TidyScene.size.height * k) / 2)
                    c.scaleBy(x: k, y: k)
                    TidyRenderer.thumbnail(level, filled: done, c)
                }
                .frame(width: 216, height: cardHeight)
                .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Theme.cream.opacity(0.9)))
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(glow ? Theme.pink : .white, lineWidth: glow ? 5.5 : 4.5))
                .paperLedge(Theme.ledge, depth: 4)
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
            .scaleEffect(!reduceMotion && glow && bob ? 1.04 : 1)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Tidy room " + level.id)
        .accessibilityValue(done ? "Completed" : (glow ? "Next room" : "Not completed"))
        .accessibilityHint("Open this room.")
        .onAppear {
            if glow && !reduceMotion { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { bob = true } }
        }
    }
}

struct TidyMusicButton: View {
    @ObservedObject var store: TidyStore
    var size: CGFloat = GameChromeLayout.buttonSize

    var body: some View {
        RoundButton(symbol: store.music ? "music.note" : "speaker.slash.fill", tint: Theme.lilac, size: size) {
            store.music.toggle()
            store.save()
            Sound.shared.tap()
            if store.music { TidySound.shared.startMusic() } else { TidySound.shared.stopMusic() }
        }
    }
}

// MARK: - Playing a level

struct TidyPlayView: View {
    let roomIndex: Int
    @ObservedObject var store: TidyStore
    let next: () -> Void
    let levels: () -> Void
    let replay: () -> Void
    let shuffle: () -> Void
    let exit: () -> Void
    @StateObject private var world: TidyWorld
    @State private var touching = false
    @State private var showPlacementHint = false
    @State private var showDone = false
    @State private var stayed = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showBook = false
    @State private var discarding = false

    private var stageActions: some View {
        ZStack {
            ForEach(world.bodies.filter { $0.state == .loose }, id: \.id) { item in
                let label = [world.mark(for: item)?.name, item.kind.rawValue].compactMap { $0 }.joined(separator: " ")
                Button("Choose " + label) { world.selectBody(item.id) }
                    .frame(width: 104, height: 104)
                    .position(x: item.pos.x, y: item.pos.y)
                    .accessibilityAddTraits(world.selectedBodyID == item.id ? .isSelected : [])
                    .accessibilityHint("Choose a matching spot, or use Put in matching spot.")
                    .accessibilityAction(named: Text("Put in matching spot")) { _ = world.assistPlacement(bodyID: item.id) }
                    .accessibilityIdentifier("tidy.item.\(item.id)")
            }
            if let id = world.selectedBodyID {
                ForEach(world.eligible(for: world.bodies[id]), id: \.self) { i in
                    let slot = world.level.slots[i]
                    let label = slot.strict ? TidyMatchMark(color: slot.color).name + " " + slot.kind.rawValue : slot.kind.rawValue
                    Button("Place in " + label + " spot") { _ = world.tapSlot(i) }
                        .frame(width: 104, height: 104)
                        .position(world.slotPos(i).pt)
                        .accessibilityHint("Place the selected item here.")
                        .accessibilityIdentifier("tidy.slot.\(i)")
                }
            }
        }
    }

    private var canShuffleRoom: Bool {
        world.level.isShuffle || store.done.contains(TidyLevels.all[roomIndex].id)
    }

    init(level: TidyLevel, roomIndex: Int, allowDemoPrefill: Bool, store: TidyStore,
         next: @escaping () -> Void, levels: @escaping () -> Void,
         replay: @escaping () -> Void, shuffle: @escaping () -> Void, exit: @escaping () -> Void) {
        self.roomIndex = roomIndex
        self.store = store
        self.next = next
        self.levels = levels
        self.replay = replay
        self.shuffle = shuffle
        self.exit = exit
        let args = ProcessInfo.processInfo.arguments
        var prefill = 0
        if allowDemoPrefill, let i = args.firstIndex(of: "-tidyPrefill"), i + 1 < args.count, let n = Int(args[i + 1]) { prefill = n }
        let receipt = TidyWorld.rewardReceipt(roomIndex: roomIndex, seed: level.scatterSeed)
        let w = TidyWorld(level: level, prefill: prefill, rewardReceipt: receipt,
                         alreadyEarned: !level.isShuffle && store.done.contains(level.id))
        w.size = CGSize(width: GameChromeLayout.width, height: GameChromeLayout.height)
        if prefill == 0, let saved = store.placements[level.id] {
            w.restorePlacements(saved, alreadyComplete: !level.isShuffle && store.done.contains(level.id))
        }
        _world = StateObject(wrappedValue: w)
    }

    var body: some View {
        ZStack {
            GameStage(background: {
                TidyRoomBackdrop(scene: world.level.scene)
            }) {
                ZStack {
                    Canvas { ctx, size in
                        var c = ctx
                        c.translateBy(x: (size.width - TidyScene.size.width) / 2, y: 92)
                        TidySceneArt.back(world.level.scene, c)
                    }
                    .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
                    .allowsHitTesting(false)

                    TimelineView(.animation(minimumInterval: 1.0 / 60, paused: showBook || scenePhase != .active)) { tl in
                        Canvas { ctx, _ in
                            let _ = tl.date
                            TidyRenderer.draw(world, ctx, reduceMotion: reduceMotion)
                            if showPlacementHint && world.selectedBodyID == nil && !showDone && !world.complete {
                                drawPlacementCue(ctx)
                            }
                        }
                        .accessibilityChildren { stageActions }
                        .onChange(of: tl.date) { date in
                            world.step(to: date)
                        }
                    }
                    .frame(width: GameChromeLayout.width, height: GameChromeLayout.height)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 10)
                            .onChanged { v in
                                if !touching { touching = true; world.touchDown(v.startLocation) }
                                world.touchMoved(v.location)
                                showPlacementHint = true
                            }
                            .onEnded { v in
                                touching = false
                                world.touchUp(v.location)
                            }
                    )
                    .simultaneousGesture(SpatialTapGesture().onEnded { tap in
                        world.tapStage(tap.location)
                    })

                    if !showDone, !world.complete {
                        RoomPictureShelf(label: "Place one thing", width: 106, height: 92, isNext: world.selectedBodyID == nil, action: {
                            Sound.shared.tap()
                            if !world.assistPlacement() { showPlacementHint = true }
                        }) {
                            ChromeIcon(name: "tray.and.arrow.down.fill", size: 47)
                                .foregroundStyle(showPlacementHint ? Theme.eucalyptusShade : Theme.ink)
                        }
                        .position(x: 98, y: 153)
                        .accessibilityIdentifier("tidy.placementHint")
                    }

                    GameTopBar(
                        gameID: TidyGame.id,
                        showStickerBook: true,
                        showCoins: true,
                        onExit: exit,
                        onStickerBook: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                showBook = true
                            }
                        },
                        trailing: {
                            HStack(spacing: 12) {
                                RoundButton(symbol: "square.grid.2x2.fill", tint: Theme.lilac, size: GameChromeLayout.buttonSize) {
                                    Sound.shared.tap()
                                    levels()
                                }
                                if canShuffleRoom {
                                    RoundButton(symbol: "die.face.5.fill", tint: Theme.apricot, size: GameChromeLayout.buttonSize) {
                                        Sound.shared.play(.sparkle, volume: 0.5)
                                        Sound.shared.tap()
                                        shuffle()
                                    }
                                    .accessibilityLabel("Shuffle Room")
                                }
                                protectedResetButton
                                TidyMusicButton(store: store, size: GameChromeLayout.buttonSize)
                            }
                        }
                    )

                    StickerToast(game: TidyGame.id, target: GameChromeLayout.stickerTarget)

                    if showDone {
                        doneButtons.transition(.scale(scale: 0.3).combined(with: .opacity))
                    }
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
        .ignoresSafeArea()
        .onChange(of: reduceMotion) { world.reduceMotion = $0 }
        .onChange(of: world.placementRevision) { _ in
            showPlacementHint = false
            saveProgress()
        }
        .onDisappear { saveProgress() }
        .onChange(of: scenePhase) { if $0 != .active { saveProgress() } }
        .onChange(of: world.complete) { done in
            if done {
                store.placements[world.level.id] = world.level.isShuffle ? nil : world.placedColors
                if world.level.isShuffle {
                    store.shuffledRoom = nil
                    store.shuffledSeed = nil
                }
                if !world.level.isShuffle { store.done.insert(world.level.id) }
                store.save()
                if store.done.count >= 6 {
                    StickerBook.shared.find(game: TidyGame.id, id: TidyFind.tidyChampion.rawValue)
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    if world.complete, !stayed {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.6)) { showDone = true }
                    }
                }
            } else {
                withAnimation(.easeOut(duration: 0.2)) { showDone = false }
            }
        }
        .onAppear {
            world.reduceMotion = reduceMotion
            world.size = CGSize(width: GameChromeLayout.width, height: GameChromeLayout.height)
            showDone = world.complete
            demoHold()

        }
    }

    private func saveProgress() {
        guard !discarding else { return }
        store.placements[world.level.id] = world.complete && world.level.isShuffle ? nil : world.placedColors
        store.save()
    }

    private var protectedResetButton: some View {
        ProtectedResetButton(tint: Theme.mintShade, requiresConfirm: world.placedCount > 0) {
            discarding = true
            store.placements[world.level.id] = nil
            store.save()
            replay()
        }
    }

    private var doneButtons: some View {
        VStack {
            Spacer()
            HStack(spacing: 34) {
                RoundButton(symbol: "hand.thumbsup.fill", tint: Theme.eucalyptusShade, size: 86) {
                    stayed = true
                    showDone = false
                }
                .accessibilityLabel("Stay in this tidy room")
                ProtectedResetButton(tint: Theme.mintShade, size: 96, accessibilityLabel: "Play this room again") {
                    discarding = true
                    store.placements[world.level.id] = nil
                    store.save()
                    replay()
                }
                RoundButton(symbol: "die.face.5.fill", tint: Theme.apricot, size: 96) {
                    Sound.shared.play(.sparkle, volume: 0.5)
                    Sound.shared.tap()
                    shuffle()
                }
                .accessibilityLabel("Shuffle Bonus Clutter")
                RoomPictureShelf(label: "Next tidy room", width: 162, height: 114, isNext: true, action: {
                    Sound.shared.tap()
                    next()
                }) {
                    Canvas { ctx, size in
                        let nextLevel = TidyLevels.all[(roomIndex + 1) % TidyLevels.all.count]
                        var scaled = ctx
                        scaled.scaleBy(x: size.width / TidyScene.size.width,
                                       y: size.height / TidyScene.size.height)
                        TidyRenderer.thumbnail(nextLevel, filled: false, scaled)
                    }
                    .frame(width: 134, height: 83)
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                    .overlay(alignment: .trailing) {
                        ChromeIcon(name: "chevron.right", size: 21)
                            .foregroundStyle(Theme.ink)
                            .padding(5)
                            .background(Circle().fill(Theme.cream))
                    }
                }
                RoundButton(symbol: "square.grid.2x2.fill", tint: Theme.lilac, size: 96) {
                    Sound.shared.tap()
                    levels()
                }
                .accessibilityLabel("Choose a room")
            }
            .padding(.bottom, 74)
        }
    }

    /// Match the next real loose object and a reachable slot without moving either.
    private func drawPlacementCue(_ context: GraphicsContext) {
        guard let target = world.placementTarget() else { return }
        var ctx = context
        let pair = (target.body.pos.pt, world.slotPos(target.slot).pt)
        var dottedPath = Path()
        dottedPath.move(to: pair.0)
        dottedPath.addLine(to: pair.1)
        ctx.stroke(dottedPath, with: .color(Theme.cream), lineWidth: 7)
        ctx.stroke(dottedPath, with: .color(Theme.ink), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [7, 11]))
        for (p, color) in [(pair.0, Theme.lemonShade), (pair.1, Theme.eucalyptusShade)] {
            let outline = Path(ellipseIn: CGRect(x: p.x - 34, y: p.y - 25, width: 68, height: 50))
            ctx.stroke(outline, with: .color(Theme.cream), lineWidth: 8)
            ctx.stroke(outline, with: .color(Theme.ink), lineWidth: 4)
            ctx.stroke(outline, with: .color(color), style: StrokeStyle(lineWidth: 2, dash: [4, 7]))
        }
    }

    /// -tidyHold: after the pile lands, lift one item and hold it next to its slot (screenshots).
    private func demoHold() {
        guard ProcessInfo.processInfo.arguments.contains("-tidyHold") else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            guard let b = world.bodies.first(where: { $0.state == .loose }), let s = world.eligible(for: b).first else { return }
            world.touchDown(b.pos.pt)
            let p = world.slotPos(s) + TVec(70, 60)
            world.touchMoved(world.finger(toHold: b, at: p.pt))
        }
    }
}

/// Tiny nonverbal sight gags that belong to a prop, not a separate reward screen.
struct TidyRoomReaction {
    let prop: String
    let symbol: String

    static func classic(_ scene: TidyScene) -> Self {
        switch scene {
        case .fridge: return Self(prop: "milk", symbol: "snowflake")
        case .bookshelf: return Self(prop: "teddy", symbol: "moon.zzz.fill")
        case .cupboard: return Self(prop: "mug", symbol: "heart.fill")
        case .drawer: return Self(prop: "spoon", symbol: "music.note")
        case .bathroom: return Self(prop: "duck", symbol: "bubbles.and.sparkles.fill")
        case .pencilCase: return Self(prop: "crayon", symbol: "scribble.variable")
        case .toys: return Self(prop: "car", symbol: "horn.fill")
        case .closet: return Self(prop: "shoe", symbol: "shoeprints.fill")
        case .socks: return Self(prop: "sock", symbol: "heart.circle.fill")
        case .backpack: return Self(prop: "lunchbox", symbol: "sun.max.fill")
        case .pantry: return Self(prop: "jam", symbol: "bee.fill")
        case .crate: return Self(prop: "apple", symbol: "leaf.fill")
        }
    }

    static func unpacking(_ room: UnpackingRoomID) -> Self {
        switch room {
        case .bedroom: return Self(prop: "plushBunny", symbol: "moon.zzz.fill")
        case .artNook: return Self(prop: "crayon", symbol: "scribble.variable")
        case .koreanKitchen: return Self(prop: "kettle", symbol: "cloud.fill")
        case .fairyPlayroom: return Self(prop: "fairyLights", symbol: "sparkles")
        case .livingRoom: return Self(prop: "plushCat", symbol: "heart.fill")
        case .starlightBalcony: return Self(prop: "plant", symbol: "moon.stars.fill")
        }
    }

    func draw(_ ctx: GraphicsContext, at point: CGPoint, elapsed: Double, reduceMotion: Bool) {
        guard (0..<2.8).contains(elapsed) else { return }
        let hop = reduceMotion ? 0 : 9 * sin(elapsed * 5) * max(0, 1 - elapsed / 2)
        let center = CGPoint(x: min(969, max(55, point.x + 22)),
                             y: max(126, point.y - 58 + CGFloat(hop)))
        let bubble = Path(ellipseIn: CGRect(x: center.x - 30, y: center.y - 28, width: 60, height: 56))
        var c = ctx
        c.opacity = reduceMotion ? 1 : min(1, (2.8 - elapsed) * 2.5)
        c.fill(bubble, with: .color(Theme.cream))
        c.stroke(bubble, with: .color(Theme.ink), lineWidth: 3)
        c.draw(Text(Image(systemName: symbol)).font(.system(size: 27, weight: .bold)).foregroundColor(Theme.ink),
               at: center)
    }
}

// MARK: - Drawing a level

enum TidyRenderer {
    static func draw(_ w: TidyWorld, _ ctx: GraphicsContext, reduceMotion: Bool = false) {
        let o = w.origin
        let scene = w.level.scene
        // The moving box bounces a little each time it tosses something out.
        var bc = ctx
        let br = w.boxRect
        bc.translateBy(x: br.midX, y: br.maxY)
        bc.scaleBy(x: 1 + 0.05 * w.boxKick, y: 1 - 0.08 * w.boxKick)
        bc.translateBy(x: -br.midX, y: -br.maxY)
        softShadow(ctx, CGPoint(x: br.midX, y: br.maxY), width: br.width * 1.15, height: 18, alpha: 0.25)
        TidySceneArt.movingBox(bc, br, open: 1)

        if TidyWorld.hasPlushBear {
            let bearPos = CGPoint(x: w.size.width - 90, y: w.floorY - 4)
            let cheer: Double
            if w.isDone {
                cheer = 0.72 + 0.28 * sin(w.time * 6.5)
            } else if w.lastPlace >= 0 && w.time - w.lastPlace < 1.15 {
                cheer = sin((w.time - w.lastPlace) / 1.15 * .pi)
            } else {
                cheer = 0
            }
            softShadow(ctx, CGPoint(x: bearPos.x, y: bearPos.y + 1), width: 76, height: 14, alpha: 0.24)
            TidySceneArt.hanbokPlushBear(ctx, at: bearPos, time: w.time, cheer: cheer)
        }

        var sc = ctx
        sc.translateBy(x: o.x, y: o.y)
        // Ghosts of the empty slots.
        let heldBody = w.held.map { w.bodies[$0] }
        let selected = w.selectedBodyID.map { w.bodies[$0] }
        let pulse = reduceMotion ? 0.65 : 0.5 + 0.5 * sin(w.time * 5)
        for i in w.level.slots.indices where w.filled[i] == nil {
            let s = w.level.slots[i]
            let open = w.isOpen(i)
            let wanted = open && ((heldBody ?? selected).map { w.fits($0, i) } ?? false)
            var alpha = s.strict ? 0.55 : 0.31
            var scale: CGFloat = 1
            var glow = false
            if wanted { alpha += 0.18 * pulse; scale = 1 + 0.03 * CGFloat(pulse) }
            if w.hover == i { alpha = 0.75; scale = 1.06; glow = true }
            if let h = w.hint, h.slot == i, w.time - h.at < 2.5 { alpha += 0.35 * pulse; scale = 1 + 0.08 * CGFloat(pulse); glow = pulse > 0.5 }
            if !open { alpha *= 0.42 }
            ghost(sc, s, alpha: alpha, scale: scale, glow: glow, lockedStack: !open && s.stack != nil)
            if selected != nil, wanted {
                focusOutline(ctx, center: w.slotPos(i).pt, size: s.kind.size)
            }
            if w.isActiveStackBase(i) {
                drawStackBaseCue(sc, slot: s, time: reduceMotion ? 0 : w.time, highlighted: wanted || w.hover == i)
            }
        }
        // Things already put away (and things about to land), then the furniture's front.
        var firstInPlace: TidyBody?
        for (slot, id) in w.filled.enumerated() {
            guard let id else { continue }
            let b = w.bodies[id]
            guard b.state == .placed || (b.state == .snapping && (w.slotPos(slot) - b.pos).len < 36) else { continue }
            if firstInPlace == nil { firstInPlace = b }
            if !scene.topDown, let s = b.slot {
                let sl = w.level.slots[s]
                let ext = abs(sin(sl.rot)) * b.size.width + abs(cos(sl.rot)) * b.size.height
                let wid = abs(cos(sl.rot)) * b.size.width + abs(sin(sl.rot)) * b.size.height
                softShadow(ctx, CGPoint(x: b.pos.x, y: b.pos.y + ext / 2), width: wid * 1.05, height: 9, alpha: 0.22)
            }
            item(ctx, b, topDown: scene.topDown, mark: w.mark(for: b))
        }
        TidySceneArt.front(scene, sc)
        for r in w.rings {
            let t = CGFloat((w.time - r.born) / 0.6)
            let rad = r.size * 0.45 + 70 * t
            let p = Path(ellipseIn: CGRect(x: r.pos.x - rad, y: r.pos.y - rad, width: rad * 2, height: rad * 2))
            ctx.stroke(p, with: .color(r.color.color(Double(1 - t) * 0.9)), lineWidth: 6 * (1 - t) + 1)
        }
        // Loose things on the floor, with shadows that shrink as they fly up.
        let loose = w.bodies.filter { $0.state == .loose }.sorted { $0.z < $1.z }
        for b in loose {
            var low: CGFloat = -1e9
            for c in b.circles { low = max(low, b.world(c).y + c.r) }
            let hf = max(0, min(1, (w.floorY - low) / 320))
            softShadow(ctx, CGPoint(x: b.pos.x, y: w.floorY - 2), width: b.bound * 1.7 * (1 - hf * 0.45), height: 14, alpha: 0.26 * Double(1 - hf * 0.8))
        }
        for b in loose { item(ctx, b, topDown: false, mark: w.mark(for: b)) }
        for b in w.bodies where b.state == .snapping {
            if let slot = b.slot, (w.slotPos(slot) - b.pos).len < 36 { continue }
            item(ctx, b, topDown: false, mark: w.mark(for: b))
        }
        if let h = heldBody { item(ctx, h, topDown: false, mark: w.mark(for: h)) }
        if let selected { focusOutline(ctx, center: selected.pos.pt, size: selected.size) }
        if !reduceMotion { particles(w, ctx) }
        if let finishedAt = w.finishedAt {
            let reaction = TidyRoomReaction.classic(scene)
            if let hero = w.bodies.first(where: { $0.kind.rawValue == reaction.prop }) ?? firstInPlace {
                reaction.draw(ctx, at: hero.pos.pt, elapsed: w.time - finishedAt, reduceMotion: reduceMotion)
            }
        }
    }

    private static func focusOutline(_ ctx: GraphicsContext, center: CGPoint, size: CGSize) {
        let width = max(36, size.width + 14)
        let height = max(37, size.height + 12)
        let path = Path(roundedRect: CGRect(x: center.x - width / 2, y: center.y - height / 2,
                                           width: width, height: height), cornerRadius: 14)
        ctx.stroke(path, with: .color(Theme.cream), lineWidth: 6)
        ctx.stroke(path, with: .color(Theme.ink), style: StrokeStyle(lineWidth: 2.5, dash: [5, 5]))
    }

    /// One item at its body's place, with squash and its lifted drop shadow.
    static func item(_ ctx: GraphicsContext, _ b: TidyBody, topDown: Bool, mark: TidyMatchMark? = nil) {
        var c = ctx
        let lifted = b.lift > 0.02
        if lifted {
            c.addFilter(.shadow(color: Color(hex: 0x5B534C, alpha: 0.28 * Double(b.lift)), radius: 3 + 9 * b.lift, x: 6 * b.lift, y: 10 + 18 * b.lift))
        } else if topDown && b.state == .placed {
            c.addFilter(.shadow(color: Color(hex: 0x5B534C, alpha: 0.22), radius: 3, x: 2, y: 4))
        }
        c.drawLayer { l in
            l.translateBy(x: b.pos.x, y: b.pos.y)
            l.rotate(by: .radians(Double(b.angle)))
            let grow = 1 + 0.1 * b.lift
            let sq = max(-0.35, min(0.35, b.squash))
            let half = b.size.height / 2
            l.translateBy(x: 0, y: half)
            l.scaleBy(x: (1 - sq * 0.55) * grow, y: (1 + sq) * grow)
            l.translateBy(x: 0, y: -half)
            TidyArt.draw(b.kind, color: b.color, in: l)
            mark?.draw(l, size: matchTagSize(b.kind))
        }
    }

    private static func matchTagSize(_ kind: TidyKind) -> CGFloat {
        min(30, max(26, min(kind.size.width, kind.size.height) * 0.8))
    }

    /// The see-through shape of what goes in a slot. Strict slots repeat the object's black-and-cream mark;
    /// locked upper stack slots show a clear dotted outline.
    static func ghost(_ ctx: GraphicsContext, _ s: TidySlot, alpha: Double, scale: CGFloat, glow: Bool, lockedStack: Bool = false) {
        let pale = !s.strict && [TidyKind.fork, .knife, .glass, .toothbrush].contains(s.kind)
        let tint: Color = s.strict ? TidyPalette.c(s.color).mix(.white, 0.15).color : pale ? Theme.oat : TRGB.ink.color
        let big = CGRect(x: -200, y: -200, width: 400, height: 400)
        if glow {
            var g = ctx
            g.translateBy(x: s.pos.x, y: s.pos.y)
            g.rotate(by: .radians(Double(s.rot)))
            g.scaleBy(x: scale * 1.14, y: scale * 1.14)
            g.opacity = 0.7
            if !pale { g.addFilter(.blur(radius: 6)) }
            g.drawLayer { l in
                TidyArt.draw(s.kind, color: s.color, in: l)
                l.blendMode = .sourceAtop
                l.fill(Path(big), with: .color(pale ? Theme.skyShade : .white))
            }
        }
        var c = ctx
        c.translateBy(x: s.pos.x, y: s.pos.y)
        c.rotate(by: .radians(Double(s.rot)))
        c.scaleBy(x: scale, y: scale)
        c.opacity = min(1, pale ? alpha * 2.5 : alpha)
        if pale {
            c.addFilter(.shadow(color: Theme.timberShade, radius: 0, x: 1.5, y: 2))
        }
        c.drawLayer { l in
            TidyArt.draw(s.kind, color: s.color, in: l)
            l.blendMode = .sourceAtop
            l.fill(Path(big), with: .color(tint))
        }
        if s.strict {
            var e = ctx
            e.translateBy(x: s.pos.x, y: s.pos.y)
            e.rotate(by: .radians(Double(s.rot)))
            e.scaleBy(x: scale, y: scale)
            e.opacity = lockedStack ? 0.48 : 1
            TidyMatchMark(color: s.color).draw(e, size: matchTagSize(s.kind))
        }
        if lockedStack {
            var d = ctx
            d.translateBy(x: s.pos.x, y: s.pos.y)
            d.rotate(by: .radians(Double(s.rot)))
            let sz = s.kind.size
            let box = CGRect(x: -sz.width / 2 - 2, y: -sz.height / 2 - 2, width: sz.width + 4, height: sz.height + 4)
            let corner = min(10, min(sz.width, sz.height) * 0.35)
            d.stroke(
                Path(roundedRect: box, cornerRadius: corner),
                with: .color(TRGB.ink.color(0.3)),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 5])
            )
        }
    }

    /// Subtle animated upward chevron & pulse showing the active bottom-most open slot of a stack.
    private static func drawStackBaseCue(_ ctx: GraphicsContext, slot s: TidySlot, time: Double, highlighted: Bool) {
        let bob = CGFloat(sin(time * 4.6)) * 3.5
        let pulse = 0.55 + 0.45 * sin(time * 4.6)
        let cy = s.pos.y + bob
        var chevron = Path()
        chevron.move(to: CGPoint(x: s.pos.x - 10, y: cy + 3))
        chevron.addLine(to: CGPoint(x: s.pos.x, y: cy - 6))
        chevron.addLine(to: CGPoint(x: s.pos.x + 10, y: cy + 3))

        let alpha = highlighted ? 0.95 : (0.5 + 0.35 * pulse)
        ctx.stroke(
            chevron,
            with: .color(.white.opacity(alpha)),
            style: StrokeStyle(lineWidth: 6.5, lineCap: .round, lineJoin: .round)
        )
        ctx.stroke(
            chevron,
            with: .color(Theme.pink.opacity(alpha)),
            style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round)
        )
    }

    static func softShadow(_ ctx: GraphicsContext, _ center: CGPoint, width: CGFloat, height: CGFloat, alpha: Double) {
        guard width > 1 else { return }
        var c = ctx
        c.translateBy(x: center.x, y: center.y)
        c.scaleBy(x: 1, y: height / width)
        let r = width / 2
        c.fill(Path(ellipseIn: CGRect(x: -r, y: -r, width: width, height: width)),
               with: .radialGradient(Gradient(stops: [
                   .init(color: Color(hex: 0x5B534C, alpha: alpha), location: 0),
                   .init(color: Color(hex: 0x5B534C, alpha: alpha * 0.6), location: 0.55),
                   .init(color: Color(hex: 0x5B534C, alpha: 0), location: 1),
               ]), center: .zero, startRadius: 0, endRadius: r))
    }

    static func particles(_ w: TidyWorld, _ ctx: GraphicsContext) {
        for p in w.particles {
            let t = CGFloat((w.time - p.born) / p.life)
            switch p.kind {
            case .sparkle:
                let s = p.size * (1 - t * 0.7)
                var c = ctx
                c.translateBy(x: p.pos.x, y: p.pos.y)
                c.rotate(by: .radians(Double(p.rot)))
                c.opacity = Double(1 - t)
                c.fill(Twinkle().path(in: CGRect(x: -s / 2, y: -s / 2, width: s, height: s)), with: .color(p.color.color))
            case .puff:
                let r = p.size * (0.6 + t)
                ctx.fill(Path(ellipseIn: CGRect(x: p.pos.x - r, y: p.pos.y - r, width: r * 2, height: r * 2)),
                         with: .color(.white.opacity(Double(0.55 * (1 - t)))))
            case .confetti:
                var c = ctx
                c.translateBy(x: p.pos.x, y: p.pos.y)
                c.rotate(by: .radians(Double(p.rot)))
                c.scaleBy(x: max(0.15, abs(cos(p.rot * 1.7))), y: 1)
                c.opacity = Double(min(1, (1 - t) * 3))
                let r = CGRect(x: -p.size / 2, y: -p.size * 0.32, width: p.size, height: p.size * 0.64)
                c.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(p.color.color))
            }
        }
    }

    /// A level card: the furniture, with everything in place if she finished it, or the ghost shapes if not.
    static func thumbnail(_ level: TidyLevel, filled: Bool, _ ctx: GraphicsContext) {
        TidySceneArt.back(level.scene, ctx)
        for s in level.slots {
            if filled {
                var c = ctx
                c.translateBy(x: s.pos.x, y: s.pos.y)
                c.rotate(by: .radians(Double(s.rot)))
                TidyArt.draw(s.kind, color: s.color, in: c)
            } else {
                ghost(ctx, s, alpha: s.strict ? 0.55 : 0.28, scale: 1, glow: false)
            }
        }
        TidySceneArt.front(level.scene, ctx)
    }
}

// MARK: - Drawer tile

private struct TidyTileIcon: View {
    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width, size.height) / 300
            var c = ctx
            c.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 300 * k) / 2)
            c.scaleBy(x: k, y: k)
            // A little shelf with books and a plant, and the moving box + teddy below.
            TidySceneArt.plank(c, 20, 150, 260, 18, TidySceneArt.wood)
            let things: [(TidyKind, CGFloat, Int, CGFloat)] = [
                (.book, 52, 0, 0), (.book, 88, 2, 0), (.book, 124, 5, 0), (.book, 164, 7, 0.22),
                (.plant, 236, 3, 0),
            ]
            for (kind, x, col, rot) in things {
                var d = c
                let s = kind.size
                let h = abs(sin(rot)) * s.width + abs(cos(rot)) * s.height
                d.translateBy(x: x, y: 150 - h / 2)
                d.rotate(by: .radians(Double(rot)))
                TidyArt.draw(kind, color: col, in: d)
            }
            TidySceneArt.movingBox(c, CGRect(x: 36, y: 194, width: 130, height: 90), open: 1)
            var m = c
            m.translateBy(x: 226, y: 244)
            m.rotate(by: .radians(-0.18))
            m.scaleBy(x: 1.22, y: 1.22)
            TidyArt.draw(.teddy, color: 7, in: m)
        }
    }
}
