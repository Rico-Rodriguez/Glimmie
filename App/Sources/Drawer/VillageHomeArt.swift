import SwiftUI

/// Illustrated native Home: shared vector palette, bounded static path work.
enum VillageHomeArt {
    enum Door { case puffy, dressUp, play }

    static func backdrop(_ g: GraphicsContext, size: CGSize, neighborhood: HomeNeighborhood = .meadow) {
        g.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: neighborhood.washHex)))
        paint(skyRows, g, size: size, dimensions: CGSize(width: 1000, height: 650))
    }

    static func door(_ g: GraphicsContext, size: CGSize, kind: Door) {
        let dimensions = CGSize(width: 200, height: 270)
        switch kind {
        case .puffy:
            paint(roseGate, g, size: size, dimensions: dimensions)
        case .dressUp:
            paint(lavenderGate, g, size: size, dimensions: dimensions)
        case .play:
            paint(tealGate, g, size: size, dimensions: dimensions)
        }
    }

    static func hero(_ g: GraphicsContext, size: CGSize, blink: Bool) {
        paint(blink ? sleepingMascot : awakeMascot, g, size: size,
              dimensions: CGSize(width: 140, height: 150))
    }

    private struct Mark {
        let path: Path
        let ink: Color
        var lineWidth: CGFloat = 0
    }

    private static func paint(_ marks: [Mark], _ g: GraphicsContext, size: CGSize, dimensions: CGSize) {
        var p = g
        p.scaleBy(x: size.width / dimensions.width, y: size.height / dimensions.height)
        for mark in marks {
            if mark.lineWidth > 0 {
                p.stroke(mark.path, with: .color(mark.ink),
                         style: StrokeStyle(lineWidth: mark.lineWidth, lineCap: .round, lineJoin: .round))
            } else {
                p.fill(mark.path, with: .color(mark.ink))
            }
        }
    }

    private static func marks(_ data: String, palette: [String: UInt32] = [:]) -> [Mark] {
        data.split(separator: "\n").compactMap { row in
            let terms = row.split(separator: " ")
            guard terms.count > 2,
                  let hex = palette[String(terms[1])] ?? UInt32(terms[1], radix: 16) else { return nil }
            let values = terms.dropFirst(2).compactMap { Double($0).map { CGFloat($0) } }
            guard values.count == terms.count - 2 else { return nil }
            let color = Color(hex: hex)
            switch terms[0] {
            case "R", "E":
                guard values.count >= 4 else { return nil }
                let r = CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
                if terms[0] == "E" { return Mark(path: Path(ellipseIn: r), ink: color) }
                guard values.count == 5 else { return nil }
                return Mark(path: Path(roundedRect: r, cornerRadius: values[4]), ink: color)
            case "P", "L":
                let start = terms[0] == "L" ? 1 : 0
                guard values.count - start >= 4, (values.count - start).isMultiple(of: 2) else { return nil }
                let points = stride(from: start, to: values.count, by: 2)
                    .map { CGPoint(x: values[$0], y: values[$0 + 1]) }
                var path = Path()
                path.addLines(points)
                if start == 0 { path.closeSubpath() }
                return Mark(path: path, ink: color, lineWidth: start == 0 ? 0 : values[0])
            default:
                return nil
            }
        }
    }

    private static let skyRows = marks(sky)
    private static let roseGate = marks(gate, palette: ["FRAME": 0xD68E8C, "DEEP": 0xA65865, "PALE": 0xFDE3C4]) + marks(rose)
    private static let lavenderGate = marks(gate, palette: ["FRAME": 0xB89CC8, "DEEP": 0x8872A5, "PALE": 0xFFECCF]) + marks(lavender)
    private static let tealGate = marks(gate, palette: ["FRAME": 0x87B4A7, "DEEP": 0x527E79, "PALE": 0xFFEABB]) + marks(teal)
    private static let awakeMascot = marks(mascot) + marks(openEyes)
    private static let sleepingMascot = marks(mascot) + marks(closedEyes)

    private static let sky = """
    R CBE8E5 0 0 1000 650 0
    E F9EDBA 765 42 131 131
    E FFF4CA 786 63 89 89
    E FFF3D3 95 105 108 28
    E FFF3D3 109 91 41 32
    E FFF3D3 142 85 38 40
    E FFF3D3 381 62 78 21
    E FFF3D3 398 49 40 32
    E FFF3D3 683 158 107 26
    E FFF3D3 699 145 40 32
    E FFF3D3 728 140 38 34
    P A4C7A5 0 282 66 245 137 224 208 221 293 242 394 280 488 291 580 273 650 236 735 213 829 207 910 224 1000 273 1000 456 0 456
    P 85AF91 0 323 97 296 205 295 319 309 430 333 527 337 625 322 735 293 834 281 921 287 1000 311 1000 470 0 470
    P ADBF82 0 359 123 376 271 387 465 399 650 390 833 373 1000 362 1000 650 0 650
    P DAB487 0 497 123 473 295 455 483 447 683 446 843 459 1000 486 1000 608 834 592 653 582 447 585 211 603 0 631
    P F6D8A4 0 505 123 482 295 464 483 456 683 455 843 468 1000 495 1000 596 834 581 653 572 447 576 211 594 0 620
    L 916850 13 58 426 64 317
    L 916850 7 64 371 81 332
    E 587D66 7 262 94 93
    E 6D9771 48 268 70 86
    E 7CA572 26 242 70 81
    E D78F72 38 279 13 12
    E E8B778 79 297 13 11
    E D78F72 49 321 12 10
    L 916850 10 940 420 936 327
    L 916850 6 936 370 916 339
    E 537E66 885 267 79 90
    E 6D9771 929 273 62 74
    E 7CA572 910 250 66 77
    E D78F72 929 276 11 11
    E E8B778 962 305 12 10
    E D78F72 921 326 12 10
    E EBC59A 49 551 44 9
    E EBC59A 151 567 58 9
    E EBC59A 324 541 41 8
    E EBC59A 451 556 46 8
    E EBC59A 587 524 33 8
    E EBC59A 715 539 48 8
    E EBC59A 850 557 42 9
    E EBC59A 950 531 38 8
    L 466C56 3 38 470 40 456
    E FFF0BF 34 445 13 13
    E C98152 38 449 5 5
    L 466C56 3 108 637 105 620
    E FFDBAD 99 611 13 13
    E C98152 103 615 5 5
    L 466C56 3 335 626 337 610
    E FFF0BF 331 601 13 13
    E C98152 335 605 5 5
    L 466C56 3 678 616 679 602
    E FFF0BF 673 593 13 13
    E C98152 677 597 5 5
    L 466C56 3 906 447 905 432
    E FFDBAD 899 422 13 13
    E C98152 903 426 5 5
    L 466C56 3 961 632 959 616
    E FFF0BF 953 607 13 13
    E C98152 957 611 5 5
    """

    private static let gate = """
    E B08965 12 251 176 17
    R 694F4C 23 76 154 183 17
    R FRAME 27 79 146 176 15
    P 694F4C 8 89 19 59 83 19 100 8 179 57 194 89
    P DEEP 14 85 24 61 100 14 176 61 188 85
    L FRAME 5 27 69 100 26 173 69
    L 764F59 2 32 72 27 83
    L 764F59 2 57 70 52 83
    L 764F59 2 82 70 77 83
    L 764F59 2 107 70 102 83
    L 764F59 2 132 70 127 83
    L 764F59 2 157 70 152 83
    R 694F4C 19 83 162 15 5
    R E7AF77 22 85 156 10 4
    E 694F4C 43 104 114 106
    R 694F4C 43 151 114 103 0
    E PALE 47 109 106 103
    R PALE 47 155 106 94 0
    L E0BD93 2 55 164 55 241
    L E0BD93 2 146 164 146 241
    E 8D6949 141 207 9 9
    R 694F4C 29 244 142 14 4
    R E8BA80 33 246 134 9 3
    R 694F4C 20 253 160 12 4
    R F9D7A4 23 254 154 8 3
    """

    private static let rose = """
    P FDEAC1 100 40 107 49 118 50 110 57 112 67 100 62 88 67 90 57 82 50 93 49
    P D48689 100 46 106 52 112 53 107 57 108 62 100 58 93 62 94 56 90 53 96 53
    R 92514E 28 215 14 15 3
    R E2B281 29 216 12 11 2
    E FDEAC1 27 206 8 10
    E F6BBAD 35 203 8 13
    R 92514E 158 215 14 15 3
    R E2B281 159 216 12 11 2
    E FDEAC1 157 205 8 10
    E F6BBAD 165 204 8 13
    """

    private static let lavender = """
    P F4DFAD 100 43 112 46 117 57 107 61 103 67 97 67 93 61 83 57 88 46
    E AE81AE 95 49 10 10
    R 976582 31 117 9 110 3
    R BA91B4 33 121 5 102 2
    R 976582 161 117 9 110 3
    R BA91B4 163 121 5 102 2
    """

    private static let teal = """
    P F4DFAD 100 42 114 47 116 56 106 66 94 66 84 56 86 47
    R 537E78 97 47 6 16 2
    R 537E78 92 52 16 6 2
    R 537E78 28 210 13 16 3
    R DFC09A 30 212 9 11 2
    E 90AD76 29 203 10 12
    R 537E78 158 210 13 16 3
    R DFC09A 160 212 9 11 2
    E 90AD76 159 203 10 12
    """

    private static let mascot = """
    E BF986F 15 128 112 13
    E 927163 90 89 39 39
    E D6A680 97 94 30 30
    E 705447 32 26 23 70
    E 705447 82 24 22 70
    E DAB89A 35 29 17 62
    E DAB89A 85 27 16 62
    E E6ADA1 40 36 8 41
    E E6ADA1 89 34 8 41
    E 705447 38 76 64 54
    E B78573 41 78 58 51
    E E8C5A5 52 88 36 41
    E 705447 33 113 30 24
    E 705447 79 113 31 24
    E DAB89A 36 115 26 20
    E DAB89A 81 115 26 20
    E 705447 22 47 96 63
    E E4BE9C 25 49 90 58
    E FAE0BA 42 76 57 27
    E D9958A 35 79 14 9
    E D9958A 93 79 14 9
    E 694E49 64 79 12 8
    L 694E49 2 70 85 70 90 65 94 61 93
    L 694E49 2 70 90 75 94 79 93
    P C97E78 53 106 87 106 81 118 66 122 58 116
    E F5D591 66 110 9 8
    """

    private static let openEyes = """
    E 694E49 49 67 8 12
    E 694E49 85 67 8 12
    E FFF6DC 51 68 3 4
    E FFF6DC 87 68 3 4
    """

    private static let closedEyes = """
    L 694E49 2 49 74 53 71 57 74
    L 694E49 2 85 74 89 71 93 74
    """
}
