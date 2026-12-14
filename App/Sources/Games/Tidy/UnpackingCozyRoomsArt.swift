import SwiftUI

/// Original room and object plates. Rows share the R/E/P Storybook grammar:
/// R and E are bounds; P is absolute SVG geometry. Item ink is 100x100.
enum UnpackingCozyRoomsArt {
    private struct Piece {
        let path: Path
        let color: Color
    }

    private static let roomSource = ["rainyEntryway": rainy, "readingNook": reading]
    private static let rooms = roomSource.mapValues(parse)
    private static let items = itemSource.mapValues(parse)

    static func drawRoom(_ id: String, in context: GraphicsContext) -> Bool {
        guard let pieces = rooms[id], !pieces.isEmpty else { return false }
        draw(pieces, in: context)
        return true
    }

    static func drawItem(_ id: String, in context: GraphicsContext, size: CGSize) -> Bool {
        guard let pieces = items[id], !pieces.isEmpty else { return false }
        var g = context
        g.translateBy(x: -size.width/2, y: -size.height/2)
        g.scaleBy(x: size.width/100, y: size.height/100)
        draw(pieces, in: g)
        return true
    }

    private static func draw(_ pieces: [Piece], in g: GraphicsContext) {
        for p in pieces { g.fill(p.path, with: .color(p.color)) }
    }

    static func hasRoom(_ id: String) -> Bool {
        guard let source = roomSource[id], let pieces = rooms[id] else { return false }
        return pieces.count >= 30 && pieces.count == source.split(separator: "\n").count
    }

    static func hasItem(_ id: String) -> Bool {
        guard let source = itemSource[id], let pieces = items[id] else { return false }
        return pieces.count >= 5 && pieces.count == source.split(separator: "\n").count
            && pieces.map(\.path.boundingRect.maxY).max() == 100
    }

    private static func parse(_ text: String) -> [Piece] {
        text.split(separator: "\n").compactMap { row in
            let parts = row.split(separator: " ", maxSplits: 2)
            guard parts.count == 3, let pigment = UInt32(parts[1], radix: 16) else { return nil }
            let path: Path
            if parts[0] == "P" {
                guard let geometry = StorybookPathParser.path(String(parts[2])) else { return nil }
                path = geometry
            } else {
                let dims = parts[2].split(separator: " ").compactMap { Double($0) }
                guard dims.count == 4, dims[2] > 0, dims[3] > 0 else { return nil }
                let rect = CGRect(x: dims[0], y: dims[1], width: dims[2], height: dims[3])
                if parts[0] == "E" { path = Path(ellipseIn: rect) }
                else if parts[0] == "R" { path = Path(rect) }
                else { return nil }
            }
            return Piece(path: path, color: Color(hex: pigment))
        }
    }

    private static let rainy = """
    R E6CAB4 0 0 1024 834
    R F2D8BD 26 0 962 572
    R DDB8A2 0 567 1024 28
    R C8A994 0 595 1024 239
    P D6B59D M0 637 H1024 V834 H0 Z
    P CFAF9B M173 595 H180 L100 834 H91 Z
    P CFAF9B M484 595 H491 L477 834 H466 Z
    P CFAF9B M801 595 H808 L906 834 H895 Z
    R C7A38F 0 710 1024 3
    R C7A38F 0 801 1024 3
    E BFA48F 16 561 485 62
    P 8F7D7D M74 590 V262 C74 161 154 103 265 103 C376 103 456 161 456 262 V590 Z
    P B0897E M92 590 V262 C92 169 166 122 265 122 C364 122 438 169 438 262 V590 Z
    P F7D1A1 M108 583 V264 C108 186 177 138 265 138 C354 138 422 186 422 264 V583 Z
    P 7896A2 M127 565 V265 C127 198 182 155 265 155 C347 155 403 197 403 265 V565 Z
    P 9CB3B1 M127 360 C192 271 213 322 249 316 C329 292 348 269 403 336 V565 H127 Z
    P 87AA9F M127 431 Q184 361 259 391 Q314 351 403 378 V565 H127 Z
    P 9CB5A4 M127 491 Q194 458 261 473 Q333 435 403 456 V565 H127 Z
    P D1C4A9 M253 409 L275 413 L343 565 H198 Z
    E E7C590 313 193 49 47
    P BFD5D1 M154 287 L168 263 L171 265 L160 288 Z
    P BFD5D1 M210 231 L223 210 L226 212 L217 233 Z
    P BFD5D1 M288 249 L303 223 L307 225 L297 251 Z
    P BFD5D1 M344 327 L359 300 L363 302 L351 329 Z
    P BFD5D1 M172 410 L192 379 L196 381 L183 413 Z
    P BFD5D1 M317 452 L331 426 L335 428 L326 455 Z
    R E4BE96 258 155 14 410
    R F2CEA2 126 330 278 12
    R E0B592 126 468 278 10
    E B18C79 372 488 25 25
    E F3CB86 375 490 15 15
    R AF8677 85 584 366 17
    P EBC39B M64 595 H467 L487 609 H47 Z
    P D8B598 M599 170 Q599 137 633 137 H927 Q961 137 961 170 V462 H599 Z
    P B68A83 M611 179 Q611 151 639 151 H922 Q951 151 951 179 V453 H611 Z
    R D4ABA0 634 188 291 99
    R DFB7A6 634 305 291 116
    R E6BC9A 625 287 309 9
    R AC7D76 625 296 309 9
    R E6BC9A 625 421 309 9
    R AC7D76 625 430 309 12
    E B29183 583 706 365 35
    R AC8074 587 566 344 36
    R 9F7771 588 596 28 127
    R 9F7771 904 596 27 127
    R C39884 597 596 14 123
    R C39884 908 596 14 123
    R E9C099 587 560 344 19
    R F3D3AA 590 560 339 6
    P 6B8E8C M362 686 H559 L580 728 H340 Z
    P 88ACA1 M372 690 H549 L568 722 H351 Z
    R 5C8383 340 724 240 10
    P B18E83 M654 701 H746 L756 725 H638 Z
    P E4B69A M659 703 H740 L747 722 H646 Z
    R B0867C 638 724 118 12
    R F0C5A6 467 219 73 79
    R AD8D86 474 226 59 65
    R EDD2B7 478 231 51 55
    P 9FC3B5 M481 270 Q495 249 505 259 Q515 244 527 265 V281 H481 Z
    E DAB186 503 237 16 16
    """

