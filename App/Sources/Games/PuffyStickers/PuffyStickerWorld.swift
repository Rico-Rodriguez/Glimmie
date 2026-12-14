import SwiftUI

extension PuffyStickerArt {
    /// Printed backgrounds. Large shapes group the scene around open spaces
    /// for the child's cast. Coordinates share the same 400 by 300 stage.
    static func world(_ theme: String, _ g: GraphicsContext) {
        func fill(_ p: Path, _ color: UInt32) { g.fill(p, with: .color(c(color))) }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UInt32, _ radius: CGFloat = 0) {
            fill(slab(x,y,w,h,radius),color)
        }
        func e(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UInt32) {
            fill(oval(x,y,w,h),color)
        }
        func triangle(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UInt32) {
            fill(poly(.init(x:x,y:y+h), .init(x:x+w/2,y:y), .init(x:x+w,y:y+h)),color)
        }
        func flower(_ x: CGFloat, _ y: CGFloat, _ color: UInt32) {
            for i in 0..<5 {
                let t = CGFloat(i) * .pi * 0.4
                e(x + 5*cos(t) - 3.5, y + 5*sin(t) - 3.5,7,7,color)
            }
            e(x-3,y-3,6,6,0xFFBC43)
        }
        func cloud(_ x: CGFloat, _ y: CGFloat) {
            box(x,y,72,15,0xFFF9E6,8)
            e(x+9,y-12,32,26,0xFFF9E6)
            e(x+30,y-21,31,35,0xFFF9E6)
        }
        func fence(_ y: CGFloat) {
            for i in 0..<19 {
                let x = CGFloat(i * 23)
                box(x,y,13,47,0xFFF0CA,5)
            }
            box(0,y+11,400,6,0xEBC295)
            box(0,y+28,400,6,0xEBC295)
        }
        func shrubs(_ y: CGFloat, _ color: UInt32) {
            for i in 0..<12 {
                let x = CGFloat(i * 39) - 29
                let h = CGFloat((i * 7) % 5) * 4
                e(x,y+h,65,61,color)
                e(x+4,y+h+4,43,18,0x99D783)
            }
        }
        func palace(_ x: CGFloat, _ y: CGFloat, _ wall: UInt32, _ roof: UInt32) {
            box(x+4,y+34,98,56,wall,4)
            for i in 0..<3 {
                let u = x + CGFloat(i*38)
                let v = y + (i == 1 ? -25 : 0)
                box(u+3,v+20,25,69,wall,4)
                box(u+14,v-15,3,23,0x925A69)
                box(u+17,v-14,15,8,0xFFB740,2)
                triangle(u-2,v,35,27,roof)
                box(u,v+24,31,6,0xFFCA73,2)
                fill(arch(u+10,v+35,11,18),0x708BB9)
            }
            fill(arch(x+42,y+58,24,32),0x925978)
            box(x-2,y+86,111,6,0xEABB96,3)
        }
        func leaf(_ x: CGFloat, _ y: CGFloat, _ color: UInt32) {
            fill(Path { p in
                p.move(to: .init(x:x,y:y))
                p.addQuadCurve(to:.init(x:x+24,y:y-29),control:.init(x:x-1,y:y-26))
                p.addQuadCurve(to:.init(x:x,y:y),control:.init(x:x+28,y:y-5))
                p.closeSubpath()
            }, color)
        }
        switch theme {
        case "unicorn", "garden":
            box(0,0,400,300,theme == "garden" ? 0x91D6ED : 0xA5D9F7)
            if theme == "unicorn" {
                for (i, color) in [0xF189A1,0xFFB47D,0xFFE274,0x7FD9B6,0xAA9CEB,0xA5D9F7].enumerated() {
                    let d = CGFloat(i * 10)
                    fill(arch(34+d,16+d,241-2*d,161-d),UInt32(color))
                }
                palace(263,51,0xFFF1D6,0xCF6F9B)
                cloud(41,118); cloud(188,114)
            } else {
                e(257,25,59,59,0xFFE387)
                cloud(58,52); cloud(288,85)
            }
            e(-60,113,324,143,0x6CBD98); e(173,121,292,134,0x8FD092)
            if theme == "garden" { fence(132) }
            shrubs(152,0x52A677)
            box(0,186,400,120,0xBEE58B)
            e(-40,172,482,54,0xBEE58B)
            if theme == "unicorn" {
                e(82,201,235,71,0x8ECF99); e(85,195,229,70,0x7CD4DA)
                e(104,200,181,24,0xAFE9DB)
                for x: CGFloat in [128,229,256] { box(x,239,20,3,0xD4F8EC,2) }
            } else {
                for x: CGFloat in [47,248] {
                    box(x,205,113,43,0xAB6346,8)
                    box(x+2,205,109,25,0x835449,6)
                    box(x,228,113,12,0xEAA265,5)
                    for i in 0..<4 {
                        let u = x+CGFloat(i)*26
                        leaf(u+6,219,0x41966B)
                        flower(u+18,193,i == 2 ? 0xFFF5D4 : 0xFA8393)
                    }
                }
                box(174,119,52,6,0x976650,3); box(196,122,7,69,0x976650)
                box(181,81,38,39,0xFFD673,4); triangle(172,56,56,30,0xD06460)
                e(192,91,16,18,0x735463)
            }
            for x: CGFloat in [12,48,95,279,349,380] {
                let y: CGFloat = 266 + x.truncatingRemainder(dividingBy: 17)
                leaf(x-9,y+14,0x52AF7C)
                flower(x,y,0xFFF5D8); flower(x+18,y+9,0xF58295)
            }
        case "fairy":
            box(0,0,400,300,0xC8D6FA)
            e(133,23,113,94,0xFFF0B6)
            shrubs(107,0x6EB4AD)
            box(0,151,400,149,0x8ECF9B)
            e(11,169,383,190,0xC5E99C)
            e(105,198,181,49,0xACE6BB)
            for x: CGFloat in [13,344] {
                box(x,18,42,221,0x674665,20)
                box(x+12,20,18,198,0x9B6381,9)
                for i in 0..<4 {
                    let u = x+CGFloat(i * 41)-70
                    e(u,-42,98,127,0x387E7B); e(u,-29,95,93,0x53A184)
                }
            }
            for (x,y) in [(72,151),(306,116)] as [(CGFloat,CGFloat)] {
                box(x-26,y,52,72,0xFFF0C8,13)
                fill(arch(x-12,y+30,24,42),0x9D6083)
                e(x+3,y+49,5,5,0xFFCF4A)
                fill(arch(x-47,y-36,94,52),0xE77186)
                box(x-49,y+10,98,10,0xB95176,5)
                for i in -1...1 { e(x + CGFloat(i*22)-6,y-(i == 0 ? 24 : 8),12,10,0xFFE9CB) }
            }
            for x: CGFloat in [67,119,257,344] {
                let y = 33 + x.truncatingRemainder(dividingBy: 44)
                box(x,0,2,y,0x716789)
                e(x-9,y-6,20,25,0xFFAE5D); e(x-6,y,14,15,0xFFF5B2)
            }
            shrubs(257,0x3A937A)
            for x: CGFloat in [34,80,126,202,293,358] { flower(x,279,0xFFB0CD) }
        case "mermaid", "aquarium":
            let sea = theme == "mermaid"
            box(0,0,400,300,sea ? 0x60CCD0 : 0x61B9EC)
            e(-137,-70,691,113,0xA9ECE7)
            for x: CGFloat in [43,92,262,311] {
                fill(poly(.init(x:x,y:0), .init(x:x+29,y:0), .init(x:x-19,y:171), .init(x:x-72,y:171)),sea ? 0x89DCDB : 0x7ECBEF)
            }
            e(-194,132,436,232,0x3B9BB9)
            e(168,151,357,199,0x4C9FC3)
            if sea { palace(237,103,0xF6CFE7,0xA77CC8) }
            else {
                for x: CGFloat in [52,318] {
                    box(x,89,35,128,0x677DA6,12)
                    box(x-8,87,51,19,0x929AC3,7)
                    box(x+9,116,7,82,0x8797BB,4)
                }
                fill(arch(124,137,137,85),0x6E86AE)
                fill(arch(154,163,77,63),0x386890)
            }
            box(0,218,400,82,0xF6D49C)
            e(-48,192,295,86,0xFFE7AD); e(168,187,321,90,0xFFE7AD)
            for x: CGFloat in [22,57,326,369] {
                let y = 236 + x.truncatingRemainder(dividingBy: 27)
                box(x,y-69,9,73,0xCF6186,4)
                box(x-12,y-45,21,9,0xCF6186,4); box(x-12,y-60,8,22,0xCF6186,4)
                leaf(x+5,y,0x3DA990); leaf(x+5,y-23,0x61BA81)
                e(x-14,y-4,43,19,0x9D86BB)
            }
            for i in 0..<16 {
                let x = CGFloat(41 + (i*89)%337), y = CGFloat(43 + (i*57)%147)
                let d = CGFloat(4 + i%4 * 3)
                g.stroke(oval(x,y,d,d),with:.color(c(0xCCF3F0)),lineWidth:1.5)
                e(x+1,y+1,3,3,0xF8FFFD)
            }
            for x: CGFloat in [75,135,161,260,302] { e(x,269,13,5,0xE8B688) }
        case "bakery":
            box(0,0,400,300,0xFFF1D2)
            for x: CGFloat in [45,270] {
                fill(arch(x,33,98,119),0xA66E62)
                fill(arch(x+6,39,86,109),0xAEE3F0)
                cloud(x+12,98)
                box(x+45,39,5,110,0xFFF0D4)
                box(x+6,112,86,5,0xFFF0D4)
            }
            for i in 0..<12 {
                let color: UInt32 = i.isMultiple(of: 2) ? 0xE87478 : 0xFFCE8A
                box(CGFloat(i*34),0,34,28,color)
                e(CGFloat(i*34),11,34,34,color)
            }
            e(166,55,74,74,0xC37B54); e(172,61,62,62,0xFFF5D9)
            box(201,71,4,22,0x72525A,2); box(201,90,19,4,0x72525A,2)
            box(0,174,400,126,0x7FC6BC)
            for i in 0..<7 { box(CGFloat(i*62),178,3,101,0x56AAA3) }
            box(0,152,400,27,0xA86D58,4); box(0,151,400,18,0xEFB074,6)
            for x: CGFloat in [51,247] {
                box(x,213,103,8,0xB96D6B,4); box(x+44,221,15,39,0xFFF1DC,5)
                e(x+21,252,61,10,0xFBD6C1); e(x,206,103,12,0xFFF0D4)
            }
            box(0,268,400,32,0xE6A86D)
        default:
            box(0,0,400,300,0xA9DDD4)
            for i in 0..<11 { box(CGFloat(i*40),0,2,186,0x8BCAC4) }
            for i in 0..<5 { box(0,CGFloat(i*40),400,2,0x8BCAC4) }
            fill(arch(129,18,142,141),0xFFEDD0)
            fill(arch(137,26,126,127),0x81C9E7)
            cloud(156,82); box(198,23,5,126,0xFFEDD0)
            box(0,181,400,119,0xE8B18C)
            e(45,236,315,40,0xC9887D)
            box(75,151,254,99,0xED93A1,41)
            box(63,144,279,29,0xFFF6E6,14)
            e(73,132,258,33,0x73CDDC)
            for i in 0..<15 {
                e(CGFloat(77+i*16),CGFloat(112+(i*7)%26),29,30,0xFFFBED)
            }
            for x: CGFloat in [28,350] {
                box(x,148,31,56,0xB16D59,7)
                for i in 0..<3 { leaf(x-4+CGFloat(i*5),149-CGFloat(i*13),0x459675) }
                flower(x+10,105,0xF67E91)
            }
            e(116,256,172,33,0x92D6BE)
        }
    }
}
