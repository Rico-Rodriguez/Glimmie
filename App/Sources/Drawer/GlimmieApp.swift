import SwiftUI

@main
struct GlimmieApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .bottom)
        }
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var saveNeedsAttention = false
    @State private var playing: String? = RootView.launchGame

    var body: some View {
        ZStack {
            if let id = playing, let game = GameRegistry.all.first(where: { $0.id == id }) {
                game.play {
                    withAnimation(.easeInOut(duration: 0.35)) { playing = nil }
                }
                    .overlay(alignment: .top) {
                        NewTreasurePreview(game: id).id(id)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(1)
            } else {
                DrawerView { id in withAnimation(.easeInOut(duration: 0.35)) { playing = id } }
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .bottom) {
            if saveNeedsAttention {
                Label("Grown-ups: a save needs attention. Your previous work was not replaced.", systemImage: "externaldrive.badge.exclamationmark")
                    .font(.footnote.weight(.semibold))
                    .padding(8)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.bottom, 4)
                    .allowsHitTesting(false)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: GameStorage.issueChanged)) { _ in
            saveNeedsAttention = GameStorage.recoveryNeedsAttention
        }
        .onAppear {
            saveNeedsAttention = GameStorage.recoveryNeedsAttention
            GameStorage.removeRetiredGameSaves()
            _ = Sound.shared
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                NotificationCenter.default.post(name: Sound.pauseLoopsNotification, object: nil)
                GameStorage.flushAsyncSaves()
            }
        }
    }

    /// `-game <id>` on launch opens that game directly (used for simulator screenshots).
    static var launchGame: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-game"), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
}

/// Show the same illustration she just bought when she first opens its game.
private struct NewTreasurePreview: View {
    let game: String
    @State private var treasures: [Treasure] = []

    var body: some View {
        HStack(spacing: 8) {
            if !treasures.isEmpty {
                ChromeIcon(name: "gift.fill", size: 22).foregroundStyle(Theme.pink)
                ForEach(treasures) { item in
                    TreasureArtView(item: item).frame(width: 45, height: 45)
                }
            }
        }
        .padding(treasures.isEmpty ? 0 : 6)
        .background {
            if !treasures.isEmpty {
                Capsule().fill(Theme.cream)
                    .overlay(Capsule().stroke(Theme.blush, lineWidth: 2.5))
                    .paperLedge(depth: 3)
            }
        }
        .padding(.top, 88)
        .allowsHitTesting(false)
        .task {
            treasures = Treasures.items(for: game).filter { Coins.shared.isUnseenTreasure($0.id) }
            guard !treasures.isEmpty else { return }
            do { try await Task.sleep(nanoseconds: 3_500_000_000) } catch { return }
            Coins.shared.markTreasuresSeen(game: game)
            withAnimation { treasures = [] }
        }
    }
}
