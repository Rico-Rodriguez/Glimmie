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
                y: sheet.minY + 100 + CGFloat(id / 2) * 116)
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
    var scale: Double
    var rotation: Double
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

    // Compare successive pairs so a second finger can join and leave without
    // changing the original grab point or jumping across the ±180° seam.
    mutating func transform(from old: CGSize, to new: CGSize) {
        let a = hypot(old.width, old.height), b = hypot(new.width, new.height)
        guard min(a, b) >= 18, a.isFinite, b.isFinite else { return }
        let turn = atan2(old.width * new.height - old.height * new.width, old.width * new.width + old.height * new.height)
        let range = PuffyStickerPlacement.scaleRange
        scale = min(range.upperBound, max(range.lowerBound, scale * Double(b / a)))
        rotation = (rotation + Double(turn) * 180 / .pi + 540).truncatingRemainder(dividingBy: 360) - 180
        peel = 1
    }

    func destination(placed: Bool) -> Destination {
        guard lifted else { return .tap }
        // The gutter belongs to the page. Only a deliberate drop on the sheet
        // may put a placed sticker back in its slot.
        if PuffyBookLayout.sheet.contains(point) { return placed ? .sheet : .cancel }
        guard PuffyBookLayout.spread.insetBy(dx: -26, dy: -26).contains(point) else { return .cancel }
        return .page(PuffyBookLayout.assisted(point, page: page, id: id, scale: scale))
    }
}

extension PuffyBookLayout {
    static func contact(at point: CGPoint, page: PuffyStickerPage, board: PuffyStickerBoard) -> PuffyContact? {
        let pieces = board.placements(on: page)
        var nearest: PuffyContact?
        var best = CGFloat.infinity
        func consider(_ id: Int, center: CGPoint, scale: Double, rotation: Double) {
            let dx = abs(center.x - point.x), dy = abs(center.y - point.y)
            let radius = max(targetSide / 2, stickerSide * CGFloat(scale) * 0.55)
            guard max(dx, dy) <= radius else { return }
            let distance = hypot(dx, dy)
            guard distance < best else { return }
            best = distance
            nearest = PuffyContact(id: id, page: page, origin: center, scale: scale, rotation: rotation)
        }
        for p in pieces.reversed() {
            consider(p.id, center: Self.point(x: p.x, y: p.y), scale: p.scale, rotation: p.rotation)
        }
        for id in PuffyStickerPage.stickerIDs where !pieces.contains(where: { $0.id == id }) {
            consider(id, center: slot(id), scale: 1, rotation: 0)
        }
        return nearest
    }

    // Intentional, page-specific homes for taps and near misses. No required
    // answers. Beyond the small capture radius every free placement wins.
    static func suggestion(page: PuffyStickerPage, id: Int) -> CGPoint {
        let spots: [(Double, Double)]
        switch page {
        case .forest:
            spots = [(0.34,0.68),(0.65,0.69),(0.16,0.83),(0.79,0.83),
                     (0.42,0.28),(0.83,0.51),(0.18,0.36),(0.56,0.85)]
        case .princess:
            spots = [(0.39,0.48),(0.58,0.83),(0.79,0.74),(0.17,0.70),
                     (0.20,0.31),(0.59,0.54),(0.79,0.31),(0.39,0.65)]
        case .salon:
            spots = [(0.18,0.53),(0.30,0.31),(0.63,0.51),(0.81,0.30),
                     (0.28,0.76),(0.74,0.77),(0.56,0.23),(0.43,0.66)]
        }
        let spot = spots[id]
        return point(x: spot.0, y: spot.1)
    }

    static func assisted(_ point: CGPoint, page: PuffyStickerPage, id: Int, scale: Double) -> CGPoint {
        let home = suggestion(page: page, id: id)
        let distance = hypot(home.x - point.x, home.y - point.y)
        return normalized(distance < 22 ? home : point, scale: scale)
    }
}

/// Preserve the existing displacement whenever fingers join or leave. While
/// pinching, translation follows the midpoint so a symmetric pinch stays put.
struct PuffyTranslation {
    private var anchor = CGPoint.zero
    private(set) var delta = CGSize.zero

    private func center(_ first: CGPoint, _ second: CGPoint?) -> CGPoint {
        guard let second else { return first }
        return CGPoint(x: (first.x + second.x) / 2, y: (first.y + second.y) / 2)
    }

    mutating func rebase(_ first: CGPoint, _ second: CGPoint? = nil) {
        let p = center(first, second)
        anchor = CGPoint(x: p.x - delta.width, y: p.y - delta.height)
    }

    mutating func move(_ first: CGPoint, _ second: CGPoint? = nil) {
        let p = center(first, second)
        delta = CGSize(width: p.x - anchor.x, height: p.y - anchor.y)
    }
}
