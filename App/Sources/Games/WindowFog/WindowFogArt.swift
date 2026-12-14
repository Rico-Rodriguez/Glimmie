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
        R 677E9C 0 0 400 300
        E DDD4B5 262 27.9 73.6 77.1
        P 8EAAA6 M0 155.1 L35.2 137.1 L73.2 144.9 L107.2 125.6 L148.8 145.7 L197.2 132 L237.6 144 L283.6 125.6 L335.6 140.6 L368.4 126 L400 136.7 L400 300 L0 300 Z
        P 789D8E M0 194.1 L45.6 180.4 L90.4 190.7 L134 173.1 L182.4 184.7 L230.8 178.3 L284.8 193.3 L336 175.3 L400 183 L400 300 L0 300 Z
        P 5F887A M0 230.1 L44 216.9 L116 231 L154.8 223.3 L208 231.4 L260.4 222 L314.4 231 L367.2 215.1 L400 226.3 L400 300 L0 300 Z
        E 769A92 80 206.6 255.2 59.1
        E 9DBBB2 105.6 221.6 192 36
        E BED6C8 161.6 244.7 42.4 2.6
        E C4D7C6 243.2 240 20.8 2.6
        E 698F84 136.4 230.1 114.4 19.7
        E D4BA87 216.4 221.6 52 12
        E E1CB9A 226 225 32.8 6.9
        E AB7875 146 226.7 43.2 17.1
        E AB7875 182 226.7 43.2 17.1
        P 5C7772 M153.2 210 L216 210 L215.2 237.9 L189.2 238.3 L185.6 223.7 L182 238.3 L155.2 236.6 Z
        P BF814B M132 221.6 L142.4 166.7 L157.6 149.6 L204 150 L221.2 165 L235.2 221.6 L224.4 226.7 L144 226.7 Z
        P E0AD63 M137.6 216.9 L149.2 164.1 L169.6 157.7 L195.6 157.3 L213.2 165 L228 216.9 L221.2 221.1 L146 222.4 Z
        P F2CA7B M181.2 159.4 L187.2 160.3 L189.2 221.1 L183.2 221.1 Z
        E 986F57 184.4 188.1 3.2 3.4
        E 986F57 184.4 198 3.2 3.4
        P C98F56 M149.2 185.6 L165.6 184.3 L168.8 200.6 L154.4 205.7 L148.4 201 Z
        E B98255 136.8 102.9 91.2 81.4
        E F2C476 140.4 105.9 84 72.9
        E F2C476 155.6 75.9 21.6 63.4
        E E7B66A 184.4 75.9 21.6 63.4
        E F4D79A 161.2 83.6 10.4 42.9
        E F4D79A 189.6 82.3 10.4 45.4
        E EBD0B3 148 120.9 67.2 54
        P D19B61 M152.4 138.9 L157.6 129.4 L164.4 123 L185.2 120.9 L203.6 127.3 L210.8 138.4 L200.8 135.9 L190 138.4 L179.2 135.4 L166.4 138.9 Z
        E 4B5365 168.4 146.6 3.2 5.1
        E 4B5365 190 146.6 3.2 5.1
        E D79D92 159.2 153.4 8.8 4.3
        E D79D92 192.8 153 8.8 4.3
        E 875E62 178.4 153 6.4 4.3
        E F5DFC6 174.8 156.9 5.6 4.3
        E F5DFC6 182 156.9 5.6 4.3
        P E8B46B M210.4 168 L228 177.9 L243.2 174.9 L246.8 183 L226.8 189.9 L213.2 185.1 Z
        E EBD0B3 234.8 174.9 16 10.3
        E 977A66 241.2 178.7 16 18
        E D9B984 244 181.7 10.4 12
        R A3795F 238.4 192 22 28.7
        R F4D481 241.2 195.9 16.4 20.6
        P FFF0B2 M250 197.1 L243.6 205.3 L246.4 210.9 L253.2 210.9 L255.6 205.3 Z
        R 896B60 236 216.4 26.4 6.4
        P 507D71 M0 259.7 L14.4 236.6 L25.2 262.7 L41.2 230.6 L56.8 267.9 L72 246.4 L82.8 300 L0 300 Z
        P 507D71 M316.8 300 L327.2 256.3 L340.8 265.3 L353.2 237 L365.2 254.1 L383.2 229.3 L395.2 252 L400 240.4 L400 300 Z
        E C999A4 40 244.7 13.6 7.7
        E D7A4A7 356.8 251.6 11.2 7.7
        E C999A4 372.8 241.3 12 6.9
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
