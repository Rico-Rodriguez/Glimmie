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

/// Coordinates in the fixed storybook stage; model positions are normalized to each spread.
enum PuffyBookLayout {
    static let spread = CGRect(x: 48, y: 176, width: 696, height: 534)
    static let sheet = CGRect(x: 768, y: 169, width: 216, height: 548)
    static let stickerSide: CGFloat = 92

    static func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: spread.minX + CGFloat(x) * spread.width, y: spread.minY + CGFloat(y) * spread.height)
    }

    static func normalized(_ point: CGPoint) -> CGPoint {
        // Reserve the diagonal of the largest supported turned sticker.
        let inset = stickerSide * 0.91
        let x = min(spread.maxX - inset, max(spread.minX + inset, point.x))
        let y = min(spread.maxY - inset, max(spread.minY + inset, point.y))
        return CGPoint(x: (x - spread.minX) / spread.width, y: (y - spread.minY) / spread.height)
    }

    static func slot(_ id: Int) -> CGPoint {
        CGPoint(x: sheet.minX + (id.isMultiple(of: 2) ? 57 : 159),
                y: sheet.minY + 83 + CGFloat(id / 2) * 111)
    }
}
