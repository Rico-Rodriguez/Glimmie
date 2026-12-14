import SwiftUI

enum PuffyStickerGame {
    static let entry = GameEntry(
        id: "puffy-stickers", title: "Puffy Stickers", tint: Color(hex: 0xF3C28B),
        icon: { AnyView(PuffyBookIcon()) },
        play: { exit in AnyView(PuffyStickerRoom(exit: exit)) }
    )
}

private struct PuffyBookIcon: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 17).fill(Color(hex: 0x9C654C)).frame(width: 90, height: 68).offset(y: 5)
            RoundedRectangle(cornerRadius: 15).fill(Theme.cream).frame(width: 88, height: 64)
            Capsule().fill(Color(hex: 0xC29A76)).frame(width: 4, height: 57)
            Image(systemName: "star.fill").font(.system(size: 24)).foregroundStyle(Theme.pink)
                .rotationEffect(.degrees(14)).offset(x: 22)
            Image(systemName: "heart.fill").font(.system(size: 22)).foregroundStyle(Color(hex: 0x68A483))
                .rotationEffect(.degrees(-12)).offset(x: -22, y: 5)
        }
        .accessibilityHidden(true)
    }
}
