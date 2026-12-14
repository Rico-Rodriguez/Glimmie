import SwiftUI

/// Original cut-paper artwork. Scene and sheet use the same vectors as placed pieces.
enum PuffyStickerArt {
    static func catalog(_ theme: String) -> [String] {
        switch theme {
        case "forest": return ["bunny", "fox", "mushroom", "acorn", "butterfly", "leaf", "owl", "berry"]
        case "princess": return ["crown", "slipper", "carriage", "rose", "castle", "wand", "heart", "princess"]
        case "salon": return ["comb", "bow", "polish", "mirror", "dryer", "brush", "clip", "perfume"]
        default: return []
        }
    }

    private static func c(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }

    private static func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
    }

    private static func slab(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
    }

    private static func poly(_ points: CGPoint...) -> Path {
        Path { p in
            guard let first = points.first else { return }
            p.move(to: first)
            for point in points.dropFirst() { p.addLine(to: point) }
            p.closeSubpath()
        }
    }

    private static func arch(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: x, y: y + h))
            p.addLine(to: CGPoint(x: x, y: y + w / 2))
            p.addQuadCurve(to: CGPoint(x: x + w / 2, y: y), control: CGPoint(x: x, y: y))
            p.addQuadCurve(to: CGPoint(x: x + w, y: y + w / 2), control: CGPoint(x: x + w, y: y))
            p.addLine(to: CGPoint(x: x + w, y: y + h))
            p.closeSubpath()
        }
    }

    static func scene(_ theme: String, in rect: CGRect, ctx: GraphicsContext) {
        guard rect.width > 0, rect.height > 0 else { return }
        var g = ctx
        g.clip(to: slab(rect.minX, rect.minY, rect.width, rect.height))
        g.translateBy(x: rect.minX, y: rect.minY)
        g.scaleBy(x: rect.width / 400, y: rect.height / 300)
        func fill(_ p: Path, _ color: UInt32) { g.fill(p, with: .color(c(color))) }
        func line(_ p: Path, _ color: UInt32, _ width: CGFloat) { g.stroke(p, with: .color(c(color)), lineWidth: width) }
        switch theme {
        case "forest":
            fill(slab(0, 0, 400, 300), 0xF9E9BD)
            fill(oval(290, 23, 45, 45), 0xF6CB76)
            fill(oval(-100, 108, 370, 230), 0xA7BE89)
            fill(oval(158, 100, 320, 208), 0x91B597)
            fill(oval(-64, 155, 564, 174), 0xC1CE91)
            fill(slab(0, 227, 400, 73), 0xC1CE91)
            fill(poly(.init(x: 189, y: 164), .init(x: 216, y: 164), .init(x: 320, y: 300), .init(x: 101, y: 300)), 0xE8C99B)
            let grove: [(CGFloat, CGFloat, CGFloat)] = [(7, 40, 78), (342, 56, 65), (69, 23, 51)]
            for (x, y, w) in grove {
                fill(slab(x + w * 0.44, y + 47, w * 0.14, 99, 5), 0x87634D)
                fill(oval(x, y, w, w * 0.92), 0x648D70)
                fill(oval(x + 11, y + 3, w * 0.7, w * 0.65), 0x7EA77C)
            }
            for x in [29, 66, 338, 370] as [CGFloat] {
                fill(oval(x, 240 - x.truncatingRemainder(dividingBy: 19), 8, 5), 0x93536A)
                fill(oval(x + 3, 244 - x.truncatingRemainder(dividingBy: 19), 3, 8), 0x647B55)
            }
        case "princess":
            fill(slab(0, 0, 400, 300), 0xF6DEC9)
            fill(slab(0, 210, 400, 90), 0xDCB3A3)
            fill(oval(79, 218, 242, 54), 0xF2C8CD)
            for x in [39, 164, 289] as [CGFloat] {
                fill(arch(x - 6, 30, 84, 137), 0xAB7381)
                fill(arch(x, 36, 72, 125), 0xC0D9D1)
                fill(oval(x + 43, 63, 15, 15), 0xFCE1A1)
                fill(oval(x - 1, 109, 74, 52), 0xA0B79B)
                line(slab(x, 104, 72, 2), 0xAB7381, 1)
            }
            for x in [8, 130, 258, 380] as [CGFloat] {
                fill(slab(x, 0, 12, 210, 3), 0xECC3AD)
                fill(slab(x - 4, 195, 20, 15, 3), 0xBD877E)
            }
            for x in [87, 194, 301] as [CGFloat] {
                fill(slab(x, 8, 8, 16, 4), 0xB77E54)
                fill(oval(x - 2, 20, 12, 10), 0xFFE5A0)
            }
        case "salon":
            fill(slab(0, 0, 400, 300), 0xF7E4CB)
            for x in [15, 59, 103, 147, 191, 235, 279, 323, 367] as [CGFloat] {
                fill(slab(x, 0, 14, 204), 0xF1D8C5)
            }
            fill(slab(0, 202, 400, 98), 0xD9B8A7)
            fill(slab(0, 193, 400, 9), 0xAA7F74)
            for x in [34, 283] as [CGFloat] {
                fill(arch(x, 34, 84, 112), 0x9A626F)
                fill(arch(x + 6, 41, 72, 99), 0xBDDBD5)
                line(poly(.init(x: x + 19, y: 91), .init(x: x + 47, y: 62), .init(x: x + 46, y: 70)), 0xE9F7EA, 2)
                fill(slab(x - 11, 145, 106, 15, 6), 0xA26C73)
                fill(slab(x - 4, 160, 92, 34, 6), 0xE0ADB1)
                fill(slab(x + 29, 173, 24, 4, 2), 0x9A626F)
            }
            fill(oval(131, 218, 140, 47), 0xBDD4BD)
            line(oval(140, 224, 122, 34), 0x88AC98, 2)
            fill(slab(185, 52, 30, 39, 8), 0xC98E66)
            fill(oval(190, 58, 20, 20), 0xFFF3BA)
        default:
            fill(slab(0, 0, 400, 300), 0xF9E9D7)
        }
    }

    static func sticker(_ id: String, in rect: CGRect, ctx: GraphicsContext, silhouette: Bool = false) {
        let side = min(rect.width, rect.height)
        guard side > 0 else { return }
        var g = ctx
        g.translateBy(x: rect.midX - side / 2, y: rect.midY - side / 2)
        g.scaleBy(x: side / 100, y: side / 100)
        var pieces: [(Path, UInt32, Bool)] = []
        func add(_ path: Path, _ color: UInt32, body: Bool = true) { pieces.append((path, color, body)) }
        func dot(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: UInt32) { add(oval(x, y, size, size), color, body: false) }
        func points(_ pairs: [CGFloat]) -> Path {
            Path { p in
                p.move(to: CGPoint(x: pairs[0], y: pairs[1]))
                for i in stride(from: 2, to: pairs.count, by: 2) { p.addLine(to: CGPoint(x: pairs[i], y: pairs[i + 1])) }
                p.closeSubpath()
            }
        }
        let ink: UInt32 = 0x68444A
        let rose: UInt32 = 0xDB8292
        let gold: UInt32 = 0xEABA61
        let mint: UInt32 = 0x8FB89D
        let plum: UInt32 = 0xA08DBB
        let pearl: UInt32 = 0xFFF0D8
        switch id {
        case "bunny":
            add(oval(23, 9, 22, 52), pearl); add(oval(54, 9, 22, 52), pearl)
            add(oval(29, 17, 10, 31), rose, body: false); add(oval(60, 17, 10, 31), rose, body: false)
            add(oval(15, 38, 70, 49), pearl)
            dot(32, 57, 7, ink); dot(61, 57, 7, ink); dot(46, 68, 8, rose)
        case "fox":
            add(points([14,18,43,35,57,35,86,18,80,68,50,88,20,68]), 0xE89B60)
            add(points([20,59,50,72,80,59,77,70,50,88,23,70]), pearl, body: false)
            dot(30, 52, 8, ink); dot(62, 52, 8, ink); dot(45, 70, 10, ink)
        case "mushroom":
            add(slab(38, 43, 26, 43, 10), pearl)
            add(arch(13, 14, 74, 44), 0xD97270)
            dot(29, 38, 12, pearl); dot(49, 26, 14, pearl); dot(65, 40, 9, pearl)
        case "acorn":
            add(slab(45, 10, 12, 26, 4), 0x805D47)
            add(oval(23, 29, 54, 58), 0xD8A36D)
            add(arch(19, 19, 62, 34), 0xA06D54)
            for x in [30, 43, 56, 69] as [CGFloat] { dot(x, 42, 5, pearl) }
        case "butterfly":
            add(oval(13, 23, 34, 38), rose); add(oval(53, 23, 34, 38), rose)
            add(oval(21, 49, 27, 29), plum); add(oval(52, 49, 27, 29), plum)
            add(slab(44, 25, 12, 52, 6), ink); dot(22, 34, 10, pearl); dot(67, 34, 10, pearl)
        case "leaf":
            add(points([17,75,17,47,38,23,80,13,83,44,68,71,36,83]), mint)
            add(points([14,82,63,30,68,32,20,87]), 0x486E61, body: false)
        case "owl":
            add(points([21,40,18,15,39,29,61,29,82,15,79,40]), plum)
            add(oval(21, 24, 58, 59), plum)
            dot(30, 39, 20, pearl); dot(50, 39, 20, pearl); dot(37, 45, 7, ink); dot(56, 45, 7, ink)
            add(points([44,60,56,60,50,70]), gold, body: false)
        case "berry":
            add(points([38,37,27,20,46,23,51,10,58,23,75,18,64,37]), mint)
            add(oval(23, 30, 54, 53), rose)
            for x in [33, 48, 63] as [CGFloat] { dot(x, 47, 5, pearl); dot(x + 2, 62, 4, pearl) }
        case "crown":
            add(points([15,29,33,44,50,19,67,44,85,29,77,74,23,74]), gold)
            dot(44, 53, 12, rose); dot(23, 52, 8, pearl); dot(69, 52, 8, pearl)
        case "slipper":
            add(points([21,40,36,44,50,62,69,64,83,71,76,80,40,78,31,64,28,82,20,82]), plum)
            dot(66, 65, 9, pearl)
        case "carriage":
            add(oval(21, 23, 58, 52), rose)
            add(arch(39, 30, 22, 29), pearl, body: false)
            add(oval(16, 62, 24, 24), gold); add(oval(60, 62, 24, 24), gold)
            dot(23, 69, 10, ink); dot(67, 69, 10, ink)
        case "rose":
            add(slab(45, 33, 10, 51, 4), 0x64947C)
            add(oval(26, 57, 27, 13), mint); add(oval(50, 64, 24, 12), mint)
            add(oval(19, 19, 62, 38), rose)
            add(oval(35, 23, 32, 21), 0xAA546D, body: false); dot(45, 27, 12, 0xF3B7B4)
        case "castle":
            add(slab(20, 40, 60, 43, 3), rose); add(slab(38, 29, 24, 54, 3), plum)
            add(points([15,43,28,20,41,43]), 0xA45A77); add(points([58,43,72,20,86,43]), 0xA45A77)
            add(arch(43, 59, 14, 24), pearl, body: false); add(points([34,31,50,12,66,31]), 0xA45A77)
        case "wand":
            add(points([22,84,17,79,61,35,68,42]), plum)
            add(points([64,10,71,25,87,28,76,39,78,55,64,47,50,55,52,39,41,28,57,25]), gold)
            dot(59, 27, 10, pearl)
        case "heart":
            add(Path { p in
                p.move(to: CGPoint(x: 50, y: 82))
                p.addQuadCurve(to: CGPoint(x: 16, y: 29), control: CGPoint(x: 7, y: 56))
                p.addQuadCurve(to: CGPoint(x: 50, y: 35), control: CGPoint(x: 34, y: 13))
                p.addQuadCurve(to: CGPoint(x: 84, y: 29), control: CGPoint(x: 66, y: 13))
                p.addQuadCurve(to: CGPoint(x: 50, y: 82), control: CGPoint(x: 93, y: 56))
                p.closeSubpath()
            }, rose)
            add(oval(22, 32, 12, 7), pearl, body: false)
        case "princess":
            add(oval(25, 16, 50, 43), 0x784E49)
            add(oval(19, 12, 23, 24), 0x784E49)
            add(points([37,45,63,45,71,62,82,85,69,90,30,90,18,85,29,62]), plum)
            add(points([41,60,59,60,69,86,32,86]), rose, body: false)
            add(oval(33, 23, 34, 31), 0xE0A780)
            add(points([33,33,34,18,48,15,63,23,67,32,59,33,47,24,40,31]), 0x784E49, body: false)
            add(points([35,19,35,9,43,13,49,6,56,13,64,9,64,19]), gold)
            dot(39, 36, 4, ink); dot(56, 36, 4, ink); dot(48, 44, 5, 0xA65568)
            dot(46, 55, 8, pearl)
        case "ring":
            add(oval(23, 34, 54, 52), gold); dot(36, 46, 28, pearl)
            add(points([29,30,39,16,61,16,72,30,50,52]), plum)
            add(points([40,21,55,21,50,37]), pearl, body: false)
        case "comb":
            add(slab(15, 25, 70, 20, 8), plum)
            for x in [19, 30, 41, 52, 63, 74] as [CGFloat] { add(slab(x, 38, 7, 37, 3), plum) }
            add(slab(23, 30, 51, 5, 2), pearl, body: false)
        case "bow":
            add(points([15,22,46,39,54,39,85,22,85,70,54,56,46,56,15,70]), rose)
            add(points([46,49,32,83,52,71,65,83,55,50]), 0xB96581)
            add(slab(41, 36, 18, 24, 8), gold)
        case "polish":
            add(slab(38, 12, 24, 34, 5), plum)
            add(slab(25, 40, 50, 46, 12), rose)
            add(slab(34, 54, 32, 17, 5), pearl, body: false); dot(47, 58, 7, 0xA85771)
        case "mirror":
            add(slab(42, 54, 16, 34, 7), gold)
            add(oval(23, 12, 54, 58), gold)
            add(oval(31, 20, 38, 43), 0xB4D9D0, body: false)
            add(points([36,46,55,26,59,29,39,49]), 0xF5FCF0, body: false)
        case "dryer":
            add(points([47,43,64,46,54,84,39,79]), plum)
            add(slab(29, 21, 57, 33, 13), rose); add(slab(13, 27, 30, 19, 5), plum)
            dot(71, 32, 7, pearl)
        case "brush":
            add(slab(42, 48, 16, 40, 8), plum)
            add(oval(24, 12, 52, 52), rose)
            for y in [22, 34, 46] as [CGFloat] {
                for x in [35, 47, 59] as [CGFloat] { dot(x, y, 6, ink) }
            }
        case "clip":
            add(slab(13, 33, 74, 31, 15), mint)
            add(slab(21, 41, 57, 14, 7), pearl, body: false)
            add(oval(29, 26, 24, 42), rose); dot(36, 41, 10, gold)
        case "perfume":
            add(slab(37, 15, 26, 18, 6), gold)
            add(slab(40, 28, 20, 22, 5), mint)
            add(oval(21, 39, 58, 47), plum)
            add(oval(34, 52, 32, 22), pearl, body: false); dot(46, 59, 9, rose)
        default: return
        }
        let edge = StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round)
        if silhouette {
            let slotColor = c(0xD6BDB2)
            for (path, _, body) in pieces where body {
                g.fill(path, with: .color(slotColor))
                g.stroke(path, with: .color(slotColor), style: edge)
            }
            return
        }
        let seam = StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
        var backing = g
        backing.translateBy(x: 0, y: 2)
        for (p, _, body) in pieces where body {
            backing.stroke(p, with: .color(c(0xA98573)), style: edge)
        }
        for (p, _, body) in pieces where body {
            g.stroke(p, with: .color(c(0xFFFDF5)), style: edge)
        }
        for (p, color, body) in pieces {
            g.fill(p, with: .color(c(color)))
            if body { g.stroke(p, with: .color(c(ink)), style: seam) }
        }
    }
}
