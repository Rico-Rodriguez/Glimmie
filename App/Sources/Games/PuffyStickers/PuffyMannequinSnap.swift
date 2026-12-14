import Foundation

/// Center and hit envelope in the original 1200×900 board art, not screen units.
/// The room projects into this space and saves the resolved ordinary placement.
enum PuffyMannequinSnap {
    struct Anchor: Equatable {
        let x: Double
        let y: Double
        let side: Double
    }

    private struct Zone {
        let x: Double, y: Double
        let radiusX: Double, radiusY: Double
        let side: Double

        var anchor: Anchor { Anchor(x: x / 1200, y: y / 900, side: side) }
    }

    private static func zone(stickerID: Int, boardID: String) -> Zone? {
        guard boardID == "sun-court" || boardID == "moon-court" else { return nil }
        switch stickerID {
        case 0, 1: return Zone(x: 580, y: 548, radiusX: 132, radiusY: 94, side: 0.40)
        case 2, 3: return Zone(x: 580, y: 201, radiusX: 105, radiusY: 70, side: 0.18)
        case 4, 5: return Zone(x: 580, y: 309, radiusX: 116, radiusY: 83, side: 0.36)
        case 6, 7: return Zone(x: 580, y: 708, radiusX: 108, radiusY: 66, side: 0.20)
        case 8, 9: return Zone(x: 745, y: 469, radiusX: 100, radiusY: 86, side: 0.26)
        case 10, 11: return Zone(x: 580, y: 411, radiusX: 93, radiusY: 64, side: 0.14)
        default: return nil
        }
    }

    /// Also used by the explicit accessibility action, never by an ordinary tap.
    static func target(stickerID: Int, boardID: String) -> Anchor? {
        zone(stickerID: stickerID, boardID: boardID)?.anchor
    }

    /// A miss leaves the child's exact free placement to the existing store.
    static func anchor(stickerID: Int, boardID: String, x: Double, y: Double) -> Anchor? {
        guard x.isFinite, y.isFinite, (0...1).contains(x), (0...1).contains(y),
              let zone = zone(stickerID: stickerID, boardID: boardID) else { return nil }
        let dx = (x * 1200 - zone.x) / zone.radiusX
        let dy = (y * 900 - zone.y) / zone.radiusY
        guard dx * dx + dy * dy <= 1 else { return nil }
        return zone.anchor
    }
}
