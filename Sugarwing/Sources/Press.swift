import UIKit

// All faces are rendered in the same coordinate system. The two sides
// of a cut share the very same vertices, even after scaling and zoom.
struct PrintFit {
    static let sheets: [[Int:[CGFloat]]] = {
        let url = Bundle.main.url(forResource:"print-fit",withExtension:"json",subdirectory:"Media")!
        return try! JSONDecoder().decode([[Int:[CGFloat]]].self,from:Data(contentsOf:url))
    }()

    static func rect(_ cut:Cut, sheet:Int) -> CGRect {
        let fit = sheets[sheet][cut.id] ?? [1,0,0]
        let side = cut.d * fit[0]
        return CGRect(x:cut.x+fit[1]-side/2, y:cut.y+fit[2]-side/2, width:side, height:side)
    }
}

final class Well:UIView {
    let id:Int
    let edge:UIBezierPath
    let printFace:UIImage
    let artRect:CGRect
    let rotation:CGFloat
    private let highlight=CAShapeLayer()
    init(_ cut:Cut, field:CGRect, sheet:Int,ink:UIColor){
        let wide = sheet >= Sheet.allCases.count
        id=cut.id
        let path=cut.path(in:field,wide:wide)
        let frame=path.bounds
        let local=path.copy() as! UIBezierPath
        local.apply(CGAffineTransform(translationX:-frame.minX,y:-frame.minY))
        edge=local
        let xScale=field.width/(wide ? 976:640)
        let yScale=field.height/(wide ? 640:804)
        // The flat print, relief and Metal mesh all use this single ink rectangle.
        let printBox = PrintFit.rect(cut,sheet:sheet)
        artRect=CGRect(x:(field.minX+printBox.minX*xScale-frame.minX)/frame.width,
                       y:(field.minY+printBox.minY*yScale-frame.minY)/frame.height,
                       width:printBox.width*xScale/frame.width,height:printBox.height*yScale/frame.height)
        rotation=cut.angle
        let format=UIGraphicsImageRendererFormat()
        format.scale=(470/max(frame.width,frame.height)).clamped(1.6,6)
        let drawing=Art.stickers[cut.id]
        printFace=UIGraphicsImageRenderer(size:frame.size,format:format).image { render in
            let c=render.cgContext
            local.addClip()
            c.translateBy(x:field.minX-frame.minX,y:field.minY-frame.minY)
            let sx=field.width/(wide ? 976:640),sy=field.height/(wide ? 640:804)
            c.scaleBy(x:sx,y:sy)
            // Print a frosted carrier continuous across neighbouring dies.
            // Large interlocking tabs read as liner, not extra white vinyl.
            let colors=ReleasePaper.liner
            let grad=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{UIColor(hex:$0).cgColor} as CFArray,locations:nil)!
            let end=CGPoint(x:(wide ? 976:640)*0.6,y:wide ? 640:804)
            c.drawLinearGradient(grad,start:.zero,end:end,options:[.drawsAfterEndLocation])
            ink.withAlphaComponent(0.135).setFill();c.fill(c.boundingBoxOfClipPath)
            UIColor(hex:0xf4fff9).withAlphaComponent(0.30).setFill();c.fill(c.boundingBoxOfClipPath)
            let x0=Int((frame.minX-field.minX)/sx/32)-1
            let y0=Int((frame.minY-field.minY)/sy/32)-1
            for y in y0...y0+Int(frame.height/sy/32)+3 {
                for x in x0...x0+Int(frame.width/sx/32)+3 {
                    let px=CGFloat(x*32+(y%2)*16),py=CGFloat(y*32)
                    let charm=(x*7+y*5)%6==0
                    let r:CGFloat=charm ? 4:1.6
                    let star=UIBezierPath()
                    for i in 0..<8 {
                        let a=CGFloat(i) * .pi/4, d=i%2==0 ? r:r*0.32
                        let q=CGPoint(x:px+d*cos(a),y:py+d*sin(a))
                        if i==0 {star.move(to:q)} else {star.addLine(to:q)}
                    }
                    star.close()
                    UIColor.white.withAlphaComponent(charm ? 0.32:0.21).setFill();star.fill()
                }
            }
            c.saveGState()
            c.translateBy(x:printBox.midX,y:printBox.midY);c.rotate(by:cut.angle)
            let art=printBox.offsetBy(dx:-printBox.midX,dy:-printBox.midY)
            let contact = printBox.width / 245
            c.setShadow(offset:CGSize(width:0.3*contact,height:contact),blur:1.4*contact,
                        color:UIColor(hex:0x423040).withAlphaComponent(0.32).cgColor)
            Relief.all[cut.id].weld.draw(in:art)
            c.setShadow(offset:.zero,blur:0,color:nil)
            drawing.draw(in:art)
            c.restoreGState()
            c.scaleBy(x:1/sx,y:1/sy)
            c.translateBy(x:frame.minX-field.minX,y:frame.minY-field.minY)
            if cut.id==35 {Self.pearlCharm(in:c,size:frame.size,wide:wide)}
            local.lineJoinStyle = .round
            UIColor(hex:0x544456).withAlphaComponent(0.13).setStroke()
            local.lineWidth=max(0.25,0.48*sx);local.stroke()
        }
        super.init(frame:frame)
        isUserInteractionEnabled=false
        highlight.path=edge.cgPath;highlight.fillColor=UIColor(hex:0xffe799).cgColor
        highlight.strokeColor=UIColor.white.cgColor;highlight.lineWidth=2
        highlight.opacity=0;layer.addSublayer(highlight)
    }
    required init?(coder:NSCoder){fatalError()}
    // The tucked-in corner of the pearl die has room for a little
    // companion in both layouts. It shares the same cut and hit target.
    private static func pearlCharm(in c:CGContext,size:CGSize,wide:Bool){
        c.saveGState()
        defer {c.restoreGState()}
        let radius=min(size.width,size.height)*0.078
        c.translateBy(x:size.width*(wide ? 0.164:0.214),y:size.height*(wide ? 0.824:0.882))
        c.scaleBy(x:radius,y:radius)
        c.rotate(by:-0.15)
        c.setStrokeColor(UIColor(hex:0x74364b).cgColor)
        c.setLineWidth(0.075);c.setLineCap(.round)
        func oval(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ color:Int){
            c.setFillColor(UIColor(hex:color).cgColor)
            c.addEllipse(in:CGRect(x:x-w/2,y:y-h/2,width:w,height:h))
            c.drawPath(using:.fillStroke)
        }
        for sign:CGFloat in [-1,1] {
            for j in 0...1 {
                c.move(to:CGPoint(x:0.26*sign,y:0.2))
                c.addLine(to:CGPoint(x:(0.48+CGFloat(j)*0.22)*sign,y:0.56-CGFloat(j)*0.16))
                c.strokePath()
            }
            oval(0.63*sign,-0.16,0.43,0.49,0xf5765b)
        }
        oval(0,0.08,1.12,0.77,0xff956f)
        for sign:CGFloat in [-1,1] {
            oval(0.23*sign,-0.2,0.26,0.3,0xfff7e5)
            oval(0.23*sign+0.035,-0.22,0.085,0.11,0x502a49)
        }
        oval(-0.07,0.29,0.49,0.49,0xffefd8)
        c.setFillColor(UIColor.white.cgColor)
        c.fillEllipse(in:CGRect(x:-0.21,y:0.12,width:0.17,height:0.17))
    }
    func hint(){
        let a=CABasicAnimation(keyPath:"opacity")
        a.fromValue=0.93;a.toValue=0
        a.duration=1.2;highlight.add(a,forKey:"show")
    }
}

