import SwiftUI

enum DressUpGame {
    static let entry = GameEntry(
        id: "dressup",
        title: "Dress Up",
        tint: Color(hex: 0xF3B397),
        icon: { AnyView(DressUpTileIcon()) },
        play: { exit in AnyView(DressUpView(exit: exit)) },
        stickers: DressUpFind.stickers
    )
}

/// The drawer tile shows her own doll, as she last dressed it.
private struct DressUpTileIcon: View {
    @State private var snapshot: Look?

    var body: some View {
        DollView(look: snapshot ?? .starter, box: CGRect(x: 100, y: 50, width: 400, height: 470))
            .padding(-14)
            .task {
                // Refresh once on appearance, not on every purse or drawer update.
                let saved = await Task.detached(priority: .userInitiated) {
                    GameStorage.load(Look.self, game: LookStore.game, file: "current.json")
                }.value
                guard !Task.isCancelled else { return }
                snapshot = (saved ?? .starter).sanitized()
            }
    }
}
