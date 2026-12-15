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
            RoundedRectangle(cornerRadius: 28).fill(Theme.ink).frame(width: 225, height: 176).offset(y: 10)
            RoundedRectangle(cornerRadius: 26).fill(Theme.cream).frame(width: 225, height: 176)
            RoundedRectangle(cornerRadius: 20).fill(Color(hex: 0x65B5AB)).frame(width: 211, height: 162)
            Capsule().fill(Theme.cream).frame(width: 6, height: 156)
            PuffyFace(key: "princess").frame(width: 168, height: 168).rotationEffect(.degrees(-6)).offset(x: -30, y: -2)
            PuffyFace(key: "unicorn").frame(width: 92, height: 92).rotationEffect(.degrees(14)).offset(x: 63, y: -44)
            PuffyFace(key: "heart").frame(width: 64, height: 64).rotationEffect(.degrees(12)).offset(x: 60, y: 42)
        }
        .rotationEffect(.degrees(-6))
        .accessibilityHidden(true)
    }
}

/// Keep static display lists independent of drag coordinates. Only the active
/// sticker's transform, clipping and elevation change while the finger moves.
struct PuffyFace: View, Equatable {
    let key: String
    var silhouette = false
    var slotGhost = false
    var art: UIImage?
    var adhesiveBack = false
    var glossShift: CGSize = .zero
    var pressCompression: CGFloat = 0

    var body: some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            if let art {
                PuffyRasterArt.drawSticker(
                    art,
                    in: rect,
                    ctx: ctx,
                    silhouette: silhouette,
                    slotGhost: slotGhost,
                    adhesiveBack: adhesiveBack,
                    glossShift: glossShift,
                    pressCompression: pressCompression
                )
            } else if key.hasSuffix(".png") {
                ctx.stroke(Path(ellipseIn: rect.insetBy(dx: 7, dy: 7)), with: .color(Theme.ink), lineWidth: 2)
            } else {
                // Retained stickers from older local saves keep their original vector.
                PuffyStickerArt.sticker(key, in: rect, ctx: ctx, silhouette: silhouette, slotGhost: slotGhost)
            }
        }
    }
}

struct PuffyScenery: View, Equatable {
    let art: UIImage?

    var body: some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            if let art, PuffyRasterArt.drawScene(art, in: rect, ctx: ctx) { return }
            ctx.fill(Path(rect), with: .color(Theme.cream))
        }
    }
}
