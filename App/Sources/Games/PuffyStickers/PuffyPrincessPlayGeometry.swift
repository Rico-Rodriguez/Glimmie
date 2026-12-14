import Foundation

struct PuffyPrincessPlayLayout {
    let size: CGSize
    var left: CGFloat = 0
    var right: CGFloat = 0
    var top: CGFloat = 0
    var bottom: CGFloat = 0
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
    var wardrobeGridHeight: CGFloat { CGFloat(wardrobeRows) * wardrobeSide + CGFloat(wardrobeRows - 1) * 4 }
    var wardrobeTop: CGFloat {
        wardrobeCenter.y - (wardrobeGridHeight + (wardrobePages > 1 ? 48 : 0)) / 2
    }
    var wardrobePager: CGPoint {
        CGPoint(x: wardrobeCenter.x, y: wardrobeTop + wardrobeGridHeight + 26)
    }
    var wardrobeBounds: CGRect {
        CGRect(x: size.width - dock, y: wardrobeTop - 5, width: dock, height: wardrobeGridHeight + 10)
    }
    func wardrobeSlot(_ id: Int, page: Int) -> CGPoint? {
        let ids = wardrobeIDs(page: page)
        guard ids.contains(id) else { return nil }
        let position = id - ids.lowerBound
        let cell = wardrobeSide + 4
        let column = CGFloat(position % wardrobeColumns)
        let row = CGFloat(position / wardrobeColumns)
        return CGPoint(x: wardrobeCenter.x + (column - CGFloat(wardrobeColumns - 1) / 2) * cell,
                       y: wardrobeTop + wardrobeSide / 2 + row * cell)
    }
    func page(forGarment id: Int) -> Int { max(0, min(wardrobePages - 1, id / wardrobePageSize)) }
    var panel: CGRect {
        let box = CGRect(x: rail + 6, y: 6, width: max(1, size.width - rail - dock - 12),
                         height: max(1, size.height - 12))
        let h = min(box.height, box.width * 0.75)
        return CGRect(x: box.midX - h * 2 / 3, y: box.midY - h / 2, width: h * 4 / 3, height: h)
    }
    var stockPoint: CGPoint { CGPoint(x: size.width - dock / 2, y: size.height * 0.47) }
    var stockSide: CGFloat { dock * 0.87 }
    var stageBackdrop: CGRect {
        let surface = CGRect(x: -left, y: -top, width: size.width + left + right,
                             height: size.height + top + bottom)
        let width = max(surface.width, surface.height * 4 / 3)
        let height = width * 0.75
        return CGRect(x: surface.midX - width / 2, y: surface.midY - height / 2,
                      width: width, height: height)
    }
    var stageArea: CGRect {
        CGRect(x: rail + 6, y: 6, width: max(1, size.width - rail - dock - 12), height: max(1, size.height - 12))
    }
    var seatedSide: CGFloat { min(stageArea.width, stageArea.height) * 0.48 }
    var stockTarget: CGRect {
        CGRect(x: size.width - dock, y: size.height * 0.25, width: dock, height: size.height * 0.44)
    }

    func project(_ rect: CGRect) -> CGRect {
        CGRect(x: panel.minX + rect.minX / 1200 * panel.width,
               y: panel.minY + rect.minY / 900 * panel.height,
               width: rect.width / 1200 * panel.width, height: rect.height / 900 * panel.height)
    }

    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: stageArea.minX + stageArea.width * CGFloat(x), y: stageArea.minY + stageArea.height * CGFloat(y))
    }

    private func clampStage(_ point: CGPoint, scale: Double) -> CGPoint {
        let pad = min(min(stageArea.width, stageArea.height) / 2, seatedSide * CGFloat(scale) / 2 + 0.5)
        return CGPoint(x: min(stageArea.maxX - pad, max(stageArea.minX + pad, point.x)),
                       y: min(stageArea.maxY - pad, max(stageArea.minY + pad, point.y)))
    }

    func stageCenter(x: Double, y: Double, scale: Double = 1) -> CGPoint {
        clampStage(point(x: x, y: y), scale: scale)
    }

    func placement(for point: CGPoint, scale: Double = 1) -> CGPoint {
        let p = clampStage(point, scale: scale)
        return CGPoint(x: (p.x - stageArea.minX) / stageArea.width, y: (p.y - stageArea.minY) / stageArea.height)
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
