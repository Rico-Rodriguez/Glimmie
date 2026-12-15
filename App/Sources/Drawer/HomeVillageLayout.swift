import CoreGraphics
import Foundation

/// Pure-geometry layout engine for both the full-viewport Storybook Village and the
/// All-Worlds Picture Shelf Picker. Every cottage and card seats directly on a baseline.
struct HomeVillageLayout: Equatable {
    let size: CGSize

    /// Vertical baseline where every cottage doorstep sits (`75.5%` of stage height).
    static let pathBaselineRatio: CGFloat = 0.755
    /// Vertical path anchor (`74%` of 4:3 backdrop image height) so cottages align across aspect ratios.
    static let backdropPathAnchorY: CGFloat = 0.74
    /// Portrait aspect ratio (`height / width`) matching `512x640` RGBA cottage cutouts.
    static let cottageAspect: CGFloat = 1.25
    static let maxCottageWidth: CGFloat = 240

    static func chromeHeight(for totalSize: CGSize) -> CGFloat {
        totalSize.height >= 500 ? 74 : 58
    }

    var doorFoot: CGFloat { size.height * Self.pathBaselineRatio }

    func cottageGap(count: Int) -> CGFloat {
        _ = count
        return max(8, min(26, size.width * 0.018))
    }

    func cottageSize(count: Int) -> CGSize {
        let n = max(1, count)
        let sideMargin = max(14, size.width * 0.032)
        let gap = cottageGap(count: n)
        let maxWByWidth = (size.width - sideMargin * 2 - gap * CGFloat(n - 1)) / CGFloat(n)
        let maxWByHeight = (size.height * (Self.pathBaselineRatio - 0.10)) / Self.cottageAspect
        let w = max(44, min(Self.maxCottageWidth, maxWByWidth, maxWByHeight)).rounded(.down)
        return CGSize(width: w, height: (w * Self.cottageAspect).rounded(.down))
    }

    func cottageRect(at index: Int, count: Int) -> CGRect {
        let n = max(1, count)
        let cSize = cottageSize(count: n)
        let gap = cottageGap(count: n)
        let rowWidth = CGFloat(n) * cSize.width + CGFloat(max(0, n - 1)) * gap
        let startX = (size.width - rowWidth) * 0.5
        let x = startX + CGFloat(index) * (cSize.width + gap)
        let y = doorFoot - cSize.height
        return CGRect(x: x, y: y, width: cSize.width, height: cSize.height)
    }

    func cottageCenter(at index: Int, count: Int) -> CGPoint {
        let rect = cottageRect(at: index, count: count)
        return CGPoint(x: rect.midX, y: rect.midY)
    }

    /// Seated interactive puppy mascot below the footpath in the foreground grass verge.
    var mascotRect: CGRect {
        let side = min(132, max(54, size.height * 0.225))
        let bottom = size.height - max(4, size.height * 0.012)
        return CGRect(
            x: size.width * 0.5 - side * 0.5,
            y: bottom - side,
            width: side,
            height: side
        )
    }

    /// Path-anchored aspect-fill rectangle keeping the cobblestone/boardwalk ground plane steady across iPad & iPhone.
    static func backdropDrawRect(imageSize: CGSize, in bounds: CGRect) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else { return bounds }
        let scale = max(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        let x = bounds.midX - w * 0.5
        let y = bounds.minY - (h - bounds.height) * backdropPathAnchorY
        return CGRect(x: x, y: y, width: w, height: h)
    }

    static func ordered(_ available: [String]) -> [String] {
        let canonical = HomeNeighborhood.allOrderedRoomIDs.filter { available.contains($0) }
        let extras = available.filter { !HomeNeighborhood.allOrderedRoomIDs.contains($0) }
        return canonical + extras
    }

    static func neighborhood(for id: String) -> HomeNeighborhood? {
        HomeNeighborhood.neighborhood(for: id)
    }
}

/// Zero-scroll wooden bookshelf layout for the All-Worlds Picture Picker across iPad & compact landscape phones.
struct ShelfGridLayout: Equatable {
    struct Row: Equatable {
        let neighborhood: HomeNeighborhood?
        let roomIDs: [String]
    }

    let size: CGSize
    let rows: [Row]
    let showLaneBookmarks: Bool
    let cardSize: CGSize
    let sidePadding: CGFloat
    let topPadding: CGFloat
    let rowGap: CGFloat
    let colGap: CGFloat
    let plankHeight: CGFloat
    let bookmarkWidth: CGFloat
    let bookmarkGap: CGFloat

