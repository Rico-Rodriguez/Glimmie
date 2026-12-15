import CoreImage
import SwiftUI
import UIKit

/// Original Sunlit Storybook outdoor plates behind the interactive glass, upgraded with
/// crisp HD full-viewport plates (`wf-<id>.png`) and pre-blurred fog-glass plates.
enum WindowFogArt {
    static let ids = ["garden", "lantern", "seaside"]
    static let size = CGSize(width: 400, height: 300)

    private struct Piece {
        let path: Path
        let spansPlate: Bool
        let fill: Color
    }

    private static let crispCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 8
        return c
    }()

    private static let blurredCache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 8
        return c
    }()

    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    static func plateImage(for id: String) -> UIImage? {
        let key = "wf-\(id)" as NSString
        if let cached = crispCache.object(forKey: key) { return cached }
        guard let url = GameFiles.url("wf-\(id)", "png", game: "WindowFog"),
              let img = UIImage(contentsOfFile: url.path) else { return nil }
        crispCache.setObject(img, forKey: key)
        return img
    }

    /// Pre-blurred outdoor plate seen through frosted breath condensation.
    static func blurredPlateImage(for id: String) -> UIImage? {
        let key = "wf-\(id)-blur" as NSString
        if let cached = blurredCache.object(forKey: key) { return cached }
        guard let source = plateImage(for: id), let ciInput = CIImage(image: source) else { return nil }
        let clamped = ciInput.clampedToExtent()
        guard let filter = CIFilter(name: "CIGaussianBlur") else { return source }
        filter.setValue(clamped, forKey: kCIInputImageKey)
        filter.setValue(22.0, forKey: kCIInputRadiusKey)
        guard let output = filter.outputImage?.cropped(to: ciInput.extent),
              let cg = ciContext.createCGImage(output, from: ciInput.extent) else { return source }
        let blurred = UIImage(cgImage: cg, scale: source.scale, orientation: source.imageOrientation)
        blurredCache.setObject(blurred, forKey: key)
        return blurred
    }

    static func aspectFillRect(imageSize: CGSize, in bounds: CGRect, parallax: CGSize = .zero, margin: CGFloat = 0) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0, bounds.width > 0, bounds.height > 0 else { return bounds }
        let targetW = bounds.width + margin * 2
        let targetH = bounds.height + margin * 2
        let scale = max(targetW / imageSize.width, targetH / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(
            x: bounds.midX - w * 0.5 + parallax.width,
            y: bounds.midY - h * 0.5 + parallax.height,
            width: w, height: h
        )
    }

    static func draw(_ id: String, in rect: CGRect, ctx: GraphicsContext, parallax: CGSize = .zero) {
        guard rect.width.isFinite, rect.height.isFinite, rect.width > 0, rect.height > 0 else { return }
        if let image = plateImage(for: id) {
            var g = ctx
            g.clip(to: Path(rect))
            let margin = max(abs(parallax.width), abs(parallax.height)) + 2
            let target = aspectFillRect(imageSize: image.size, in: rect, parallax: parallax, margin: margin)
            g.draw(Image(uiImage: image), in: target)
            return
        }
        drawVectorFallback(id, in: rect, ctx: ctx)
    }

    static func drawBlurred(_ id: String, in rect: CGRect, ctx: GraphicsContext, parallax: CGSize = .zero) {
        guard rect.width.isFinite, rect.height.isFinite, rect.width > 0, rect.height > 0 else { return }
        if let image = blurredPlateImage(for: id) {
            var g = ctx
            g.clip(to: Path(rect))
            let margin = max(abs(parallax.width), abs(parallax.height)) + 2
            let target = aspectFillRect(imageSize: image.size, in: rect, parallax: parallax, margin: margin)
            g.draw(Image(uiImage: image), in: target)
            return
        }
        drawVectorFallback(id, in: rect, ctx: ctx)
    }

    private static func drawVectorFallback(_ id: String, in rect: CGRect, ctx: GraphicsContext) {
        guard let pieces = plates[id] else { return }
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
        R 495D85 0 0 400 300
        E 7A779E 225 16 104 76
        E F4D59E 251 25 55 53
        P 707CA0 M0 109 Q53 85 91 113 Q152 64 205 100 Q265 62 318 104 Q363 80 400 103 V300 H0 Z
        P 758C98 M0 142 Q56 109 116 130 Q175 94 239 129 Q329 88 400 126 V300 H0 Z
        P 648A80 M0 181 Q75 145 135 168 Q213 145 292 162 Q354 148 400 162 V300 H0 Z
        P 92A575 M0 215 Q54 191 101 207 Q209 166 282 204 Q346 160 400 188 V300 H0 Z
        P 779A75 M0 246 Q80 212 173 235 Q238 214 300 233 Q369 205 400 218 V300 H0 Z
        E 879D72 234 207 143 21
        P D9B28B M256 198 Q228 213 230 224 Q224 239 251 246 Q283 263 249 300 H143 Q190 263 176 246 Q168 227 223 198 Z
        P E9BE91 M253 206 Q227 223 244 233 Q268 247 246 259 Q223 257 214 248 Q200 233 210 222 Z
        P 806960 M24 195 L49 102 L62 67 L71 107 L79 194 L68 221 L49 219 Z
        P 755E61 M39 140 L18 117 L10 97 L36 113 L56 121 L49 146 Z
        P 84695D M61 131 L94 97 L109 80 L120 81 L99 111 L73 151 Z
        E 557A6D -38 42 133 64
        E 72967A -30 25 116 54
        E 5B8C76 43 28 115 65
        E 80A584 37 31 102 44
        E 709A77 0 73 98 61
        E 729673 75 72 59 27
        P 776362 M349 205 L355 95 L363 77 L371 113 L377 204 Z
        E 507D73 318 56 116 63
        E 65958A 312 37 112 53
        E 76A089 363 24 89 49
        E 578775 371 72 55 42
        P 549083 M0 214 Q121 180 171 220 Q211 238 190 253 Q93 245 0 264 Z
        P 7AA488 M0 222 Q88 190 136 210 Q168 221 181 235 Q71 216 0 244 Z
        E CEB095 248 223 120 9
        E C8B391 262 235 57 5
        P 426E66 M8 219 Q12 196 39 189 Q55 185 77 201 L99 230 H3 Z
        E 7D9C69 21 194 56 26
        E 9BB077 16 192 41 16
        R 8D7779 251 45.9 20.3 71.6
        R BB8281 249.6 44.6 25.7 8.1
        P A86C6E M203.7 113.5 H361.7 V212 H203.7 Z
        P D78E79 M213.2 122.9 H354.9 V208 H213.2 Z
        P 79536E M190.2 117.5 L275.3 31.1 L377.9 116.2 L361.7 128.3 H205.1 Z
        P AB6880 M210.5 114.8 L278 44.6 L356.3 114.8 Z
        P CF8590 M238.8 83.8 L278 44.6 L319.8 83.8 L305 83.8 L276.6 60.8 L256.4 83.8 Z
        P 895C7A M199.6 118.9 H376.5 L361.7 132.4 H207.8 Z
        P D4A389 M261.8 208 V163.4 Q261.8 140.5 282 140.5 Q302.3 140.5 302.3 163.4 V208 Z
        P 816A75 M268.5 208 V163.4 Q268.5 148.6 282 148.6 Q295.5 148.6 295.5 163.4 V208 Z
        E E9BB80 272.6 155.3 17.6 18.9
        E F5CF95 287.4 182.3 5.4 5.4
        R 956E75 217.2 143.1 32.4 35.1
        R FAD18A 219.9 145.9 27 29.7
        R C28B76 232.1 145.9 4.1 29.7
        R C28B76 219.9 160.7 27 2.7
        R 956E75 314.4 143.1 31.1 36.5
        R FFD993 317.1 145.9 25.7 31.1
        R C28B76 329.3 145.9 2.7 31.1
        R C28B76 317.1 160.7 25.7 2.7
        R 967C78 253.7 205.3 58.1 10.8
        E B2A48F 218.6 209.3 91.8 20.3
        E C8C499 114 236 79 15
        E B0B7A1 103 246 66 9
        E 748F86 46.1 254.2 170.2 26.6
        P 996E6D M154.2 233.4 C214.8 240.8 225.2 199.4 203 199.4 C179.3 196.4 173.4 229 155.6 233.4 Z
        E C77D67 59.4 177.2 124.3 87.3
        P B67160 M60.9 183.1 L65.4 109.1 L102.4 134.3 Q123.1 128.4 145.3 134.3 L173.4 109.1 L179.3 180.2 Z
        P E59B83 M69.8 143.2 L74.2 121 L96.4 138.7 Z
        P E59B83 M148.2 138.7 L169 121 L171.9 147.6 Z
        E E9A880 62.4 137.2 116.9 82.9
        P C77F71 M63.9 192 Q92 203.8 117.2 199.4 Q145.3 205.3 179.3 186.1 V212.7 Q124.6 240.8 66.8 209.8 Z
        E 6B5962 87.6 168.3 8.9 10.4
        E 6B5962 146.8 168.3 8.9 10.4
        E D9A19D 74.2 187.6 14.8 7.4
        E D9A19D 154.2 189 14.8 7.4
        E A26E77 112.7 186.1 16.3 10.4
        E F6C5A0 92 196.4 28.1 13.3
        E F6C5A0 118.6 196.4 28.1 13.3
        P B87292 M68.3 206.8 Q112.7 236.4 170.4 208.3 L171.9 229 Q120.1 258.6 74.2 226 Z
        E F0B084 87.6 239.4 35.5 17.8
        E F0B084 139.4 240.8 35.5 17.8
        E DAB278 192.6 252.7 81.4 17.8
        P B98970 M166 212.7 Q179.3 197.9 197.1 192 L206 202.4 Q185.2 218.6 169 218.6 Z
        P 8C706C M194.1 214.2 Q191.2 186.1 210.4 186.1 Q231.1 184.6 229.6 212.7 H222.2 Q223.7 193.5 211.9 193.5 Q201.5 192 201.5 214.2 Z
        R 97616B 191.2 209.8 42.9 44.4
        R FAB971 197.1 215.7 31.1 32.6
        P FFF1B0 M214.8 217.2 L206 230.5 L208.9 242.3 H219.3 L222.2 230.5 Z
        R 866B67 186.7 246.8 51.8 7.4
        P 527D65 M0 300 V252 L13 258 L26 237 L34 259 L49 243 L66 252 L81 300 Z
        P 4F816C M323 300 L340 265 L352 277 L366 248 L373 266 L393 240 L400 249 V300Z
        E B691A0 15 252 9 8
        E D6B28A 36 247 9 8
        E D5A6A2 53 249 9 7
        E B79CAE 352 270 10 7
        E E3B196 368 257 10 7
        E C897A4 389 246 9 8
        P A7C5C4 M39 65 L55 43 L58 47 L43 68 Z
        P A7C5C4 M92 89 L107 69 L110 71 L96 92 Z
        P A7C5C4 M163 65 L177 43 L181 46 L167 68 Z
        P A7C5C4 M203 102 L217 81 L220 84 L207 103 Z
        P A7C5C4 M307 73 L321 54 L324 57 L311 76 Z
        P A7C5C4 M349 114 L363 94 L367 96 L353 118 Z
        P 467764 M36 297 Q38 280 50 272 Q48 289 48 300 Z
        P 5F9B72 M52 300 Q63 282 80 277 Q74 291 64 300 Z
        P 79AC74 M339 297 Q346 283 353 281 Q356 290 351 299 Z
        E C78EA4 41 270 10 7
        E E8B28B 76 277 9 6
        E D8AC86 352 277 6 6
        E 8A9A75 286 264 19 5
        E D9B48C 207 279 21 4
        E CFAB83 248 272 18 5
        E CAA887 186 290 19 4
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
