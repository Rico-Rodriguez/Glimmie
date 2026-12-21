import SwiftUI

/// Storybook silhouettes on a 24-point grid. Interior paths and dots can punch out paper
/// windows. Strokes sit above the silhouette and have the same rounded ends as the chrome.
struct ChromeDrawing: View {
    private let silhouette: Path
    private let lines: Path
    private let lineWidth: CGFloat

    private init(fill: String = "", dots: [(CGFloat, CGFloat, CGFloat)] = [],
                 stroke: String = "", width: CGFloat = 2.5) {
        var silhouette = Self.path(fill)
        for (x, y, radius) in dots {
            silhouette.addEllipse(in: CGRect(x: x - radius, y: y - radius,
                                             width: radius * 2, height: radius * 2))
        }
        self.silhouette = silhouette
        self.lines = Self.path(stroke)
        self.lineWidth = width
    }

    private static func path(_ data: String) -> Path {
        guard !data.isEmpty else { return Path() }
        guard let path = StorybookPathParser.path(data) else {
            preconditionFailure("Invalid bundled chrome path: \(data)")
        }
        return path
    }

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 24, y: size.height / 24)
            context.fill(silhouette, with: .foreground, style: FillStyle(eoFill: true))
            context.stroke(lines, with: .foreground,
                           style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
    }

    private static let heart = "M12 21 C10 19 2 14 2 8 C2 2 9 1 12 7 C15 1 22 2 22 8 C22 14 14 20 12 21 Z"
    private static let bin = "M5 8 H19 L18 20 C18 21 17 22 16 22 H8 C7 22 6 21 6 20 Z"
    private static let lid = "M3 5 H21 M9 5 V3 H15 V5"
    private static let arrow = "M3 12 H20 M14 5 L21 12 L14 19"
    private static let paw = "M5 18 C5 15 7 15 8 12 C10 8 14 8 16 12 C17 15 20 15 20 18 C20 22 16 21 12 20 C9 20 5 23 5 18 Z"
    private static let toes: [(CGFloat, CGFloat, CGFloat)] = [(4, 10, 2.2), (9, 6, 2.5), (15, 5.5, 2.5), (20, 9, 2.2)]
    private static let smile = ChromeDrawing(fill: "M6 13 C9 16 15 16 18 13 C17 21 7 21 6 13 Z",
        dots: [(12, 12, 10), (8, 9, 1.4), (16, 9, 1.4)])
    // The nail-studio hand in miniature: same silhouette, small nail beds
    // punched out as paper windows inset on the fingertips.
    private static let hand = ChromeDrawing(fill: "M9.4 23.0 L9.5 18.7 L9.2 16.6 L8.7 15.6 L6.7 13.2 L4.3 9.0 L4.1 8.2 L4.8 7.3 L5.8 7.3 L6.5 7.9 L7.8 9.8 L8.5 10.0 L8.6 9.4 L7.8 4.1 L8.0 3.1 L8.4 2.5 L9.0 2.3 L9.7 2.4 L10.2 2.8 L10.5 3.6 L10.9 7.3 L11.1 7.5 L11.3 2.2 L11.8 1.3 L12.7 1.0 L13.5 1.3 L14.0 2.1 L14.1 7.4 L14.4 7.1 L14.7 3.1 L15.6 2.2 L16.7 2.3 L17.2 3.1 L17.0 8.8 L18.1 5.0 L18.5 4.7 L19.1 4.7 L19.6 5.0 L19.8 5.5 L18.5 12.6 L16.7 16.9 L16.6 23.0 Z",
        dots: [(5.5, 8.6, 0.7), (9.2, 3.6, 0.7), (12.7, 2.4, 0.7), (15.9, 3.4, 0.7), (18.8, 5.8, 0.7)])
    private static let photo = ChromeDrawing(
        fill: "M5 5 H22 V18 H5 Z M7 15 L11 10 L14 13 L17 9 L20 15 Z",
        dots: [(9, 8, 1.2)], stroke: "M2 9 V21 H18")
    private static let pointer = "M8 13 L5 6 C4 3 7 2 8 5 L12 12 L13 10 L15 11 L16 10 L18 12 L19 12 C23 13 23 17 21 20 L19 22 H13 L5 18 C2 16 3 13 6 14 L9 16 Z"
    private static let lens = "M12 5 C7 2 2 6 3 11 C3 16 9 19 13 15 C17 12 16 7 12 5 Z M14 15 L21 22"
    private static let eye = "M2 12 C7 3 17 3 22 12 C17 21 7 21 2 12 Z"

    static let named: [String: ChromeDrawing] = [
        // Controls and tools
        "arrow.right": .init(stroke: arrow, width: 3),
        "arrow.up": .init(stroke: "M12 21 V3 M5 10 L12 3 L19 10", width: 3),
        "arrow.down": .init(stroke: "M12 3 V21 M5 14 L12 21 L19 14", width: 3),
        "arrow.left.and.right": .init(stroke: "M2 12 H22 M7 7 L2 12 L7 17 M17 7 L22 12 L17 17"),
        "arrow.up.circle.fill": .init(fill: "M12 4 L5 12 H10 V19 H14 V12 H19 Z", dots: [(12, 12, 11)]),
        "arrow.forward.circle.fill": .init(fill: "M19 12 L11 5 V10 H5 V14 H11 V19 Z", dots: [(12, 12, 11)]),
        "arrowtriangle.down.fill": .init(fill: "M2 6 H22 L12 20 Z"),
        "arrow.triangle.2.circlepath": .init(stroke: "M3 10 C4 3 15 1 20 8 M20 3 V9 H14 M21 15 C19 22 9 23 4 16 M4 21 V15 H10"),
        "arrow.up.left.and.arrow.down.right": .init(stroke: "M3 9 V3 H9 M3 3 L9 9 M21 15 V21 H15 M21 21 L15 15"),
        "arrow.down.right.and.arrow.up.left": .init(stroke: "M3 3 L9 9 M3 9 H9 V3 M21 21 L15 15 M15 21 V15 H21"),
        "rotate.right.fill": .init(fill: "M7 12 L15 11 L16 19 L8 20 Z", stroke: "M3 10 C5 2 16 1 21 8 M21 3 V9 H15"),
        "plus": .init(stroke: "M4 12 H20 M12 4 V20", width: 3.5),
        "plus.magnifyingglass": .init(stroke: lens + " M6 10 H12 M9 7 V13", width: 2),
        "minus.magnifyingglass": .init(stroke: lens + " M6 10 H12", width: 2),
        "play.circle.fill": .init(fill: "M9 6 L18 12 L9 18 Z", dots: [(12, 12, 11)]),
        "pause.fill": .init(stroke: "M7 5 V19 M17 5 V19", width: 5),
        "trash": .init(stroke: bin + " " + lid, width: 2),
        "trash.fill": .init(fill: bin + " M9 11 H10 V18 H9 Z M14 11 H15 V18 H14 Z", stroke: lid),
        "gearshape.fill": .init(fill: "M9 2 H15 L16 5 L19 4 L22 8 L20 11 L22 13 L20 18 L17 18 L15 22 H10 L8 19 L5 20 L2 16 L4 13 L2 10 L4 6 L7 6 Z", dots: [(12, 12, 4)]),
        "lock.fill": .init(fill: "M4 10 H20 V21 H4 Z", dots: [(12, 15, 1.6)], stroke: "M7 10 V8 C7 1 17 1 17 8 V10"),
        "doc.fill": .init(fill: "M5 2 H14 L20 8 V22 H5 Z M13 4 V9 H18 Z M8 13 V15 H16 V13 Z"),
        "folder.fill": .init(fill: "M2 6 C2 4 3 4 4 4 H9 L12 7 H20 C22 7 22 8 22 10 H2 Z M2 12 H22 L20 20 H3 Z"),
        "safari.fill": .init(fill: "M16 6 L14 14 L8 18 L10 10 Z", dots: [(12, 12, 10)]),
        "photo.on.rectangle": photo,
        "photo.on.rectangle.angled": photo,
        "photo.artframe": .init(fill: "M1 3 H23 V21 H1 Z M4 6 H20 V18 H4 Z", dots: [(8, 9, 1.5)], stroke: "M5 16 L10 11 L13 14 L16 10 L19 15", width: 1.8),
        "square.grid.3x3.fill": .init(fill: "M2 2 H7 V7 H2 Z M9.5 2 H14.5 V7 H9.5 Z M17 2 H22 V7 H17 Z M2 9.5 H7 V14.5 H2 Z M9.5 9.5 H14.5 V14.5 H9.5 Z M17 9.5 H22 V14.5 H17 Z M2 17 H7 V22 H2 Z M9.5 17 H14.5 V22 H9.5 Z M17 17 H22 V22 H17 Z"),
        "square.stack.3d.up.fill": .init(fill: "M2 7 L12 2 L22 7 L12 12 Z", stroke: "M2 12 L12 17 L22 12 M2 17 L12 22 L22 17"),
        "eye.fill": .init(fill: eye, dots: [(12, 12, 3.2)]),
        "eye.slash.fill": .init(fill: eye, dots: [(12, 12, 3.2)], stroke: "M3 3 L21 21", width: 3),
        "paintbrush.pointed.fill": .init(fill: "M9 12 L18 3 C22 0 24 3 21 7 L13 15 Z M11 15 C14 18 11 22 3 22 C6 20 3 13 9 14 Z"),
        "puzzlepiece.fill": .init(fill: "M3 7 H9 C7 1 16 1 14 7 H20 V12 C26 9 26 18 20 16 V21 H14 C16 15 7 15 9 21 H3 Z"),
        "hand.raised.fill": hand,
        "hand.raised.fingers.spread.fill": hand,
        "hand.point.up.left.fill": .init(fill: pointer),
        "hand.tap.fill": .init(fill: pointer, stroke: "M2 8 C0 4 3 1 6 1 M11 2 L12 4", width: 1.7),
        "pin.fill": .init(fill: "M10 3 L21 8 L18 10 L16 15 L17 18 L6 13 L10 11 L12 6 Z", stroke: "M10 15 L6 21", width: 2),
        "book.fill": .init(fill: "M1 5 C5 3 8 4 11 6 V21 C8 18 4 18 1 19 Z M13 6 C16 4 20 3 23 5 V19 C19 18 16 18 13 21 Z"),
        // Status marks, activities and room badges
        "cross.fill": .init(fill: "M9 2 H15 V9 H22 V15 H15 V22 H9 V15 H2 V9 H9 Z"),
        "stethoscope": .init(dots: [(19, 11, 3.5), (19, 11, 1.2)],
            stroke: "M5 3 H2 V7 C2 15 13 15 13 7 V3 H10 M7.5 13 V16 C7.5 23 19 23 19 16 V14", width: 2.3),
        "bandage.fill": .init(
            fill: "M3 14 L14 3 C19 -2 26 5 21 10 L10 21 C5 26 -2 19 3 14 Z M7 12 L12 17 L17 12 L12 7 Z",
            dots: [(6, 17, 1.2), (18, 7, 1.2)]),
        "heart.fill": .init(fill: heart),
        "heart": .init(stroke: heart, width: 2.2),
        "drop": .init(stroke: "M12 2 C10 6 4 12 4 15 C4 25 20 25 20 15 C20 12 14 5 12 2 Z", width: 2.1),
        "bell.fill": .init(fill: "M3 17 C6 15 6 12 6 9 C6 2 18 2 18 9 C18 12 18 15 21 17 V18 H3 Z M9 20 H15 C15 24 9 24 9 20 Z", stroke: "M12 3 V4"),
        "flame.fill": .init(fill: "M5 19 C0 13 7 10 6 6 C9 7 9 9 10 10 C14 7 14 3 13 1 C21 6 24 17 17 21 C20 17 15 15 14 12 C14 16 8 18 11 22 C8 22 6 21 5 19 Z"),
        "sun.max.fill": .init(dots: [(12, 12, 5.5)], stroke: "M12 2 V4 M12 20 V22 M2 12 H4 M20 12 H22 M5 5 L6.5 6.5 M17.5 17.5 L19 19 M5 19 L6.5 17.5 M17.5 6.5 L19 5"),
        "moon.stars.fill": .init(fill: "M14 2 C4 7 8 20 20 17 C15 26 2 21 2 12 C2 6 7 2 14 2 Z M19 2 L20 5 L23 6 L20 7 L19 10 L18 7 L15 6 L18 5 Z", dots: [(22, 13, 1.3)]),
        "snowflake": .init(stroke: "M12 2 V22 M3.5 7 L20.5 17 M3.5 17 L20.5 7 M9 4 L12 7 L15 4 M9 20 L12 17 L15 20 M4 10 L7 9 L7 6 M17 18 V15 L20 14 M4 14 L7 15 V18 M17 6 V9 L20 10", width: 1.8),
        "cloud.rain.fill": .init(fill: "M5 15 C0 15 0 8 5 8 C6 0 17 0 18 7 C25 7 25 15 19 15 Z", stroke: "M7 18 L5 21 M13 18 L11 21 M19 18 L17 21"),
        "leaf.fill": .init(fill: "M3 17 C0 7 10 3 22 2 C21 14 17 22 7 20 L17 8 Z", stroke: "M3 22 L13 12", width: 2),
        "bubbles.and.sparkles.fill": .init(fill: "M18 1 L19.5 4.5 L23 6 L19.5 7.5 L18 11 L16.5 7.5 L13 6 L16.5 4.5 Z", dots: [(8, 15, 7), (8, 15, 4), (19, 18, 3.3), (5, 4.5, 2.2)]),
        "rosette": .init(fill: "M6 15 L4 23 L9 20 L11 22 L12 17 L15 23 L17 20 L21 21 L18 14 Z M12 1 L15 3 L18 3 L19 6 L21 9 L19 12 L18 15 L15 15 L12 17 L9 15 L6 15 L5 12 L3 9 L5 6 L6 3 L9 3 Z", dots: [(12, 9, 3.3)]),
        "trophy.fill": .init(fill: "M6 3 H18 V8 C18 12 16 15 13 16 V19 L18 21 V22 H6 V21 L11 19 V16 C8 15 6 12 6 8 Z", stroke: "M6 5 H2 C2 9 3 12 7 12 M18 5 H22 C22 9 21 12 17 12", width: 2),
        "theatermasks.fill": .init(fill: "M2 3 C5 5 10 5 14 3 L13 11 C12 18 5 19 3 12 Z M4 7 L7 8 L5 9 Z M9 8 L12 7 L11 9 Z M5 10 C7 12 10 12 12 10 C11 15 7 16 5 10 Z M15 8 L22 7 L21 16 C19 23 14 24 10 18 C14 16 15 13 15 8 Z M16 12 H19 L18 14 Z M14 19 C16 15 19 15 20 18 C18 17 17 17 14 19 Z"),
        "face.smiling": smile,
        "face.smiling.inverse": smile,
        "pawprint.fill": .init(fill: paw, dots: toes),
        "pawprint.circle.fill": .init(fill: "M7 16 C8 13 9 11 12 11 C15 11 15 13 17 15 C19 20 15 17 12 17 C10 17 6 20 7 16 Z", dots: [(12, 12, 11), (6, 10, 1.5), (10, 7, 1.8), (14.5, 7, 1.8), (18, 10, 1.5)]),
        "figure.stand": .init(dots: [(12, 4, 2.6)], stroke: "M5 13 L8 9 H16 L19 13 M10 9 V15 L8 22 M14 9 V15 L16 22 M10 14 H14", width: 3),
        "person.2.fill": .init(fill: "M1 21 V18 C1 11 13 11 13 18 V21 Z M15 21 V17 C15 16 15 15 14 14 C18 11 23 14 23 18 V21 Z", dots: [(7, 8, 4), (18, 9, 3.2)]),
        "person.crop.circle.badge.plus": .init(fill: "M2 20 C2 11 16 11 16 20 Z", dots: [(9, 7, 4)], stroke: "M19 11 V19 M15 15 H23", width: 2.5),
        "bed.double.fill": .init(fill: "M2 13 H22 V18 H2 Z M5 6 H11 V11 H5 Z M13 6 H19 V11 H13 Z", stroke: "M2 5 V21 M22 11 V21"),
        "cup.and.saucer.fill": .init(fill: "M3 5 H17 V12 C17 20 3 20 3 12 Z", stroke: "M17 7 H20 C24 7 22 14 17 14 M2 20 H21", width: 2.2),
        "sofa.fill": .init(fill: "M4 11 V8 C4 3 7 3 12 3 C17 3 20 3 20 8 V11 L18 14 H6 Z M2 10 C4 10 4 12 4 14 V16 H20 V14 C20 11 21 10 22 10 C23 10 23 12 23 14 V20 H1 V14 C1 12 1 10 2 10 Z", stroke: "M4 20 V22 M20 20 V22", width: 2),

        // Picture tabs in the coloring catalog
        "tortoise.fill": .init(fill: "M2 15 C3 3 18 3 19 15 Z M1 17 H18 C15 21 4 21 1 17 Z", dots: [(20, 12.5, 3)], stroke: "M5 19 L4 21 M15 19 L16 21", width: 2.5),
        "carrot.fill": .init(fill: "M2 22 C4 15 6 7 11 7 C18 6 20 13 15 16 C12 18 6 21 2 22 Z M9 10 L12 12 L11 13 L8 11 Z", stroke: "M16 8 L17 3 M17 8 L22 5 M18 10 H22"),
        "bird.fill": .init(fill: "M1 9 L8 12 C9 10 11 10 12 7 C13 2 19 2 21 7 L24 9 L20 10 C19 19 9 22 4 16 Z M6 12 C8 15 12 14 15 12 C13 18 9 18 6 12 Z", dots: [(17.5, 7, 1)], stroke: "M10 19 L9 22 M14 19 L15 21", width: 1.7),
        "fish.fill": .init(fill: "M1 6 L7 10 C12 2 20 5 23 12 C19 20 12 21 7 14 L1 19 Z", dots: [(17.5, 10.5, 1.3)]),
        "ladybug.fill": .init(fill: "M11 8 V22 C2 22 1 11 8 8 Z M13 8 H16 C23 11 22 22 13 22 Z M7 6 C7 1 17 1 17 6 Z", dots: [(7, 13, 1.4), (17, 13, 1.4), (8, 18, 1.2), (16, 18, 1.2)], stroke: "M8 4 L6 2 M16 4 L18 2", width: 1.6),
        "camera.macro": .init(fill: "M12 5 C6 -2 3 6 7 8 C-1 8 1 15 6 15 C1 21 9 24 12 18 C16 25 22 21 18 16 C25 17 25 9 18 9 C23 3 16 0 12 5 Z", dots: [(12, 12, 3)]),
        "birthday.cake.fill": .init(fill: "M3 11 C6 9 7 12 9 11 C12 8 14 12 16 11 C18 9 20 10 21 11 V14 C18 12 17 17 14 14 C11 11 10 16 7 14 C6 13 4 14 3 15 Z M3 17 C6 14 8 19 12 16 C15 15 16 19 21 16 V21 H3 Z", stroke: "M8 6 V9 M12 4 V8 M16 6 V9", width: 2),
        "wand.and.stars": .init(fill: "M11 8 L13 12 L17 13 L13 15 L12 19 L10 15 L6 14 L10 12 Z M19 1 L20 4 L23 5 L20 6 L19 9 L18 6 L15 5 L18 4 Z", dots: [(5, 6, 1.5)], stroke: "M3 22 L9 16", width: 3),
        "car.fill": .init(fill: "M1 12 L4 11 L7 5 H16 L20 11 L22 12 V17 H2 Z M7 11 H16 L14 7 H9 Z", dots: [(6, 18.5, 2.5), (18, 18.5, 2.5)]),
        "figure.2.and.child.holdinghands": .init(dots: [(5, 5, 2.5), (19, 5, 2.5), (12, 10, 2)], stroke: "M2 14 L4 10 H6 L9 14 L11 13 H13 L15 14 L18 10 H20 L22 14 M5 10 V15 L3 21 M5 15 L7 21 M19 10 V15 L17 21 M19 15 L21 21 M12 14 V17 L11 21 M12 17 L13.5 21", width: 2),
        "textformat.abc": .init(stroke: "M2 17 L5 6 L8 17 M3 13 H7 M10 7 H12 C16 7 16 11 12 12 C17 12 17 17 12 17 H10 Z M21 9 C17 7 16 18 22 16", width: 1.9),
    ]
}
