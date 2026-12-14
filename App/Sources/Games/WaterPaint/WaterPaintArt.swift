import SwiftUI

/// Canonical native plates in 400 x 300 art coordinates. R = rect, E = ellipse,
/// P = absolute SVG path. Dry and wet render the exact same registered paths.
enum WaterPaintArt {
    static let ids = ["princess", "unicorn", "fairy", "mermaid", "forest", "bakery", "aquarium", "kingfisher"]
    static let size = CGSize(width: 400, height: 300)

    private struct Piece {
        let path: Path
        let spansPlate: Bool
        let wet: Color
        let dry: Color
    }

    static func draw(_ id: String, in rect: CGRect, ctx: GraphicsContext, wet: Bool) {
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
            target.fill(piece.path, with: .color(wet ? piece.wet : piece.dry))
        }
    }

    private static func colors(_ hex: UInt32) -> (Color, Color) {
        let r = Double((hex >> 16) & 255)
        let g = Double((hex >> 8) & 255)
        let b = Double(hex & 255)
        let strength = 0.2126 * r + 0.7152 * g + 0.0722 * b < 130 ? 0.32 : 0.22
        let wet = Color(red: r / 255, green: g / 255, blue: b / 255)
        let dry = Color(red: (250 * (1 - strength) + r * strength) / 255,
                        green: (241 * (1 - strength) + g * strength) / 255,
                        blue: (218 * (1 - strength) + b * strength) / 255)
        return (wet, dry)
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
        let (wet, dry) = colors(hex)
        let bounds = path.boundingRect
        let spansPlate = bounds.minX <= 0 && bounds.maxX >= size.width
        return Piece(path: path, spansPlate: spansPlate, wet: wet, dry: dry)
    }

    private static let plates = source.mapValues { $0.split(separator: "\n").compactMap(parse) }

    /// Test seam: ensure no malformed command disappears from production art.
    static func hasCompleteArtwork(_ id: String) -> Bool {
        guard let rows = source[id]?.split(separator: "\n"), let pieces = plates[id] else { return false }
        return rows.count >= 18 && rows.count == pieces.count
    }

    private static let source: [String: String] = [
        "princess": """
        R F9DFCB 0 0 400 300
        R D8A89D 0 220 400 80
        E F7BAD0 84 221 232 62
        R B87F83 27 45 100 147
        E B87F83 27 17 100 98
        R AAD9D0 35 53 84 129
        E AAD9D0 35 26 84 84
        R E9BDA0 28 179 98 14
        R E9BDA0 312 60 37 160
        R BF8D77 305 205 51 16
        E A76D56 161 57 84 102
        E A76D56 149 49 46 46
        P 886EA9 M178 143 L223 143 L237 188 L272 254 C243 270 159 270 128 254 L164 188 Z
        P ECA6C4 M189 151 L213 151 L232 246 C211 252 190 252 170 246 Z
        P E5AB81 M178 146 L149 179 L158 191 L190 172 Z
        P E5AB81 M222 146 L250 180 L244 193 L211 170 Z
        E E9B58B 168 74 67 68
        P A76D56 M168 103 C154 75 177 53 211 63 C226 68 238 83 236 96 C218 92 204 83 194 77 C190 91 178 97 168 103 Z
        P E7B756 M172 76 L170 50 L184 59 L199 39 L213 58 L231 51 L228 76 Z
        E F5D57E 194 51 10 11
        E 644654 181 100 7 9
        E 644654 211 100 7 9
        E C66D75 193 118 13 7
        E F8D982 194 163 12 12
        E FCE8AB 280 85 11 11
        E FCE8AB 298 73 6 6
        """,
        "unicorn": """
        R E2DFF2 0 0 400 300
        E F7D58F 47 28 67 67
        E A4C8A8 -59 133 348 201
        E 91BDA2 190 118 276 196
        R B6D6A1 0 211 400 89
        E D9DFAA 80 237 257 38
        P D68DAE M243 165 C317 103 338 168 315 203 C304 216 292 218 282 218 C312 187 282 162 253 195 Z
        E FFF2DE 120 136 155 91
        P FFF2DE M131 184 L153 184 L156 252 L132 252 Z
        P FFF2DE M231 182 L253 186 L258 252 L232 252 Z
        R C994AC 130 242 28 13
        R C994AC 231 242 29 13
        E B894CE 104 57 111 115
        E FFF2DE 84 86 113 83
        E F4CAD0 83 128 67 45
        P FFF2DE M126 100 L117 61 C148 62 157 84 153 99 Z
        P F1C36D M145 91 L146 45 L170 79 Z
        E 644654 145 116 10 11
        E C3768B 100 147 8 6
        P A782BE M165 87 C172 68 196 63 208 85 C207 112 198 123 184 130 C191 113 187 98 165 87 Z
        E F9DC8A 56 245 12 10
        E F9DC8A 334 242 11 11
        """,
        "fairy": """
        R F6E7BA 0 0 400 300
        E EFC77B 271 32 53 53
        E 91B897 -70 148 369 185
        E 84AA90 148 155 332 168
        R BBD199 0 221 400 79
        E EDD89A 113 238 169 44
        P A2CED3 M184 152 C90 142 101 48 164 87 C180 97 192 126 197 146 Z
        P B6D8D3 M210 151 C288 142 312 63 250 82 C216 91 205 122 201 147 Z
        E F2C2CE 133 132 57 56
        E F2C2CE 214 132 50 54
        E 885F4B 166 61 72 84
        E EAB78C 172 78 63 59
        P 885F4B M169 109 C159 77 181 62 200 65 C218 66 233 79 235 96 C217 94 208 84 198 83 C192 98 181 104 169 109 Z
        E 6A4751 184 106 7 8
        E 6A4751 211 106 7 8
        E C67477 195 119 11 6
        P F0A5AC M182 137 L219 137 L252 197 C232 218 171 222 150 197 Z
        P D27B95 M174 174 C194 191 214 190 232 172 L248 200 C221 214 177 213 154 200 Z
        R A47775 183 204 12 33
        R A47775 210 204 12 33
        P B78E70 M222 169 L226 177 L285 118 L280 114 Z
        P F2C46E M284 96 L291 110 L306 113 L295 124 L296 140 L283 133 L269 140 L271 124 L260 113 L276 110 Z
        E F2C46E 110 71 10 10
        """,
        "mermaid": """
        R B8DED9 0 0 400 300
        E D6EEE2 -61 -142 522 266
        E 91C9BE -60 123 347 216
        E 84BEB4 146 133 343 206
        R E8D2AC 0 251 400 49
        P 6DAA98 M35 267 C18 229 62 203 48 167 C77 192 74 226 59 267 Z
        P 76AA8F M352 269 C338 232 364 215 354 179 C388 212 363 250 372 269 Z
        E B66D62 134 54 102 132
        P 69A99A M177 170 C204 158 235 172 239 202 C244 227 277 236 301 210 C301 251 271 263 239 247 C209 233 191 205 177 170 Z
        P 89C5AF M291 225 C285 198 302 169 327 174 C323 196 319 210 306 224 C329 208 347 211 354 228 C328 249 306 246 291 225 Z
        E E5AC87 150 71 72 76
        P B66D62 M148 107 C134 78 162 52 182 55 C204 56 218 67 225 89 C200 88 189 76 182 76 C169 96 163 100 148 107 Z
        E 634754 166 103 8 9
        E 634754 196 103 8 9
        E C77982 177 122 14 7
        P CDA2CD M163 143 C177 131 194 132 209 147 L212 174 C187 188 167 174 151 165 Z
        P E5AC87 M214 145 L248 123 L253 133 L222 165 Z
        E EEF7E3 264 87 17 17
        E EEF7E3 283 61 11 11
        E EEF7E3 304 51 7 7
        """,
        "forest": """
        R F3E2B3 0 0 400 300
        E F3CA7A 283 28 63 63
        E A0BC91 -55 130 389 189
        R B6CE95 0 208 400 92
        P E7C99B M175 190 L222 190 L304 300 L96 300 Z
        R 9B795C 42 86 22 152
        E 729677 8 48 91 104
        E 90AD81 10 37 77 88
        R 9B795C 346 93 20 143
        E 729677 313 49 86 107
        E 90AD81 314 38 68 93
        E E5A56C 140 142 123 99
        P CB7E54 M132 174 L116 109 L168 137 L224 137 L270 109 L260 179 L193 235 Z
        P F7DFC0 M132 175 C168 177 183 198 195 208 C212 195 227 179 260 179 L193 235 Z
        E 624857 159 169 10 10
        E 624857 219 169 10 10
        E 624857 184 202 19 12
        E EEC482 61 244 19 12
        E C57B7D 285 239 29 18
        R F7E8C3 294 244 11 20
        E C57B7D 280 226 39 23
        E F7E8C3 288 234 6 6
        E F7E8C3 301 230 7 7
        """,
        "bakery": """
        R F9E4D1 0 0 400 300
        R D6AB98 0 202 400 98
        R A8CEC9 18 49 104 128
        R E7B1A8 16 27 106 36
        R F9D4B4 35 27 15 36
        R F9D4B4 72 27 15 36
        R F9D4B4 105 27 15 36
        R B28575 278 80 100 14
        R B28575 278 132 100 14
        E E2B16C 288 55 37 24
        E E2B16C 331 55 37 24
        R C78D76 57 203 289 51
        R F3CEAA 46 195 309 23
        E A47378 133 213 134 26
        P E8AB76 M139 150 L261 150 L238 222 L163 222 Z
        P CF9093 M161 159 L172 214 L184 214 L177 159 Z
        P CF9093 M197 159 L196 214 L206 214 L209 159 Z
        P CF9093 M231 159 L221 214 L232 214 L244 159 Z
        P F0A9BA M133 155 C122 132 151 122 155 115 C150 96 182 99 181 83 C178 71 202 54 225 72 C224 89 249 92 245 108 C256 119 280 136 266 155 C250 179 150 178 133 155 Z
        E FAD2CE 151 128 40 14
        E C96F7E 195 53 31 27
        P 7DA484 M207 62 C200 32 224 29 227 36 C215 45 218 55 216 62 Z
        E F8DF92 222 116 9 9
        E F8DF92 173 143 9 8
        E F8DF92 237 143 9 10
        """,
        "aquarium": """
        R B8DBDE 0 0 400 300
        E D6EBE1 -62 -107 520 220
        E 9ECFC8 -55 130 505 227
        R E7D1B2 0 245 400 55
        E D7BAAB 14 257 63 19
        E D7BAAB 325 262 54 15
        P 78AA98 M59 259 C30 236 69 202 45 167 C88 196 61 228 80 259 Z
        P 7EA796 M339 262 C319 231 359 206 338 160 C384 208 354 221 360 262 Z
        P E7AA72 M244 131 C265 108 288 109 305 80 C311 105 301 126 285 146 C300 163 306 189 299 210 C282 188 261 187 244 170 Z
        E F0B576 104 93 165 102
        P F8CF8C M151 103 C134 131 139 158 164 186 C172 189 180 191 194 193 C164 160 158 129 179 97 Z
        P D98B67 M202 160 C227 146 238 159 233 171 C221 184 205 183 192 178 Z
        E 644C54 128 126 12 14
        E D88D79 138 150 17 10
        E F5EBD7 75 95 17 17
        E F5EBD7 66 66 10 10
        E F5EBD7 80 45 8 8
        E E49D8A 174 248 51 28
        E F9CBAB 182 248 34 19
        """,
        "kingfisher": """
        R FCF1CC 0 0 400 300
        E F8D886 263 26 54 54
        P D4E1AA M0 115 C51 82 92 83 139 111 C188 60 245 71 289 105 C331 78 362 85 400 103 L400 190 L0 190 Z
        P A5CB91 M0 137 C67 102 116 143 157 137 C239 107 305 103 400 131 L400 222 L0 222 Z
        P 7DC9C0 M0 185 C71 155 113 191 196 171 C283 150 335 165 400 148 L400 300 L0 300 Z
        P A4DDD0 M0 211 C61 234 109 211 184 219 C262 226 330 207 400 194 L400 207 C314 227 267 240 191 234 C108 224 58 249 0 225 Z
        P D1ECE0 M71 258 C121 244 149 245 182 249 C142 248 105 255 71 263 Z
        P C4E9DA M272 263 C298 249 327 250 367 246 C332 257 298 255 272 269 Z
        P A88565 M0 194 C74 112 139 116 228 191 L213 205 C141 147 71 139 0 217 Z
        P E4B584 M0 192 C73 111 141 114 228 190 L227 196 C143 129 68 127 0 204 Z
        P 967453 M50 163 L54 153 L62 152 L62 169 Z
        P 967453 M97 147 L98 136 L106 136 L108 149 Z
        P 967453 M155 155 L159 145 L166 148 L167 161 Z
        E 5DAD98 291 252 76 16
        P 76BD92 M302 261 C306 244 337 244 355 255 L329 260 L358 266 C336 276 306 271 302 261 Z
        E DE9B9F 321 244 22 9
        P 8BA776 M0 285 C48 258 66 254 92 262 C59 266 25 273 0 296 Z
        P 659978 M399 285 C370 257 368 217 383 197 C377 235 389 256 400 258 Z
        P 7EAF80 M398 281 C384 270 360 227 359 209 C380 215 395 262 400 266 Z
        P 805C45 M398 99 C350 113 297 152 241 170 C215 177 192 178 173 174 C198 170 223 161 238 150 C290 128 337 104 400 86 Z
        P A87B56 M397 96 C345 114 298 141 251 156 C294 143 351 119 398 102 Z
        P 91AC72 M398 81 C342 65 302 63 278 31 C316 36 349 56 397 64 Z
        P A9BE75 M398 81 C366 57 367 26 344 12 C371 17 392 37 400 54 Z
        P 7EA56D M399 118 C374 112 345 118 327 137 C357 139 381 128 400 125 Z
        P 1D6284 M225 132 C213 140 205 155 192 170 L211 171 L239 153 Z
        E E58D56 234 102 76 58
        P 378CA9 M222 126 C221 97 242 74 273 71 C298 63 316 73 323 93 C308 108 281 112 276 130 C265 149 243 150 222 126 Z
        P 2C7099 M229 109 C233 90 248 82 268 84 C274 93 278 104 276 114 C263 132 245 135 230 123 Z
        P 77C9D2 M230 105 C244 89 258 91 268 98 C252 95 240 103 230 109 Z
        E 519DC0 270 70 52 35
        P B6DEDA M282 82 C292 72 306 73 316 79 C307 77 297 79 282 85 Z
        P FFE6BB M280 100 C291 97 303 101 311 107 C299 113 288 113 278 110 Z
        P 355775 M314 94 L369 106 L316 105 Z
        P 7196A1 M321 96 L363 105 L320 102 Z
        E 473E42 301 87 9 10
        E FFF1D2 303 88 3 3
        P DB8663 M270 149 L274 148 L273 159 L277 160 L276 163 L269 163 Z
        P E49C67 M280 146 L284 146 L283 156 L287 157 L286 160 L279 160 Z
        E E2F1C6 54 235 13 5
        E E2F1C6 148 242 19 5
        E F2DA94 34 140 8 8
        E F1D99A 49 135 6 6
        """
    ]
}
