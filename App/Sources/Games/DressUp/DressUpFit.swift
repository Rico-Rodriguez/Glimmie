import SwiftUI

/// wardrobe_fit.py builds garments directly on this body's seam lines.
/// A missing slot reveals just its matching underlayer, never a whole tunic.
enum DressUpFit {
    static func body(_ part: FlatPart, path: Path, picks: [String: String]) -> [(FlatPart, Path)] {
        switch part.role {
        case "under", "underSleeve":
            if picks["dress"] != nil || (picks["top"] != nil && picks["top"] != "t_vest") { return [] }
            if part.role == "underSleeve" && picks["outer"] != nil { return [] }
        case "underShorts":
            if picks["dress"] != nil || picks["bottom"] != nil { return [] }
        case "grip":
            if picks["hold"] == nil { return [] }
        default: break
        }
        return [(part, path)]
    }

    /// The procedural collection was authored around (300, 410) and a
    /// bent wrist at (379, 548). Pin each landmark to its flat counterpart.
    static func procedural(_ category: String) -> CGAffineTransform {
        switch category {
        case "hold": return CGAffineTransform(translationX: 666 - 379, y: 686 - 548)
        case "back": return CGAffineTransform(a: 1.28, b: 0, c: 0, d: 1, tx: 128, ty: 114)
        case "top": return CGAffineTransform(a: 1.78, b: 0, c: 0, d: 1.38, tx: -22, ty: -72)
        case "bottom": return CGAffineTransform(a: 1.18, b: 0, c: 0, d: 1, tx: 158, ty: 132)
        case "dress": return CGAffineTransform(a: 1.2, b: 0, c: 0, d: 1.1, tx: 152, ty: 59)
        case "neck": return CGAffineTransform(translationX: 212, y: 95)
        default: return DressUpFlat.legacyTransform
        }
    }

    // A few cell crops include disconnected scraps from the adjacent row.
    // Exclude them from drawing AND from the bounds used for fitting.
    static func visible(_ id: String, _ part: FlatPart) -> Bool {
        switch id {
        case "h_sunhat": return part.bboxRect.minY < 250
        default: return true
        }
    }

    static func bounds(_ id: String, _ item: FlatItem) -> CGRect {
        switch id {
        case "h_sunhat":
            return item.parts.filter { visible(id, $0) }.reduce(CGRect.null) { $0.union($1.bboxRect) }
        default:
            let b = item.bbox
            guard b.count == 4 else { return .zero }
            return CGRect(x: b[0], y: b[1], width: b[2], height: b[3])
        }
    }

