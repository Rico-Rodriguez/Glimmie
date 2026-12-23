import UIKit

// All faces are rendered in the same coordinate system. The two sides
// of a cut share the very same vertices, even after scaling and zoom.
struct PrintFit {
    static let sheets: [[Int:[CGFloat]]] = {
        let url = Bundle.main.url(forResource:"print-fit",withExtension:"json",subdirectory:"Media")!
        return try! JSONDecoder().decode([[Int:[CGFloat]]].self,from:Data(contentsOf:url))
    }()

    struct PaperCell:Decodable {
        let art:Int
        let line:[CGFloat]
        let die:[[CGFloat]]
        let links:Set<Int>
    }
    static let lines: [[Int:PaperCell]] = {
        let url=Bundle.main.url(forResource:"paper-lines",withExtension:"json",subdirectory:"Media")!
        return try! JSONDecoder().decode([[Int:PaperCell]].self,from:Data(contentsOf:url))
    }()

    // The bonus spread shares Pearl's save and deal vocabulary only.
    static func layout(page:Int,wide:Bool)->Int {
        if page==Scrapbook.shellPage {return 2*Sheet.allCases.count+(wide ? 1:0)}
        return page+(wide ? Sheet.allCases.count:0)
    }
    static func wide(_ layout:Int)->Bool {
        let n=Sheet.allCases.count
        return (n..<(2*n)).contains(layout) || layout==2*n+1
    }
    static func art(_ slot:Int,page:Int)->Int {
        lines[layout(page:page,wide:false)][slot]!.art
    }
    static func rect(_ cut:Cut, sheet:Int) -> CGRect {
        let fit = sheets[sheet][cut.id]!
        let side = cut.d * fit[0]
        // Portrait art lives in a square. Only the old slot anchor is
        // projected from the 804-unit save grid. The drawing stays round.
        let y = wide(sheet) ? cut.y:cut.y*640/804
        return CGRect(x:cut.x+fit[1]-side/2, y:y+fit[2]-side/2, width:side, height:side)
    }
}

final class Well:UIView {
    let id:Int
    let artID:Int
    let printFace:UIImage
    lazy var film=Film(ink:printFace.cgImage!)
    private let seatedRim=CAShapeLayer()
    let die=UIBezierPath()
    // The invisible registration cell owns placement and shared joints.
    // Only the alpha-derived die is ever printed on a sticker.
    let contacts:Set<Int>
    let seam:UIBezierPath
    lazy var looseFace:UIImage = {
        let format=UIGraphicsImageRendererFormat()
        format.scale=printFace.scale
        return UIGraphicsImageRenderer(size:bounds.size,format:format).image { render in
            UIColor(hex:0xfffcf2).withAlphaComponent(0.74).setFill()
            self.die.fill()
            UIImage(cgImage:self.film.rim).draw(in:self.film.frame(in:self.bounds))
            self.printFace.draw(in:self.bounds)
        }
    }()
    func seatRim(in sheet:UIView) {
        // Keep every weld below every illustration so adjacent clear
        // rims never wash over a neighbour, regardless of placement order.
        seatedRim.frame=frame
        seatedRim.path=die.cgPath
        seatedRim.fillRule = .evenOdd
        seatedRim.fillColor=UIColor(hex:0xfffcf3).withAlphaComponent(0.50).cgColor
        seatedRim.contents=film.rim
        seatedRim.contentsGravity = .resize
        seatedRim.contentsRect=CGRect(x:film.inset/(1+2*film.inset),y:film.inset*frame.width/(frame.height+2*film.inset*frame.width),
                                      width:1/(1+2*film.inset),height:frame.height/(frame.height+2*film.inset*frame.width))
        sheet.layer.insertSublayer(seatedRim,at:0)
    }
    func liftRim(){seatedRim.removeFromSuperlayer()}

