import SwiftUI

/// A two-sided puzzle table inside the coloring gallery's existing DesignCanvas.
struct ColoringPuzzleView: View {
    let image: CGImage
    let close: () -> Void

    @State private var puzzle = ColoringPuzzle()
    @State private var selected: Int?
    @State private var dragPoint: CGPoint?
    @State private var burstID = 0
    @State private var burstPoint: CGPoint?
    @State private var showGuide = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let board = CGRect(x: 10, y: 16, width: 560, height: 420)
    private let tray = CGRect(x: 614, y: 100, width: 336, height: 252)

    var body: some View {
        VStack(spacing: 24) {
            controls
            table
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream.ignoresSafeArea())
    }

    private var controls: some View {
        HStack(spacing: 18) {
            ColoringButton(icon: "chevron.backward", tint: Theme.lilac, action: close)
                .accessibilityLabel("Back to picture")
            Spacer()
            ForEach(ColoringPuzzle.Grid.allCases, id: \.self) { grid in
                let four = grid == .fourPieces
                ColoringButton(icon: four ? "square.grid.2x2.fill" : "square.grid.3x3.fill",
                               tint: Theme.lilac, selected: puzzle.grid == grid) {
                    if puzzle.grid != grid { restart(grid) }
                }
                .accessibilityLabel(four ? "Four pieces" : "Nine pieces")
            }
            Spacer()
            ColoringButton(icon: showGuide ? "eye.fill" : "eye.slash.fill", tint: Theme.sky) {
                showGuide.toggle()
            }
            .accessibilityLabel(showGuide ? "Hide picture guide" : "Show picture guide")
        }
        .frame(width: 940)
    }

    private var table: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16).fill(.white)
                .frame(width: board.width + 12, height: board.height + 12)
                .position(x: board.midX, y: board.midY)
                .shadow(color: Theme.ink.opacity(0.18), radius: 6, y: 3)
            ForEach(puzzle.tray.indices, id: \.self) { slot in
                boardCell(slot)
            }
            ForEach(Array(puzzle.tray.enumerated()), id: \.element) { index, piece in
                trayPiece(piece, at: index)
            }
            if let selected, let dragPoint {
                pieceImage(selected, size: cell(selected, in: board).size)
                    .overlay(Rectangle().strokeBorder(.white, lineWidth: 4))
                    .shadow(radius: 5)
                    .position(dragPoint)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            if puzzle.isComplete {
                ColoringButton(icon: "arrow.clockwise", tint: Theme.mint, size: 90) { restart(puzzle.grid) }
                    .accessibilityLabel("Mix the puzzle again")
                    .position(x: tray.midX, y: tray.midY)
            }
            if burstID > 0, let burstPoint, !reduceMotion {
                SparkleBurst(
                    colors: [.white, Theme.lemon, Theme.pink, Theme.mint],
                    count: puzzle.isComplete ? 18 : 10,
                    radius: puzzle.isComplete ? 220 : 120
                )
                .id(burstID)
                .position(burstPoint)
                .allowsHitTesting(false)
            }
        }
        .frame(width: 964, height: 452, alignment: .topLeading)
        .coordinateSpace(name: "coloringPuzzle")
    }

    private func boardCell(_ slot: Int) -> some View {
        let rect = cell(slot, in: board)
        let placed = puzzle.placed.contains(slot)
        return Button {
            if let selected { place(selected, at: slot) }
        } label: {
            pieceImage(slot, size: rect.size)
                .opacity(placed ? 1 : (showGuide ? 0.24 : 0))
                .frame(width: rect.width, height: rect.height)
                .overlay(Rectangle().strokeBorder(Theme.ink.opacity(puzzle.isComplete ? 0 : 0.2)))
                .overlay {
                    if showGuide && selected == slot && dragPoint == nil {
                        Rectangle().strokeBorder(Theme.pink, style: StrokeStyle(lineWidth: 4, dash: [10, 6]))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Space \(slot + 1)")
        .accessibilityHidden(placed)
        .allowsHitTesting(!placed)
        .position(x: rect.midX, y: rect.midY)
    }

    @ViewBuilder private func trayPiece(_ piece: Int, at index: Int) -> some View {
        if !puzzle.placed.contains(piece) {
            let rect = cell(index, in: tray).insetBy(dx: 5, dy: 5)
            let held = selected == piece
            Button {
                selected = piece
            } label: {
                pieceImage(piece, size: rect.size)
                    .overlay(Rectangle().strokeBorder(held ? Theme.pink : .white, lineWidth: held ? 5 : 3))
                    .shadow(color: Theme.ink.opacity(0.25), radius: 3, y: 3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Picture piece \(piece + 1)")
            .accessibilityAddTraits(held ? .isSelected : [])
            .simultaneousGesture(DragGesture(minimumDistance: 6, coordinateSpace: .named("coloringPuzzle"))
                .onChanged { value in
                    selected = piece
                    dragPoint = FingerLift.point(value.location, lift: FingerLift.item, top: 12, bottom: 444, width: 964)
                }
                .onEnded { value in
                    let lifted = dragPoint ?? FingerLift.point(value.location, lift: FingerLift.item, top: 12, bottom: 444, width: 964)
                    dragPoint = nil
                    place(piece, at: puzzle.slot(at: lifted, in: board))
                })
            .position(x: rect.midX, y: rect.midY)
            .opacity(held && dragPoint != nil ? 0.2 : 1)
        }
    }

    private func cell(_ index: Int, in rect: CGRect) -> CGRect {
        let side = puzzle.grid.rawValue
        let width = rect.width / CGFloat(side), height = rect.height / CGFloat(side)
        return CGRect(x: rect.minX + CGFloat(index % side) * width,
                      y: rect.minY + CGFloat(index / side) * height,
                      width: width, height: height)
    }

    private func pieceImage(_ piece: Int, size: CGSize) -> some View {
        let side = puzzle.grid.rawValue
        return Image(decorative: image, scale: 1)
            .resizable()
            .frame(width: size.width * CGFloat(side), height: size.height * CGFloat(side))
            .offset(x: -CGFloat(piece % side) * size.width, y: -CGFloat(piece / side) * size.height)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .clipped()
            .contentShape(Rectangle())
    }

    private func place(_ piece: Int, at slot: Int?) {
        if puzzle.place(piece, at: slot) {
            selected = nil
            if let slot {
                let r = cell(slot, in: board)
                burstPoint = puzzle.isComplete ? CGPoint(x: board.midX, y: board.midY) : CGPoint(x: r.midX, y: r.midY)
                burstID += 1
            }
            Sound.shared.tap()
            Sound.shared.play(puzzle.isComplete ? .fanfare : .pop, volume: 0.65)
        } else {
            Sound.shared.play(.boing, volume: 0.35)
        }
    }

    private func restart(_ grid: ColoringPuzzle.Grid) {
        selected = nil
        dragPoint = nil
        burstPoint = nil
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            puzzle = ColoringPuzzle(grid: grid)
        }
    }
}
