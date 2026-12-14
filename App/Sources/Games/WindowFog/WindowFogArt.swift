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
        P 56796F M278 280 Q296 251 296 226 Q311 246 302 281Z
        P 86A084 M293 280 Q318 269 320 249 Q324 264 307 282Z
        P 7A9F85 M301 284 Q327 269 342 269 Q330 283 311 288Z
        P 658F82 M73 268 Q81 249 80 231 Q94 244 88 269 Z
        P 82AA8C M83 270 Q98 248 111 245 Q109 262 93 273 Z
        E A18E82 274 236 27 9
        E B6AA90 278 235 21 5
        E 9C8D81 302 228 23 8
        E B4A88F 305 227 18 5
        E A09783 326 216 19 7
        E B6AF99 329 215 13 4
        E B2C5A9 176 258 35 2
        E C5BC92 218 242 25 3
        E A3BCA9 59 283 24 5
        E AAC5AB 308 289 16 3
        P ABC6BD M66 94 L82 76 L84 79 L70 96 Z
        P ABC6BD M107 103 L125 83 L127 87 L111 107 Z
        P ABC6BD M262 130 L278 111 L280 115 L265 134 Z
        P ABC6BD M312 115 L331 94 L334 98 L316 118 Z
        """,
        "lantern": """
        R 667994 0 0 400 300
        E B6A8A6 225 16 104 76
        E E8CEAA 251 25 55 53
        P A0A3A7 M0 109 Q53 85 91 113 Q152 64 205 100 Q265 62 318 104 Q363 80 400 103 V300 H0 Z
        P 8E9F9B M0 142 Q56 109 116 130 Q175 94 239 129 Q329 88 400 126 V300 H0 Z
        P 7D998F M0 181 Q75 145 135 168 Q213 145 292 162 Q354 148 400 162 V300 H0 Z
        P A9AF95 M0 215 Q54 191 101 207 Q209 166 282 204 Q346 160 400 188 V300 H0 Z
        P 94A792 M0 246 Q80 212 173 235 Q238 214 300 233 Q369 205 400 218 V300 H0 Z
        E B5B8A0 234 207 143 21
        P C3AD94 M256 198 Q228 213 230 224 Q224 239 251 246 Q283 263 249 300 H143 Q190 263 176 246 Q168 227 223 198 Z
        P D1B89A M253 206 Q227 223 244 233 Q268 247 246 259 Q223 257 214 248 Q200 233 210 222 Z
        P 718B82 M24 195 L49 102 L62 67 L71 107 L79 194 L68 221 L49 219 Z
        P 6C847D M39 140 L18 117 L10 97 L36 113 L56 121 L49 146 Z
        P 7A9284 M61 131 L94 97 L109 80 L120 81 L99 111 L73 151 Z
        E 829785 -38 42 133 64
        E 90A393 -30 25 116 54
        E 899E90 43 28 115 65
        E A2AC94 37 31 102 44
        E 8CA292 0 73 98 61
        E 9CA891 75 72 59 27
        P 7D9282 M349 205 L355 95 L363 77 L371 113 L377 204 Z
        E 829989 318 56 116 63
        E 91A495 312 37 112 53
        E A3AB96 363 24 89 49
        E 9AA890 371 72 55 42
        R 8D7779 247 89 15 53
        R B0948B 246 88 19 6
        P A18380 M212 139 H329 V212 H212 Z
        P B68E83 M219 146 H324 V209 H219 Z
        P 745F73 M202 142 L265 78 L341 141 L329 150 H213 Z
        P A07783 M217 140 L267 88 L325 140 Z
        P B4878B M238 117 L267 88 L298 117 L287 117 L266 100 L251 117 Z
        P 835F72 M209 143 H340 L329 153 H215 Z
        P D4A389 M255 209 V176 Q255 159 270 159 Q285 159 285 176 V209 Z
        P 816A75 M260 209 V176 Q260 165 270 165 Q280 165 280 176 V209 Z
        E E9BB80 263 170 13 14
        E F5CF95 274 190 4 4
        R 956E75 222 161 24 26
        R F2CA87 224 163 20 22
        R C28B76 233 163 3 22
        R C28B76 224 174 20 2
        R 956E75 294 161 23 27
        R F6D492 296 163 19 23
        R C28B76 305 163 2 23
        R C28B76 296 174 19 2
        R 967C78 249 207 43 8
        E B2A48F 223 210 68 15
        E C8C499 114 236 79 15
        E B0B7A1 103 246 66 9
        E 748F86 82 259 115 18
        P 996E6D M155 245 C196 250 203 222 188 222 C172 220 168 242 156 245 Z
        E AE7A70 91 207 84 59
        P A9796F M92 211 L95 161 L120 178 Q134 174 149 178 L168 161 L172 209 Z
        P D39B88 M98 184 L101 169 L116 181 Z
        P D39B88 M151 181 L165 169 L167 187 Z
        E D3A083 93 180 79 56
        P BA8780 M94 217 Q113 225 130 222 Q149 226 172 213 V231 Q135 250 96 229 Z
        E 6B5962 110 201 6 7
        E 6B5962 150 201 6 7
        E D9A19D 101 214 10 5
        E D9A19D 155 215 10 5
        E A26E77 127 213 11 7
        E E7B896 113 220 19 9
        E E7B896 131 220 19 9
        P E1AC89 M97 227 Q127 247 166 228 L167 242 Q132 262 101 240 Z
        E EAC395 110 249 24 12
        E EAC395 145 250 24 12
        E D3AF80 181 258 55 12
        P B98970 M163 231 Q172 221 184 217 L190 224 Q176 235 165 235 Z
        P 8C706C M182 232 Q180 213 193 213 Q207 212 206 231 H201 Q202 218 194 218 Q187 217 187 232 Z
        R 9C7470 180 229 29 30
        R E4AE76 184 233 21 22
        P F7D494 M196 234 L190 243 L192 251 H199 L201 243 Z
        R 866B67 177 254 35 5
        P 718C7E M0 300 V252 L13 258 L26 237 L34 259 L49 243 L66 252 L81 300 Z
        P 6E897F M323 300 L340 265 L352 277 L366 248 L373 266 L393 240 L400 249 V300Z
        E B691A0 15 252 9 8
        E D6B28A 36 247 9 8
        E D5A6A2 53 249 9 7
        E B79CAE 352 270 10 7
        E E3B196 368 257 10 7
        E C897A4 389 246 9 8
        P B4C4BC M39 65 L55 43 L58 47 L43 68 Z
        P B4C4BC M92 89 L107 69 L110 71 L96 92 Z
        P B4C4BC M163 65 L177 43 L181 46 L167 68 Z
        P B4C4BC M203 102 L217 81 L220 84 L207 103 Z
        P B4C4BC M307 73 L321 54 L324 57 L311 76 Z
        P B4C4BC M349 114 L363 94 L367 96 L353 118 Z
        """,
        "seaside": """
        R 9CB8BE 0 0 400 300
        E C5C9B8 244 18 103 56
        E F4D4A2 268 27 43 41
        P A7C1C1 M0 98 Q29 76 66 97 Q106 61 147 95 Q179 78 210 95 Q257 77 298 96 Q340 75 400 96 V300 H0 Z
        R 82A8A9 0 125 400 175
        P 90B6B1 M0 161 Q102 138 173 166 Q278 141 400 160 V300 H0 Z
        P A6C4B9 M0 197 Q97 164 180 196 Q283 168 400 190 V300 H0 Z
        P CBD0B6 M0 237 Q102 214 178 234 Q260 228 319 209 Q366 194 400 203 V300 H0 Z
        P D8C3A4 M0 249 Q81 225 157 242 Q249 255 316 227 Q349 209 400 219 V300 H0 Z
        P E6CCAB M0 266 Q87 237 168 261 Q265 278 327 241 Q361 225 400 235 V300 H0 Z
        E BDCCD2 95 70 79 14
        E C8D4CF 121 59 57 21
        E BDD0CC 19 51 58 17
        E B1C9BE 21 147 73 4
        E B4CABC 132 161 53 5
        E B1C9BE 245 145 85 4
        E C5D3C3 226 179 67 6
        E B1C8B8 91 204 110 7
        P 899A92 M309 200 Q331 145 365 147 Q392 154 400 162 V205 H313 Z
        P A4AEA1 M318 190 Q332 159 364 155 Q391 158 400 166 V194 Z
        P D9B4A0 M340 165 L348 85 H373 L381 165 Z
        P F0D2B1 M346 162 L352 86 H368 L375 162 Z
        P B78683 M347 111 H373 L375 121 H345 Z
        P B78683 M343 140 H376 L377 150 H342 Z
        R 866D81 345 77 31 12
        R F1CA8D 350 70 21 10
        P B8808D M343 71 L362 55 L377 72 Z
        E 968F88 348 158 23 11
        P C8D8D0 M43 91 L58 72 L62 75 L47 94 Z
        P C8D8D0 M85 131 L98 109 L102 112 L91 135 Z
        P C8D8D0 M190 107 L205 85 L209 88 L195 110 Z
        P C8D8D0 M223 136 L238 112 L242 115 L227 139 Z
        P C8D8D0 M322 73 L333 51 L337 55 L325 77 Z
        E AFC5AC 63 247 226 20
        E 95B4A6 83 236 184 14
        E 85A59D 110 228 151 20
        E BB875F 137 232 32 11
        E BC8A66 176 234 34 10
        P B78D6D M128 196 Q105 174 85 177 Q94 191 107 209 L139 224 Z
        E D4A975 98 176 144 68
        E EBC18A 111 169 129 65
        E F0CE9B 157 122 95 76
        E E5BC8E 188 121 56 45
        P B98F87 M167 147 Q176 115 204 114 Q236 113 248 139 Q222 147 197 136 Q185 144 167 147 Z
        P D39D94 M176 136 Q182 118 204 117 Q230 118 237 134 Q218 134 204 128 Q189 137 176 136 Z
        E E8AE83 231 154 36 20
        P C58769 M249 155 Q266 153 271 162 Q261 170 245 167 Z
        E 695962 219 147 7 9
        E D9A398 220 161 12 7
        P D3A176 M127 190 Q152 176 179 194 Q188 217 154 219 Q133 217 127 190 Z
        P E2B384 M133 191 Q155 182 174 195 Q178 209 155 211 Q141 209 133 191 Z
        E C8AA80 269 252 43 10
        E EBC18A 270 230 41 24
        E EEC591 294 215 24 25
        E 765F69 307 222 4 4
        E C18C73 314 227 11 7
        P 7E9C8C M4 300 Q5 257 24 227 Q18 272 21 300 Z
        P 809E8C M11 300 Q27 257 43 248 Q37 278 30 300 Z
        P 72998F M334 300 Q330 272 343 252 Q349 275 350 300 Z
        P 77998A M349 300 Q361 254 375 241 Q370 277 372 300 Z
        P 7C9A8A M369 300 Q385 258 397 250 L400 276 L392 300 Z
        E C9A096 34 278 19 9
        E C4A0AA 325 280 20 11
        E B59291 68 275 15 8
        E C0AC98 82 284 21 8
        E E2C19A 289 279 14 6
        E D0AB99 312 269 19 7
        """
    ]
}