    /// A paired earring has two independent pins. All other pieces have one
    /// registration for every path, including the shading, trim and patterns.
    static func transform(id: String, item: FlatItem, part: FlatPart,
                          look: Look, art: DressUpFlatArt) -> CGAffineTransform {
        let b = bounds(id, item)
        guard b.width > 0, b.height > 0 else { return .identity }
        func fit(_ width: CGFloat, _ y: CGFloat, _ height: CGFloat, x: CGFloat = 512) -> CGAffineTransform {
            let sx = width / b.width, sy = height / b.height
            return CGAffineTransform(a: sx, b: 0, c: 0, d: sy,
                                     tx: x - sx * b.midX, ty: y - sy * b.minY)
        }
        switch item.category {
        case "hold":
            // Grip points in the source cell (stem, handle or lower left edge).
            // Preserve the prop's aspect ratio and use the same pin in the tray.
            let pin: CGPoint
            switch id {
            case "p_balloon": pin = CGPoint(x: 711, y: 636)
            case "p_wand": pin = CGPoint(x: 656, y: 690)
            case "p_lolly": pin = CGPoint(x: 654, y: 704)
            case "p_flower": pin = CGPoint(x: 700, y: 694)
            case "p_umbrella": pin = CGPoint(x: 711, y: 612)
            case "p_purse": pin = CGPoint(x: 699, y: 519)
            case "p_bubbles": pin = CGPoint(x: 757, y: 649)
            case "p_icecream", "p_bouquet": pin = CGPoint(x: b.midX, y: b.maxY - 34)
            case "p_candy": pin = CGPoint(x: b.minX + 21, y: b.midY + 18)
            default: pin = CGPoint(x: b.minX + 38, y: b.maxY - 38)
            }
            let k: CGFloat = id == "p_balloon" ? 0.91 : 0.75
            return CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: 666 - pin.x*k, ty: 686 - pin.y*k)
        case "earrings":
            let left = part.bboxRect.midX < 512
            let face = art.manifest.items[look.picks["face"] ?? "face_round"]
            let ear = face?.parts[safe: left ? 0 : 1]?.bboxRect
            let x = ear?.midX ?? (left ? 307 : 717)
            let y = (ear?.midY ?? 425) + 9
            return CGAffineTransform(a: 0.66, b: 0, c: 0, d: 0.66,
                                     tx: x - 0.66 * (left ? 318 : 706), ty: y - 0.66 * b.minY)
        case "glasses":
            // The four open frames already have their hinges and lens
            // spacing in head space. Only the opaque shades are cell art.
            if id == "g_sun" { return fit(294, 352, 112) }
            return CGAffineTransform(translationX: 0, y: -5)
        case "hat":
            // Fit to the visible head, not the long ponytail/braid bounds.
            // The top envelope starts at the center parting; side buns
            // require extra clearance above the ear band.
            let back = look.picks["hairBack"] ?? ""
            let front = look.picks["hairFront"]
            let crown = art.manifest.items[front ?? back]?.parts
                .filter { $0.bboxRect.minX < 512 && $0.bboxRect.maxX > 512 }
                .map(\.bboxRect.minY).min() ?? 192
            let lift = max(-38, min(0, crown - 192))
            let bunClearance: CGFloat = back == "hb_buns" ? 10 : 0
            switch id {
            case "h_bunny": return fit(305 - bunClearance, 77 + lift - bunClearance, 178)
            case "h_earmuffs": return .identity // generated cups centered at (337, 398) and (687, 398)
            case "h_cat", "h_bear", "h_fox": return fit(326 - bunClearance, 111 + lift - bunClearance, 159)
            case "h_sunhat": return fit(480, 103 + lift, 185)
            case "h_beret": return fit(395, 117 + lift, 155)
            case "h_cap", "h_beanie": return fit(436, 95 + lift, 201)
            case "h_partyhat": return fit(164, 52, 171)
            case "h_pointy", "h_witch": return fit(336, 45, 204)
            case "h_unicorn": return fit(290, 66, 211)
            case "h_tiara": return fit(289, 135, 123)
            case "h_crown", "h_starcrown": return fit(205, 105, 130)
            case "h_halo": return fit(181, 67, 82)
            case "h_bigbow": return fit(149, 183, 105, x: 633)
            case "h_sunflower", "h_flowers": return fit(124, 187, 124, x: 661)
            case "h_twobows": return fit(368, 190, 104)
            case "h_clips": return fit(197, 156, 120)
            default: return fit(311, 294 - min(224, b.height), min(224, b.height))
            }
        default: return .identity
        }
    }

    static func thumbnail(id: String, item: FlatItem, look: Look, art: DressUpFlatArt) -> CGRect {
        var box = CGRect.null
        for part in item.parts where visible(id, part) {
            if item.category == "earrings", part.bboxRect.midX > 512 { continue }
            let t = transform(id: id, item: item, part: part, look: look, art: art)
            box = box.union(part.bboxRect.applying(t))
        }
        guard !box.isNull, !box.isEmpty else { return item.thumbRect }
        let pad = max(box.width, box.height) * (item.category == "earrings" ? 0.14 : 0.09)
        return box.insetBy(dx: -pad, dy: -pad)
    }
}
