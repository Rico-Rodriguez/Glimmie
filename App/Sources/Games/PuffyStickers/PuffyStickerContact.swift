import Foundation

/// Local coordinates are device points. Art bleeds beyond the safe rectangle,
/// while contacts, placements and controls stay clear of system cutouts.
struct PuffyBookLayout: Equatable {
    let size: CGSize
    let left: CGFloat
    let right: CGFloat
    let top: CGFloat
    let bottom: CGFloat
    var mannequin = false
    var denseCount = 0
    var stockFolded = false

    init(size: CGSize, left: CGFloat = 0, right: CGFloat = 0, top: CGFloat = 0, bottom: CGFloat = 0) {
        self.size = size
        self.left = left
        self.right = right
        self.top = top
        self.bottom = bottom
    }

    func chooserCardWidth(count: Int, columns: Int) -> CGFloat {
        let rows = CGFloat((count + columns - 1) / columns)
        let available = size.height - button - 12 - 10 * (rows - 1)
        let byHeight = available / (rows * 0.76)
        let byWidth = (size.width - 48) / CGFloat(columns) - 10
        return max(1, min(byHeight, byWidth).rounded(.down))
    }

    // Reserve space for all editing tools even before a selection appears.
    // Compact windows retain the scene grid instead of a duplicate next button.
    var showsNext: Bool { size.height >= 320 }
    var toolCount: CGFloat { showsNext || dense ? 7 : 6 }
    var button: CGFloat { min(72, max(44, floor((size.height - 36) / toolCount))) }
    var gap: CGFloat { min(5, max(0, (size.height - 6 - button * toolCount) / (toolCount - 1))) }
    var dense: Bool { denseCount >= 15 }
    var denseRows: Int { max(1, (denseCount + 3) / 4) }
    var densePitch: CGFloat {
        max(1, floor(min((size.height - 16) / CGFloat(denseRows), (size.width * 0.43 - 16) / 4)))
    }
    var dockWidth: CGFloat {
        // Non-dense sheets are a 2-column x 4-row grid (8 stickers first
        // screen), so the dock is two sticker pitches wide.
        dense ? 4 * densePitch + 16 : max(96, min(288, size.width * 0.27, size.height * 0.40))
    }
    var dotSide: CGFloat { min(6, (dockWidth - 32) / 8) }
    var row: CGFloat { (size.height - button - 12) / 4 }
    var targetSide: CGFloat { dense ? densePitch : max(44, min(row, dockWidth / 2 - 4)) }
    var stickerSide: CGFloat { targetSide * (dense ? 0.98 : 0.97) }
    var stockSpread: PuffyStockSpread {
        let inset: CGFloat = 9
        let origin = button + 14 + inset
        return PuffyStockSpread(rect: CGRect(x: origin, y: inset,
            width: max(1, size.width - origin - inset), height: max(1, size.height - 2 * inset)),
                                count: denseCount)
    }
    var sheet: CGRect {
        let width = stockFolded && dense ? 0 : dockWidth
        return CGRect(x: size.width - width, y: 0, width: width, height: size.height)
    }
    var scenery: CGRect {
        CGRect(x: -left, y: -top, width: sheet.minX + left + (stockFolded && dense ? right : 0),
               height: size.height + top + bottom)
    }
    var spread: CGRect {
        let rail = button + 14
        let available = CGRect(x: rail, y: 0, width: max(1, sheet.minX - rail - 3), height: size.height)
        guard mannequin else { return available }
        let height = min(available.height, available.width * 0.75)
        let width = height * 4 / 3
        return CGRect(x: available.midX - width / 2, y: available.midY - height / 2, width: width, height: height)
    }

    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: spread.minX + CGFloat(x) * spread.width, y: spread.minY + CGFloat(y) * spread.height)
    }

    func center(_ p: PuffyStickerPlacement, page: PuffyStickerPage? = nil) -> CGPoint {
        let visual = page.map { visualScale(p.scale, page: $0, id: p.id) } ?? p.scale
        let safe = normalized(point(x: p.x, y: p.y), scale: visual)
        return point(x: Double(safe.x), y: Double(safe.y))
    }

    func scaleBasis(page: PuffyStickerPage, id: Int) -> Double {
        guard mannequin else { return 1 }
        let wearable = PuffyMannequinSnap.target(stickerID: id, boardID: page.rawValue)?.side
        let decoration = dense ? page.sheet?.sticker(id)?.side : nil
        guard let side = wearable ?? decoration else { return 1 }
        return max(0.01, side * Double(spread.height / stickerSide))
    }

    func visualScale(_ stored: Double, page: PuffyStickerPage, id: Int) -> Double {
        stored * scaleBasis(page: page, id: id)
    }

    func normalized(_ point: CGPoint, scale: Double = 1.24) -> CGPoint {
        let inset = min(ceil(stickerSide * CGFloat(scale) / sqrt(CGFloat(2))) + 2,
                        min(spread.width, spread.height) / 2)
        let x = min(spread.maxX - inset, max(spread.minX + inset, point.x))
        let y = min(spread.maxY - inset, max(spread.minY + inset, point.y))
        return CGPoint(x: (x - spread.minX) / spread.width, y: (y - spread.minY) / spread.height)
    }

    func mannequinAnchor(id: Int, page: PuffyStickerPage, at p: CGPoint) -> PuffyMannequinSnap.Anchor? {
        let panel = spread
        guard mannequin, panel.contains(p), panel.width > 0, panel.height > 0 else { return nil }
        return PuffyMannequinSnap.anchor(stickerID: id, boardID: page.rawValue,
                                        x: Double((p.x - panel.minX) / panel.width),
                                        y: Double((p.y - panel.minY) / panel.height))
    }

    func slot(_ id: Int) -> CGPoint {
        if dense {
            let index = min(max(0, id), denseCount - 1)
            let row = index / 4, column = index % 4
            let rowCount = min(4, denseCount - row * 4)
            return CGPoint(x: sheet.midX + (CGFloat(column) - CGFloat(rowCount - 1) / 2) * densePitch,
                           y: size.height / 2 + (CGFloat(row) - CGFloat(denseRows - 1) / 2) * densePitch)
        }
        let position = max(0, id) % PuffySheet.bankSize
        return CGPoint(x: sheet.midX + (CGFloat(position % 2) - 0.5) * (dockWidth / 2),
                       y: 6 + (CGFloat(position / 2) + 0.5) * row)
    }
}