final class WrapperTop:UIView {
    let name:String
    let theme:Int
    init(_ rect:CGRect,_ sheet:Sheet,title:String){
        name=title;theme=sheet.rawValue
        super.init(frame:rect);isOpaque=false
        backgroundColor = .clear
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        let w=bounds.width,h=bounds.height
        let palettes=[[0x4d7e81,0x77e3d7,0x258b91,0x166578,0x5fcec3,0x50838c],
                      [0x075088,0x5cdbfb,0x24789c,0x047789,0x77cdd7,0x176c93],
                      [0x221967,0x8159d5,0x2a2977,0x26206e,0xa462d5,0x201461],
                      [0xa91634,0xf26583,0x9c192d,0x941127,0xf36465,0xa61735],
                      [0x9b3a49,0xe79574,0xbe6450,0x9d406c,0xf09275,0x9f3036],
                      [0xc9600a,0xffcf46,0xff9c30,0xf59e1a,0xffdb5c,0xb95909],
                      [0x183785,0x4855cb,0x2677b2,0x4233a6,0x227ba3,0x22206f]]
        let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:palettes[max(0,theme-3)].map{UIColor(hex:$0).cgColor} as CFArray,locations:nil)!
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
        let foil=[0,0.18,0.02,0.19,0,0.018,0.18,0.025,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        let polish=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:foil as CFArray,locations:[0,0.12,0.16,0.18,0.26,0.73,0.78,0.82,1])!
        c.drawLinearGradient(polish,start:CGPoint(x:0,y:h),end:CGPoint(x:w,y:0),options:[])
        for i in 0...Int(w/2) {
            UIColor.white.withAlphaComponent(i%2==0 ? 0.84:0.56).setFill()
            c.fill(CGRect(x:2*i,y:0,width:2,height:5))
        }
        for dy in [6,h-3] {
            UIColor(hex:0xffda78).setFill();c.fill(CGRect(x:0,y:dy,width:w,height:1.5))
        }
        let mascot=Sheet(rawValue:theme)!.mascot
        let icon=Art.stickers[mascot]
        c.saveGState()
        c.translateBy(x:h*0.6,y:h*0.62);c.rotate(by:-0.16)
        icon.draw(in:CGRect(x:-h*0.52,y:-h*0.52,width:h*1.04,height:h*1.04))
        c.restoreGState()
        let font=UIFont(name:"Georgia-BoldItalic",size:min(h*0.50,max(12,(w-2.45*h)/max(5,CGFloat(name.count)*0.61)))) ?? lettering(24)
        let title=name as NSString
        let dim=title.size(withAttributes:[.font:font])
        let p=CGPoint(x:w*0.50-dim.width/2,y:(h-dim.height)*0.38)
        for (width,color,off) in [(23,0x672046,2),(16,0xffbe43,1),(10,0xfff6ce,0),(0,0xe02769,0)] {
            title.draw(at:p.offset(0,CGFloat(off)),withAttributes:[.font:font,.foregroundColor:UIColor(hex:color),.strokeWidth:-width])
        }
        let subtitle="S U G A R W I N G" as NSString
        let attributes:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:min(h*0.16,w/28),weight:.heavy),.kern:1,.foregroundColor:UIColor(hex:0xfff6d5)]
        let sz=subtitle.size(withAttributes:attributes)
        subtitle.draw(at:CGPoint(x:w*0.50-sz.width/2,y:h-5-sz.height),withAttributes:attributes)
    }
}
