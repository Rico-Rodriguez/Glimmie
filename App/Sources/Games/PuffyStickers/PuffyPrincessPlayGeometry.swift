import Foundation

struct PuffyPrincessPlayLayout {
    let size: CGSize
    var left: CGFloat = 0
    var right: CGFloat = 0
    var top: CGFloat = 0
    var bottom: CGFloat = 0
    var hasStock: Bool = true

    var tool: CGFloat { min(62, max(44, floor(size.height / 9.0))) }
    var rail: CGFloat { tool + 14 }

    /// Wide full-height glossy vinyl sticker sheet in DESIGN mode (holds all 18 BIG die-cuts on 1 sheet).
    var dock: CGFloat { min(size.width * 0.43, max(206, size.height * 0.54)) }
    var wardrobeColumns: Int { 3 }
    var wardrobePageSize: Int { 18 }
    var wardrobeRows: Int { 6 }
    var wardrobePages: Int { 1 }

    var wardrobeSheetRect: CGRect {
        CGRect(x: size.width - dock, y: 0, width: dock, height: size.height)
    }

    var wardrobeCenter: CGPoint {
        CGPoint(x: wardrobeSheetRect.midX, y: size.height * 0.50)
    }

    var wardrobeSide: CGFloat {
        let columns = CGFloat(wardrobeColumns), rows = CGFloat(wardrobeRows)
        let padX: CGFloat = dock >= 300 ? 18 : 12
        let padY: CGFloat = size.height >= 500 ? 20 : 14
        let gap: CGFloat = dock >= 300 ? 6 : 4
        return floor(min((dock - padX - gap * (columns - 1)) / columns,
                         (size.height - padY - gap * (rows - 1)) / rows))
    }

    var wardrobeGap: CGFloat { dock >= 300 ? 6 : 4 }

    var choiceWidth: CGFloat {
        max(1, min((size.width - rail - 28) / 2, (size.height - 32) * 2 / 3))
    }

    /// Display order is slot-row order: one garment family per row, its
    /// three variants across the columns (ids 0,1,12 / 2,3,13 / ...).
    func wardrobeIDs(page: Int) -> [Int] {
        (0..<6).flatMap { slot in [slot * 2, slot * 2 + 1, 12 + slot] }
    }

    var wardrobeGridHeight: CGFloat {
        CGFloat(wardrobeRows) * wardrobeSide + CGFloat(wardrobeRows - 1) * wardrobeGap
    }
    var wardrobeTop: CGFloat {
        wardrobeCenter.y - wardrobeGridHeight / 2
    }
    var wardrobePager: CGPoint {
        CGPoint(x: wardrobeCenter.x, y: wardrobeTop + wardrobeGridHeight + 26)
    }
    var wardrobeBounds: CGRect {
        CGRect(x: size.width - dock, y: max(0, wardrobeTop - 6), width: dock, height: min(size.height, wardrobeGridHeight + 12))
    }

    func wardrobeSlot(_ id: Int, page: Int) -> CGPoint? {
        guard let position = wardrobeIDs(page: page).firstIndex(of: id) else { return nil }
        let cell = wardrobeSide + wardrobeGap
        let column = CGFloat(position % wardrobeColumns)
        let row = CGFloat(position / wardrobeColumns)
        return CGPoint(x: wardrobeCenter.x + (column - CGFloat(wardrobeColumns - 1) / 2) * cell,
                       y: wardrobeTop + wardrobeSide / 2 + row * cell)
    }

    func page(forGarment id: Int) -> Int { max(0, min(wardrobePages - 1, id / wardrobePageSize)) }

    /// Full-height zero-letterbox dressing chamber between the left tool rail and right glossy sheet.
    var dressingRegion: CGRect {
        CGRect(x: rail, y: 0, width: max(1, size.width - rail - dock), height: size.height)
    }

    /// 4:3 canonical coordinate plane scaled to FULL VIEWPORT HEIGHT (aspectFill across dressingRegion)
    /// so the princess stands tall and heroic with zero pink letterboxing margins.
    var panel: CGRect {
        let region = dressingRegion
        let h = max(region.height, region.width * 0.75)
        let w = h * 4 / 3
        let focusX: CGFloat = region.width < w * 0.65 ? 0.555 : 0.515
        let desiredMinX = region.midX - focusX * w
        let clampedMinX = min(region.minX, max(region.maxX - w, desiredMinX))
        return CGRect(x: clampedMinX, y: region.midY - h / 2, width: w, height: h)
    }

    private var activePeelWidth: CGFloat {
        min(size.width * 0.31, max(144, size.height * 0.37))
    }

    /// Glossy peel-off backing card on the right edge in PLACE mode (tucks away completely when empty).
    var peelDockWidth: CGFloat { hasStock ? activePeelWidth : 0 }
    var stockPoint: CGPoint {
        CGPoint(x: size.width - activePeelWidth / 2, y: size.height * 0.50)
    }
    var stockSide: CGFloat {
        min(activePeelWidth * 0.94, size.height * 0.66)
    }
    var stockTarget: CGRect {
        CGRect(x: size.width - activePeelWidth, y: size.height * 0.12,
               width: activePeelWidth, height: size.height * 0.76)
    }

    /// Full-bleed panoramic backdrop covering the entire viewport + safe-area bleed in PLACE mode.
    var stageBackdrop: CGRect {
        let surface = CGRect(x: -left, y: -top, width: size.width + left + right,
                             height: size.height + top + bottom)
        let width = max(surface.width, surface.height * 4 / 3)
        let height = width * 0.75
        return CGRect(x: surface.midX - width / 2, y: surface.midY - height / 2,
                      width: width, height: height)
    }

    /// Active placement surface in PLACE mode: expands all the way to the right edge when peel dock is tucked.
    var stageArea: CGRect {
        let rightReserve = peelDockWidth > 0 ? peelDockWidth + 6 : 6
        return CGRect(x: rail + 6, y: 6,
                      width: max(1, size.width - rail - rightReserve - 6),
                      height: max(1, size.height - 12))
    }

    var seatedSide: CGFloat { min(stageArea.width, stageArea.height) * 0.52 }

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
        if distance > PuffyContact.peelDeadzone, !moved { axis = atan2(Double(dy), Double(dx)) }
        moved = moved || distance > PuffyContact.peelDeadzone
        if !moved { return }
        let travel = PuffyContact.cappedPeelTravel(side * 0.32)
        progress = max(progress, min(1, max(0, (distance - PuffyContact.peelDeadzone) / travel)))
        pull = CGSize(width: min(0.48, distance / max(1, side)), height: 0)
    }
}
