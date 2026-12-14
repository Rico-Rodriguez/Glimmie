import Foundation

struct PuffyPrincessPlayLayout {
    let size: CGSize
    var tool: CGFloat { min(66, max(44, floor(size.height / 8.6))) }
    var rail: CGFloat { tool + 14 }
    var dock: CGFloat { min(size.width * 0.29, max(100, size.height * 0.28)) }
    var wardrobeColumns: Int { dock >= 147 ? 3 : 2 }
    var wardrobePageSize: Int { wardrobeColumns == 3 ? 18 : 12 }
    var wardrobeRows: Int { wardrobePageSize / wardrobeColumns }
    var wardrobePages: Int { (18 + wardrobePageSize - 1) / wardrobePageSize }
    var wardrobeCenter: CGPoint {
        CGPoint(x: stockPoint.x, y: size.height * 0.49)
    }
    var wardrobeSide: CGFloat {
        let columns = CGFloat(wardrobeColumns), rows = CGFloat(wardrobeRows)
        let pageControl: CGFloat = wardrobePages > 1 ? 48 : 0
        return floor(min((dock - 8 - 4 * (columns - 1)) / columns,
                         (size.height - 12 - pageControl - 4 * (rows - 1)) / rows))
    }
    var choiceWidth: CGFloat {
        max(1, min((size.width - rail - 28) / 2, (size.height - 32) * 2 / 3))
    }
    func wardrobeIDs(page: Int) -> Range<Int> {
        let index = max(0, min(wardrobePages - 1, page))
        let start = index * wardrobePageSize
        return start..<min(18, start + wardrobePageSize)
    }
    var panel: CGRect {
        let box = CGRect(x: rail + 6, y: 6, width: max(1, size.width - rail - dock - 12),
                         height: max(1, size.height - 12))
        let h = min(box.height, box.width * 0.75)
        return CGRect(x: box.midX - h * 2 / 3, y: box.midY - h / 2, width: h * 4 / 3, height: h)
    }
    var stockPoint: CGPoint { CGPoint(x: size.width - dock / 2, y: size.height * 0.47) }
    var stockSide: CGFloat { dock * 0.87 }
    var seatedSide: CGFloat { panel.height * 0.48 }
    var stockTarget: CGRect {
        CGRect(x: size.width - dock, y: size.height * 0.25, width: dock, height: size.height * 0.44)
    }

    func project(_ rect: CGRect) -> CGRect {
        CGRect(x: panel.minX + rect.minX / 1200 * panel.width,
               y: panel.minY + rect.minY / 900 * panel.height,
               width: rect.width / 1200 * panel.width, height: rect.height / 900 * panel.height)
    }

    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: panel.minX + panel.width * CGFloat(x), y: panel.minY + panel.height * CGFloat(y))
    }

    func placement(for point: CGPoint) -> CGPoint {
        // Keep the complete square cutout in reach and on the play plate.
        let pad = seatedSide * 0.50 + 0.5
        let x = min(panel.maxX - pad, max(panel.minX + pad, point.x))
        let y = min(panel.maxY - pad, max(panel.minY + pad, point.y))
        return CGPoint(x: (x - panel.minX) / panel.width, y: (y - panel.minY) / panel.height)
    }
}

struct PuffyPrincessGrip {
    let start: CGPoint
    let origin: CGPoint
    let side: CGFloat
    private(set) var point: CGPoint
    private(set) var progress: CGFloat = 0
    private(set) var moved = false
    private(set) var pull = CGSize.zero
    private(set) var axis = 0.0

    init(start: CGPoint, origin: CGPoint, side: CGFloat, initialAxis: Double = 0) {
        self.start = start
        self.origin = origin
        self.side = side
        self.point = origin
        self.axis = initialAxis
    }

    var edgeGrip: CGFloat { min(0.48, hypot(start.x - origin.x, start.y - origin.y) / max(1, side)) }

    mutating func follow(_ finger: CGPoint) {
        guard finger.x.isFinite, finger.y.isFinite else { return }
        let dx = finger.x - start.x, dy = finger.y - start.y
        let distance = hypot(dx, dy)
        point = CGPoint(x: origin.x + dx, y: origin.y + dy)
        if distance > 6, !moved { axis = atan2(Double(dy), Double(dx)) }
        moved = moved || distance > 6
        if !moved { return }
        let limit = max(20, side * 0.32)
        progress = max(progress, min(1, max(0, (distance - 6) / (limit - 6))))
        pull = CGSize(width: min(0.48, distance / max(1, side)), height: 0)
    }
}
