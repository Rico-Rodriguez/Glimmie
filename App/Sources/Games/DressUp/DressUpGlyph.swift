import SwiftUI

/// Fixed pictograms for navigation. Live, recolored art belongs in item cells,
/// not on controls whose meaning must stay recognizable between outfits.
/// Each path lives on the same 48-point grid with rounded, 3-point navy ink.
struct DressUpGlyph: View {
    let id: String

    private struct Stroke {
        let path: Path
        let fill: Color?
        let outline: Bool

        init(_ d: String, _ fill: Color? = nil, outline: Bool = true) {
            self.path = StorybookPathParser.path(d) ?? Path()
            self.fill = fill
            self.outline = outline
        }

        init(oval x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat,
             _ fill: Color, outline: Bool = true) {
            path = Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
            self.fill = fill
            self.outline = outline
        }
    }

    private static let eyes = [13, 27].flatMap { x -> [Stroke] in
        [Stroke(oval: CGFloat(x), 19, 8, 12, Theme.ink, outline: false),
         Stroke(oval: CGFloat(x + 3), 21, 3, 3, Theme.cream, outline: false)]
    }

    private static let cheeks = [
        Stroke(oval: 6, 22, 10, 9, Theme.pink, outline: false),
        Stroke(oval: 32, 22, 10, 9, Theme.pink, outline: false)
    ]