    private static let reading = """
    R E3C0AF 0 0 1024 834
    R ECD4BB 25 0 974 578
    P E4C8B3 M0 0 H1024 V59 Q817 109 724 62 Q578 116 476 58 Q260 105 0 63 Z
    R C7A69D 0 575 1024 257
    R B09990 0 613 1024 18
    R D9B8A2 0 634 1024 200
    P CCA992 M173 633 H181 L77 834 H65 Z
    P CCA992 M449 633 H458 L433 834 H423 Z
    P CCA992 M770 633 H778 L894 834 H884 Z
    R CAA88F 0 783 1024 5
    E B6998E 294 680 589 113
    E BE8F9D 297 677 586 105
    E DBA8A9 311 678 556 95
    E E9BFAB 330 688 518 76
    P B6979C M500 503 V302 C500 196 609 127 722 127 C840 127 947 195 947 302 V503 Z
    P E7BEA9 M517 488 V304 C517 207 614 143 722 143 C830 143 930 207 930 304 V488 Z
    P 8F9FBA M542 476 V305 C542 221 625 167 722 167 C821 167 905 222 905 305 V476 Z
    E E9D7AE 755 209 61 56
    P A8AABD M542 367 Q600 332 657 359 Q730 359 779 328 Q836 299 905 348 V476 H542 Z
    P 8EA49F M542 403 Q622 374 678 417 Q748 423 796 385 Q851 358 905 403 V476 H542 Z
    R D3A993 716 168 12 307
    R E5BF9F 543 345 362 9
    P D19B98 M510 147 Q550 166 581 159 Q593 291 554 362 Q550 409 553 462 H501 Q521 411 520 374 Q497 291 510 147 Z
    P E3A9A4 M522 152 Q547 173 572 167 Q581 263 544 350 Q522 303 522 152 Z
    P D19B98 M934 147 Q895 166 863 159 Q851 291 890 362 Q894 409 891 462 H943 Q924 411 924 374 Q947 291 934 147 Z
    P E3A9A4 M922 152 Q900 173 873 167 Q864 263 899 350 Q921 303 922 152 Z
    R F4CF9D 514 349 42 12
    R F4CF9D 890 349 42 12
    P B08379 M105 181 Q105 145 144 145 H445 Q485 145 485 181 V606 H105 Z
    P D3A38D M121 184 Q121 161 148 161 H438 Q466 161 466 184 V597 H121 Z
    R F1CEAA 121 190 345 99
    R F3D4B5 121 309 345 112
    R DAA992 121 441 345 144
    R E9B893 114 289 358 10
    R A97B75 114 299 358 10
    R E9B893 114 421 358 10
    R A97B75 114 431 358 10
    R E6B79A 131 470 151 101
    R E3B091 308 470 147 101
    R AB847F 198 512 25 8
    R AB847F 369 512 25 8
    R A5827C 105 586 379 17
    E B5948C 523 662 419 39
    P A77C78 M540 553 H908 V653 Q908 671 890 671 H560 Q540 671 540 653 Z
    R C79884 557 581 333 67
    R A77F79 576 597 141 36
    R A77F79 745 597 123 36
    P E7B7AC M540 547 Q551 526 570 526 H880 Q903 526 908 547 L905 573 H543 Z
    R F0C7B6 543 547 361 10
    E C58C98 625 556 26 5
    E C58C98 709 556 26 5
    E C58C98 793 556 26 5
    P D5A68D M57 260 L81 230 L106 260 Z
    E F1C484 65 260 31 15
    """

