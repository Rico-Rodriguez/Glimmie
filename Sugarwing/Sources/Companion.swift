import UIKit

// Small illustrations share a cut with the main character. Everything is
// drawn inside a 50-unit radius reserved by the same layout as the ink.
struct Companion:Decodable {
    let x,y,radius:CGFloat
    let rank:Int

    private enum Motif {
        case fish, star, crab, shell, ring, jelly, bubbles, pearl
        case bee, planet, cookie, swirl, flower, ladybird, heart
    }
    private func motif(_ theme:Int)->Motif {
        let order:[Motif]
        switch Sheet(rawValue:theme) {
        case .pearl:
            order=[.fish,.star,.crab,.shell,.ring,.jelly,.bubbles,.pearl]
        case .honey,.berry:
            order=[.bee,.ladybird,.flower,.heart,.swirl,.cookie,.flower,.bee,.star,.ladybird,.heart,.flower]
        case .star,.tour,.fair:
            order=[.planet,.star,.swirl,.heart,.pearl,.bubbles,.planet,.star,.flower,.heart,.swirl,.star]
        default:
            order=[.cookie,.flower,.heart,.swirl,.star,.bee,.flower,.heart,.cookie,.star,.swirl,.ladybird]
        }
        return order[rank%order.count]
    }

    func draw(in c:CGContext,theme:Int) {
        c.saveGState()
        defer {c.restoreGState()}
        c.translateBy(x:x,y:y)
        c.scaleBy(x:radius/50,y:radius/50)
        c.rotate(by:rank%2 == 0 ? -0.20:0.24)
        let ink=0x251e2c, cream=0xfff3d0, gold=0xffc338, red=0xf04a42, pink=0xff7a94
        let aqua=0x45c9c3, blue=0x427bb2, violet=0x9671da
        c.setStrokeColor(UIColor(hex:ink).cgColor)
        c.setLineJoin(.round);c.setLineCap(.round)
        func paint(_ color:Int,_ width:CGFloat=4) {
            c.setFillColor(UIColor(hex:color).cgColor)
            c.setLineWidth(width)
            c.drawPath(using:width>0 ? .fillStroke:.fill)
        }
        func oval(_ x:CGFloat,_ y:CGFloat,_ rx:CGFloat,_ ry:CGFloat,_ color:Int,_ width:CGFloat=4) {
            c.addEllipse(in:CGRect(x:x-rx,y:y-ry,width:2*rx,height:2*ry))
            paint(color,width)
        }
        func line(_ x:CGFloat,_ y:CGFloat,_ u:CGFloat,_ v:CGFloat,_ width:CGFloat=3) {
            c.setLineWidth(width);c.move(to:CGPoint(x:x,y:y));c.addLine(to:CGPoint(x:u,y:v));c.strokePath()
        }
        func face(_ x:CGFloat,_ y:CGFloat,_ span:CGFloat) {
            for sign:CGFloat in [-1,1] {
                oval(x+sign*span,y,3.3,5.2,ink,0)
                oval(x+sign*span-0.7,y-2,1.2,1.3,0xffffff,0)
            }
            c.move(to:CGPoint(x:x-4,y:y+4))
            c.addQuadCurve(to:CGPoint(x:x+4,y:y+4),control:CGPoint(x:x,y:y+11))
            c.setLineWidth(2.5);c.strokePath()
        }
        func gloss(_ x:CGFloat,_ y:CGFloat) {
            c.saveGState()
            c.translateBy(x:x,y:y);c.rotate(by:-0.56)
            oval(0,0,7,2.9,0xffffff,0);oval(11,0,2,2,0xffffff,0)
            c.restoreGState()
        }
        let kind=motif(theme)
        switch kind {
        case .fish:
            oval(-6,-26,15,10,0xff8434)
            c.move(to:CGPoint(x:15,y:0))
            c.addQuadCurve(to:CGPoint(x:42,y:-19),control:CGPoint(x:35,y:-25))
            c.addQuadCurve(to:CGPoint(x:42,y:19),control:CGPoint(x:35,y:0))
            c.addQuadCurve(to:CGPoint(x:15,y:0),control:CGPoint(x:34,y:24))
            paint(0xff8731)
            oval(-9,0,35,31,gold)
            oval(-12,11,28,17,cream,0)
            oval(12,5,11,8,0xff8434,3)
            line(10,5,17,4,2)
            oval(-29,5,6,4,pink,0)
            face(-21,-3,10);gloss(-21,-19)
        case .star:
            for k in 0..<10 {
                let a=CGFloat(k) * .pi/5 - .pi/2
                let r:CGFloat=k%2==0 ? 47:24
                let point=CGPoint(x:cos(a)*r,y:sin(a)*r)
                if k==0 {c.move(to:point)} else {c.addLine(to:point)}
            }
            c.closePath();paint(rank>6 ? pink:gold,5)
            for j in 0..<5 {
                let a=CGFloat(j)*2 * .pi/5
                oval(sin(a)*30,-cos(a)*30,3,3,cream,0)
            }
            face(0,-2,11)
        case .crab:
            for s:CGFloat in [-1,1] {
                line(20*s,4,34*s,-10,6)
                line(18*s,9,35*s,19,5);line(15*s,13,24*s,28,5)
                oval(31*s,-16,12,14,red)
                line(31*s,-28,33*s,-18)
            }
            oval(0,6,28,19,0xff7150)
            oval(0,12,17,9,cream,0)
            for s:CGFloat in [-1,1] {
                oval(10*s,-10,8,9,cream,3);oval(10*s,-11,3,5,ink,0)
            }
            line(-3,3,4,3);gloss(-32,-19)
        case .shell:
            oval(0,30,19,9,0xf6867c)
            c.move(to:CGPoint(x:-12,y:31))
            c.addCurve(to:CGPoint(x:-30,y:-23),control1:CGPoint(x:-41,y:9),control2:CGPoint(x:-58,y:-23))
            c.addQuadCurve(to:CGPoint(x:-10,y:-34),control:CGPoint(x:-27,y:-41))
            c.addQuadCurve(to:CGPoint(x:10,y:-34),control:CGPoint(x:0,y:-46))
            c.addQuadCurve(to:CGPoint(x:30,y:-23),control:CGPoint(x:27,y:-41))
            c.addCurve(to:CGPoint(x:12,y:31),control1:CGPoint(x:58,y:-23),control2:CGPoint(x:41,y:9))
            c.closePath();paint(0xffa8ba)
            for k:CGFloat in [-28,-9,9,28] {line(k*0.23,22,k,k.magnitude>20 ? -17:-27,2.5)}
            oval(0,19,11,11,cream,3);gloss(-2,16)
        case .ring:
            oval(0,0,43,43,cream)
            for j in 0..<4 {
                let a=CGFloat(j) * .pi/2
                c.move(to:.zero)
                c.addArc(center:.zero,radius:41,startAngle:a-0.37,endAngle:a+0.37,clockwise:false)
                c.closePath();paint(red,0)
            }
            oval(0,0,19,19,blue);oval(0,4,15,12,aqua,0);gloss(-21,-25)
        case .jelly:
            for x:CGFloat in [-21,-7,7,21] {
                c.move(to:CGPoint(x:x,y:0))
                c.addCurve(to:CGPoint(x:x,y:36),control1:CGPoint(x:x+15,y:15),control2:CGPoint(x:x-14,y:22))
                c.setLineWidth(6);c.strokePath()
            }
            c.move(to:CGPoint(x:-39,y:3))
            c.addCurve(to:CGPoint(x:39,y:3),control1:CGPoint(x:-39,y:-54),control2:CGPoint(x:39,y:-54))
            for i in 0..<3 {
                let u=39-CGFloat(i)*26
                c.addQuadCurve(to:CGPoint(x:u-26,y:3),control:CGPoint(x:u-13,y:23))
            }
            c.closePath();paint(violet);face(0,-10,13);gloss(-14,-28)
        case .pearl,.bubbles:
            func bubble(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ color:Int){
                oval(x,y,r,r,color,3.5)
                oval(x-r*0.13,y-r*0.15,r*0.78,r*0.76,0xb9f5ef,0)
                gloss(x-r*0.32,y-r*0.42)
            }
            if kind == .pearl {bubble(0,0,40,violet)}
            else {bubble(-12,11,28,blue);bubble(17,-23,15,violet);bubble(26,12,9,aqua)}
        case .flower:
            let color=[pink,cream,0xff9366,violet][rank%4]
            for _ in 0..<6 {
                c.rotate(by:.pi/3)
                oval(0,-25,15,19,color,3.4)
            }
            oval(0,0,20,20,gold);face(0,-3,10)
        case .bee:
            oval(-12,-23,14,16,cream)
            oval(9,-24,13,16,0xb5ecff)
            oval(0,5,40,27,gold)
            for x:CGFloat in [5,21] {
                c.move(to:CGPoint(x:x,y:x>10 ? -16:-20))
                c.addQuadCurve(to:CGPoint(x:x,y:x>10 ? 25:30),control:CGPoint(x:x+10,y:5))
                c.setLineWidth(7);c.strokePath()
            }
            face(-17,1,10);gloss(-18,-12)
        case .ladybird:
            oval(0,-25,19,16,ink)
            oval(0,7,36,35,red)
            line(0,-26,0,41)
            for s:CGFloat in [-1,1] {
                oval(17*s,0,8,8,ink,0);oval(13*s,21,6,6,ink,0)
            }
            gloss(-17,-13)
        case .planet:
            oval(0,0,33,33,violet)
            oval(-4,-6,26,21,0xe797c5,0)
            c.move(to:CGPoint(x:-34,y:-7))
            c.addCurve(to:CGPoint(x:34,y:-7),control1:CGPoint(x:-62,y:15),control2:CGPoint(x:62,y:15))
            c.addCurve(to:CGPoint(x:-34,y:-7),control1:CGPoint(x:81,y:25),control2:CGPoint(x:-81,y:25))
            paint(gold,3);gloss(-13,-18)
        case .cookie,.swirl:
            oval(0,0,42,42,kind == .cookie ? 0xe59c54:pink)
            if kind == .cookie {
                for i in 0..<8 {
                    let a=CGFloat(i)*0.785
                    oval(29*sin(a),29*cos(a),5,4,0x67382c,1.5)
                }
                face(0,-2,11)
            } else {
                for i in 0...72 {
                    let t=CGFloat(i)/72
                    let p=CGPoint(x:34*t*cos(t*14),y:34*t*sin(t*14))
                    if i==0 {c.move(to:p)} else {c.addLine(to:p)}
                }
                c.setStrokeColor(UIColor(hex:cream).cgColor);c.setLineWidth(8);c.strokePath()
            }
        case .heart:
            c.move(to:CGPoint(x:0,y:41))
            for s:CGFloat in [-1,1] {
                if s>0 {c.move(to:CGPoint(x:0,y:41))}
                c.addCurve(to:CGPoint(x:0,y:-21),control1:CGPoint(x:s*78,y:-13),control2:CGPoint(x:s*28,y:-57))
            }
            paint(pink)
            face(0,-2,12);gloss(-21,-20)
        }
    }
}
