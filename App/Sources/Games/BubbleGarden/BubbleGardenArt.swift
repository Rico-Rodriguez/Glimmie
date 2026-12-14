import SwiftUI

/// Native Sunlit Storybook paint tables. R/E are rectangle/ellipse and P is
/// an absolute SVG path. Scene coordinates are 400×300; reveals are 100×100.
enum BubbleGardenArt {
    static let sceneIDs = ["meadow", "pond", "twilight"]
    static let revealIDs = ["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"]

    private struct Piece {
        let path: Path
        let fill: Color
    }

    static func drawScene(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        paint(scenes[id], into: rect, art: CGSize(width: 400, height: 300), fill: true, ctx: ctx)
    }

    static func drawReveal(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        paint(reveals[id], into: rect, art: CGSize(width: 100, height: 100), fill: false, ctx: ctx)
    }

    private static func paint(_ pieces: [Piece]?, into rect: CGRect, art: CGSize,
                              fill: Bool, ctx: GraphicsContext) {
        guard rect.width.isFinite, rect.height.isFinite, rect.width > 0, rect.height > 0,
              let pieces else { return }
        let sx = rect.width / art.width, sy = rect.height / art.height
        let scale = fill ? max(sx, sy) : min(sx, sy)
        var g = ctx
        g.clip(to: Path(rect))
        g.translateBy(x: rect.midX - art.width * scale / 2, y: rect.midY - art.height * scale / 2)
        g.scaleBy(x: scale, y: scale)
        for piece in pieces { g.fill(piece.path, with: .color(piece.fill)) }
    }

    private static func parse(_ row: Substring) -> Piece? {
        let columns = row.split(separator: " ", maxSplits: 2)
        guard columns.count == 3, let hex = UInt32(columns[1], radix: 16) else { return nil }
        let path: Path
        switch columns[0] {
        case "P":
            guard let parsed = StorybookPathParser.path(String(columns[2])) else { return nil }
            path = parsed
        case "R", "E":
            let dims = columns[2].split(separator: " ").compactMap { Double($0) }
            guard dims.count == 4, dims.allSatisfy(\.isFinite), dims[2] > 0, dims[3] > 0 else { return nil }
            let box = CGRect(x: dims[0], y: dims[1], width: dims[2], height: dims[3])
            path = columns[0] == "R" ? Path(box) : Path(ellipseIn: box)
        default: return nil
        }
        return Piece(path: path, fill: Color(hex: hex))
    }

    private static let scenes = sceneSource.mapValues { $0.split(separator: "\n").compactMap(parse) }
    private static let reveals = revealSource.mapValues { $0.split(separator: "\n").compactMap(parse) }

    static func hasCompleteArtwork(_ id: String) -> Bool {
        guard let rows = (sceneSource[id] ?? revealSource[id])?.split(separator: "\n"),
              let pieces = scenes[id] ?? reveals[id] else { return false }
        return rows.count >= 5 && rows.count == pieces.count
    }

    private static let sceneSource: [String: String] = [
        "meadow": """
        R EEE6B8 0 0 400 300
        E F4D184 276 18 47 47
        E F8EDCE 38 61 111 29
        E F8EDCE 62 42 51 42
        E A8C69B -54 89 327 223
        E 90B59A 136 98 330 237
        E BBCF8F -61 148 515 194
        R BBCF8F 0 230 400 70
        P E7C79A M182 188 L217 188 L288 300 L109 300 Z
        R 9D785C 46 87 19 130
        E 709978 6 39 109 109
        E 86AB80 9 34 87 92
        R 9D785C 347 86 17 121
        E 709978 310 52 91 107
        E 86AB80 317 48 71 87
        R F5DFC0 13 193 117 8
        R F5DFC0 20 181 10 39
        R F5DFC0 68 179 10 39
        R F5DFC0 113 181 10 39
        R F5DFC0 271 193 117 8
        R F5DFC0 280 179 10 39
        R F5DFC0 324 181 10 39
        R F5DFC0 372 177 10 39
        E D0D8A0 17 251 73 15
        E F4B6A5 52 244 8 8
        E F2D28D 88 270 12 8
        E D0D8A0 308 251 77 15
        E F4B6A5 344 244 8 8
        """,
        "pond": """
        R C9DFCF 0 0 400 300
        E F8DE9E 287 29 57 57
        E B4CFA7 -39 103 334 207
        E 95B99B 177 99 297 239
        R B0C898 0 180 400 120
        E 7FAF9C -51 194 502 147
        E B5D8CA 17 210 366 116
        E DAEADA 51 233 92 7
        E DAEADA 244 253 96 8
        E A2BF9F 32 232 78 23
        P B5D8CA M52 230 L69 249 L42 250 Z
        E A2BF9F 281 226 69 22
        P B5D8CA M299 223 L318 239 L290 241 Z
        E E8ACBE 296 218 25 12
        P 759E88 M19 249 C23 214 11 195 17 166 C44 207 40 229 32 249 Z
        P 89A982 M28 250 C48 223 42 199 64 180 C68 216 50 245 46 251 Z
        P 759E88 M373 248 C352 215 357 189 362 161 C377 192 394 224 385 248 Z
        P 89A982 M368 249 C354 229 339 216 333 184 C362 202 375 227 376 250 Z
        R A5846F 90 114 15 69
        E 84AA87 62 82 75 62
        R A5846F 316 109 15 73
        E 84AA87 291 77 69 62
        E E6CCAD 95 274 74 16
        E E6CCAD 228 275 56 14
        """,
        "twilight": """
        R D5C5D9 0 0 400 300
        E F7DF9E 272 26 60 60
        E D5C5D9 289 19 59 56
        E F8E3AA 89 40 8 8
        E F8E3AA 158 65 6 6
        E F8E3AA 225 33 7 7
        E F8E3AA 347 87 6 6
        E 9EACAA -48 108 314 211
        E 889F9F 132 115 319 196
        E A8B49F -40 163 472 168
        R A8B49F 0 238 400 62
        P D6C2AD M176 198 L217 198 L283 300 L114 300 Z
        R 947976 47 97 18 114
        E 7D918D 11 60 94 92
        R 947976 342 98 17 123
        E 7D918D 307 62 93 101
        R A18A7E 10 203 104 16
        E CBB09C 87 203 27 16
        E F2BE83 83 193 25 14
        E EDCDB1 347 236 27 14
        E F5D99A 125 219 8 8
        E F5D99A 282 218 7 7
        E F5D99A 304 263 9 9
        E F5D99A 96 261 7 7
        """
    ]

