import SwiftUI

/// Registration shared by the still and live dolls. The 410×380 round
/// face used to be taller than the whole 340-unit outfit. Scale the
/// complete head rig at its neck, not the eyes independently of the hair,
/// glasses or player-painted makeup. Item thumbnails keep their own crop.
enum DressUpFace {
    static let head = CGAffineTransform(translationX: 512, y: 535)
        .scaledBy(x: 0.90, y: 0.90).translatedBy(x: -512, y: -535)

    static func isHead(_ category: String) -> Bool {
        switch category {
        case "hairBack", "hairFront", "face", "eyes", "special", "brows",
             "mouth", "nose", "cheeks", "makeup", "hat", "earrings", "glasses":
            return true
        default:
            return false
        }
    }

    /// Keep the same features, makeup picks and colors in the tray and
    /// on the doll. All local adjustments are in the 1024-pixel art space.
    static func paint(_ id: String, part: FlatPart, path: Path, look: Look,
                      in ctx: GraphicsContext) -> Bool {
        guard let item = DressUpFlatArt.shared?.manifest.items[id] else { return false }
        var g = ctx
        g.opacity *= part.paintOpacity
        let box = part.bboxRect
        let left = box.midX < 512
        let eyeX: CGFloat = left ? 432 : 592
        func move(_ x: CGFloat, _ y: CGFloat, toX: CGFloat, toY: CGFloat,
                  sx: CGFloat, sy: CGFloat) {
            g.translateBy(x: toX, y: toY)
            g.scaleBy(x: sx, y: sy)
            g.translateBy(x: -x, y: -y)
        }
        func stroke(_ width: CGFloat) {
            g.stroke(path, with: .color(Shades.ink.color),
                     style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
        switch item.category {
        case "brows":
            // Brows no longer inherit a bright hair dye or sit on the fringe.
            g.opacity *= 0.78
            g.translateBy(x: 0, y: -8)
            stroke(6)
        case "mouth":
            if let width = part.strokeWidth, part.stroke != nil {
                move(512, 442, toX: 512, toY: 442, sx: 1.12, sy: 1.12)
                stroke(max(9, CGFloat(width)))
            } else if let hex = part.fill {
                let color = hex == "#8A4B3A" ? Shades.ink : RGB(hex: hex)
                g.fill(path, with: .color(color.color))
                if id == "m_grin" { stroke(4) }
            }
        case "cheeks":
            if id == "b_lines" {
                // Reuse a single soft flush per cheek rather than four
                // stacked streaks under player-painted cosmetics.
                if box.minY < 430 {
                    let rect = CGRect(x: box.midX - 23, y: 421, width: 46, height: 36)
                    g.fill(Path(ellipseIn: rect), with: .color(Theme.pink.opacity(0.55)))
                }
            } else if let hex = part.fill {
                let flush = id == "b_soft" || id == "b_rosy"
                move(512, 435, toX: 512, toY: 441, sx: 1, sy: flush ? 1.15 : 1)
                g.fill(path, with: .color(RGB(hex: hex).color))
            }
        case "eyes":
            // Keep the tiny pupil's paper catch fully inside its oval.
            // Move the decorative star/heart off the iris and brow.
            if id == "e_small", part.fill == "#FDF8EE" {
                move(box.midX, box.midY, toX: eyeX - 3, toY: 390, sx: 0.72, sy: 0.72)
            } else if id == "e_heart" && part.fill == "#E2857E" ||
                        id == "e_star" && part.fill == "#F4CF65" {
                move(box.midX, box.midY, toX: left ? 391 : 633, toY: 375, sx: 0.55, sy: 0.55)
            } else if id == "e_cat" && box.width > 100 {
                move(512, 356, toX: 512, toY: 363, sx: 1, sy: 0.60)
            } else {
                return false
            }
            if let color = DressUpFlat.rgb(for: part, category: item.category, look: look) {
                g.fill(path, with: .color(color.color))
            }
        case "makeup":
            if id == "mk_liner" {
                move(eyeX, 372, toX: eyeX + (left ? -11 : 11), toY: 366, sx: 0.6, sy: 0.34)
                g.opacity *= 0.85
            } else if id == "mk_shadow" {
                move(eyeX, 347, toX: eyeX, toY: 365, sx: 0.84, sy: 0.40)
                g.opacity *= 0.40
            } else {
                // Keep glitter, gems and cheek motifs clear of the pupil.
                move(eyeX, 453, toX: left ? 396 : 628, toY: 445, sx: 0.55, sy: 0.55)
            }
            if let color = DressUpFlat.rgb(for: part, category: item.category, look: look) {
                g.fill(path, with: .color(color.color))
            }
        default:
            return false
        }
        return true
    }
}
