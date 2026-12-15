import Foundation

/// Final-outcome gate only. While a gesture is in progress its render and
/// hover never make write decisions or alter the saved wardrobe.
enum PuffyPrincessGarmentDrop {
    enum Intent: Equatable { case tap, seat, restock, cancel }

    static func intent(id: Int, fromBody: Bool, grip: PuffyPrincessGrip,
                       finger: CGPoint, layout: PuffyPrincessPlayLayout) -> Intent {
        guard let slot = PuffyPrincessDesign.garmentSlot(id),
              finger.x.isFinite, finger.y.isFinite,
              layout.size.width.isFinite, layout.size.height.isFinite,
              layout.size.width > 0, layout.size.height > 0 else { return .cancel }
        var end = grip
        end.follow(finger)
        guard end.moved else { return .tap }
        guard end.progress >= 1 else { return .cancel }

        if fromBody {
            let dock = CGRect(x: layout.size.width - layout.dock, y: 0,
                              width: layout.dock, height: layout.size.height).insetBy(dx: 4, dy: 4)
            return dock.contains(finger) || dock.contains(end.point) ? .restock : .cancel
        }

        let plane = layout.panel
        for point in [end.point, finger] where plane.contains(point) {
            let x = Double((point.x - plane.minX) / plane.width)
            let y = Double((point.y - plane.minY) / plane.height)
            if PuffyMannequinSnap.anchor(stickerID: slot * 2, boardID: "sun-court", x: x, y: y) != nil {
                return .seat
            }
        }
        return .cancel
    }
}
