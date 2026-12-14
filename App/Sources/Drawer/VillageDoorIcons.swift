import SwiftUI

/// Native Home signs. These are the same proof-replayable source paths shown
/// inside the actual button; no font, separate icon asset or text is required.
enum VillageDoorIcons {
    private struct Mark {
        let path: Path
        let ink: Color
        var lineWidth: CGFloat = 0
    }

    static var routeIDs: Set<String> { Set(art.keys) }

    static func draw(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        var p = ctx
        p.translateBy(x: rect.minX, y: rect.minY)
        p.scaleBy(x: rect.width / 100, y: rect.height / 100)
        for mark in rendered[id] ?? fallback {
            if mark.lineWidth > 0 {
                p.stroke(mark.path, with: .color(mark.ink),
                         style: StrokeStyle(lineWidth: mark.lineWidth, lineCap: .round, lineJoin: .round))
            } else {
                p.fill(mark.path, with: .color(mark.ink))
            }
        }
    }

    private static func marks(_ data: String) -> [Mark] {
        data.split(separator: "\n").compactMap { row in
            let terms = row.split(separator: " ")
            guard terms.count >= 6, let hex = UInt32(terms[1], radix: 16) else { return nil }
            let n = terms.dropFirst(2).compactMap { Double($0).map { CGFloat($0) } }
            guard n.count == terms.count - 2 else { return nil }
            let color = Color(hex: hex)
            switch terms[0] {
            case "R", "E":
                guard n.count >= 4 else { return nil }
                let rect = CGRect(x: n[0], y: n[1], width: n[2], height: n[3])
                if terms[0] == "E" { return Mark(path: Path(ellipseIn: rect), ink: color) }
                guard n.count == 5 else { return nil }
                return Mark(path: Path(roundedRect: rect, cornerRadius: n[4]), ink: color)
            case "P", "L":
                let start = terms[0] == "L" ? 1 : 0
                guard n.count - start >= 4, (n.count - start).isMultiple(of: 2) else { return nil }
                let points = stride(from: start, to: n.count, by: 2).map { CGPoint(x: n[$0], y: n[$0 + 1]) }
                var path = Path()
                path.addLines(points)
                if start == 0 { path.closeSubpath() }
                return Mark(path: path, ink: color, lineWidth: start == 0 ? 0 : n[0])
            default:
                return nil
            }
        }
    }

    private static let rendered = art.mapValues { marks($0) }
    private static let fallback = marks("""
    P 685167 14 44 50 17 86 44 80 48 80 83 20 83 20 48
    R D9AC92 25 44 50 35 4
    R F7D691 43 56 14 23 4
    """)

    private static let art: [String: String] = [
        "puffy-stickers": puffy,
        "dressup": dress,
        "petvet": vet,
        "coloring": coloring,
        "bakery": bakery,
        "icecream": ice,
        "pizza": pizza,
        "garden": garden,
        "spa": spa,
        "aquarium": aquarium,
        "potionlab": potion,
        "salon": salon,
        "tidy": tidy,
        "fairies": fairies,
        "water-paint": water,
        "window-fog": fog,
        "bubble-garden": bubble,
        "felt-board": felt,
    ]

    private static let puffy = """
    P 604552 9 26 31 17 49 27 71 17 91 26 89 77 70 73 49 85 29 74 10 79
    P FFF0C9 14 29 30 22 48 32 48 78 29 69 14 73
    P FFF2D5 51 31 71 22 86 29 85 71 70 68 51 79
    E B65C77 21 35 15 16
    E B65C77 31 35 15 16
    P B65C77 21 44 46 44 34 60
    P DDA950 69 31 73 41 83 42 75 48 77 59 69 53 60 58 62 48 56 42 66 41
    E FFF8E5 25 36 7 4
    E ED9C98 23 55 10 5
    """

    private static let dress = """
    P 644657 32 20 42 24 49 32 57 24 68 20 75 36 65 44 64 50 88 84 68 92 49 90 30 92 12 84 35 49 34 44 25 36
    P CE7D9A 33 26 42 29 49 37 58 29 67 26 70 35 60 41 59 50 82 82 66 87 48 85 30 87 18 82 40 50 39 41 30 35
    P F0A7B0 46 49 53 49 69 84 56 87 43 84 30 86
    R F3D391 38 46 24 8 3
    E FFF2CE 44 45 11 11
    """

