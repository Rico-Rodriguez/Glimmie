import Foundation

/// Piece IDs are the positions in the original drawing, read left to right.
struct ColoringPuzzle {
    enum Grid: Int, CaseIterable {
        case fourPieces = 2
        case ninePieces = 3
    }

    let grid: Grid
    let tray: [Int]
    private(set) var placed = Set<Int>()

    init(grid: Grid = .fourPieces) {
        self.grid = grid
        let pieces = Array(0..<(grid.rawValue * grid.rawValue))
        let shuffled = pieces.shuffled()
        tray = shuffled == pieces ? Array(pieces.dropFirst()) + [pieces[0]] : shuffled
    }

    var isComplete: Bool { placed.count == tray.count }

    func slot(at point: CGPoint, in board: CGRect) -> Int? {
        guard board.width > 0, board.height > 0, board.contains(point),
              point.x < board.maxX, point.y < board.maxY else { return nil }
        let side = CGFloat(grid.rawValue)
        let column = Int((point.x - board.minX) * side / board.width)
        let row = Int((point.y - board.minY) * side / board.height)
        return row * grid.rawValue + column
    }

    mutating func place(_ piece: Int, at slot: Int?) -> Bool {
        guard tray.indices.contains(piece), slot == piece else { return false }
        return placed.insert(piece).inserted
    }
}
