import SwiftUI

/// Every hairstyle now shares the same generated head coordinates. Bounds
/// are for cropping only: never stretch an asymmetric ponytail to center it.
enum DressUpFlatHair {
    static let frames: [String: CGRect] = {
        guard let art = DressUpFlatArt.shared else { return [:] }
        return art.manifest.items.filter { ["hairBack", "hairFront"].contains($0.value.category) }
            .mapValues { item in
                item.parts.reduce(CGRect.null) { $0.union($1.bboxRect) }
            }
    }()

    static let crownZ = 37
    static let crownID = "hb_short"

    /// A narrow safety overlap behind the varying partings. Never extend
    /// below the upper scalp (174 in generator coordinates) onto the face.
    static func crownLayer(art: DressUpFlatArt, order: Int) -> FlatLayer? {
        guard let part = art.manifest.items[crownID]?.parts.first,
              let path = art.paths(item: crownID).first else { return nil }
        return FlatLayer(z: crownZ, order: order, itemID: crownID, category: "hairBack",
                         part: part, path: path, legacy: nil)
    }

    static func preview(_ id: String, look: Look, art: DressUpFlatArt) -> (layers: [FlatLayer], box: CGRect) {
        let allowed: Set<String> = ["hairBack", "hairFront", "face", "eyes", "nose", "mouth", "cheeks", "brows",
                                    "top", "dress", "outer", "body"]
        var sample = look
        sample.picks = look.picks.filter { allowed.contains($0.key) }
        if let category = art.manifest.items[id]?.category { sample.picks[category] = id }
        for key in ["hairBack", "face", "eyes", "mouth"] where sample.picks[key] == nil {
            sample.picks[key] = Look.starter.picks[key]
        }
        // A long tail needs more room than a cropped bob, and tall buns
        // cannot use the old face-only crop. The live color and layer stack
        // are shared with the stage, not an isolated fringe on a bald face.
        var bounds = CGRect(x: 284, y: 165, width: 456, height: 462)
        for category in ["hairBack", "hairFront"] {
            if let name = sample.picks[category], let frame = frames[name] {
                bounds = bounds.union(frame)
            }
        }
        let layers = DressUpFlat.layers(sample, .normal, art: art).filter { allowed.contains($0.category) }
        return (layers, bounds.insetBy(dx: -12, dy: -12))
    }
}
