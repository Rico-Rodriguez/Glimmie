import Foundation

/// Coordinates in the fixed storybook stage; model positions are normalized to each spread.
enum PuffyBookLayout {
    static let spread = CGRect(x: 48, y: 176, width: 696, height: 534)
    static let sheet = CGRect(x: 758, y: 169, width: 226, height: 548)
    static let stickerSide: CGFloat = 92
    static let targetSide: CGFloat = 115

    static func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: spread.minX + CGFloat(x) * spread.width, y: spread.minY + CGFloat(y) * spread.height)
    }

    static func normalized(_ point: CGPoint, scale: Double = 1.24) -> CGPoint {
        // Reserve the diagonal of the largest supported turned sticker.
        let inset = ceil(stickerSide * CGFloat(scale) / sqrt(CGFloat(2))) + 2
        let x = min(spread.maxX - inset, max(spread.minX + inset, point.x))
        let y = min(spread.maxY - inset, max(spread.minY + inset, point.y))
        return CGPoint(x: (x - spread.minX) / spread.width, y: (y - spread.minY) / spread.height)
    }

    static func slot(_ id: Int) -> CGPoint {
        CGPoint(x: sheet.minX + (id.isMultiple(of: 2) ? 55 : 171),
                y: sheet.minY + 82 + CGFloat(id / 2) * 116)
    }
}

/// A contact never changes the board until its final destination is committed.
/// Translation keeps the grab offset even when a child catches a sticker by an ear.
struct PuffyContact {
    enum Destination: Equatable {
        case tap, sheet, page(CGPoint), cancel
    }

    let id: Int
    let page: PuffyStickerPage
    let token = UUID()
    let origin: CGPoint
    let scale: Double
    let rotation: Double
    private(set) var translation: CGSize = .zero
    private(set) var peel: CGFloat = 0
    var lifted: Bool { peel > 0 }
    var detached: Bool { peel >= 1 }
    var point: CGPoint { CGPoint(x: origin.x + translation.width, y: origin.y + translation.height) }

    mutating func follow(_ delta: CGSize) {
        guard delta.width.isFinite, delta.height.isFinite else { return }
        translation = delta
        // Never reattach on the way back through the starting point.
        peel = max(peel, min(1, (hypot(delta.width, delta.height) - 7) / 27))
    }

    func destination(placed: Bool) -> Destination {
        guard lifted else { return .tap }
        // The gutter belongs to the page. Only a deliberate drop on the sheet
        // may put a placed sticker back in its slot.
        if PuffyBookLayout.sheet.contains(point) { return placed ? .sheet : .cancel }
        guard PuffyBookLayout.spread.insetBy(dx: -26, dy: -26).contains(point) else { return .cancel }
        return .page(PuffyBookLayout.normalized(point, scale: scale))
    }
}