    let artRect:CGRect
    let rotation:CGFloat
    private let highlight=CAShapeLayer()
    init(_ cut:Cut, field:CGRect, sheet:Int,ink:UIColor){
        let wide = PrintFit.wide(sheet)
        id=cut.id
        let cell=PrintFit.lines[sheet][cut.id]!
        artID=cell.art
        contacts=cell.links
        let line=DieBook.path(cell.line,in:field,wide:wide,stage:true)
        let frame=line.bounds
        line.apply(CGAffineTransform(translationX:-frame.minX,y:-frame.minY))
        seam=line
        let xScale=field.width/(wide ? 976:640)
        let yScale=field.height/640
        let printBox=PrintFit.rect(cut,sheet:sheet)
        artRect=CGRect(x:(field.minX+printBox.minX*xScale-frame.minX)/frame.width,
                       y:(field.minY+printBox.minY*yScale-frame.minY)/frame.height,
                       width:printBox.width*xScale/frame.width,height:printBox.height*yScale/frame.height)
        let angle=PrintFit.sheets[sheet][cut.id]![3]
        rotation=angle
        let format=UIGraphicsImageRendererFormat()
        format.scale=(470/max(frame.width,frame.height)).clamped(1.6,6)
        let drawing=Art.stickers[cell.art]
        printFace=UIGraphicsImageRenderer(size:frame.size,format:format).image { render in
            let c=render.cgContext
            c.translateBy(x:field.minX-frame.minX,y:field.minY-frame.minY)
            c.scaleBy(x:xScale,y:yScale)
            c.saveGState()
            c.translateBy(x:printBox.midX,y:printBox.midY);c.rotate(by:angle)
            let art=printBox.offsetBy(dx:-printBox.midX,dy:-printBox.midY)
            drawing.draw(in:art)
            c.restoreGState()
        }
        super.init(frame:frame)
        die.usesEvenOddFillRule=true
        for ring in cell.die {
            for j in stride(from:0,to:ring.count,by:2) {
                let local=CGPoint(x:ring[j]*printBox.width,y:ring[j+1]*printBox.height)
                    .applying(CGAffineTransform(rotationAngle:angle))
                let pt=CGPoint(x:(printBox.midX+local.x)*xScale+field.minX-frame.minX,
                               y:(printBox.midY+local.y)*yScale+field.minY-frame.minY)
                if j==0 {die.move(to:pt)} else {die.addLine(to:pt)}
            }
            die.close()
        }
        isUserInteractionEnabled=false
        highlight.path=seam.cgPath;highlight.fillColor=UIColor(hex:0xffe799).cgColor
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
    let design:PackDesign
    init(_ rect:CGRect,page:Int){
        design=PackDesign(page)
        super.init(frame:rect);isOpaque=false
        backgroundColor = .clear
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        let w=bounds.width,h=bounds.height
        let colors=[design.ground,design.accent,design.ground,design.ground,design.accent,design.ground]
        let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{$0.cgColor} as CFArray,locations:nil)!
        c.drawLinearGradient(g,start:.zero,end:CGPoint(x:w,y:h*0.3),options:[])
        // Scalloped crimp printed in two spot colours.
        let count=max(6,Int((w/(h*0.46)).rounded()))
        let pitch=w/CGFloat(count)
        for (color,offset) in [(design.ground,0.058),(design.spot,0.0)] {
            color.setFill()
            let base=h*(0.132+CGFloat(offset))
            c.fill(CGRect(x:0,y:0,width:w,height:base))
            for i in 0..<count {
                c.fillEllipse(in:CGRect(x:CGFloat(i)*pitch,y:base-pitch*0.47,
                                        width:pitch,height:pitch*0.88))
            }
        }
        let foil=[0,0.18,0.02,0.19,0,0.018,0.18,0.025,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        let polish=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:foil as CFArray,locations:[0,0.12,0.16,0.18,0.26,0.73,0.78,0.82,1])!
        c.drawLinearGradient(polish,start:CGPoint(x:0,y:h),end:CGPoint(x:w,y:0),options:[])
        for i in 0...Int(w/2) {
            UIColor.white.withAlphaComponent(i%2==0 ? 0.84:0.56).setFill()
            c.fill(CGRect(x:2*i,y:0,width:2,height:5))
        }
        let icon=Art.stickers[design.art]
        c.saveGState()
        c.translateBy(x:h*0.60,y:h*0.55);c.rotate(by:-0.16)
        icon.draw(in:CGRect(x:-h*0.47,y:-h*0.47,width:h*0.94,height:h*0.94))
        c.restoreGState()
        let title=design.title.uppercased() as NSString
        let base=UIFont.systemFont(ofSize:h*0.49,weight:.black)
        let rounded=base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
        let sample=title.size(withAttributes:[.font:UIFont(descriptor:rounded,size:base.pointSize)])
        let font=UIFont(descriptor:rounded,size:base.pointSize*min(1,(w-2.58*h)/sample.width))
        let dim=title.size(withAttributes:[.font:font])
        let p=CGPoint(x:(w-dim.width)/2,y:h*0.48-dim.height/2)
        for (width,color,off) in [(25,0xfff5df,1),(19,0x472539,1),(9,0xa53824,0),(0,0xffb33d,0)] {
            title.draw(at:p.offset(0,CGFloat(off)),withAttributes:[.font:font,.foregroundColor:UIColor(hex:color),.strokeWidth:-width])
        }
        let subtitle="S U G A R W I N G" as NSString
        let attributes:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:min(h*0.16,w/28),weight:.heavy),.kern:1,.foregroundColor:UIColor(hex:0xfff6d5)]
        let sz=subtitle.size(withAttributes:attributes)
        subtitle.draw(at:CGPoint(x:w*0.50-sz.width/2,y:h-5-sz.height),withAttributes:attributes)
    }
}