    private static let drawings: [String: [Stroke]] = [
        "me": [
            Stroke(oval: 6, 6, 36, 36, Theme.peachWash),
            Stroke("M5 22C5 0 41 0 43 22C33 22 28 18 24 13C21 19 13 22 5 22Z", Theme.timber),
            Stroke(oval: 14, 24, 5, 7, Theme.ink, outline: false),
            Stroke(oval: 29, 24, 5, 7, Theme.ink, outline: false),
            Stroke(oval: 16, 25, 2, 2, Theme.cream, outline: false),
            Stroke(oval: 31, 25, 2, 2, Theme.cream, outline: false),
            Stroke("M20 34C22 37 26 37 28 34")
        ],
        "clothes": [
            Stroke("M6 20L20 13C28 9 32 5 24 5C21 5 19 7 19 9"),
            Stroke("M5 22L24 12L43 22L43 25H5Z", Theme.apricot),
            Stroke("M11 25V39H37V25", Theme.sky),
            Stroke("M18 25V32M30 25V32")
        ],
        "sets": [
            Stroke("M6 11H36V41H6Z", Theme.mint),
            Stroke("M12 5H42V35H12Z", Theme.cream),
            Stroke("M27 9L30 16L38 17L32 22L33 30L27 26L21 30L22 22L16 17L24 16Z", Theme.lemon)
        ],
        "extras": [
            Stroke("M5 12L15 21L24 7L33 21L43 12L38 37H10Z", Theme.lemon),
            Stroke("M10 30H38"), Stroke(oval: 21, 20, 6, 6, Theme.pink, outline: false)
        ],
        "scene": [
            Stroke("M5 8H43V40H5Z", Theme.skyWash),
            Stroke(oval: 27, 12, 10, 10, Theme.lemon),
            Stroke("M5 32L17 19L29 31L35 25L43 32V40H5Z", Theme.eucalyptus)
        ],
        "skin": [
            Stroke(oval: 4, 17, 19, 19, Theme.peachWash),
            Stroke(oval: 14, 9, 20, 20, Theme.peach),
            Stroke(oval: 25, 17, 19, 19, Theme.timberShade)
        ],
        "hair": [
            Stroke("M6 39V24C6 0 42 0 42 24V39L31 42V26C25 24 21 19 20 15C20 22 17 25 16 26V42Z", Theme.timber),
            Stroke("M28 12L34 7L41 12L34 17Z", Theme.pink)
        ],
        "eyes": eyes,
        "mouthAndBlush": cheeks + [Stroke("M13 18H35C34 38 14 38 13 18Z", Theme.pink)],
        "faceShape": [
            Stroke("M7 21C7 1 41 1 41 21C41 34 29 42 24 42C19 42 7 34 7 21Z", Theme.peachWash),
            Stroke("M21 20L19 26L24 27M28 32C26 34 22 34 20 32")
        ],
        "brows": [Stroke("M6 25C9 20 14 19 19 22M29 22C34 19 39 20 42 25")],
        "cheeks": cheeks + [Stroke("M19 27C21 31 27 31 29 27")],
        "nose": [Stroke("M21 13C20 21 14 25 15 29C16 34 27 35 33 30", Theme.peach)],
        "makeup": [
            Stroke("M10 37L27 18L33 24L16 43Z", Theme.mint),
            Stroke("M24 17C28 6 39 10 40 5C46 15 39 25 32 25Z", Theme.pink)
        ],
        "dress": [
            Stroke("M14 7H20C20 13 28 13 28 7H34L31 21L41 39C31 43 17 43 7 39L17 21Z", Theme.berry),
            Stroke("M17 21H31")
        ],
        "top": [
            Stroke("M17 7C18 15 30 15 31 7L43 14L39 24L34 22V40H14V22L9 24L5 14Z", Theme.sky)
        ],
        "bottom": [
            Stroke("M11 8H37L40 40H28L24 22L20 40H8Z", Theme.lilac),
            Stroke("M11 15H37")
        ],
        "outer": [
            Stroke("M17 7H31L40 13L44 33L36 35L33 24V41H15V24L12 35L4 33L8 13Z", Theme.mint),
            Stroke("M17 7L24 19L31 7M24 19V41")
        ],
        "socks": [
            Stroke("M12 6H31V23L38 28C49 35 37 46 30 42L12 32Z", Theme.pinkWash),
            Stroke("M12 14H31M23 38L32 26")
        ],
        "shoes": [
            Stroke("M6 14L14 13C17 18 22 19 25 13L34 24C40 24 43 27 43 34V37H5Z", Theme.apricot),
            Stroke("M6 31H42M24 20L28 17M28 24L32 21")
        ],
        "earrings": [
            Stroke("M15 17C14 21 8 26 8 31C8 41 22 41 22 31C22 26 16 21 15 17Z", Theme.sky),
            Stroke("M33 17C32 21 26 26 26 31C26 41 40 41 40 31C40 26 34 21 33 17Z", Theme.sky),
            Stroke(oval: 11, 8, 8, 8, Theme.lemon), Stroke(oval: 29, 8, 8, 8, Theme.lemon)
        ],
        "hat": [
            Stroke("M10 28L14 10C16 6 32 6 34 10L38 28Z", Theme.apricot),
            Stroke("M12 21H36"), Stroke(oval: 4, 26, 40, 10, Theme.lemon)
        ],
        "glasses": [
            Stroke("M4 18L9 20M19 23C22 20 26 20 29 23M39 20L44 18"),
            Stroke(oval: 5, 16, 16, 17, Theme.skyWash), Stroke(oval: 27, 16, 16, 17, Theme.skyWash)
        ],
        "neck": [
            Stroke("M6 11C6 35 42 35 42 11"),
            Stroke("M24 24L31 31L24 39L17 31Z", Theme.berry)
        ],
        "back": [
            Stroke("M24 24C8 0 0 9 8 24C2 36 13 44 24 30C35 44 46 36 40 24C48 9 40 0 24 24Z", Theme.lilac),
            Stroke("M24 21V31")
        ],
        "hold": [
            Stroke("M8 40L30 18"),
            Stroke("M31 5L35 13L44 14L37 21L38 30L31 26L23 30L24 21L18 14L27 13Z", Theme.lemon)
        ]
    ]

    private static func key(_ id: String) -> String {
        switch id {
        case "hairBack", "hairFront": return "hair"
        case "face": return "faceShape"
        case "mouth": return "mouthAndBlush"
        case "bg": return "scene"
        default: return id
        }
    }

    static func hasDrawing(_ id: String) -> Bool {
        guard let marks = drawings[key(id)], !marks.isEmpty else { return false }
        return marks.allSatisfy { !$0.path.isEmpty }
    }

    var body: some View {
        Canvas { ctx, size in
            let side = min(size.width, size.height)
            ctx.translateBy(x: (size.width - side) / 2, y: (size.height - side) / 2)
            ctx.scaleBy(x: side / 48, y: side / 48)
            let pen = StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round)
            for mark in Self.drawings[Self.key(id)] ?? [] {
                if let color = mark.fill { ctx.fill(mark.path, with: .color(color)) }
                if mark.outline { ctx.stroke(mark.path, with: .color(Theme.ink), style: pen) }
            }
        }
        .accessibilityHidden(true)
    }
}
