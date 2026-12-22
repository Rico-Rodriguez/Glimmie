import UIKit

// All faces are rendered in the same coordinate system. The two sides
// of a cut share the very same vertices, even after scaling and zoom.
final class Well:UIView {
    let id:Int
    let edge:UIBezierPath
    let printFace:UIImage
    private let highlight=CAShapeLayer()
    init(_ cut:Cut, field:CGRect, wide:Bool,ink:UIColor){
        id=cut.id
        let path=cut.path(in:field,wide:wide)
        let frame=path.bounds
        let local=path.copy() as! UIBezierPath
        local.apply(CGAffineTransform(translationX:-frame.minX,y:-frame.minY))
        edge=local
        let format=UIGraphicsImageRendererFormat()
        format.scale=(470/max(frame.width,frame.height)).clamped(1.6,6)
        let drawing=Art.stickers[cut.id]
        printFace=UIGraphicsImageRenderer(size:frame.size,format:format).image { render in
            let c=render.cgContext
            local.addClip()
            c.translateBy(x:field.minX-frame.minX,y:field.minY-frame.minY)
            let sx=field.width/(wide ? 976:640),sy=field.height/(wide ? 640:804)
            c.scaleBy(x:sx,y:sy)
            let colors=[0xeaf2f2,0xc8d8da,0xf4e9da,0xd3d8e4,0xece4cd,0xc9d6d7,0xd6d9e2]
            let grad=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{UIColor(hex:$0).cgColor} as CFArray,locations:nil)!
            c.drawLinearGradient(grad,start:.zero,end:CGPoint(x:wide ? 976:640,y:wide ? 640:804),options:[])
            let x0=Int((frame.minX-field.minX)/sx/32)-1
            let y0=Int((frame.minY-field.minY)/sy/32)-1
            for y in y0...y0+Int(frame.height/sy/32)+3 {
                for x in x0...x0+Int(frame.width/sx/32)+3 {
                    let px=CGFloat(x*32+(y%2)*16),py=CGFloat(y*32)
                    let charm=(x*7+y*5)%6==0
                    let r:CGFloat=charm ? 7:2
                    let star=UIBezierPath()
                    for i in 0..<8 {
                        let a=CGFloat(i) * .pi/4, d=i%2==0 ? r:r*0.32
                        let q=CGPoint(x:px+d*cos(a),y:py+d*sin(a))
                        if i==0 {star.move(to:q)} else {star.addLine(to:q)}
                    }
                    star.close()
                    UIColor.white.withAlphaComponent(charm ? 0.76:0.37).setFill();star.fill()
                    if charm {UIColor(hex:0xd09c49).setStroke();star.lineWidth=1;star.stroke()}
                }
            }
            c.saveGState()
            c.translateBy(x:cut.x,y:cut.y);c.rotate(by:cut.angle)
            c.setShadow(offset:CGSize(width:1,height:3),blur:3,color:UIColor(hex:0x40234b).withAlphaComponent(0.66).cgColor)
            drawing.draw(in:CGRect(x:-cut.d/2,y:-cut.d/2,width:cut.d,height:cut.d))
            c.restoreGState()
            c.scaleBy(x:1/sx,y:1/sy)
            c.translateBy(x:frame.minX-field.minX,y:frame.minY-field.minY)
            local.lineJoinStyle = .round
            UIColor.white.withAlphaComponent(0.87).setStroke()
            local.lineWidth=max(2.1,5*sx);local.stroke()
            UIColor(hex:0x5c555e).withAlphaComponent(0.91).setStroke()
            local.lineWidth=max(0.91,2.25*sx);local.stroke()
        }
        super.init(frame:frame)
        isUserInteractionEnabled=false
        highlight.path=edge.cgPath;highlight.fillColor=UIColor(hex:0xffe799).cgColor
        highlight.strokeColor=UIColor.white.cgColor;highlight.lineWidth=2
        highlight.opacity=0;layer.addSublayer(highlight)
    }
    required init?(coder:NSCoder){fatalError()}
    func hint(){
        let a=CABasicAnimation(keyPath:"opacity")
        a.fromValue=0.93;a.toValue=0
        a.duration=1.2;highlight.add(a,forKey:"show")
    }
}

final class WrapperTop:UIView {
    let name:String
    init(_ rect:CGRect,_ sheet:Sheet){
        name=sheet.name
        super.init(frame:rect);isOpaque=false
        backgroundColor = .clear
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        let w=bounds.width,h=bounds.height
        let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[0x4d7e81,0x77e3d7,0x258b91,0x166578,0x5fcec3,0x50838c].map{UIColor(hex:$0).cgColor} as CFArray,locations:nil)!
        c.drawLinearGradient(g,start:.zero,end:CGPoint(x:w,y:h*0.3),options:[])
        for i in -1...Int(w/17)+2 {
            for j in 0...2 {
                let a=CGFloat(i*17)+CGFloat(j*7),b=CGFloat(j)*h/3
                let p=UIBezierPath()
                p.move(to:CGPoint(x:a,y:b));p.addLine(to:CGPoint(x:a+10,y:b+h/6))
                p.addLine(to:CGPoint(x:a,y:b+h/3));p.addLine(to:CGPoint(x:a-10,y:b+h/6));p.close()
                UIColor.white.withAlphaComponent(i%3==0 ? 0.14:0.06).setFill();p.fill()
            }
        }
        for i in 0...Int(w/2) {
            UIColor.white.withAlphaComponent(i%2==0 ? 0.84:0.56).setFill()
            c.fill(CGRect(x:2*i,y:0,width:2,height:5))
        }
        for dy in [6,h-3] {
            UIColor(hex:0xffda78).setFill();c.fill(CGRect(x:0,y:dy,width:w,height:1.5))
        }
        let font=UIFont(name:"Georgia-BoldItalic",size:min(h*0.5,w*0.089)) ?? lettering(24)
        let title="Sugarwing" as NSString
        let dim=title.size(withAttributes:[.font:font])
        let p=CGPoint(x:w*0.45-dim.width/2,y:(h-dim.height)*0.38)
        for (width,color,off) in [(23,0x672046,2),(16,0xffbe43,1),(10,0xfff6ce,0),(0,0xe02769,0)] {
            title.draw(at:p.offset(0,CGFloat(off)),withAttributes:[.font:font,.foregroundColor:UIColor(hex:color),.strokeWidth:-width])
        }
        let subtitle=name.uppercased() as NSString
        let attributes:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:min(h*0.15,w*0.024),weight:.heavy),.kern:1,.foregroundColor:UIColor(hex:0xfff6d5)]
        let sz=subtitle.size(withAttributes:attributes)
        subtitle.draw(at:CGPoint(x:w*0.45-sz.width/2,y:h-5-sz.height),withAttributes:attributes)
    }
}
