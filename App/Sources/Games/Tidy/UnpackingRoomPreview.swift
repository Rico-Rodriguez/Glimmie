import Foundation

/// The picker previews the actual stored places, including pieces that have
/// left their box but are not yet seated. It does not run or edit a room.
struct UnpackingRoomPreview {
    struct Waiting {
        let piece: UnpackingItemSpec
        let anchor: CGPoint
    }

    let staged: [Waiting]
    private let outsideBox: Set<String>

    init(room: UnpackingRoomSpec, saved: SavedUnpackingRoom?) {
        let specs = Dictionary(room.boxes.flatMap(\.items).map { ($0.id, $0) },
                               uniquingKeysWith: { first, _ in first })
        let seated = Set(saved?.placed.map(\.itemID) ?? [])
        staged = (saved?.staged ?? []).sorted {
            $0.z == $1.z ? $0.itemID < $1.itemID : $0.z < $1.z
        }.compactMap { item in
            guard !seated.contains(item.itemID), let spec = specs[item.itemID] else { return nil }
            let inset = spec.kind.size.width / 2 + 14
            return Waiting(piece: spec, anchor: CGPoint(
                x: min(GameChromeLayout.width - inset, max(inset, item.x)),
                y: min(room.floorY - 36, max(180, item.y))
            ))
        }
        outsideBox = seated.union(staged.map(\.piece.id))
    }

    func remaining(in box: UnpackingBoxSpec) -> Int {
        box.items.reduce(0) { $0 + (outsideBox.contains($1.id) ? 0 : 1) }
    }
}