    private static let coloring = """
    P 5D4870 20 20 68 14 79 67 32 76
    P FFF1CD 25 24 64 19 72 64 36 70
    L 7EAD80 4 39 52 47 43 53 50 63 35
    P 604850 23 65 34 60 51 84 45 93 38 88
    P D88269 24 66 31 62 48 84 43 88
    P 604850 72 42 80 38 90 74 82 84 77 75
    P 6BA3B5 74 43 79 41 87 74 81 77
    """

    private static let vet = """
    E 604854 9 26 31 49
    E 604854 63 26 28 49
    E 876446 12 29 25 42
    E 876446 66 29 22 42
    E 604854 23 23 56 58
    E DCB48A 26 26 50 53
    E FFF0CA 39 51 27 23
    E 604854 36 44 7 9
    E 604854 59 44 7 9
    E 604854 47 53 12 9
    L 604854 2 53 61 53 66 48 68 44 66
    R FFF6DC 68 64 24 23 5
    R A94960 77 68 6 15 1
    R A94960 73 72 14 6 1
    """

    private static let bakery = """
    P 67465A 16 50 84 50 73 84 65 90 35 90 27 83
    P A96D87 22 58 78 58 69 83 62 86 36 86 31 81
    E 67465A 15 37 70 27
    E D58EA7 18 38 64 22
    E E5A2B3 24 28 50 25
    E EAB2BF 33 23 34 23
    E B05267 44 13 16 17
    L 8A6949 3 53 16 61 8
    L E9BCB0 3 38 68 42 82
    L E9BCB0 3 62 68 59 82
    """

    private static let ice = """
    P 654D52 28 53 73 53 54 94 47 94
    P D9A768 34 57 67 57 50 90
    L A6754F 2 39 63 57 74
    L A6754F 2 46 80 61 64
    E 654D52 23 22 55 43
    E A8CAA5 26 25 49 38
    E F1B5BA 37 17 27 26
    E FFF1CD 34 29 13 8
    E A56D89 58 41 5 4
    """

    private static let pizza = """
    P 704A50 11 27 34 19 63 19 89 28 55 89 48 92
    P C17B59 15 30 35 23 62 23 85 30 51 87
    P DC8D65 21 36 40 30 61 30 78 36 52 81
    P F2CB74 25 38 42 33 61 33 75 38 52 77
    E A74D56 31 39 13 13
    E A74D56 55 39 13 13
    E A74D56 46 56 13 13
    L 6B855C 3 48 47 51 51
    L 6B855C 3 57 57 62 56
    """

    private static let garden = """
    P 674F50 29 57 72 57 66 87 34 87
    P C28368 34 60 68 60 62 83 38 83
    R E6A382 25 51 50 13 4
    L 558162 6 50 55 51 32
    E 79A069 31 34 20 13
    E 8BAD6D 52 32 17 14
    E D38D86 38 15 15 15
    E D38D86 49 13 15 15
    E D38D86 52 25 15 15
    E D38D86 40 26 15 15
    E ECCB73 46 22 13 12
    """

    private static let spa = """
    E 685050 12 38 76 49
    E 83B5BE 16 41 68 42
    E F8EBD0 20 48 60 25
    E 8CBBC2 26 54 48 15
    E 685050 31 43 32 24
    E E6AD5F 34 45 28 19
    E E6AD5F 49 31 19 19
    P D69153 64 39 76 42 65 46
    E 685050 59 36 4 5
    E ECFAF1 19 24 12 12
    E ECFAF1 35 17 10 10
    E ECFAF1 74 21 10 10
    """

    private static let aquarium = """
    P 5E515E 26 49 10 30 10 67
    P C27855 28 49 14 35 14 62
    E 5E515E 22 27 62 45
    E D8955B 25 30 56 39
    P FFF0D0 37 31 45 31 43 66 35 63
    P FFF0D0 52 30 61 31 62 68 54 69
    E 5E515E 69 42 7 8
    E FFF2CF 71 44 2 2
    E A4D1CB 81 28 10 10
    E A4D1CB 74 18 6 6
    """

