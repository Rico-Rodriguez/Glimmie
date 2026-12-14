import SwiftUI

extension PuffyStickerArt {
    static func collection(_ id: String) -> [(Path, UInt32, Bool)] {
        typealias Pigment = UInt32
        let ink: Pigment = 0x35405A, milk: Pigment = 0xFFF3D9, white: Pigment = 0xFFFCF7
        let pink: Pigment = 0xF47997, peach: Pigment = 0xFFA66D, blush: Pigment = 0xFFB6AC
        let violet: Pigment = 0x9479D2, aqua: Pigment = 0x62D6C6, sea: Pigment = 0x218B94
        let honey: Pigment = 0xFFCA45, lime: Pigment = 0x91CE66, sky: Pigment = 0x70BEEE
        let cocoa: Pigment = 0x754645, toast: Pigment = 0xCF804B, red: Pigment = 0xE45064
        var parts: [(Path, Pigment, Bool)] = []
        func add(_ p: Path, _ color: Pigment, _ body: Bool = true) { parts.append((p, color, body)) }
        func o(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Pigment, _ body: Bool = true) {
            add(oval(x, y, w, h), color, body)
        }
        func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ radius: CGFloat, _ color: Pigment) {
            add(slab(x, y, w, h, radius), color)
        }
        func shape(_ coords: [CGFloat], _ color: Pigment, _ body: Bool = true) {
            add(Path { p in
                p.move(to: .init(x: coords[0], y: coords[1]))
                for i in stride(from: 2, to: coords.count, by: 2) {
                    p.addLine(to: .init(x: coords[i], y: coords[i+1]))
                }
                p.closeSubpath()
            }, color, body)
        }
        func face(_ x: CGFloat, _ y: CGFloat, _ gap: CGFloat) {
            for offset in [-gap, gap] {
                o(x + offset - 2.9, y - 4, 5.8, 8, ink, false)
                o(x + offset - 1.6, y - 3, 2, 2, white, false)
                o(x + offset - 4, y + 4, 8, 4, blush, false)
            }
            add(Path { p in
                p.move(to: .init(x: x - 5, y: y + 4))
                p.addQuadCurve(to: .init(x: x + 5, y: y + 4), control: .init(x: x, y: y + 14))
                p.addQuadCurve(to: .init(x: x - 5, y: y + 4), control: .init(x: x, y: y + 8))
                p.closeSubpath()
            }, cocoa, false)
        }
        func flower(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: Pigment) {
            for i in 0..<6 {
                let a = CGFloat(i) * .pi / 3
                let dx = size * (cos(a) * 0.8 - 0.5)
                let dy = size * (sin(a) * 0.8 - 0.5)
                o(x + dx, y + dy, size, size, color)
            }
            o(x - size / 2, y - size / 2, size, size, honey)
        }
        func star(_ color: Pigment) {
            shape([50,9,63,34,91,39,71,59,75,87,50,74,25,87,29,59,9,39,37,34], color)
            face(50,49,11)
        }
        switch id {
        case "princess", "moonPrincess", "sunPrincess", "fairy", "sunFairy", "moonFairy",
             "mermaid", "coralMermaid", "pearlMermaid", "baker":
            let wings = id.lowercased().contains("fairy")
            let fins = id.lowercased().contains("mermaid")
            let warm = id.hasPrefix("sun") || id == "coralMermaid"
            let night = id.hasPrefix("moon") || id == "pearlMermaid"
            let dress = warm ? honey : night ? violet : wings || fins ? aqua : pink
            let skin: Pigment = warm ? 0xA95B39 : night ? 0xD68B5D : 0xFFD2A3
            let hair: Pigment = warm ? 0x533543 : night ? 0x413664 : fins ? 0xE35B52 : 0x934938
            if wings {
                for x: CGFloat in [7, 65] {
                    o(x,12,28,47,0x9FE9F2)
                    o(x+1,49,26,28,0xDCA4ED)
                    o(x+8,20,10,21,white,false)
                }
            }
            o(22,15,56,55,hair)
            if warm || wings {
                o(16,13,25,25,hair)
                o(59,13,25,25,hair)
            }
            if fins {
                add(Path { p in
                    p.move(to: .init(x: 31,y: 59))
                    p.addLine(to: .init(x: 64,y: 59))
                    p.addQuadCurve(to: .init(x: 77,y: 72),control: .init(x: 51,y: 92))
                    p.addQuadCurve(to: .init(x: 31,y: 59),control: .init(x: 35,y: 110))
                    p.closeSubpath()
                },dress)
                shape([74,75,69,63,88,53,84,69,93,76,81,81],aqua)
                for x: CGFloat in [37,46,55] { o(x,67,7,5,sea,false); o(x,65,7,5,milk,false) }
            } else {
                o(32,80,13,10,cocoa)
                o(55,80,13,10,cocoa)
                add(Path { path in
                    path.move(to: .init(x: 39, y: 49))
                    path.addQuadCurve(to: .init(x: 16, y: 78), control: .init(x: 32, y: 67))
                    path.addQuadCurve(to: .init(x: 84, y: 78), control: .init(x: 50, y: 95))
                    path.addQuadCurve(to: .init(x: 61, y: 49), control: .init(x: 66, y: 62))
                    path.closeSubpath()
                }, dress)
                shape([45,57,55,57,67,82,34,82], milk, false)
                o(44,71,12,7,dress,false)
            }
            r(34,47,32,19,9,fins ? pink : dress)
            o(20,48,14,15,skin)
            o(66,46,14,15,skin)
            o(26,48,14,12,dress)
            o(60,48,14,12,dress)
            o(27,18,46,37,skin)
            shape([26,34,27,20,41,12,57,12,70,19,74,34,61,31,50,23,40,31], hair, false)
            face(50,37,10)
            o(46,55,8,8,white)
            if wings || fins { flower(68,24,8,pink) }
            else if id == "baker" {
                o(26,9,21,16,white); o(40,7,21,15,white); o(54,10,22,15,white)
                r(32,18,36,8,3,milk)
            } else {
                shape([34,21,31,10,43,15,50,6,57,15,69,10,66,21], honey)
                o(47,13,6,6,aqua,false)
            }
        case "unicorn", "pinkUnicorn", "rainbowUnicorn", "pegasus":
            let mane = id == "pinkUnicorn" ? violet : id == "pegasus" ? sky : pink
            let coat = id == "pinkUnicorn" ? 0xFFCADE : white
            o(61,43,29,35,mane)
            o(68,48,20,25,honey)
            o(71,53,15,16,aqua)
            for x: CGFloat in [31,45,60] {
                r(x,62,12,25,6,coat)
                r(x,80,12,8,4,mane)
            }
            o(27,42,49,32,coat)
            o(42,21,20,37,mane)
            o(43,29,18,17,honey)
            o(45,39,17,17,aqua)
            shape([30,26,46,11,48,33], coat)
            shape([20,30,13,7,35,24], honey)
            shape([19,17,23,15,26,18,20,21], peach, false)
            o(12,22,40,36,coat)
            o(9,39,27,19,blush)
            o(15,44,4,4,ink,false)
            o(33,33,7,9,ink,false)
            o(35,34,2,3,white,false)
            o(38,44,10,5,pink,false)
            o(27,19,22,11,mane)
            if id == "pegasus" || id == "rainbowUnicorn" {
                shape([46,58,52,40,72,27,85,23,78,38,88,36,79,49,85,49,69,60,53,63], milk)
                shape([51,55,75,36,59,55,75,47,65,56], aqua, false)
            } else { flower(61,56,5,honey) }
        case "tiara":
            shape([12,34,34,50,50,18,66,50,88,34,77,72,23,72],honey)
            r(20,63,60,14,6,pink)
            shape([50,32,61,48,50,62,39,48],aqua)
        case "puppy", "kitty", "spaKitty", "bear", "deer", "hedgehog", "pondFrog":
            let coat = id == "pondFrog" ? lime : id == "kitty" || id == "spaKitty" ? peach : toast
            if id == "hedgehog" {
                shape([9,62,15,53,8,37,21,37,22,20,36,23,48,10,60,23,75,16,78,34,90,36,84,57,91,69,64,76,30,76],cocoa)
            } else if id == "deer" {
                shape([30,41,12,21,22,24,23,9,31,27,38,17,38,43],cocoa)
                shape([70,41,88,21,78,24,77,9,69,27,62,17,62,43],cocoa)
            } else if id.contains("itty") {
                shape([17,51,17,15,44,33,57,33,83,15,83,51],coat)
            } else {
                let h: CGFloat = id == "puppy" ? 46 : 25
                o(11,21,25,h,id == "puppy" ? cocoa : coat)
                o(64,21,25,h,id == "puppy" ? cocoa : coat)
            }
            o(26,53,48,34,coat)
            o(18,25,64,44,coat)
            o(23,71,21,16,milk)
            o(56,71,21,16,milk)
            o(39,44,22,20,milk,false)
            face(50,45,14)
            if id != "pondFrog" { o(46,48,8,5,ink,false) }
            if id == "spaKitty" { r(18,21,64,16,8,aqua); o(35,12,30,18,milk); flower(66,26,7,pink) }
        case "rainbow":
            for (i, color) in [pink, honey, aqua, violet].enumerated() {
                let d = CGFloat(i * 7)
                add(arch(12+d,15+d,76-2*d,56-d),color)
            }
            o(7,57,36,23,white); o(57,57,36,23,white)
        case "cloud":
            o(12,41,76,35,white); o(29,23,41,41,white)
            face(50,53,12)
        case "sun", "star", "starfish":
            if id == "sun" { o(15,15,70,70,honey); face(50,46,14) }
            else { star(id == "star" ? honey : peach) }
        case "moon":
            add(Path { p in
                p.move(to: .init(x: 65, y: 12))
                p.addQuadCurve(to: .init(x: 49, y: 86), control: .init(x: 0, y: 20))
                p.addQuadCurve(to: .init(x: 86, y: 64), control: .init(x: 73, y: 92))
                p.addQuadCurve(to: .init(x: 65, y: 12), control: .init(x: 39, y: 59))
                p.closeSubpath()
            },honey)
            o(36,43,6,8,ink,false)
        case "jewel":
            shape([10,36,30,16,70,16,90,36,50,84],aqua)
            shape([31,37,50,17,69,37,50,84],sky)
        case "swan", "bathDuck", "bird":
            let body = id == "swan" ? white : id == "bird" ? sky : honey
            if id == "swan" {
                o(14,55,70,26,white)
                r(25,17,14,52,7,white)
                o(15,10,26,21,white)
                shape([20,18,6,22,20,26],peach)
                o(24,16,5,6,ink,false)
                shape([40,67,54,44,83,31,73,53,88,48,72,68],milk)
                break
            }
            shape([20,56,89,43,78,72,63,80,35,80],body)
            o(19,43,60,37,body)
            o(18,16,40,40,body)
            shape([24,34,8,40,24,46],peach)
            o(30,29,7,8,ink,false)
            o(42,50,35,19,id == "bird" ? aqua : blush)
        case "clownfish", "pinkFish", "blueFish", "dolphin", "whale":
            let color = id == "pinkFish" ? pink : id == "clownfish" ? peach : id == "whale" ? sea : sky
            shape([57,50,87,29,83,51,89,68],color)
            if id != "whale" { shape([31,37,54,14,60,36],color) }
            o(10,27,65,49,color)
            if id == "clownfish" {
                r(40,28,10,47,5,white)
                r(58,36,9,31,4,white)
            } else { o(34,47,24,16,aqua) }
            if id == "dolphin" { o(7,49,21,9,sky); o(15,58,48,15,milk,false) }
            if id == "whale" { o(36,10,10,15,aqua); o(23,14,10,9,aqua); o(19,59,43,13,milk,false) }
            o(23,43,8,10,ink,false); o(25,44,3,3,white,false)
            o(21,54,12,6,blush,false)
        case "octopus", "jellyfish":
            let color = id == "octopus" ? pink : violet
            for i in 0..<5 {
                r(14 + CGFloat(i * 15),46,13,i.isMultiple(of: 2) ? 32 : 41,6,color)
            }
            o(15,16,70,51,id == "octopus" ? pink : 0xD9ACF7); face(50,43,14)
        case "seahorse":
            o(26,29,38,53,honey); o(32,61,33,27,peach); o(44,69,12,10,milk,false)
            o(51,37,22,25,pink)
            shape([30,26,32,9,44,17,53,10,64,21,71,32,38,34],peach)
            o(21,18,43,37,honey); r(12,36,22,13,6,honey)
            o(33,26,7,9,ink,false); o(33,37,11,5,blush,false)
        case "turtle":
            for x: CGFloat in [32,63] {
                o(x,22,15,22,lime); o(x,58,15,21,lime)
            }
            o(9,31,34,32,lime); o(17,39,6,8,ink,false)
            o(33,24,55,52,sea)
            shape([46,41,60,33,75,42,74,59,60,66,46,58],aqua)
        case "shell", "pearl":
            for x in [14,32,50,68] as [CGFloat] { o(x,22,20,50,pink) }
            o(20,53,60,25,violet)
            if id == "pearl" { o(31,30,38,38,white); face(50,46,7) }
            else { face(50,46,14) }
        case "treasure":
            r(15,25,70,56,10,toast)
            r(14,40,72,11,4,honey)
            for x in [23,67] as [CGFloat] { r(x,23,9,58,4,honey) }
            r(41,40,18,22,5,milk); o(47,45,6,10,ink,false)
        case "coral":
            r(43,13,14,74,7,pink); r(17,36,38,15,7,pink); r(16,20,15,29,7,pink)
            r(46,54,37,15,7,pink); r(70,29,14,37,7,pink)
        case "cake", "cupcake", "pie":
            shape([16,44,84,44,76,82,24,82],id == "cupcake" ? sky : toast)
            r(12,32,76,22,11,id == "pie" ? peach : pink)
            if id != "pie" { o(22,22,56,21,milk); o(41,11,18,16,red) }
            else { for x: CGFloat in [28,46,64] { r(x,31,6,22,3,honey) } }
            face(50,64,12)
        case "cookie", "donut":
            o(15,15,70,70,toast)
            if id == "donut" { o(18,15,64,62,pink); o(37,36,26,26,milk) }
            for i in 0..<9 {
                let a = CGFloat(i) * .pi * 2 / 9
                o(46+24*cos(a),46+24*sin(a),7,7,id == "cookie" ? cocoa : honey,false)
            }
            if id == "cookie" { face(50,45,9) }
        case "bread", "macaron", "croissant":
            if id == "bread" {
                r(20,25,60,56,9,toast); o(14,16,72,35,toast); r(26,30,48,45,16,milk)
            } else if id == "macaron" {
                o(14,22,72,36,violet); o(14,42,72,36,violet); r(15,44,70,12,6,milk)
            } else {
                o(11,40,26,31,toast); o(63,40,26,31,toast)
                o(20,25,32,38,peach); o(48,25,32,38,peach); o(33,19,34,39,honey)
            }
            face(50,id == "bread" ? 46 : 35,10)
        case "tea":
            o(58,34,30,30,pink); o(65,41,15,16,milk,false)
            r(16,32,54,44,16,milk); o(16,24,54,18,cocoa); face(43,53,10)
        case "iceCream":
            shape([26,43,74,43,50,89],peach); o(19,18,62,41,pink); o(40,9,18,15,red); face(50,38,12)
        case "cherry", "strawberry":
            if id == "cherry" {
                shape([26,59,48,14,73,60,66,61,47,28,32,61],sea)
                o(15,48,37,34,red); o(52,48,35,34,pink)
            } else {
                o(21,23,58,60,red); face(50,53,12)
                shape([23,14,45,24,52,10,58,23,80,18,68,35,49,31,37,39],lime)
            }
        case "bee", "ladybug":
            if id == "bee" {
                o(30,15,23,34,white); o(48,14,24,33,white); o(13,33,74,46,honey)
                r(49,34,9,44,4,ink); r(66,39,8,33,4,ink); face(33,53,8)
            } else {
                o(12,29,56,51,ink); o(32,19,54,62,red)
                for x: CGFloat in [43,64] { o(x,32,9,9,ink,false); o(x,55,9,9,ink,false) }
                o(18,43,9,11,white,false)
            }
        case "snail":
            r(12,54,75,23,11,lime); r(12,23,22,47,11,lime)
            o(12,22,15,16,white); o(16,26,7,7,ink,false)
            o(32,19,52,49,peach); o(41,27,34,32,honey); o(49,36,16,15,pink)
        case "daisies", "flowerPot", "sunflower":
            r(45,30,10,54,5,sea)
            o(22,52,25,13,lime); o(52,48,25,13,lime)
            flower(50,34,19,id == "sunflower" ? honey : white)
            if id == "sunflower" { o(37,21,26,26,toast) }
            if id == "flowerPot" { shape([23,60,77,60,70,87,30,87],peach); face(50,70,10) }
            if id == "daisies" { flower(23,47,11,pink); flower(76,47,11,violet) }
        case "wateringCan":
            o(57,27,32,43,aqua); o(64,35,18,28,milk,false)
            shape([36,48,9,28,10,46,32,69],sea); r(29,32,43,48,11,aqua); face(50,52,10)
        case "carrot":
            o(30,11,20,28,lime); o(48,10,21,29,sea)
            shape([23,36,50,27,76,36,49,89],peach); face(50,45,9)
        case "soap", "towel", "cucumber":
            if id == "cucumber" {
                o(18,18,64,64,sea); o(24,24,52,52,lime); face(50,46,12)
            } else {
                r(13,36,74,37,16,aqua)
                if id == "towel" { r(17,22,66,22,10,white); r(12,52,76,21,10,pink) }
                else { o(20,21,21,21,white); o(39,15,16,16,sky); face(50,53,12) }
            }
        case "candles", "lantern":
            r(25,30,50,51,9,id == "candles" ? pink : ink)
            r(32,37,36,36,7,milk)
            shape([39,29,52,9,62,30,54,40,44,40],honey)
            face(50,51,9)
        case "lotion":
            r(39,13,31,9,4,sea); r(44,19,12,18,5,aqua)
            r(27,31,46,54,13,milk); flower(50,58,12,pink)
        default: break
        }
        return parts
    }
}
