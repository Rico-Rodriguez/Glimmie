import SwiftUI

/// Original matte cut-felt scenes and reusable pieces. R/E/P describe
/// rectangles, ellipses and absolute SVG paths. The S prefix designates
/// an outer felt layer with a short fiber nap and a tonal stitched edge.
enum FeltBoardArt {
    static let sceneIDs = ["princess", "unicorn", "mermaid", "fairy", "bakery", "aquarium"]

    static func catalog(_ scene: String) -> [String] { inventory[scene] ?? [] }

    private static let inventory: [String: [String]] = [
        "princess": ["princess", "crown", "carriage", "rose", "knight_cat", "castle_banner", "tea_teapot", "songbird"],
        "unicorn": ["unicorn", "rainbow", "star", "foal", "fluffy_cloud", "sun_felt", "flower_tuft", "pine_tree"],
        "mermaid": ["mermaid", "seahorse", "shell", "kelp", "starfish", "whale_baby", "jellyfish", "treasure_chest"],
        "fairy": ["fairy", "bunny", "mushroom", "butterfly", "hedgehog", "lantern", "fern_bush", "fox_cub"],
        "bakery": ["bear", "cupcake", "cake", "whisk", "croissant", "teapot_bakery", "cookie_star", "berry_pie"],
        "aquarium": ["clownfish", "octopus", "turtle", "coral", "angelfish", "crab", "sand_castle", "anemone"]
    ]

    static func woolTintHex(for key: String) -> UInt32 {
        switch key {
        case "princess", "mermaid", "shell", "tea_teapot", "cupcake", "cake", "jellyfish":
            return 0xE89CB0
        case "crown", "star", "sun_felt", "cookie_star", "angelfish", "lantern":
            return 0xF4CF65
        case "carriage", "unicorn", "butterfly", "octopus", "anemone":
            return 0xB59EDB
        case "rose", "mushroom", "coral", "crab", "berry_pie":
            return 0xE2857E
        case "seahorse", "foal", "fox_cub", "clownfish", "starfish", "croissant":
            return 0xF2A45A
        case "kelp", "fairy", "pine_tree", "flower_tuft", "fern_bush", "turtle":
            return 0x8CB88E
        case "whale_baby", "songbird", "whisk", "teapot_bakery":
            return 0x89C4E4
        case "bunny", "fluffy_cloud", "sand_castle":
            return 0xF4EBD9
        default:
            return 0xDFB48C
        }
    }

    private struct Piece {
        let path: Path
        let fill: Color
        let fiber: Color
        let thread: Color
        let stitched: Bool
    }

    private struct Weave {
        var light = Path()
        var dark = Path()

        init(width: Int, height: Int) {
            for (row, y) in stride(from: 1, to: height, by: 5).enumerated() {
                for x in stride(from: row.isMultiple(of: 2) ? 5 : 2, to: width, by: 8) {
                    let px = CGFloat(x), py = CGFloat(y)
                    light.move(to: CGPoint(x: px, y: py))
                    light.addLine(to: CGPoint(x: px + 4, y: py - 0.7))
                    dark.move(to: CGPoint(x: px + 2, y: py + 2))
                    dark.addLine(to: CGPoint(x: px + 2.5, y: py + 4))
                }
            }
        }

        func draw(in ctx: GraphicsContext, board: Bool) {
            let pen = StrokeStyle(lineWidth: 0.85, lineCap: .round)
            ctx.stroke(light, with: .color(Color(hex: 0xFFF2D5).opacity(board ? 0.34 : 0.28)), style: pen)
            ctx.stroke(dark, with: .color(Color(hex: 0x7E6254).opacity(board ? 0.20 : 0.23)), style: pen)
        }
    }