/// Stock inspection is a presentation plane, never a placement coordinate system.
struct PuffyStockSpread {
    let rect: CGRect
    let count: Int
    let columns: Int
    let rows: Int
    let pitch: CGFloat

    init(rect: CGRect, count: Int) {
        self.rect = rect
        self.count = max(1, count)
        let count = max(1, count)
        var best = (columns: 1, rows: count, pitch: CGFloat.zero)
        for columns in min(4, count)...min(10, count) {
            let rows = (count + columns - 1) / columns
            let pitch = floor(min(rect.width / CGFloat(columns), rect.height / CGFloat(rows)))
            if pitch > best.pitch { best = (columns, rows, pitch) }
        }
        self.columns = best.columns
        self.rows = best.rows
        self.pitch = max(1, best.pitch)
    }

    func slot(_ index: Int) -> CGPoint {
        let index = min(count - 1, max(0, index))
        let row = index / columns
        let inRow = min(columns, count - row * columns)
        return CGPoint(x: rect.midX + (CGFloat(index % columns) - CGFloat(inRow - 1) / 2) * pitch,
                       y: rect.midY + (CGFloat(row) - CGFloat(rows - 1) / 2) * pitch)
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
    var grip = CGSize.zero
    var pickupScale: Double?
    var scaleBasis: Double = 1
    /// Finger travel before the curl starts, and the travel that fully
    /// detaches. Capped to 38-42pt so big stickers let go as readily as
    /// small ones instead of needing a long drag.
    static let peelDeadzone: CGFloat = 4
    static let peelTravelRange: ClosedRange<CGFloat> = 38...42
    static func cappedPeelTravel(_ raw: CGFloat) -> CGFloat {
        raw.isFinite ? min(peelTravelRange.upperBound, max(peelTravelRange.lowerBound, raw)) : 40
    }
    var peelTravel: CGFloat = 40
    private(set) var held = false
    private(set) var expansion: CGFloat = 0
    private(set) var edgeAngle: Double = .pi
    private(set) var translation: CGSize = .zero
    private(set) var peel: CGFloat = 0
    var lifted: Bool { peel > 0 }
    var detached: Bool { peel >= 1 }

    /// If the final platform sample is the first to cross lift, show a brief
    /// anchored peel after a valid durable release rather than skipping it.
    func needsReleaseReplay(wasLifted: Bool, reduceMotion: Bool) -> Bool {
        lifted && !wasLifted && !reduceMotion
    }

    var finger: CGPoint {
        CGPoint(x: origin.x + translation.width + grip.width, y: origin.y + translation.height + grip.height)
    }

    // Growth around the finger keeps the grabbed ear in contact. Freeze the
    // correction after release so a pinch still translates about its midpoint.
    var point: CGPoint {
        CGPoint(x: origin.x + translation.width - grip.width * expansion,
                y: origin.y + translation.height - grip.height * expansion)
    }

    mutating func follow(_ delta: CGSize) {
        guard delta.width.isFinite, delta.height.isFinite else { return }
        if !lifted {
            let v = hypot(grip.width, grip.height) > 9 ? grip : delta
            if v != .zero { edgeAngle = Double(atan2(v.height, v.width)) }
        }
        translation = delta
        // Never reattach on the way back through the starting point.
        guard !detached else { return }
        let travel = max(0, hypot(delta.width, delta.height) - Self.peelDeadzone)
        let progress = min(1, travel / Self.cappedPeelTravel(peelTravel))
        peel = max(peel, held ? 0.57 + 0.43 * progress : progress)
        if let pickupScale {
            let growth = held ? (peel - 0.57) / 0.43 : peel
            scale = 1 + (pickupScale - 1) * Double(growth)
            expansion = CGFloat(scale - 1)
        }
    }

    func localPull(side: CGFloat) -> CGSize {
        guard !detached else { return .zero }
        let displacement = CGSize(width: point.x - origin.x, height: point.y - origin.y)
        let length = hypot(displacement.width, displacement.height)
        let gain = min(1 / CGFloat(scale), side * 0.23 / max(1, length))
        let x = displacement.width * gain, y = displacement.height * gain
        let cosine = CGFloat(cos(edgeAngle)), sine = CGFloat(sin(edgeAngle))
        return CGSize(width: x * cosine + y * sine, height: y * cosine - x * sine)
    }

    mutating func holdEdge() {
        guard !lifted else { return }
        if grip != .zero { edgeAngle = Double(atan2(grip.height, grip.width)) }
        held = true
        peel = 0.57
    }

    // Compare successive pairs so a second finger can join and leave without
    // changing the original grab point or jumping across the ±180° seam.
    mutating func transform(from old: CGSize, to new: CGSize) {
        let a = hypot(old.width, old.height), b = hypot(new.width, new.height)
        guard min(a, b) >= 18, a.isFinite, b.isFinite else { return }
        let turn = atan2(old.width * new.height - old.height * new.width, old.width * new.width + old.height * new.height)
        let range = PuffyStickerPlacement.scaleRange(on: page)
        scale = min(range.upperBound * scaleBasis, max(range.lowerBound * scaleBasis, scale * Double(b / a)))
        rotation = (rotation + Double(turn) * 180 / .pi + 540).truncatingRemainder(dividingBy: 360) - 180
        peel = 1
    }

    func overSheet(in book: PuffyBookLayout) -> Bool {
        guard !(book.dense && book.stockFolded) else { return false }
        // A child holding the rightmost edge can reach the sheet with a
        // fingertip while the center is still a full radius away.
        let inner = book.sheet.insetBy(dx: 8, dy: 0)
        return book.sheet.contains(point) || inner.contains(finger)
    }

    func destination(placed: Bool, in book: PuffyBookLayout) -> Destination {
        guard lifted, detached || hypot(translation.width, translation.height) > 7 else { return .tap }
        // A corner curl is reversible until the adhesive lets go.
        guard detached else { return .cancel }
        // The gutter belongs to the page. Only a deliberate drop on the sheet
        // may put a placed sticker back in its slot.
        if placed && overSheet(in: book) { return .sheet }
        if book.sheet.contains(point) { return .cancel }
        guard book.spread.insetBy(dx: -26, dy: -26).contains(point) else { return .cancel }
        return .page(book.assisted(point, page: page, id: id, scale: scale))
    }
}

extension PuffyBookLayout {
    func contact(at point: CGPoint, page: PuffyStickerPage, board: PuffyStickerBoard, visible: [Int]) -> PuffyContact? {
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
            nearest = PuffyContact(id: id, page: page, origin: center, scale: scale, rotation: rotation,
                                   grip: CGSize(width: point.x - center.x, height: point.y - center.y),
                                   peelTravel: PuffyContact.cappedPeelTravel(stickerSide * CGFloat(scale) * 0.39))
        }
        for p in pieces.reversed() {
            consider(p.id, center: self.center(p, page: page), scale: visualScale(p.scale, page: page, id: p.id), rotation: p.rotation)
        }
        let stock = dense && stockFolded ? [] : visible
        for (index, id) in stock.enumerated() where !pieces.contains(where: { $0.id == id }) {
            // The diecut centers used by pickup must be the same physical
            // catalog slots used by the unpeeled sheet and the return flight.
            let slotIndex = dense ? (page.order.firstIndex(of: id) ?? index) : index
            consider(id, center: slot(slotIndex), scale: 1, rotation: 0)
            if nearest?.id == id { nearest?.pickupScale = suggestedScale(page: page, id: id) }
        }
        if let id = nearest?.id { nearest?.scaleBasis = scaleBasis(page: page, id: id) }
        return nearest
    }