    init(size: CGSize, orderedIDs: [String] = HomeNeighborhood.allOrderedRoomIDs) {
        self.size = size
        let compact = size.height < 480
        self.showLaneBookmarks = !compact

        if compact {
            let first = Array(orderedIDs.prefix(6))
            let second = Array(orderedIDs.dropFirst(6).prefix(6))
            let third = Array(orderedIDs.dropFirst(12))
            self.rows = [first, second, third]
                .filter { !$0.isEmpty }
                .map { Row(neighborhood: nil, roomIDs: $0) }
        } else {
            let available = Set(orderedIDs)
            var built = HomeNeighborhood.allCases.compactMap { lane -> Row? in
                let ids = lane.roomIDs.filter { available.contains($0) }
                return ids.isEmpty ? nil : Row(neighborhood: lane, roomIDs: ids)
            }
            let covered = Set(built.flatMap(\.roomIDs))
            let extras = orderedIDs.filter { !covered.contains($0) }
            if !extras.isEmpty {
                built.append(Row(neighborhood: nil, roomIDs: extras))
            }
            self.rows = built
        }

        let rowCount = max(1, rows.count)
        let maxCols = max(1, rows.map(\.roomIDs.count).max() ?? 1)
        let sidePad: CGFloat = compact ? 12 : 22
        let topPad: CGFloat = compact ? 10 : 14
        let bottomPad: CGFloat = compact ? 10 : 14
        let plankH: CGFloat = compact ? 9 : 14
        let rGap: CGFloat = compact ? 7 : 12
        let cGap: CGFloat = compact ? 8 : 16
        let bmW: CGFloat = compact ? 0 : 72
        let bmGap: CGFloat = compact ? 0 : 14

        let availW = size.width - sidePad * 2 - bmW - bmGap - cGap * CGFloat(max(0, maxCols - 1))
        let availH = size.height - topPad - bottomPad - CGFloat(rowCount) * plankH - CGFloat(max(0, rowCount - 1)) * rGap
        let maxW = availW / CGFloat(maxCols)
        let maxH = availH / CGFloat(rowCount)
        let side = max(44, min(148, maxW, maxH)).rounded(.down)

        self.cardSize = CGSize(width: side, height: side)
        self.sidePadding = sidePad
        self.topPadding = topPad
        self.rowGap = rGap
        self.colGap = cGap
        self.plankHeight = plankH
        self.bookmarkWidth = bmW
        self.bookmarkGap = bmGap
    }

    var totalContentHeight: CGFloat {
        let r = rows.count
        guard r > 0 else { return 0 }
        return CGFloat(r) * (cardSize.height + plankHeight) + CGFloat(max(0, r - 1)) * rowGap
    }

    func rowTopY(_ rowIndex: Int) -> CGFloat {
        let startY = max(topPadding, (size.height - totalContentHeight) * 0.5)
        return startY + CGFloat(rowIndex) * (cardSize.height + plankHeight + rowGap)
    }

    func cardRect(row rowIndex: Int, column colIndex: Int) -> CGRect {
        let row = rows[rowIndex]
        let cardsW = CGFloat(row.roomIDs.count) * cardSize.width + CGFloat(max(0, row.roomIDs.count - 1)) * colGap
        let totalRowW = (showLaneBookmarks && row.neighborhood != nil ? bookmarkWidth + bookmarkGap : 0) + cardsW
        let rowStartX = (size.width - totalRowW) * 0.5
        let cardsStartX = rowStartX + (showLaneBookmarks && row.neighborhood != nil ? bookmarkWidth + bookmarkGap : 0)
        let x = cardsStartX + CGFloat(colIndex) * (cardSize.width + colGap)
        let y = rowTopY(rowIndex)
        return CGRect(x: x, y: y, width: cardSize.width, height: cardSize.height)
    }

    func bookmarkRect(row rowIndex: Int) -> CGRect? {
        let row = rows[rowIndex]
        guard showLaneBookmarks, row.neighborhood != nil else { return nil }
        let cardsW = CGFloat(row.roomIDs.count) * cardSize.width + CGFloat(max(0, row.roomIDs.count - 1)) * colGap
        let totalRowW = bookmarkWidth + bookmarkGap + cardsW
        let rowStartX = (size.width - totalRowW) * 0.5
        let y = rowTopY(rowIndex) + (cardSize.height - bookmarkWidth) * 0.5
        return CGRect(x: rowStartX, y: y, width: bookmarkWidth, height: bookmarkWidth)
    }
}