    private static let revealSource: [String: String] = [
        "daisy": """
        P 739B72 M46 95 L47 46 L54 46 L52 95 Z
        E 9FC183 24 64 29 13
        E 8FB67B 51 72 27 12
        E FFF3D2 41 8 19 32
        E FFF3D2 41 33 19 32
        E FFF3D2 21 25 31 17
        E FFF3D2 49 25 31 17
        E F1C45F 35 22 31 30
        E F9DA7D 40 24 14 9
        """,
        "tulip": """
        P 6D9B78 M46 95 L46 43 L55 43 L53 95 Z
        P 89B57E M49 86 C27 80 22 65 21 57 C40 61 48 70 49 86 Z
        P 9FC385 M50 83 C56 64 66 61 79 57 C75 72 65 82 50 83 Z
        P C77586 M23 16 L39 24 L51 9 L65 24 L79 16 C81 42 71 57 51 58 C32 57 21 41 23 16 Z
        P EA9CAA M24 17 C39 22 54 28 54 47 C67 34 73 28 79 17 C80 43 67 58 51 58 C33 57 23 43 24 17 Z
        E F6C7BE 29 30 14 7
        """,
        "sunflower": """
        P 739B72 M44 95 L45 43 L55 43 L54 95 Z
        E 94B780 23 67 31 14
        E 9ABE82 51 73 31 13
        E E7AE54 40 7 20 58
        E E7AE54 20 24 61 20
        E F1BC62 25 17 52 39
        E F6CD76 25 17 31 26
        E 926A50 35 22 32 30
        E B78961 40 26 12 10
        E DCA975 48 38 6 6
        E DCA975 55 32 5 5
        """,
        "butterfly": """
        E AE89B8 9 18 39 45
        E AE89B8 52 18 39 45
        E D99DB5 18 51 31 32
        E D99DB5 51 51 31 32
        E F2CFAD 20 27 21 21
        E F2CFAD 59 27 21 21
        E EDB7BE 27 59 13 11
        E EDB7BE 59 59 13 11
        E 6F505E 43 30 14 51
        E 6F505E 40 21 20 20
        P 6F505E M47 29 L36 15 L40 12 L50 26 L60 12 L64 15 L53 29 Z
        E 744C57 35 11 6 6
        E 744C57 59 11 6 6
        """,
        "ladybug": """
        E 674A55 19 36 62 50
        E D7777B 23 34 54 53
        E 694B56 36 19 28 24
        P 694B56 M46 39 L54 39 L54 85 L46 85 Z
        E 694B56 29 47 10 10
        E 694B56 33 62 11 11
        E 694B56 59 48 10 10
        E 694B56 56 64 10 10
        E F5D4B0 42 26 5 6
        E F5D4B0 53 26 5 6
        P 694B56 M42 23 L34 11 L37 10 L46 21 L55 21 L64 10 L67 11 L58 23 Z
        """,
        "bunny": """
        E EAD6BF 27 12 18 43
        E EAD6BF 54 10 19 44
        E D89EA6 33 18 7 28
        E D89EA6 60 16 7 29
        E E4CDB5 25 51 52 41
        E F2E3CA 19 34 63 41
        E F2E3CA 20 75 24 18
        E F2E3CA 59 76 22 18
        E 6A4C57 34 49 6 7
        E 6A4C57 59 49 6 7
        E CA8994 46 60 9 7
        E DCA0A3 26 60 8 5
        E DCA0A3 66 60 8 5
        """
    ]

}
