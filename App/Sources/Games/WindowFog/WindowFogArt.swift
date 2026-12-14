import SwiftUI

/// Original Sunlit Storybook outdoor plates behind the interactive glass.
/// Rows are R (rect), E (ellipse), or P (absolute SVG path), then RGB and geometry.
enum WindowFogArt {
    static let ids = ["garden", "lantern", "seaside"]
    static let size = CGSize(width: 400, height: 300)

    private struct Piece {
        let path: Path
        let spansPlate: Bool
        let fill: Color
    }

    static func draw(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        guard rect.width.isFinite, rect.height.isFinite, rect.width > 0, rect.height > 0,
              let pieces = plates[id] else { return }
        var g = ctx
        g.clip(to: Path(rect))
        let layout = RevealPlateLayout(art: size, in: rect)
        func layer(_ frame: CGRect) -> GraphicsContext {
            var layer = g
            layer.translateBy(x: frame.minX, y: frame.minY)
            layer.scaleBy(x: frame.width / size.width, y: frame.height / size.height)
            return layer
        }
        let subject = layer(layout.subject)
        let background = layer(layout.background)
        for piece in pieces {
            let target = piece.spansPlate ? background : subject
            target.fill(piece.path, with: .color(piece.fill))
        }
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
        let bounds = path.boundingRect
        let spansPlate = bounds.minX <= 0 && bounds.maxX >= size.width
        return Piece(path: path, spansPlate: spansPlate, fill: Color(hex: hex))
    }

    private static let plates = source.mapValues { $0.split(separator: "\n").compactMap(parse) }

    static func hasCompleteArtwork(_ id: String) -> Bool {
        guard let rows = source[id]?.split(separator: "\n"), let pieces = plates[id] else { return false }
        return rows.count >= 20 && rows.count == pieces.count
    }

    private static let source: [String: String] = [
        "garden": """
        R 8DAFAF 0 0 400 300
        E B4CCC4 205 22 138 67
        E 9BBDB1 -31 96 300 190
        E 739E8D 155 103 316 222
        E 8DB29C -20 162 483 174
        R A4BE96 0 220 400 80
        P CFD0A1 M191 189 L216 189 L307 300 L96 300 Z
        E 86B6B2 234 223 116 21
        E CDE0CF 263 226 69 6
        R 8A6B58 41 84 22 154
        E 6D937D 2 49 104 102
        E 86A88E 2 35 75 78
        P ACD4D4 M66 28 L69 33 L54 52 L51 48 Z
        P ACD4D4 M124 47 L128 51 L110 75 L107 70 Z
        P ACD4D4 M284 37 L289 42 L273 66 L269 61 Z
        P ACD4D4 M352 56 L356 62 L345 81 L340 76 Z
        P ACD4D4 M366 118 L371 123 L357 146 L352 141 Z
        E 7F9E7D 139 237 128 27
        P E5BB6E M152 196 C153 172 173 160 205 160 C230 160 253 176 254 196 L260 239 C222 254 180 254 144 238 Z
        P F0CF82 M171 206 L230 206 L235 247 L163 247 Z
        E F1E2CB 166 107 27 64
        E F1E2CB 209 103 27 64
        E E0AAB0 173 114 11 40
        E E0AAB0 215 112 11 40
        E F5E6D0 150 137 100 75
        E 644B53 172 166 9 11
        E 644B53 218 166 9 11
        E C9898C 193 183 13 9
        E C9898C 163 185 13 6
        E C9898C 225 185 13 6
        E EFE7B1 195 221 9 9
        E EFE7B1 195 234 9 9
        E DA8F88 78 239 24 14
        E DA8F88 313 201 21 14
        """,
        "lantern": """
        R 849DAD 0 0 400 300
        E B9BCCA 251 15 104 78
        E 91ADB2 -34 101 281 208
        E 759B9C 116 104 303 211
        R 9EB7AA 0 225 400 75
        P B7AB9E M143 182 L212 182 L345 300 L69 300 Z
        R 937C70 253 98 99 114
        P 776A75 M242 119 L301 63 L363 119 Z
        R F1D496 278 122 46 51
        R D2A67E 298 122 7 51
        R D2A67E 277 147 48 6
        R 75616B 285 179 37 47
        P A7C1CA M48 34 L53 38 L40 61 L35 57 Z
        P A7C1CA M103 55 L108 60 L96 82 L91 78 Z
        P A7C1CA M372 63 L376 69 L365 89 L360 86 Z
        E 7B9A91 62 230 176 28
        P 997066 M174 218 C187 174 240 191 235 221 C229 236 207 238 197 229 C221 226 216 213 205 215 C194 220 188 231 180 236 Z
        E BE8871 98 166 105 80
        P BE8871 M86 165 L91 113 L122 138 L153 138 L179 113 L184 173 Z
        P DEA696 M95 142 L97 122 L112 141 Z
        P DEA696 M159 144 L173 122 L176 145 Z
        E E5B495 86 135 98 64
        E 604852 106 156 9 10
        E 604852 155 156 9 10
        E B57580 128 175 13 8
        P E7AD77 M105 193 C129 207 151 207 175 193 L177 211 C153 226 128 221 107 211 Z
        E F4D687 182 216 41 25
        R E9BA7F 195 190 14 30
        E F8DEA0 196 184 12 15
        """,
        "seaside": """
        R 97B8BE 0 0 400 300
        E C0D7D0 212 18 118 63
        R 82B4B6 0 122 400 178
        E 9AC6BE -39 159 474 191
        P D5C5A6 M0 249 C139 270 279 228 400 249 L400 300 L0 300 Z
        E A4CBC1 39 186 82 8
        E A4CBC1 261 179 77 8
        E C0DAD0 118 244 167 12
        P 729F92 M21 280 C28 244 18 215 15 186 C50 216 48 257 43 280 Z
        P 87AA91 M29 280 C47 246 52 233 63 211 C72 239 52 274 49 280 Z
        P 729F92 M361 276 C345 246 347 220 347 192 C371 210 379 254 376 276 Z
        P AACDCD M45 42 L49 46 L34 69 L30 65 Z
        P AACDCD M140 40 L144 44 L129 67 L125 63 Z
        P AACDCD M320 42 L324 46 L309 69 L305 65 Z
        E 79ABA7 112 220 187 30
        E E8C87F 126 168 153 74
        E F3D68A 201 110 85 86
        P D99D6E M270 155 C289 147 310 152 319 162 C309 177 286 176 270 169 Z
        E 6B5057 249 142 10 11
        E E6AD86 254 162 13 9
        P DFB36E M144 189 C185 177 211 188 226 204 C210 222 176 222 153 211 Z
        E A4CAC1 98 245 67 7
        E A4CAC1 246 250 58 7
        """
    ]
}
