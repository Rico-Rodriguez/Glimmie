import SwiftUI

/// Original cut-paper artwork. Scene and sheet use the same vectors as placed pieces.
enum PuffyStickerArt {
    static func catalog(_ theme: String) -> [String] {
        PuffyStickerPage(rawValue: theme)?.keys ?? []
    }

    static func c(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }

    static func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
    }

    static func slab(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
    }

    static func poly(_ points: CGPoint...) -> Path {
        Path { p in
            guard let first = points.first else { return }
            p.move(to: first)
            for point in points.dropFirst() { p.addLine(to: point) }
            p.closeSubpath()
        }
    }

    static func arch(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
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
        func cloud(_ x: CGFloat, _ y: CGFloat) {
            fill(slab(x, y, 54, 10, 5), 0xFFFAE9)
            fill(oval(x + 8, y - 7, 20, 16), 0xFFFAE9)
            fill(oval(x + 22, y - 13, 23, 22), 0xFFFAE9)
        }
        func flower(_ x: CGFloat, _ y: CGFloat, _ color: UInt32) {
            for i in 0..<5 {
                let a = CGFloat(i) * 2 * .pi / 5
                fill(oval(x + cos(a) * 4 - 3, y + sin(a) * 4 - 3, 6, 6), color)
            }
            fill(oval(x - 2.7, y - 2.7, 5.4, 5.4), 0xF6BB48)
        }
        func jewel(_ x: CGFloat, _ y: CGFloat, _ color: UInt32) {
            fill(poly(.init(x: x, y: y - 6), .init(x: x + 4, y: y),
                      .init(x: x, y: y + 6), .init(x: x - 4, y: y)), color)
        }
        switch theme {
        case "forest":
            fill(slab(0, 0, 400, 300), 0x9DD7EE)
            fill(oval(245, 22, 51, 51), 0xFFDC76)
            cloud(96, 53)
            cloud(268, 63)
            fill(oval(-100, 100, 370, 230), 0x75B9A5)
            fill(oval(158, 90, 320, 208), 0x63A698)
            for i in 0..<11 {
                let x = CGFloat(i * 40) - 13
                let y: CGFloat = 105 + CGFloat(i % 3) * 12
                fill(oval(x, y, 63, 67), 0x8FC589)
                fill(oval(x + 8, y, 36, 24), 0xABD485)
            }
            fill(oval(-64, 144, 564, 174), 0xC9DF88)
            fill(slab(0, 218, 400, 82), 0xC9DF88)
            // A meandering brook, with a little footbridge to the burrow.
            fill(Path { p in
                p.move(to: .init(x: 244, y: 145))
                p.addQuadCurve(to: .init(x: 173, y: 219), control: .init(x: 300, y: 172))
                p.addQuadCurve(to: .init(x: 122, y: 310), control: .init(x: 80, y: 250))
                p.addLine(to: .init(x: 213, y: 310))
                p.addQuadCurve(to: .init(x: 228, y: 220), control: .init(x: 142, y: 262))
                p.addQuadCurve(to: .init(x: 252, y: 145), control: .init(x: 345, y: 167))
                p.closeSubpath()
            }, 0x70C5D0)
            for (x,y) in [(135,270),(162,248),(228,207),(252,159),(153,287)] as [(CGFloat,CGFloat)] {
                fill(slab(x, y, 17, 2.8, 1.4), 0xD8F5DF)
            }
            fill(slab(221, 177, 98, 17, 6), 0x995E48)
            for i in 0..<7 {
                fill(slab(222 + CGFloat(i * 14), 174, 13, 14, 3), 0xEFB476)
            }
            for x in [220,310] as [CGFloat] {
                fill(slab(x, 162, 8, 37, 4), 0x935948)
                fill(oval(x, 160, 8, 5), 0xF7C381)
            }
            for x in [-14, 348] as [CGFloat] {
                fill(oval(x - 44, 201, 142, 24), 0xA5CA73)
                fill(poly(.init(x: x, y: 204), .init(x: x + 15, y: 58),
                          .init(x: x + 59, y: 30), .init(x: x + 50, y: 181),
                          .init(x: x + 75, y: 212)), 0x935E48)
                fill(slab(x + 17, 60, 21, 121, 10), 0xB37955)
                for i in 0..<3 {
                    let a = x + CGFloat(i * 42) - 53
                    let b: CGFloat = i == 1 ? -43 : -15
                    fill(oval(a, b, 105, 109), 0x39846F)
                    fill(oval(a + 6, b, 99, 86), 0x58A471)
                    fill(oval(a + 23, b + 12, 73, 49), 0x80BE6D)
                }
            }
            fill(arch(7, 152, 34, 51), 0x633F3D)
            fill(arch(11, 157, 26, 46), 0xEF9660)
            fill(oval(18, 165, 12, 12), 0xFFDF81)
            fill(oval(29, 184, 5, 5), 0x673F43)
            for x in [6,76,275,369] as [CGFloat] {
                fill(oval(x, 221, 26, 6), 0xA2C667)
                fill(oval(x + 8, 218, 14, 3), 0xF3ED96)
            }
            for x in [-17, 18, 55, 299, 336, 374] as [CGFloat] {
                let y: CGFloat = 253 + (x > 40 && x < 320 ? 23 : 0)
                fill(oval(x - 16, y, 84, 96), 0x429576)
                fill(oval(x - 4, y, 63, 39), 0x68B575)
                flower(x + 12, y + 11, 0xFFF2CC)
                flower(x + 32, y + 22, 0xF59986)
            }
            flower(104, 183, 0xF28175)
            flower(118, 192, 0xFFF6DE)
            flower(329, 200, 0xFFF6DE)
        case "princess":
            fill(slab(0, 0, 400, 300), 0xF8DAC5)
            fill(slab(0, 205, 400, 95), 0xE6A47D)
            for y in [219, 240, 267, 295] as [CGFloat] {
                fill(slab(0, y, 400, 2), 0xD78B70)
            }
            fill(oval(43, 216, 314, 66), 0xBD667D)
            fill(oval(47, 214, 306, 62), 0xE98393)
            line(oval(55, 219, 290, 51), 0xFFDA87, 3)
            for x in [38, 164, 290] as [CGFloat] {
                fill(arch(x - 7, 27, 86, 151), 0xAD637B)
                fill(arch(x - 4, 31, 80, 143), 0xFFDF90)
                fill(arch(x, 36, 72, 133), 0x94D1EC)
                cloud(x + 7, 82)
                fill(oval(x, 122, 72, 42), 0x74B79B)
                fill(slab(x, 143, 72, 27), 0x92CA92)
                if x == 164 {
                    fill(slab(x+12,112,47,42),0xF3B799)
                    for d: CGFloat in [6, 27, 48] {
                        let y: CGFloat = d == 27 ? 82 : 96
                        fill(slab(x+d,y+13,17,154-y-13),0xFFEABD)
                        fill(poly(.init(x:x+d-3,y:y+19),.init(x:x+d+8,y:y),.init(x:x+d+20,y:y+19)),0xC75986)
                        fill(arch(x+d+5,y+24,7,11),0x8282BF)
                    }
                    fill(arch(x+30,135,11,19),0xB6557B)
                } else {
                    fill(slab(x + 34, 36, 4, 134), 0xFFEEBC)
                }
                if x != 164 { fill(slab(x, 102, 72, 4), 0xFFEEBC) }
                fill(slab(x - 10, 168, 92, 11, 5), 0xC97873)
                fill(slab(x - 10, 166, 92, 6, 3), 0xFFF2CD)
            }
            for x in [5, 125, 257, 377] as [CGFloat] {
                fill(slab(x, 0, 18, 206, 5), 0xD7968C)
                fill(slab(x + 3, 0, 9, 201, 4), 0xFFF1CD)
                fill(slab(x - 4, 191, 26, 15, 4), 0xB97374)
                fill(slab(x - 4, 191, 26, 5, 2), 0xFFCD6D)
            }
            for x in [-7, 121, 249] as [CGFloat] {
                fill(oval(x, -49, 159, 86), 0xFFCC75)
                fill(oval(x, -56, 159, 88), 0xC45678)
                fill(oval(x + 12, -40, 135, 62), 0xED8391)
                jewel(x + 78, 37, 0xB6617C)
            }
            for x in [134,266] as [CGFloat] {
                fill(slab(x - 1, 0, 2, 61), 0xA76D6D)
                fill(oval(x - 13, 49, 26, 34), 0xDD8858)
                fill(oval(x - 9, 52, 18, 26), 0xFFF1A8)
                jewel(x, 83, 0xF2A756)
            }
            for x in [15,385] as [CGFloat] {
                fill(oval(x - 31, 233, 62, 11), 0xC37E6A)
                fill(slab(x - 16, 191, 32, 47, 10), 0x8073AC)
                fill(slab(x - 20, 194, 40, 9, 4), 0xFFCA6C)
                fill(oval(x - 24, 159, 48, 39), 0x538F7D)
                flower(x - 10, 184, 0xFF9286)
                flower(x + 2, 164, 0xFFEBAB)
                flower(x + 12, 178, 0xED7291)
            }
        case "salon":
            fill(slab(0, 0, 400, 300), 0xE4D6F0)
            for i in 0..<13 {
                let x = CGFloat(i * 32)
                fill(slab(x, 0, 12, 204), 0xD9C7E8)
                jewel(x + 6, 33, 0xFFF0D1)
            }
            fill(slab(0, 202, 400, 98), 0xF1B67D)
            for y in [221, 246, 276] as [CGFloat] { fill(slab(0, y, 400, 2), 0xDA9367) }
            fill(slab(0, 193, 400, 10), 0x985C73)
            for x in [34, 283] as [CGFloat] {
                fill(arch(x - 4, 27, 92, 124), 0xA35474)
                fill(arch(x, 30, 84, 118), 0xE97892)
                fill(arch(x + 6, 37, 72, 106), 0xA6DFE5)
                fill(poly(.init(x: x + 6, y: 95), .init(x: x + 54, y: 47),
                          .init(x: x + 61, y: 54), .init(x: x + 6, y: 109)), 0xDAF7F3)
                for y in [71, 92, 113, 134] as [CGFloat] {
                    fill(oval(x - 2, y, 9, 9), 0xFFF2BD)
                    fill(oval(x + 77, y, 9, 9), 0xFFF2BD)
                }
                fill(slab(x - 11, 145, 106, 15, 6), 0x964E76)
                fill(slab(x - 11, 143, 106, 9, 4), 0xF8919A)
                fill(slab(x - 4, 160, 92, 34, 6), 0xE58A9D)
                fill(slab(x + 29, 173, 24, 5, 2), 0x964E76)
            }
            fill(oval(90, 218, 220, 57), 0x6AB6AD)
            line(oval(102, 223, 196, 46), 0xC1F3D5, 3)
            fill(arch(161, 36, 78, 111), 0xFFFAE8)
            fill(arch(167, 43, 66, 98), 0x81C4EA)
            cloud(174, 89)
            fill(slab(198, 42, 4, 100), 0xFFFAE8)
            fill(slab(165, 100, 70, 4), 0xFFFAE8)
            for x in [115,285] as [CGFloat] {
                fill(oval(x - 39, 245, 78, 13), 0xA36F78)
                fill(slab(x - 8, 206, 16, 44, 5), 0x735D86)
                fill(slab(x - 31, 240, 62, 10, 5), 0xFBDB9B)
                fill(slab(x - 34, 144, 68, 73, 22), 0xA34272)
                fill(slab(x - 30, 146, 60, 61, 18), 0xF17696)
                fill(slab(x - 41, 196, 82, 22, 11), 0xBA4D7E)
                fill(slab(x - 41, 190, 82, 19, 9), 0xFF9D9F)
                fill(slab(x - 45, 177, 16, 28, 8), 0xDF6886)
                fill(slab(x + 29, 177, 16, 28, 8), 0xDF6886)
            }
            // A little customer peeks above the left chair.
            fill(poly(.init(x: 89, y: 135), .init(x: 89, y: 105), .init(x: 108, y: 118),
                      .init(x: 123, y: 118), .init(x: 141, y: 105), .init(x: 141, y: 137)), 0xB66B49)
            fill(oval(87, 115, 56, 41), 0xF6AE62)
            fill(oval(100, 134, 30, 19), 0xFFF3D1)
            fill(oval(99, 128, 5, 7), 0x394358)
            fill(oval(126, 128, 5, 7), 0x394358)
            fill(oval(104, 140, 11, 6), 0xD78B70)
            fill(oval(115, 140, 11, 6), 0xD78B70)
            fill(oval(104, 138, 11, 6), 0xFFF3D1)
            fill(oval(115, 138, 11, 6), 0xFFF3D1)
            fill(oval(111, 136, 8, 5), 0x9F534A)
            fill(oval(96, 151, 13, 9), 0xFFF3D1)
            fill(oval(121, 151, 13, 9), 0xFFF3D1)
            flower(137, 117, 0xF57389)
            for x in [50, 325, 342] as [CGFloat] {
                fill(slab(x + 3, 119, 6, 11, 2), 0x87577C)
                fill(slab(x, 126, 12, 17, 4), x == 325 ? 0xE76D87 : 0x419F9A)
            }
        default:
            world(theme, g)
        }
    }

    static func sticker(_ id: String, in rect: CGRect, ctx: GraphicsContext, silhouette: Bool = false,
                        slotGhost: Bool = false, silhouetteColor: UInt32 = 0xFFEAC9) {
        let side = min(rect.width, rect.height)
        guard side > 0 else { return }
        if slotGhost {
            // Same white die-cut rim + recessed inner shadow as the raster
            // slot, for retained vector stickers.
            let rim = max(2, side * 0.024)
            func ghostLayer(_ color: UInt32, dx: CGFloat, dy: CGFloat, scale: CGFloat = 1) {
                ctx.drawLayer { layer in
                    layer.translateBy(x: rect.midX + dx, y: rect.midY + dy)
                    layer.scaleBy(x: scale, y: scale)
                    layer.translateBy(x: -rect.midX, y: -rect.midY)
                    sticker(id, in: rect, ctx: layer, silhouette: true, silhouetteColor: color)
                }
            }
            for (ux, uy) in [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0),
                             (0.71, 0.71), (0.71, -0.71), (-0.71, 0.71), (-0.71, -0.71)] {
                ghostLayer(0xFFFFFF, dx: rim * CGFloat(ux), dy: rim * CGFloat(uy))
            }
            ghostLayer(0x9A86B4, dx: -rim * 0.18, dy: -rim * 0.30, scale: 0.992)
            ghostLayer(0xF3EAF4, dx: rim * 0.16, dy: rim * 0.34, scale: 0.982)
            return
        }
        if silhouette {
            // Include the offset backing and non-body details. Both the empty
            // slot and curled underside need the exact alpha of the face.
            ctx.drawLayer { layer in
                sticker(id, in: rect, ctx: layer)
                layer.blendMode = .sourceIn
                layer.fill(Path(rect), with: .color(c(silhouetteColor)))
            }
            return
        }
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
        func smile(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat) {
            add(Path { p in
                p.move(to: .init(x: x - width, y: y))
                p.addQuadCurve(to: .init(x: x + width, y: y), control: .init(x: x, y: y + width * 1.8))
                p.addQuadCurve(to: .init(x: x - width, y: y), control: .init(x: x, y: y + 2))
                p.closeSubpath()
            }, 0x713947, body: false)
        }
        let ink: UInt32 = 0x39415C
        let rose: UInt32 = 0xF2748B
        let gold: UInt32 = 0xFFC745
        let mint: UInt32 = 0x67BE97
        let plum: UInt32 = 0x9D88D7
        let pearl: UInt32 = 0xFFF0D8
        switch id {
        case "bunny":
            add(oval(66, 64, 18, 19), pearl)
            add(oval(30, 49, 42, 41), 0x68B9B0)
            add(oval(24, 78, 24, 13), pearl); add(oval(53, 78, 24, 13), pearl)
            add(oval(19, 57, 17, 20), pearl); add(oval(63, 56, 16, 20), pearl)
            add(oval(25, 8, 17, 39), pearl); add(oval(53, 8, 17, 39), pearl)
            add(oval(30, 14, 7, 22), rose, body: false); add(oval(58, 14, 7, 22), rose, body: false)
            add(oval(18, 29, 60, 39), pearl)
            add(oval(32, 43, 6, 9), ink, body: false)
            add(oval(58, 43, 6, 9), ink, body: false)
            add(oval(23, 52, 11, 6), 0xFFAE9A, body: false)
            add(oval(62, 52, 11, 6), 0xFFAE9A, body: false)
            add(oval(44, 51, 8, 5), rose, body: false)
            smile(48, 56, 5)
            add(points([55,23,65,28,77,21,78,37,66,34,55,39]), rose)
            dot(62, 27, 8, gold)
            dot(45, 71, 6, gold)
        case "fox":
            add(Path { p in
                p.move(to: .init(x: 51, y: 86))
                p.addQuadCurve(to: .init(x: 88, y: 41), control: .init(x: 96, y: 89))
                p.addQuadCurve(to: .init(x: 51, y: 86), control: .init(x: 51, y: 46))
                p.closeSubpath()
            }, 0xF68A43)
            add(points([70,51,87,43,87,62,81,58,79,62]), pearl, body: false)
            add(oval(24, 45, 43, 43), 0xF68A43)
            add(oval(30, 56, 23, 28), pearl, body: false)
            add(slab(23, 79, 18, 10, 5), 0x865449); add(slab(46, 79, 18, 10, 5), 0x865449)
            add(points([24,55,60,51,66,69,54,65,42,71]), 0x65B5AB)
            add(points([12,13,34,24,52,24,73,12,70,46,60,56,43,62,25,57,14,47]), 0xF68A43)
            add(points([18,21,29,28,19,34]), 0xAE4B44, body: false)
            add(points([67,20,56,28,66,34]), 0xAE4B44, body: false)
            add(points([15,43,28,44,43,51,59,44,69,43,60,55,43,61,26,56]), pearl, body: false)
            dot(26, 37, 7, ink); dot(53, 37, 7, ink); dot(39, 47, 9, ink)
        case "mushroom":
            add(slab(38, 43, 26, 43, 10), pearl)
            add(arch(13, 14, 74, 44), 0xED6259)
            dot(43, 65, 4, ink); dot(56, 65, 4, ink)
            smile(51, 70, 4)
            dot(29, 38, 12, pearl); dot(49, 26, 14, pearl); dot(65, 40, 9, pearl)
        case "acorn":
            add(slab(45, 10, 12, 26, 4), 0x805D47)
            add(oval(23, 29, 54, 58), 0xD8A36D)
            dot(37, 59, 5, ink); dot(58, 59, 5, ink)
            smile(50, 65, 5)
            add(arch(19, 19, 62, 34), 0xA06D54)
            for x in [30, 43, 56, 69] as [CGFloat] { dot(x, 42, 5, pearl) }
        case "butterfly":
            add(oval(13, 23, 34, 38), rose); add(oval(53, 23, 34, 38), rose)
            add(oval(21, 49, 27, 29), plum); add(oval(52, 49, 27, 29), plum)
            add(points([49,33,37,14,42,14,50,27,58,14,63,14,51,33]), ink)
            dot(28, 59, 8, gold); dot(64, 59, 8, gold)
            add(slab(44, 25, 12, 52, 6), ink); dot(22, 34, 10, pearl); dot(67, 34, 10, pearl)
        case "leaf":
            add(points([17,75,17,47,38,23,80,13,83,44,68,71,36,83]), mint)
            add(points([14,82,63,30,68,32,20,87]), 0x486E61, body: false)
        case "owl":
            add(points([21,40,18,15,39,29,61,29,82,15,79,40]), plum)
            add(oval(21, 24, 58, 59), plum)
            dot(30, 39, 20, pearl); dot(50, 39, 20, pearl); dot(37, 45, 7, ink); dot(56, 45, 7, ink)
            add(oval(15, 53, 13, 23), 0x7664B0); add(oval(72, 53, 13, 23), 0x7664B0)
            add(points([44,60,56,60,50,70]), gold, body: false)
        case "berry":
            add(points([38,37,27,20,46,23,51,10,58,23,75,18,64,37]), mint)
            add(oval(23, 30, 54, 53), rose)
            for x in [33, 48, 63] as [CGFloat] { dot(x, 47, 5, pearl); dot(x + 2, 62, 4, pearl) }
        case "crown":
            add(points([15,29,33,44,50,19,67,44,85,29,77,74,23,74]), gold)
            add(slab(21, 67, 58, 11, 5), 0xF19644)
            for x in [15, 50, 85] as [CGFloat] { add(oval(x - 5, x == 50 ? 12 : 21, 10, 10), gold) }
            dot(44, 53, 12, rose); dot(23, 52, 8, pearl); dot(69, 52, 8, pearl)
        case "slipper":
            add(points([21,40,36,44,50,62,69,64,83,71,76,80,40,78,31,64,28,82,20,82]), plum)
            add(points([48,48,60,54,74,46,70,60,57,64,45,59]), rose)
            dot(55, 51, 9, gold)
            dot(66, 65, 9, pearl)
        case "carriage":
            add(points([38,28,34,12,45,19,51,9,58,19,68,12,62,28]), gold)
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
            add(arch(24, 50, 8, 13), pearl, body: false)
            add(arch(68, 50, 8, 13), pearl, body: false)
            dot(45, 39, 10, pearl)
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
            add(oval(59, 25, 23, 24), 0xAC5075, body: false)
            for x in [64, 70, 76] as [CGFloat] { add(slab(x, 30, 2, 14, 1), pearl, body: false) }
            dot(47, 60, 6, rose)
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
        default: pieces = collection(id)
        }
        let edge = StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round)
        let seam = StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round)
        var backing = g
        backing.translateBy(x: 0, y: 3)
        for (p, _, body) in pieces where body {
            backing.stroke(p, with: .color(c(0xBA9B9B)), style: edge)
        }
        for (p, _, body) in pieces where body {
            g.stroke(p, with: .color(c(0xFFFDF5)), style: edge)
        }
        for (p, color, body) in pieces {
            g.fill(p, with: .color(c(color)))
            if body {
                // Each vinyl lobe has a shade plane and a short reflected
                // window. Clip them to the artwork, including narrow handles.
                let box = p.boundingRect
                if box.width >= 18 && box.height >= 16 {
                    var enamel = g
                    enamel.clip(to: p)
                    let shade = oval(box.minX - box.width * 0.2, box.maxY - box.height * 0.22,
                                     box.width * 1.4, box.height * 0.45)
                    enamel.fill(shade, with: .color(c(0x742E62).opacity(0.14)))
                    let gloss = oval(box.minX + box.width * 0.17, box.minY + box.height * 0.10,
                                     box.width * 0.39, min(6, box.height * 0.16))
                    enamel.fill(gloss, with: .color(Color.white.opacity(0.48)))
                    let glint = oval(box.minX + box.width * 0.59, box.minY + box.height * 0.12, 3, 3)
                    enamel.fill(glint, with: .color(Color.white.opacity(0.72)))
                }
                g.stroke(p, with: .color(c(ink)), style: seam)
            }
        }
    }
}
