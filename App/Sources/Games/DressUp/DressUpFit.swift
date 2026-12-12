import SwiftUI

/// Register the traced wardrobe against the body, not the edges of the
/// sprite sheet cells. Coordinates are in the doll's 1024-square art space.
enum DressUpFit {
    /// The shipped "under" trace is one solid shape, from collar to toes.
    /// Retain only the portion needed for an unoccupied clothing slot.
    /// Forearms and feet are separate traces; join them behind the clothes
    /// instead of exposing the starter tunic whenever a sleeve is shorter.
    static func body(_ part: FlatPart, path: Path, picks: [String: String]) -> [(FlatPart, Path)] {
        let upper = picks["dress"] != nil || picks["top"] != nil || picks["outer"] != nil
        let lower = picks["dress"] != nil || picks["bottom"] != nil
        func piece(_ role: String, skin: Bool, z: Int) -> FlatPart {
            FlatPart(d: part.d, fill: part.fill, stroke: nil, strokeWidth: nil,
                     opacity: nil, clip: nil, bbox: part.bbox,
                     tintRole: skin ? "skin" : nil, role: role, z: z)
        }
        switch part.role {
        case "arm" where picks["dress"] == "d_bunnypj":
            // The onesie already contains both full sleeves; only expose hands.
            let hand = part.bboxRect.midX < 512 ? 358.0 : 666.0
            return [(part, path.applying(CGAffineTransform(a: 0.60, b: 0, c: 0, d: 0.60,
                                                           tx: hand * 0.40, ty: 692 * 0.40)))]
        case "leg":
            // Preserve each planted foot while extending the leg up to the shortest hem.
            return [(part, path.applying(CGAffineTransform(a: 0.85, b: 0, c: 0, d: 1.6,
                tx: part.bboxRect.midX * 0.15, ty: -872 * 0.6)))]
        case "underSleeve", "underCollar":
            return upper ? [] : [(part, path)]
        case "under":
            // A small, round neck behind every collar connects the raised chin
            // to both the starter tunic and the dressed shoulder silhouette.
            let neck = Path(roundedRect: CGRect(x: 480, y: 490, width: 64, height: 68),
                            cornerRadius: 28)
            var result: [(FlatPart, Path)] = [(piece("neckBridge", skin: true, z: 19), neck)]
            if upper && picks["dress"] != "d_bunnypj" {
                var arms = Path()
                arms.move(to: CGPoint(x: 374, y: 651))
                arms.addLine(to: CGPoint(x: 443, y: 570))
                arms.addLine(to: CGPoint(x: 581, y: 570))
                arms.addLine(to: CGPoint(x: 650, y: 651))
                let support = arms.strokedPath(StrokeStyle(lineWidth: 60, lineCap: .round, lineJoin: .round))
                result.append((piece("shoulders", skin: true, z: 19), support))
                let chest = Path(roundedRect: CGRect(x: 448, y: 520, width: 128, height: 144),
                                 cornerRadius: 32)
                result.append((piece("neckline", skin: true, z: 19), chest))
            }
            if picks["top"] == "t_vest" ||
                (picks["outer"] != nil && picks["top"] == nil && picks["dress"] == nil) {
                let liner = Path(roundedRect: CGRect(x: 438, y: 550, width: 148, height: 112),
                                 cornerRadius: 22)
                result.append((piece("liner", skin: false, z: 21), liner))
            }
            if !upper || !lower {
                let start = upper ? 633.0 : 532.0
                let end = lower ? 654.0 : 776.0
                let base = FlatPart(d: part.d, fill: part.fill, stroke: nil, strokeWidth: nil,
                                    opacity: nil, clip: [345, start, 334, end - start],
                                    bbox: part.bbox, tintRole: nil, role: "under", z: 21)
                result.append((base, path))
            }
            return result
        default: return [(part, path)]
        }
    }

    // A few cell crops include disconnected scraps from the adjacent row.
    // Exclude them from drawing AND from the bounds used for fitting.
    static func visible(_ id: String, _ part: FlatPart) -> Bool {
        switch id {
        case "d_tulip", "d_ballerina", "d_rainbow": return part.bboxRect.maxY > 550
        case "t_snowflake", "t_rainbow": return part.bboxRect.minY < 700
        case "h_sunhat": return part.bboxRect.minY < 250
        default: return true
        }
    }

    static func bounds(_ id: String, _ item: FlatItem) -> CGRect {
        switch id {
        case "d_tulip", "d_ballerina", "d_rainbow", "t_snowflake", "t_rainbow", "h_sunhat":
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
        case "dress":
            switch id {
            case "d_bunnypj": return fit(374, 367, 423)
            case "d_pinafore": return fit(297, 530, 275)
            case "d_gown", "d_mermaid", "d_princess": return fit(345, 532, 300)
            default: return fit(max(300, b.width), 532, 270)
            }
        case "top":
            switch id {
            case "t_tank", "t_ruffle": return fit(194, 535, 137)
            case "t_vest", "t_turtle": return fit(247, 532, 145)
            case "t_crop": return fit(283, 540, 116)
            default: return fit(310, 533, 140)
            }
        case "bottom":
            switch id {
            case "b_overalls": return fit(223, 548, 280)
            case "b_shorts": return fit(236, 636, 126)
            case "b_pants", "b_leggings": return fit(223, 636, 194)
            case "b_long": return fit(277, 636, 196)
            case "b_tutu": return fit(300, 636, 126)
            default: return fit(286, 636, 154)
            }
        case "outer": return fit(356, 528, id == "o_raincoat" ? 197 : 154)
        case "shoes":
            let tall = ["sh_boots", "sh_rain", "sh_skates", "sh_hightops"].contains(id)
            return fit(235, tall ? 761 : 788, tall ? 119 : 92)
        case "socks":
            let y: CGFloat = id == "s_tights" ? 654 : (id == "s_thigh" ? 733 : 764)
            return fit(218, y, 864 - y)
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
        case "neck":
            return id == "n_scarf" ? fit(200, 540, 104) : fit(140, 538, 94)
        case "hat":
            switch id {
            case "h_bunny": return fit(305, 77, 178)
            case "h_earmuffs": return .identity // generated cups centered at (337, 398) and (687, 398)
            case "h_cat", "h_bear", "h_fox": return fit(326, 111, 159)
            case "h_sunhat": return fit(480, 103, 185)
            case "h_beret": return fit(395, 117, 155)
            case "h_cap", "h_beanie": return fit(436, 95, 201)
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
