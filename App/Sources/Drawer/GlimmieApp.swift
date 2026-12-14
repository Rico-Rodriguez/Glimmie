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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var saveNeedsAttention = false
    @State private var explainingSave = false
    @State private var returningTo: String?
    @State private var playing: String? = RootView.launchGame

    // Remove the previous room immediately. An opaque new sheet settles over
    // the paper, not over a second live simulation with old touch targets.
    private var reveal: AnyTransition {
        reduceMotion ? .identity : .asymmetric(insertion: .scale(scale: 0.986), removal: .identity)
    }

    private func switchRoom(_ id: String?) {
        guard playing != id else { return }
        if let playing { returningTo = playing; Sound.shared.endRoomFeedback() }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.19)) { playing = id }
    }

    var body: some View {
        ZStack {
            Theme.cream.ignoresSafeArea()
            if let id = playing, let game = GameRegistry.drawerEntries.first(where: { $0.id == id }) {
                game.play {
                    switchRoom(nil)
                }
                    .overlay(alignment: .top) {
                        NewTreasurePreview(game: id).id(id)
                    }
                    .transition(reveal)
                    .zIndex(1)
            } else {
                DrawerView(returningTo: returningTo) { id in switchRoom(id) }
                    .transition(reveal)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if saveNeedsAttention {
                Button { explainingSave = true } label: {
                    ViewThatFits {
                        Label("Grown-ups: check saved work", systemImage: "externaldrive.badge.exclamationmark")
                            .font(.body.weight(.semibold))
                            .fixedSize()
                        Image(systemName: "externaldrive.badge.exclamationmark").font(.system(size: 24))
                    }
                    .frame(minWidth: 48, minHeight: 48, maxHeight: 54)
                    .padding(.horizontal, 12)
                    .foregroundStyle(Theme.cream)
                    .background(Theme.ink, in: Capsule())
                }
                .accessibilityLabel("Grown-ups: check saved work")
                .accessibilityHint("Show storage help")
                .accessibilityIdentifier("storage.warning")
            }
        }
        .alert("Check saved work", isPresented: $explainingSave) {
            Button("Close", role: .cancel) {}
        } message: {
            Text("A save could not be read or written. Keep the app installed. Ask a grown-up to check free space and reopen the room before making more changes.")
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
            GameStorage.flushAsyncSaves()
        }
        .onReceive(NotificationCenter.default.publisher(for: GameStorage.issueChanged)) { _ in
            saveNeedsAttention = GameStorage.recoveryNeedsAttention
        }
        .onAppear {
            saveNeedsAttention = GameStorage.recoveryNeedsAttention
            GameStorage.removeRetiredGameSaves()
            Sound.shared.prepareForPlay()
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                Sound.shared.prepareForPlay()
            } else {
                NotificationCenter.default.post(name: Sound.pauseLoopsNotification, object: nil)
                GameStorage.flushForSuspension()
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
        .accessibilityHidden(true)
        .task {
            treasures = Treasures.items(for: game).filter { Coins.shared.isUnseenTreasure($0.id) }
            guard !treasures.isEmpty else { return }
            do { try await Task.sleep(nanoseconds: 3_500_000_000) } catch { return }
            // The Shop acknowledges an intentional shelf visit. Merely leaving a
            // room open should never discard a reminder before the child sees it.
            treasures = []
        }
    }
}
