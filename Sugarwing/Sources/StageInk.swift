import UIKit

// Two-colour screen prints. Use sheet coordinates, so the pattern meets
// exactly as the liner comes off, irrespective of placement order.
enum StageInk {
    static func printSheet(_ design:PackDesign,size:CGSize)->UIImage {
        let f=UIGraphicsImageRendererFormat()
        f.scale=min(3,1536/max(size.width,size.height));f.opaque=true
        return UIGraphicsImageRenderer(size:size,format:f).image { output in
            let c=output.cgContext
            let page=design.index
            let sky=[0xf4b7a6,0x8bc9af,0xc7aae2,0xf39b81,0x77cace,0x8498ca,0xf4acb0,0x739eac,0xffcd71,0x9388d4,0x76bfb8]
            let field=CGRect(origin:.zero,size:size)
            let paper=UIColor(hex:sky[page])
            paper.setFill();c.fill(field)
            let pitch=size.height/(page==9 ? 12:8)
            c.scaleBy(x:pitch,y:pitch)
            let w=size.width/pitch,h=size.height/pitch
            let milk=UIColor(hex:0xfff5d4)
            let dark=design.ground.withAlphaComponent(0.2)
            c.setLineCap(.round);c.setLineWidth(0.032)
            for row in -1...(Int(h)+1) {
                for col in -1...(Int(w)+1) {
                    c.saveGState()
                    let offset:CGFloat=(row%2 != 0 && page != 1 && page != 6) ? 0.5:0
                    c.translateBy(x:CGFloat(col)+offset,y:CGFloat(row))
                    dark.setStroke();milk.withAlphaComponent(0.45).setFill()
                    switch page {
                    case 4,10: // curling breakers and strings of foam
                        for i in 0..<3 {
                            let y=CGFloat(i)*0.15
                            c.move(to:CGPoint(x:0,y:y))
                            c.addCurve(to:CGPoint(x:1,y:y),control1:CGPoint(x:0.33,y:y-0.36),
                                       control2:CGPoint(x:0.67,y:y+0.36))
                            if i==1 {milk.withAlphaComponent(0.43).setStroke()} else {dark.setStroke()}
                            c.strokePath()
                        }
                        c.strokeEllipse(in:CGRect(x:0.21,y:0.44,width:0.16,height:0.16))
                        c.fillEllipse(in:CGRect(x:0.41,y:0.38,width:0.08,height:0.08))
                    case 1,6: // woven picnic checks
                        milk.withAlphaComponent(0.25).setFill()
                        c.fill(CGRect(x:0,y:0,width:1,height:0.44))
                        c.fill(CGRect(x:0,y:0,width:0.44,height:1))
                        c.stroke(CGRect(x:0.12,y:0.12,width:0.76,height:0.76))
                    case 5,7,9: // shooting stars
                        c.rotate(by:page==7 ? 0.5:0.16)
                        for k in 0..<8 {
                            let t=CGFloat(k) * .pi/4
                            let r:CGFloat=k%2==0 ? 0.21:0.062
                            let p=CGPoint(x:cos(t)*r,y:sin(t)*r)
                            if k==0 {c.move(to:p)} else {c.addLine(to:p)}
                        }
                        c.closePath();c.drawPath(using:.fillStroke)
                        c.fillEllipse(in:CGRect(x:0.3,y:0.3,width:0.08,height:0.08))
                        c.move(to:CGPoint(x:0.29,y:-0.08));c.addLine(to:CGPoint(x:0.63,y:-0.19));c.strokePath()
                    case 8:
                        for k in 0..<6 {
                            let t=CGFloat(k) * .pi/3
                            let p=CGPoint(x:0.49*cos(t),y:0.55*sin(t))
                            if k==0 {c.move(to:p)} else {c.addLine(to:p)}
                        }
                        c.closePath();c.strokePath()
                        c.fillEllipse(in:CGRect(x:-0.17,y:-0.24,width:0.12,height:0.1))
                    default: // blossom sprigs
                        c.rotate(by:CGFloat(col+row)*0.7)
                        for _ in 0..<(page==2 ? 6:5) {
                            c.rotate(by:2 * .pi/(page==2 ? 6:5))
                            c.fillEllipse(in:CGRect(x:-0.095,y:0.08,width:0.19,height:0.24))
                        }
                        c.strokeEllipse(in:CGRect(x:-0.07,y:-0.07,width:0.14,height:0.14))
                        c.strokeEllipse(in:CGRect(x:0.35,y:0.21,width:0.21,height:0.085))
                    }
                    c.restoreGState()
                }
            }
            c.scaleBy(x:1/pitch,y:1/pitch)
            UIColor(patternImage:Pulp.fibres).setFill();c.fill(field)
        }
    }
}