    func suggestedScale(page: PuffyStickerPage, id: Int) -> Double {
        if mannequin { return scaleBasis(page: page, id: id) }
        guard let item = page.sheet?.sticker(id) else { return 1 }
        let ratio = item.side * Double(min(spread.width, spread.height) / stickerSide)
        let limits = PuffyStickerPlacement.scaleRange(on: page)
        return min(limits.upperBound, max(limits.lowerBound, ratio))
    }

    func suggestion(page: PuffyStickerPage, id: Int) -> CGPoint {
        if mannequin {
            // Tapping takes the piece out without silently dressing the doll.
            return point(x: id.isMultiple(of: 2) ? 0.21 : 0.79, y: 0.19 + Double(id / 2) * 0.12)
        }
        if let item = page.sheet?.sticker(id) {
            return point(x: item.x, y: item.y)
        }
        let cell = id - 12
        return point(x: 0.12 + Double(cell % 5) * 0.19, y: 0.16 + Double(cell / 5) * 0.225)
    }

    func assisted(_ point: CGPoint, page: PuffyStickerPage, id: Int, scale: Double) -> CGPoint {
        if mannequin { return normalized(point, scale: scale) }
        let home = suggestion(page: page, id: id)
        let distance = hypot(home.x - point.x, home.y - point.y)
        return normalized(distance < 22 ? home : point, scale: scale)
    }
}

/// Require intent once per two-finger sequence. Compare with the first pair
/// until the threshold, then send every delta, including fine reversals.
struct PuffyPinch {
    private var previous: CGSize?
    private var started = false

    mutating func begin(_ vector: CGSize?) {
        previous = vector
        started = false
    }

    mutating func advance(_ vector: CGSize?) -> CGSize? {
        guard let vector, let previous,
              min(hypot(vector.width, vector.height), hypot(previous.width, previous.height)) >= 18 else {
            begin(vector)
            return nil
        }
        guard started || hypot(vector.width - previous.width, vector.height - previous.height) >= 4 else {
            return nil
        }
        started = true
        self.previous = vector
        return previous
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