    private static let potion = """
    P 614B61 37 15 63 15 63 42 77 60 74 78 64 89 37 89 25 78 23 63 37 41
    P B9D2BE 41 20 59 20 59 43 73 61 70 76 62 85 39 85 29 76 27 65 41 43
    P AB7CAB 30 62 47 65 61 58 71 62 68 74 61 82 40 82 32 74
    R AA785D 36 12 28 11 3
    E E4AACC 36 67 7 7
    E E4AACC 56 71 9 8
    E FBF1CE 68 22 9 9
    """

    private static let salon = """
    R 68505B 21 21 39 62 7
    R D58E8E 25 25 31 54 4
    L FFF0CE 4 31 31 31 71
    L FFF0CE 4 38 31 38 71
    L FFF0CE 4 45 31 45 71
    L FFF0CE 4 52 31 52 71
    L 614F59 5 59 72 79 27
    L 614F59 5 78 71 62 27
    E 9AAAB1 54 66 15 16
    E 9AAAB1 71 66 15 16
    E FFF2D5 58 70 7 8
    E FFF2D5 75 70 7 8
    """

    private static let tidy = """
    P 674F52 14 48 39 33 64 36 86 49 78 77 54 90 23 77
    P E0AF78 20 51 50 62 52 85 27 74
    P B9805C 52 62 81 51 74 74 55 85
    P F4CD88 19 48 38 37 64 39 81 48 51 59
    E 986A62 33 30 13 14
    E 986A62 57 34 12 14
    E B88A77 35 36 31 20
    E E5BB96 43 42 16 11
    E 685159 43 42 4 4
    E 685159 56 42 4 4
    E 685159 49 47 6 4
    """

    private static let fairies = """
    E 73608E 14 30 32 29
    E 73608E 53 30 33 29
    E C5AECE 17 32 29 23
    E C5AECE 54 32 29 23
    E E0C5E1 26 49 23 20
    E E0C5E1 51 49 24 20
    P B47595 45 52 55 52 66 77 35 77
    E 775653 35 20 31 34
    E F1C9A4 38 25 24 25
    E 695058 43 35 4 5
    E 695058 54 35 4 5
    P E9BB62 74 15 77 22 84 24 78 29 79 36 73 32 67 35 68 28 63 23 70 22
    """

    private static let water = """
    R 694F5A 20 18 61 62 8
    R B5D4C8 24 22 53 54 5
    P 80A779 27 68 39 50 47 59 58 44 74 66 74 74 28 74
    E F8DE8B 53 29 14 14
    P 557F9B 32 40 42 24 51 41 53 48 49 56 41 60 34 57 29 49
    E 91C2D0 32 43 7 11
    L 8D6853 6 58 78 79 57
    P 4C747D 50 86 53 76 60 74 62 81 57 89
    E C8E9DA 50 83 6 4
    """

    private static let fog = """
    R 615365 17 17 66 66 10
    R 9FC0C7 22 22 56 56 6
    R DBE8DB 26 26 48 48 5
    L 856E65 4 50 23 50 76
    L 856E65 4 23 51 76 51
    L 7DA7B3 4 30 38 43 34 56 41 66 36
    L 7DA7B3 3 33 62 44 58 54 64 62 58
    E 90AEBA 28 31 4 7
    E 90AEBA 68 55 4 7
    E 90AEBA 68 32 4 7
    """

    private static let bubble = """
    E 628789 13 18 57 58
    E 9AC7C2 17 22 49 50
    E C9E8D2 22 25 21 15
    E 75A69C 60 48 27 28
    E B7DCCE 63 51 21 22
    E A1C4C8 66 21 17 17
    E EBF2CF 68 23 13 13
    L 6B8C62 4 54 87 62 68
    E D68986 53 66 11 10
    E D68986 61 64 10 11
    E D68986 61 73 10 10
    E EACA76 58 70 7 7
    """

    private static let felt = """
    R 665163 15 20 70 65 9
    R B9A4C4 20 25 60 55 6
    P 7A6178 27 63 45 43 55 53 65 40 75 61 71 72 31 72
    P 84A278 29 62 45 46 55 56 65 44 72 62 69 68 32 68
    E DCAD63 32 31 14 14
    L F2DFB7 2 33 65 37 65
    L F2DFB7 2 42 65 46 65
    L F2DFB7 2 51 65 55 65
    L F2DFB7 2 60 65 64 65
    L E5CDE2 2 24 29 28 29
    L E5CDE2 2 73 75 77 75
    """
}
