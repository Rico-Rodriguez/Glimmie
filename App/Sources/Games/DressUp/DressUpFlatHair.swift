import SwiftUI

/// The source wigs are whole hairstyles. A fringe is an accent, not a
/// replacement wig. Register the visible paths, not each SVG's empty margin.
enum DressUpFlatHair {
    private static func box(_ cx: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: cx - w / 2, y: top, width: w, height: h)
    }

    // 1024-canvas targets before the common head-group scale. Offset the
    // asymmetric ponytails so their scalp, not their overall bounds, centers.
    static let frames: [String: CGRect] = [
        "hb_bob": box(512, 141, 527, 460),
        "hb_long": box(512, 132, 529, 652),
        "hb_wavy": box(512, 132, 561, 576),
        "hb_afro": box(512, 88, 626, 525),
        "hb_twintails": box(512, 120, 625, 592),
        "hb_buns": box(512, 68, 640, 459),
        "hb_sidepony": box(468, 126, 614, 600),
        "hb_braids": box(512, 125, 551, 616),
        "hb_shoulder": box(512, 124, 531, 546),
        "hb_short": box(512, 145, 485, 399),
        "hb_medium": box(512, 129, 532, 540),
        "hb_curly": box(512, 110, 568, 493),
        "hb_pony": box(480, 55, 542, 718),
        "hb_drills": box(512, 110, 625, 564),
        "hb_xlong": box(512, 138, 543, 706),
        "hb_puffs": box(512, 91, 655, 420),
        "hb_lowtails": box(512, 126, 626, 541),
        "hb_halfbuns": box(512, 92, 574, 653),
        "hf_classic": box(512, 190, 396, 165),
        "hf_wispy": box(512, 190, 406, 165),
        "hf_swept": box(524, 174, 401, 177),
        "hf_blunt": box(512, 203, 394, 136),
        "hf_part": box(512, 171, 410, 175),
        "hf_curly": box(512, 173, 422, 200),
        "hf_ahoge": box(512, 114, 417, 261),
        "hf_pixie": box(512, 171, 419, 193),
        "hf_swoop": box(480, 159, 372, 238),
        "hf_heart": box(512, 185, 412, 157),
        "hf_swept_l": box(503, 154, 402, 190),
        "hf_micro": box(512, 207, 381, 144),
        "hf_chunky": box(512, 196, 418, 177),
        "hf_curtain": box(512, 165, 429, 183),
        "hf_wavy_long": box(512, 181, 460, 256),
        "hf_spiky": box(512, 201, 415, 171),
    ]

    static let crownZ = 37
    static let crownID = "hb_short"
    private static let crown = box(512, 151, 476, 413)

    /// The original hair-split SVG clip was flattened to its *bounding box*
    /// in the manifest. Use a curved clip to frame the temples without
    /// chopping off the eyebrows, eyes or lobes on the five face shapes.
    private static let hairline: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 240, y: 60))
        p.addLine(to: CGPoint(x: 790, y: 60))
        p.addLine(to: CGPoint(x: 790, y: 344))
        p.addQuadCurve(to: CGPoint(x: 713, y: 370), control: CGPoint(x: 760, y: 365))
        p.addCurve(to: CGPoint(x: 678, y: 408), control1: CGPoint(x: 690, y: 373),
                   control2: CGPoint(x: 682, y: 405))
        p.addCurve(to: CGPoint(x: 512, y: 275), control1: CGPoint(x: 659, y: 307),
                   control2: CGPoint(x: 612, y: 275))
        p.addCurve(to: CGPoint(x: 346, y: 408), control1: CGPoint(x: 412, y: 275),
                   control2: CGPoint(x: 365, y: 307))
        p.addCurve(to: CGPoint(x: 311, y: 370), control1: CGPoint(x: 342, y: 405),
                   control2: CGPoint(x: 334, y: 373))
        p.addQuadCurve(to: CGPoint(x: 240, y: 344), control: CGPoint(x: 264, y: 365))
        p.closeSubpath()
        return p
    }()

    /// Reuse the first solid scalp silhouette of the bundled cropped cut.
    /// The accessory and fringe can change independently without exposing
    /// bare skin above the fringe. No extra item or persisted pick is needed.
    static func crownLayer(art: DressUpFlatArt, order: Int) -> FlatLayer? {
        guard let part = art.manifest.items[crownID]?.parts.first,
              let path = art.paths(item: crownID).first else { return nil }
        return FlatLayer(z: crownZ, order: order, itemID: crownID, category: "hairBack",
                         part: part, path: path, legacy: nil)
    }

    static func register(_ layer: FlatLayer, in ctx: inout GraphicsContext) {
        guard let frame = frames[layer.itemID],
              let item = DressUpFlatArt.shared?.manifest.items[layer.itemID],
              item.bbox.count == 4, item.bbox[2] > 0, item.bbox[3] > 0 else { return }
        let isCrown = layer.z == crownZ
        if isCrown || layer.part?.role == "hairSplitFront" { ctx.clip(to: hairline) }
        let target = isCrown ? crown : frame
        ctx.translateBy(x: target.minX, y: target.minY)
        ctx.scaleBy(x: target.width / CGFloat(item.bbox[2]), y: target.height / CGFloat(item.bbox[3]))
        ctx.translateBy(x: -CGFloat(item.bbox[0]), y: -CGFloat(item.bbox[1]))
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
        var bounds = box(512, 140, 528, 527)
        for category in ["hairBack", "hairFront"] {
            if let name = sample.picks[category], let frame = frames[name] {
                bounds = bounds.union(frame)
            }
        }
        let layers = DressUpFlat.layers(sample, .normal, art: art).filter { allowed.contains($0.category) }
        return (layers, bounds.insetBy(dx: -12, dy: -12))
    }
}