    private static let boardWeave = Weave(width: 400, height: 300)
    private static let pieceWeave = Weave(width: 100, height: 100)
    private static let nap = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round,
                                         dash: [0.4, 2.3, 1.4, 4.1, 0.7, 3.4])

    static func drawScene(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        draw(scenes[id], in: rect, size: CGSize(width: 400, height: 300), cover: true, ctx: ctx)
    }

    static func drawPiece(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        draw(pieces[id], in: rect, size: CGSize(width: 100, height: 100), cover: false, ctx: ctx)
    }

    private static func draw(_ layers: [Piece]?, in rect: CGRect, size: CGSize,
                             cover: Bool, ctx: GraphicsContext) {
        guard rect.width.isFinite, rect.height.isFinite, rect.width > 0, rect.height > 0,
              let layers else { return }
        let sx = rect.width / size.width, sy = rect.height / size.height
        let scale = cover ? max(sx, sy) : min(sx, sy)
        var g = ctx
        g.clip(to: Path(rect))
        g.translateBy(x: rect.midX - size.width * scale / 2, y: rect.midY - size.height * scale / 2)
        g.scaleBy(x: scale, y: scale)
        if cover {
            drawLayers(layers, in: g)
            boardWeave.draw(in: g, board: true)
        } else {
            // Two cached weave paths and one composited cutout. Source-atop
            // keeps all threads inside the cloth silhouette, including gaps.
            g.drawLayer { fabric in
                drawLayers(layers, in: fabric)
                fabric.blendMode = .sourceAtop
                pieceWeave.draw(in: fabric, board: false)
            }
        }
    }

    private static func drawLayers(_ layers: [Piece], in g: GraphicsContext) {
        for layer in layers {
            if layer.stitched {
                g.stroke(layer.path, with: .color(layer.fiber), style: nap)
            }
            g.fill(layer.path, with: .color(layer.fill))
            if layer.stitched {
                var thread = g
                thread.clip(to: layer.path)
                thread.stroke(layer.path, with: .color(layer.thread),
                              style: StrokeStyle(lineWidth: 2.2, lineCap: .round, dash: [1.8, 3.6]))
            }
        }
    }

    private static func parse(_ row: Substring) -> Piece? {
        let fields = row.split(separator: " ", maxSplits: 2)
        guard fields.count == 3, let hex = UInt32(fields[1], radix: 16) else { return nil }
        let kind = fields[0]
        let path: Path
        switch kind {
        case "P", "SP":
            guard let parsed = StorybookPathParser.path(String(fields[2])) else { return nil }
            path = parsed
        case "R", "E", "SR", "SE":
            let dims = fields[2].split(separator: " ").compactMap { Double($0) }
            guard dims.count == 4, dims.allSatisfy(\.isFinite), dims[2] > 0, dims[3] > 0 else { return nil }
            let bounds = CGRect(x: dims[0], y: dims[1], width: dims[2], height: dims[3])
            path = kind.hasSuffix("R") ? Path(bounds) : Path(ellipseIn: bounds)
        default: return nil
        }
        return Piece(path: path, fill: Color(hex: hex),
                     fiber: materialColor(hex, mixedWith: 0xE4C9A6, amount: 0.17),
                     thread: materialColor(hex, mixedWith: 0xFFF1D8, amount: 0.50),
                     stitched: kind.hasPrefix("S"))
    }

    private static func materialColor(_ base: UInt32, mixedWith tint: UInt32, amount: Double) -> Color {
        func channel(_ shift: UInt32) -> Double {
            let a = Double((base >> shift) & 255)
            let b = Double((tint >> shift) & 255)
            return (a + (b - a) * amount) / 255
        }
        return Color(red: channel(16), green: channel(8), blue: channel(0))
    }

    private static let scenes = sceneSource.mapValues { $0.split(separator: "\n").compactMap(parse) }
    private static let pieces = pieceSource.mapValues { $0.split(separator: "\n").compactMap(parse) }

    static func hasCompleteArtwork(_ id: String, scene: Bool) -> Bool {
        let source = scene ? sceneSource : pieceSource
        let art = scene ? scenes : pieces
        guard let rows = source[id]?.split(separator: "\n"), let layers = art[id] else { return false }
        return rows.count >= 3 && rows.count == layers.count && (scene || layers.contains(where: \.stitched))
    }

    private static let sceneSource: [String: String] = [
        "princess": """
        R E0BAA6 0 0 400 300
        SR B8CCD1 12 12 376 247
        SE F0D8A4 296 53 52 52
        SP F7E5C5 M28 75 C39 62 53 65 62 74 C72 68 84 75 83 83 L28 84 Z
        SP EDD3B6 M241 72 C254 55 266 66 270 73 C280 66 289 74 289 82 L239 82 Z
        SP 95AB92 M12 156 C70 121 134 166 208 154 C279 139 329 112 388 149 L388 239 L12 239 Z
        SP 82A38C M12 182 C98 159 157 182 224 166 C280 154 344 152 388 174 L388 249 L12 249 Z
        SP EDCAA3 M12 212 C124 187 263 198 388 209 L388 288 L12 288 Z
        SP DDB583 M12 228 C146 211 265 207 388 223 L388 265 C256 269 174 264 12 280 Z
        SR D6948C 104 120 160 79
        SP A66570 M96 127 L151 87 L206 127 Z
        SP B67178 M179 128 L222 99 L265 128 Z
        SR E2A59A 85 108 37 97
        SR CB8886 247 124 37 81
        SP A4616E M79 111 L102 69 L128 111 Z
        SP A4616E M242 126 L266 91 L290 126 Z
        SP F0BC78 M103 72 L106 53 L124 57 L107 62 Z
        SP E0B27B M149 198 L149 161 C149 128 217 128 217 161 L217 198 Z
        SP 926E6B M156 198 L156 162 C156 137 210 137 210 162 L210 198 Z
        SR 966E72 94 127 20 27
        SR E6C78F 99 130 10 20
        SR 966E72 256 140 20 25
        SR E6C78F 261 143 10 17
        SP ECD4A7 M0 249 L72 218 L121 257 L64 300 L0 300 Z
        SP B9C29D M64 300 L121 257 L186 271 L216 300 Z
        SP D49B8C M216 300 L186 271 L258 236 L315 269 L313 300 Z
        SP B7ABC5 M313 300 L315 269 L365 244 L400 263 L400 300 Z
        SE D7A289 42 185 16 9
        SE E1B58D 325 191 18 9
        SE B88783 343 177 12 8
        SE C79489 58 167 11 7
        """,
        "unicorn": """
        R CDBBC9 0 0 400 300
        SR A8C5CB 12 12 376 262
        SE F4DA9D 294 41 59 59
        SP F3E0C1 M44 66 C59 49 78 56 84 66 C96 63 104 68 105 77 L42 77 Z
        SP B087A7 M0 168 L78 91 L152 162 L216 93 L317 172 L400 126 L400 265 L0 265 Z
        SP 8DA98F M0 200 C112 154 179 197 243 180 C315 160 357 174 400 185 L400 300 L0 300 Z
        SP B7C18C M0 228 C100 205 179 204 261 221 C312 228 349 210 400 212 L400 300 L0 300 Z
        SP 6FA7B3 M12 249 C74 222 137 220 181 231 C219 241 221 257 281 254 C337 246 383 244 400 251 L400 279 C330 268 268 283 231 274 C181 262 188 249 142 246 C84 242 42 265 12 266 Z
        SP D39091 M105 157 C115 63 248 53 263 152 L249 153 C236 69 131 78 120 158 Z
        SP E9B575 M121 158 C131 78 236 69 249 153 L234 154 C222 82 145 86 135 160 Z
        SP E1C784 M134 159 C145 86 222 82 234 154 L220 154 C211 97 160 99 147 162 Z
        SP 8AAE9D M147 161 C158 101 211 96 220 154 L207 155 C199 115 173 114 160 162 Z
        SP D1A287 M0 270 L53 249 L120 273 L89 300 L0 300 Z
        SP E2BE8C M89 300 L120 273 L181 273 L221 300 Z
        SP AE9DBB M221 300 L233 276 L299 255 L339 286 L321 300 Z
        SP E8C79A M321 300 L339 286 L400 271 L400 300 Z
        SE EBC38A 52 198 15 12
        SE D58A8D 66 204 13 9
        SE DCAB89 298 198 14 9
        SE C28C9D 334 204 13 8
        SE E4BA89 345 192 13 10
        """,
        "mermaid": """
        R B1D9CE 0 0 400 300
        E DAF0DA -53 -129 519 239
        E 94C7B6 -48 113 365 207
        E 85B9AA 163 104 307 218
        P E2C9A5 M0 244 C84 230 132 252 197 251 C280 251 310 230 400 245 L400 300 L0 300 Z
        P C7B2A7 M16 240 C23 208 64 193 116 209 L133 242 Z
        P C7B2A7 M296 240 C313 210 355 201 382 218 L400 246 Z
        P 6BA28D M40 260 C21 235 48 207 29 158 C62 184 58 215 54 257 Z
        P 7AAB87 M44 259 C62 243 52 221 82 201 C72 228 71 254 55 263 Z
        P 6BA28D M356 259 C338 230 368 205 354 166 C388 201 370 224 374 259 Z
        P 7AAB87 M351 252 C324 242 347 223 320 206 C348 212 356 230 366 252 Z
        E CDE5D4 91 67 18 18
        E CDE5D4 117 41 10 10
        E CDE5D4 292 108 16 16
        E CDE5D4 314 77 9 9
        E CDB39F 120 274 84 12
        E CDB39F 224 267 55 10
        """,
        "fairy": """
        R E8DABD 0 0 400 300
        E F3D394 237 34 59 59
        E 9FB69B -40 108 324 198
        E 89AA91 138 127 314 209
        R AEC395 0 220 400 80
        E D6CB95 91 211 240 59
        P 9B7A61 M0 52 L33 47 C54 132 50 191 77 230 L0 249 Z
        E 70917C -32 24 132 89
        E 86A581 18 38 90 78
        P 96715F M400 42 L370 54 C349 125 363 190 318 226 L400 254 Z
        E 70917C 321 25 110 103
        E 86A581 299 42 79 70
        E F0C78E 106 92 10 9
        E F0C78E 124 111 8 8
        E F0C78E 277 115 8 8
        E F0C78E 298 94 10 10
        E C97E85 61 245 24 14
        R ECD8AE 67 244 9 20
        E DC9393 57 232 33 18
        E E4D6A5 314 269 50 10
        """,
        "bakery": """
        R F5DBBE 0 0 400 300
        R D9B69F 0 216 400 84
        R BE9791 0 207 400 9
        P BD9387 M27 187 L27 84 C27 31 138 31 138 84 L138 187 Z
        P B0D4C8 M35 179 L35 85 C35 41 130 41 130 85 L130 179 Z
        R F6C1AB 26 55 113 23
        R F8DDAD 47 55 15 23
        R F8DDAD 85 55 15 23
        R F8DDAD 123 55 12 23
        R D4A184 25 178 116 15
        R A78573 273 93 104 12
        R A78573 273 149 104 12
        E E7BC77 279 66 33 27
        E E0A789 330 65 36 28
        E E8CA93 284 124 30 24
        E E0A789 333 125 25 23
        R BE8C77 76 228 249 37
        R EBB78F 58 213 285 22
        E E3C5A1 109 270 178 21
        """,
        "aquarium": """
        R BAD8D6 0 0 400 300
        E D4E7DB -46 -135 500 245
        E 97C6BF -42 116 355 249
        E 8CBDB6 156 122 309 211
        P E6CCAA M0 247 C102 233 156 258 228 250 C309 241 344 250 400 245 L400 300 L0 300 Z
        E D1B5AB 24 260 61 18
        E D1B5AB 309 265 72 16
        P 6FA695 M34 263 C11 231 48 199 28 162 C65 187 59 230 52 264 Z
        P 88B49F M51 264 C41 245 69 219 64 201 C85 229 70 249 66 266 Z
        P 6FA695 M356 266 C333 220 363 206 352 155 C379 184 380 232 373 266 Z
        P 88B49F M344 265 C335 249 331 225 313 200 C346 206 354 232 360 267 Z
        E DFEBDD 72 91 15 15
        E DFEBDD 93 72 9 9
        E DFEBDD 309 95 13 13
        E DFEBDD 324 67 8 8
        E D5C7A5 130 268 39 9
        E D5C7A5 241 278 48 8
        """
    ]

    private static let pieceSource: [String: String] = [
        "princess": """
        SE 8D6255 26 18 49 42
        SE 8D6255 18 14 25 25
        SP B99ACE M39 47 L61 47 L70 63 L85 90 C67 99 35 99 16 90 L30 63 Z
        P EDB9C6 M45 55 L56 55 L68 90 L33 90 Z
        E E2A986 33 26 34 28
        P 8D6255 M33 32 C35 18 58 17 67 34 L57 32 L47 26 L40 33 Z
        SP E7BA66 M32 25 L33 11 L42 17 L50 7 L59 17 L68 11 L67 25 Z
        E 61485A 40 36 5 6
        E 61485A 55 36 5 6
        E BD777E 47 46 7 4
        E F9E4A0 47 61 8 8
        """,
        "crown": """
        SP EABC68 M12 32 L34 48 L50 21 L67 48 L88 32 L80 76 L20 76 Z
        P CE9164 M21 63 L79 63 L77 72 L23 72 Z
        E E9A0AE 43 51 14 14
        E F8DB8D 28 55 7 7
        E F8DB8D 65 55 7 7
        """,
        "carriage": """
        SE D48AA7 16 24 68 50
        SP 9D799E M35 68 L35 44 C35 25 65 25 65 44 L65 68 Z
        P F1C8D0 M42 64 L42 44 C42 34 58 34 58 44 L58 64 Z
        SE DCAC68 14 65 25 25
        SE DCAC68 60 65 25 25
        E 926A70 22 73 9 9
        E 926A70 68 73 9 9
        """,
        "rose": """
        SP 82AB83 M45 92 L45 36 L55 36 L54 92 Z
        SE A5BF89 25 61 28 13
        SE 8FB080 52 66 22 16
        SE CE8397 19 16 62 49
        E EBA5AA 28 24 43 32
        E B86984 39 30 23 19
        E F5B9B7 45 34 13 8
        """,
        "unicorn": """
        SP C996BE M55 51 C86 40 98 50 88 71 C79 85 74 79 65 79 L60 64 Z
        SE F3E2C5 20 48 57 36
        SR F3E2C5 27 69 10 22
        SR F3E2C5 60 70 10 21
        R C698AC 27 85 10 6
        R C698AC 60 85 10 6
        SE B59BC6 19 24 33 43
        SE F8E9D1 10 33 42 31
        E E7BAC3 10 48 26 16
        SP F8E9D1 M23 38 L19 20 C32 22 36 28 36 38 Z
        SP E6BE6E M34 34 L33 11 L45 30 Z
        E 624956 35 42 6 7
        E C07D91 15 53 4 4
        """,
        "rainbow": """
        SP D6919B M12 77 L12 53 C12 5 88 5 88 53 L88 77 L76 77 L76 53 C76 23 24 23 24 53 L24 77 Z
        P E6BA74 M23 77 L23 53 C23 20 77 20 77 53 L77 77 L65 77 L65 53 C65 36 35 36 35 53 L35 77 Z
        P 89B59B M34 77 L34 53 C34 33 66 33 66 53 L66 77 L54 77 L54 54 C54 48 46 48 46 54 L46 77 Z
        SE EEE3CA 8 67 34 15
        SE EEE3CA 59 67 33 15
        """,
        "star": """
        SP EABE6F M50 10 L61 35 L87 38 L69 57 L73 85 L50 72 L27 85 L31 57 L13 38 L39 35 Z
        E 985F6A 40 46 5 7
        E 985F6A 55 46 5 7
        E D58B84 46 58 9 4
        E F7D992 33 41 7 4
        E F7D992 61 41 7 4
        """,
        "foal": """
        SP CB9473 M28 41 C25 32 19 22 21 15 C31 16 39 24 40 35 L57 34 C61 22 66 17 76 15 L74 45 Z
        SE DCA881 22 28 56 45
        SE EAC5A0 24 51 52 28
        P 9B6E73 M24 46 C18 31 40 24 59 29 C54 42 41 48 24 46 Z
        E 634956 39 47 6 7
        E 634956 59 47 6 7
        E AB746F 38 62 6 5
        E AB746F 59 62 6 5
        E ECDCBB 44 50 8 7
        """,
        "mermaid": """
        SE B47265 23 12 55 59
        SP 85B6A6 M35 52 C47 47 63 48 66 64 C69 73 74 75 81 68 C85 87 72 93 59 87 C47 82 42 68 35 52 Z
        SP 96C2AB M77 75 C72 63 79 52 91 54 C89 66 85 71 82 75 C89 70 96 72 98 79 C91 89 80 86 77 75 Z
        SE E5AC89 32 20 38 38
        P B47265 M32 37 C26 16 54 10 69 28 C58 27 52 24 48 21 C45 30 39 35 32 37 Z
        SP C59AB7 M36 49 L62 48 L66 63 C55 70 45 64 35 63 Z
        SP E5AC89 M62 52 L77 43 L80 48 L67 60 Z
        E 644853 40 37 5 5
        E 644853 57 37 5 5
        E BD7680 46 46 8 4
        E F0D6A1 31 24 11 8
        """,
        "seahorse": """
        SP D7AB72 M42 13 C65 8 77 28 70 43 L53 50 C51 59 62 66 66 73 C76 93 45 100 37 84 C33 76 37 70 45 71 C41 83 51 87 56 81 C60 75 41 71 35 59 C30 47 39 40 47 35 L26 37 L21 30 Z
        E E7C58A 32 46 26 24
        E 654F58 54 24 7 8
        E D6938A 45 39 9 6
        """,
        "shell": """
        SP CD93A8 M49 81 C26 78 12 65 14 43 C15 24 33 18 48 23 C67 16 85 26 86 45 C88 64 70 78 49 81 Z
        P E8B6BE M49 74 L29 31 L36 27 L50 69 L56 26 L64 26 L53 74 Z
        E F5D5BA 39 57 21 16
        E FCE6C3 42 58 9 7
        """,
        "kelp": """
        SP 7DAE91 M46 91 C35 67 58 44 42 12 C68 29 64 66 56 91 Z
        SP 8BBB9A M38 91 C23 71 30 57 19 31 C45 50 41 72 47 91 Z
        SP 73A494 M53 91 C60 65 82 63 76 32 C95 61 73 77 62 91 Z
        E CBAE8D 28 89 45 7
        """,
        "fairy": """
        SP A7C9C7 M43 51 C14 58 2 31 21 23 C32 18 42 28 47 42 Z
        SP B3D2C8 M53 51 C79 56 98 31 78 24 C65 18 56 29 50 43 Z
        SE 987470 26 13 49 48
        SE E7B795 32 24 36 33
        P 987470 M31 32 C29 16 50 12 68 23 L68 32 C56 31 51 23 45 22 C43 28 37 32 31 32 Z
        SP D693A7 M41 51 L58 51 L72 76 C61 87 38 87 26 76 Z
        SR BB8290 42 80 7 12
        SR BB8290 54 80 7 12
        E 64495A 40 36 5 6
        E 64495A 56 36 5 6
        E C48686 47 45 7 4
        E F1CE84 34 19 11 9
        """,
        "bunny": """
        SE E7D3B8 25 10 19 47
        SE E7D3B8 54 10 20 47
        E DEA3A8 31 17 8 28
        E DEA3A8 61 16 8 29
        SE E5D0B9 26 55 49 36
        SE F1DFC0 18 36 64 42
        SE F0DDBE 19 73 24 18
        SE F0DDBE 58 73 24 18
        E 674B56 34 51 6 7
        E 674B56 59 51 6 7
        E C48995 46 63 9 6
        """,
        "mushroom": """
        SR E4CBAB 38 45 25 44
        SP D58889 M12 55 C13 28 29 13 50 13 C71 13 88 31 88 55 C67 68 33 68 12 55 Z
        E F3D6B5 24 38 12 10
        E F3D6B5 42 28 16 12
        E F3D6B5 66 39 10 10
        """,
        "butterfly": """
        SE B292C5 10 20 40 41
        SE B292C5 51 20 40 41
        SE D6A0B9 18 51 31 29
        SE D6A0B9 51 51 31 29
        E EED1A5 24 31 13 12
        E EED1A5 64 31 13 12
        E 6F5260 44 30 13 46
        P 6F5260 M47 32 L35 16 L38 13 L51 27 L61 13 L65 15 L54 33 Z
        """,
        "bear": """
        SE B68367 20 21 22 24
        SE B68367 59 21 22 24
        SE C49270 19 29 62 53
        E E7BC91 33 54 35 21
        E 634B56 33 49 7 8
        E 634B56 60 49 7 8
        E 745363 44 56 12 8
        SE F4DEBD 26 11 23 24
        SE F4DEBD 40 7 23 26
        SE F4DEBD 55 11 22 24
        SR F4DEBD 30 23 43 16
        """,
        "cupcake": """
        SP CC9B77 M20 52 L80 52 L70 86 L32 86 Z
        P E8B09A M31 56 L38 56 L44 81 L37 81 Z
        P E8B09A M58 57 L66 56 L61 81 L54 81 Z
        SP D992AC M17 55 C12 43 32 38 35 30 C37 20 48 19 56 21 C65 25 62 32 70 35 C85 40 91 49 82 56 C63 65 34 64 17 55 Z
        E C96C82 43 13 17 16
        P 87A781 M50 17 C51 5 64 5 66 8 L55 18 Z
        """,
        "cake": """
        SR D8A378 13 53 74 32
        SR E6B7A5 19 36 62 25
        E EBBCA9 20 46 60 13
        R F5D8AA 33 25 7 13
        R E7A1B5 61 25 7 13
        E EAC071 33 16 7 10
        E EAC071 61 16 7 10
        R EFC7A7 16 68 68 6
        """,
        "whisk": """
        SP B595A4 M43 61 C19 49 16 20 32 13 C51 4 81 18 75 40 C70 52 61 63 52 69 Z
        P E8CED1 M43 59 C25 42 24 21 34 19 C45 23 50 46 49 60 L56 60 C55 42 50 24 46 18 C64 16 72 30 67 41 C63 51 55 59 49 64 Z
        SR D6A984 40 58 16 33
        E F0CE9F 45 79 6 6
        """,
        "clownfish": """
        SP CF8B67 M68 44 L87 30 C90 42 86 49 82 52 C89 60 90 67 88 74 L68 61 Z
        SE E7A574 12 29 66 45
        P F5DFB5 M37 30 C30 41 31 60 42 72 L52 72 C41 60 40 44 48 30 Z
        P F5DFB5 M60 32 C55 41 56 55 65 66 C68 64 70 62 72 60 C67 49 66 40 68 37 Z
        E 614A54 23 44 7 8
        E D78C83 25 55 10 6
        """,
        "octopus": """
        SE BC92BA 21 18 58 54
        SP B584AF M28 58 C23 64 20 77 9 74 C9 89 32 88 38 73 C34 89 47 93 50 76 C56 94 68 87 66 73 C72 88 93 88 91 74 C81 77 78 63 72 58 Z
        E 654C60 35 44 7 8
        E 654C60 57 44 7 8
        E D8A6BC 44 56 11 5
        E E4B6C4 24 56 7 6
        E E4B6C4 68 55 7 6
        """,
        "turtle": """
        SE 88AB90 13 54 29 20
        SE 88AB90 55 56 27 20
        SE 8BB29B 68 35 22 22
        SE 7CA790 16 26 59 43
        P A4C19C M46 29 C26 30 24 43 22 55 L49 58 L69 49 C67 38 59 30 46 29 Z
        P 8BAC93 M45 33 L49 33 L50 55 L45 55 Z
        E 644D56 78 41 5 5
        """,
        "coral": """
        SP D69091 M45 91 L45 67 L25 56 L19 35 L26 31 L34 47 L45 51 L44 26 L55 12 L64 17 L55 30 L56 53 L68 42 L74 25 L82 31 L79 50 L58 69 L58 91 Z
        P E9ACAA M47 83 L51 52 L46 33 L50 26 L55 49 L54 73 L52 86 Z
        E C0A893 27 86 49 10
        """,
        "knight_cat": """
        SE 8E9ED6 24 58 52 32
        SE F6DFC3 31 24 38 34
        SP F4CF65 M40 24 L45 14 L50 20 L55 14 L60 24 Z
        E 4A3832 41 37 5 6
        E 4A3832 54 37 5 6
        """,
        "castle_banner": """
        SR C9A47A 16 14 68 8
        SP D4829C M24 22 L76 22 L76 70 L50 90 L24 70 Z
        E FDF8EE 35 35 30 30
        E F4CF65 42 42 16 16
        """,
        "tea_teapot": """
        SE F0B5C7 22 36 54 46
        SE F4CF65 34 30 30 10
        E FDF8EE 46 21 8 8
        E E2857E 45 52 10 10
        """,
        "songbird": """
        SE 89C4E4 22 34 50 40
        SE 89C4E4 48 22 32 32
        SP F4CF65 M32 50 C36 38 56 42 54 58 Z
        E 4A3832 64 34 5 5
        """,
        "fluffy_cloud": """
        SE FDF8EE 14 44 72 34
        SE FDF8EE 30 28 42 36
        E 4A3832 39 54 5 5
        E 4A3832 56 54 5 5
        """,
        "sun_felt": """
        SE F2A45A 16 16 68 68
        SE F4CF65 24 24 52 52
        E 4A3832 40 46 5 6
        E 4A3832 55 46 5 6
        """,
        "flower_tuft": """
        SE 67946A 24 58 52 28
        SE E8899C 24 34 26 26
        SE 8E9ED6 50 28 28 28
        E F4CF65 32 42 10 10
        """,
        "pine_tree": """
        SR A8825A 42 70 16 20
        SP 67946A M16 74 L50 44 L84 74 Z
        SP 8CB88E M24 52 L50 18 L76 52 Z
        """,
        "starfish": """
        SP F2A45A M50 12 L62 34 L86 38 L68 56 L74 82 L50 70 L26 82 L32 56 L14 38 L38 34 Z
        E FDF8EE 46 26 8 8
        E 4A3832 40 48 5 5
        E 4A3832 55 48 5 5
        """,
        "whale_baby": """
        SE 74B3E0 14 26 62 50
        SP 74B3E0 M72 56 L88 40 L88 72 Z
        E FDF8EE 20 56 44 16
        E 4A3832 28 46 5 5
        """,
        "jellyfish": """
        SE B59EDB 20 16 60 36
        SR E89CB0 30 52 8 34
        SR F0B5C7 46 52 8 34
        SR E89CB0 62 52 8 34
        """,
        "treasure_chest": """
        SE B58359 18 38 64 42
        SE C9986B 18 22 64 24
        R F4CF65 28 26 8 54
        R F4CF65 64 26 8 54
        """,
        "hedgehog": """
        SE 9E765A 16 22 68 56
        SE F5DFC2 16 42 42 36
        E 5C463F 14 58 8 8
        E 4A3832 29 54 5 5
        """,
        "lantern": """
        SR B58962 30 24 40 10
        SE F4CF65 32 32 36 46
        E FDF8EE 38 38 24 34
        R B58962 28 76 44 10
        """,
        "fern_bush": """
        SE 67946A 18 44 64 34
        SE 8CB88E 26 52 48 26
        E E2857E 36 54 8 8
        E F4CF65 56 50 8 8
        """,
        "fox_cub": """
        SE E68854 28 48 44 38
        SE E68854 24 18 46 36
        E FDF8EE 28 38 38 16
        E 4A3832 43 37 5 5
        """,
        "croissant": """
        SE E8AE68 14 36 72 34
        SE F2BE7A 28 32 44 30
        E C98D4B 36 44 6 16
        """,
        "teapot_bakery": """
        SE A6DCE2 22 36 54 46
        SE F4CF65 34 30 30 10
        E FDF8EE 46 21 8 8
        E F4CF65 44 52 10 10
        """,
        "cookie_star": """
        SP DDA978 M50 12 L62 35 L86 39 L68 56 L73 82 L50 70 L27 82 L32 56 L14 39 L38 35 Z
        SP FAF2E2 M50 22 L59 38 L78 41 L64 54 L67 74 L50 64 L33 74 L36 54 L22 41 L41 38 Z
        E E8899C 46 46 8 8
        """,
        "berry_pie": """
        SE D49A6A 14 34 72 44
        SE B66078 20 38 60 34
        R ECCBA5 26 48 48 6
        R E2BA8F 47 40 6 30
        """,
        "angelfish": """
        SE F4CF65 18 20 56 60
        SP F4CF65 M68 46 L88 32 L88 68 Z
        R 74B3E0 40 26 10 48
        E 4A3832 28 45 5 5
        """,
        "crab": """
        SE E2857E 24 38 52 38
        SE E2857E 20 20 16 18
        SE E2857E 64 20 16 18
        E 4A3832 40 52 5 5
        E 4A3832 55 52 5 5
        """,
        "sand_castle": """
        SR E5C597 18 36 16 50
        SR E5C597 66 36 16 50
        SR EDD2A8 30 42 40 44
        SP E2857E M16 38 L26 22 L36 38 Z
        """,
        "anemone": """
        SE D4829C 22 66 56 22
        SE B59EDB 24 28 16 44
        SE 8E9ED6 42 20 16 50
        SE E89CB0 60 28 16 44
        """
    ]

}