    private static let itemSource: [String: String] = [
        "rainBoots": """
        P 588986 M10 13 H43 L42 67 Q46 73 48 85 Q47 99 26 100 H7 Q0 94 3 80 L7 68 Z
        P 76ACA1 M12 16 H38 L36 69 Q43 75 43 82 Q42 92 23 93 H7 Q4 87 8 78 Z
        P AFD1B4 M8 17 H41 V27 H8 Z
        P 99716B M52 19 H85 L84 67 Q97 74 99 86 Q98 100 79 100 H52 Q46 94 48 80 L50 69 Z
        P D99386 M54 22 H80 L79 69 Q93 76 94 83 Q92 93 78 93 H52 Q48 86 53 77 Z
        P E8BCA2 M51 21 H85 V30 H51 Z
        E F7DEAC 17 38 10 12
        E F7DEAC 63 43 10 12
        """,
        "rainUmbrella": """
        P 977873 M48 8 Q50 4 52 8 V86 Q55 97 62 93 Q67 89 65 83 L71 80 Q79 100 62 100 Q49 100 45 87 V8 Z
        P D5A096 M2 48 Q7 15 50 14 Q91 15 98 48 Q81 37 68 50 Q49 39 31 50 Q17 37 2 48 Z
        P F1C495 M3 45 Q14 19 48 16 Q35 27 30 47 Q18 37 3 45 Z
        P E8AFAD M50 16 Q66 25 68 47 Q54 39 32 47 Q39 22 50 16 Z
        P D69193 M52 16 Q83 20 97 45 Q82 37 70 47 Q65 24 52 16 Z
        E F0CCA0 46 12 9 8
        """,
        "rainHat": """
        E BB8873 0 51 100 49
        E ECC089 3 47 94 46
        P C89873 M20 55 L25 26 Q32 5 50 5 Q76 6 82 55 Q51 73 20 55 Z
        P E9B67E M26 53 L31 26 Q38 9 53 9 Q71 13 76 53 Q52 65 26 53 Z
        P A37A78 M21 47 Q49 61 80 47 L82 55 Q51 71 20 55 Z
        E F5D19C 38 17 14 6
        """,
        "popUpBook": """
        P 927482 M0 70 Q25 56 49 65 Q74 56 100 70 L97 92 Q68 92 50 100 Q28 92 4 93 Z
        P F1D9B5 M7 68 Q26 56 50 65 Q72 56 93 68 L91 86 Q73 85 50 93 Q28 84 9 87 Z
        P 7F9F93 M18 65 Q28 48 40 54 L58 68 Q41 63 31 72 Z
        P D9A0A0 M44 67 V36 L55 18 L67 35 V67 Q54 68 44 67 Z
        P BA7F91 M40 37 L55 11 L72 37 Z
        R EBC790 52 44 7 14
        E EED298 72 21 11 16
        P C69E96 M49 70 H53 V92 L49 91 Z
        """,
        "foxCushion": """
        P C07D70 M8 44 L11 11 L35 29 Q50 25 65 29 L90 10 L92 45 Q110 59 94 83 Q82 100 50 100 Q16 100 5 80 Q-7 62 8 44 Z
        P DC9D82 M12 45 L16 18 L34 35 Q50 30 66 35 L86 17 L88 45 Q102 56 94 76 Q83 94 50 94 Q19 94 7 77 Q0 59 12 45 Z
        P F5D3AD M7 61 Q32 50 49 73 Q66 51 93 61 Q93 91 50 92 Q9 92 7 61 Z
        E 705B66 29 59 8 5
        E 705B66 63 59 8 5
        E 866270 45 73 10 7
        P EAB3A4 M17 33 L20 22 L29 33 Z
        P EAB3A4 M72 33 L84 22 L82 33 Z
        """,
        "moonBookend": """
        P AA7995 M15 83 V34 H27 V83 H87 V100 H11 V83 Z
        P D2A3B6 M20 84 V35 H27 V84 H87 V94 H18 V84 Z
        P D8AB79 M62 13 Q30 28 39 55 Q48 67 69 61 Q51 83 31 72 Q10 63 14 45 Q17 18 62 13 Z
        P F2D097 M62 15 Q33 28 43 52 Q52 64 70 58 Q56 77 34 69 Q13 64 17 45 Q20 22 62 15 Z
        E 887180 29 44 5 6
        P F0CC9F M71 24 L75 35 L86 38 L75 42 L71 54 L67 42 L56 38 L67 35 Z
        """
    ]
}
