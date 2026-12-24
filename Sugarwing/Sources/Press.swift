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
        let box:[CGFloat]
        let uv:Data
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
    let die:UIBezierPath
    let contacts:Set<Int>
    let printKey:Int
    // True on the Honey Hollow layouts (portrait and wide): the
    // sheet whose dies wear an opaque white sticker backing.
    let stickerBacked:Bool
    // Per-slot ink scale for the Honey Hollow chunkiness pass,
    // keyed by slot id and applied only on Honey layouts (where
    // stickerBacked holds; the same slot numbers on other sheets
    // are different pieces). The factors live in code on purpose:
    // the data routes (atlas, print-fit) would move the dies.
    static let inkScale:[Int:CGFloat] = [68:1.04, 70:1.08, 75:1.08,
        78:1.05, 80:1.07, 81:1.06, 89:1.05, 90:1.06, 91:1.02]

    // The same clear, tightly cut film travels from tray to sheet. Its
    // shared edges stop at the neighbouring print, even inside concavities.
    lazy var face:UIImage = {
        let format=UIGraphicsImageRendererFormat()
        format.scale=printFace.scale
        return UIGraphicsImageRenderer(size:bounds.size,format:format).image { render in
            self.die.addClip()
            // Sheet sample: on the Honey Hollow sheet the die is
            // backed with opaque sticker white, so a placed piece
            // reads as a physical sticker with a clean white border
            // on the paper. Other sheets keep the translucent
            // cream face they shipped with.
            UIColor(hex:0xfffcf2).withAlphaComponent(stickerBacked ? 1:0.35).setFill()
            render.fill(self.bounds)
            UIImage(cgImage:self.film.rim).draw(in:self.film.frame(in:self.bounds))
            self.printFace.draw(in:self.bounds)
        }
    }()

    // The seat's memory of its piece: the print face washed toward
    // the sheet's liner cream, baked once per well. ReleasePaper
    // draws it into an empty Honey Hollow seat at a per-slot alpha,
    // so the hole shows the picture its missing sticker carries.
    // Never Well.face: its opaque backing would bury the wash.
    lazy var ghostImage:UIImage = { Self.makeGhost(printFace) }()

    // The ghost bake, per pixel on straight (unpremultiplied)
    // colour: keep 55% of the colour against its own luminance,
    // then lighten 22% toward the liner cream (248,240,218). Alpha
    // is left untouched; ReleasePaper applies it at draw time. The
    // bitmap is premultiplied, so each channel is unpremultiplied
    // before the wash and repremultiplied after, which keeps the
    // soft ink edges from darkening. The context is flipped while
    // the pixels are copied so the bake keeps the print face's own
    // orientation.
    private static func makeGhost(_ image:UIImage)->UIImage {
        guard let cg=image.cgImage else{return image}
        let w=cg.width,h=cg.height
        let space=CGColorSpaceCreateDeviceRGB()
        guard let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:space,
                                bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else{return image}
        ctx.translateBy(x:0,y:CGFloat(h));ctx.scaleBy(x:1,y:-1)
        ctx.draw(cg,in:CGRect(x:0,y:0,width:w,height:h))
        let px=ctx.data!.assumingMemoryBound(to:UInt8.self)
        for i in 0..<(w*h) {
            let j=i*4
            let a=CGFloat(px[j+3])
            guard a>0 else{continue}
            let r=CGFloat(px[j])*255/a,g=CGFloat(px[j+1])*255/a,b=CGFloat(px[j+2])*255/a
            let lum=0.299*r+0.587*g+0.114*b
            let nr=(r*0.55+lum*0.45)*0.78+248*0.22
            let ng=(g*0.55+lum*0.45)*0.78+240*0.22
            let nb=(b*0.55+lum*0.45)*0.78+218*0.22
            px[j]=UInt8(min(255,max(0,nr*a/255)))
            px[j+1]=UInt8(min(255,max(0,ng*a/255)))
            px[j+2]=UInt8(min(255,max(0,nb*a/255)))
        }
        guard let out=ctx.makeImage() else{return image}
        return UIImage(cgImage:out,scale:image.scale,orientation:.up)
    }

    // The alpha-weighted centre of an image's ink, in the image's
    // own point space, measured on a small bitmap (the Relief and
    // Film alpha-walk precedent). Falls back to the image centre
    // when the ink carries no weight.
    private static func inkCentroid(_ image:UIImage)->CGPoint {
        let fallback=CGPoint(x:image.size.width/2,y:image.size.height/2)
        guard let cg=image.cgImage else{return fallback}
        let n=88
        let space=CGColorSpaceCreateDeviceRGB()
        guard let ctx=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:space,
                                bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else{return fallback}
        ctx.translateBy(x:0,y:CGFloat(n));ctx.scaleBy(x:1,y:-1)
        ctx.draw(cg,in:CGRect(x:0,y:0,width:n,height:n))
        let px=ctx.data!.assumingMemoryBound(to:UInt8.self)
        var sx:CGFloat=0,sy:CGFloat=0,sw:CGFloat=0
        for y in 0..<n {
            for x in 0..<n {
                let a=CGFloat(px[(y*n+x)*4+3])
                guard a>0 else{continue}
                sx+=a*CGFloat(x);sy+=a*CGFloat(y);sw+=a
            }
        }
        guard sw>0 else{return fallback}
        return CGPoint(x:(sx/sw+0.5)/CGFloat(n)*image.size.width,
                       y:(sy/sw+0.5)/CGFloat(n)*image.size.height)
    }

    let artRect:CGRect
    let rotation:CGFloat
    private let highlight=CAShapeLayer()
    init(_ cut:Cut, field:CGRect, sheet:Int,ink:UIColor){
        let wide = PrintFit.wide(sheet)
        id=cut.id
        stickerBacked = sheet % Sheet.allCases.count == Sheet.honey.rawValue
        let cell=PrintFit.lines[sheet][cut.id]!
        artID=cell.art
        contacts=cell.links
        printKey=Mould.key(cell.art,wide:wide)
        let line=UIBezierPath()
        line.usesEvenOddFillRule=true
        for ring in cell.die {
            line.append(DieBook.path(ring,in:field,wide:wide,stage:true))
        }
        let frame=line.bounds
        line.apply(CGAffineTransform(translationX:-frame.minX,y:-frame.minY))
        die=line
        let sx=field.width/(wide ? 976:640),sy=field.height/640
        let side=cell.box[2]
        let printBox=CGRect(x:field.minX+(cell.box[0]-side/2)*sx-frame.minX,
                            y:field.minY+(cell.box[1]-side/2)*sy-frame.minY,
                            width:side*sx,height:side*sy)
        artRect=printBox.applying(CGAffineTransform(scaleX:1/frame.width,y:1/frame.height))
        rotation=0
        let format=UIGraphicsImageRendererFormat()
        format.scale=(470/max(frame.width,frame.height)).clamped(1.6,6)
        let drawing=Mould.images[printKey]
        let base=UIGraphicsImageRenderer(size:frame.size,format:format).image { _ in
            line.addClip()
            drawing.draw(in:printBox)
        }
        // Chunkiness: on Honey layouts the nine tabled pieces wear
        // their ink a few percent larger, scaled about the ink's own
        // centroid and clipped by the same die, so the art fills its
        // seat the way the judged sample board does. Face, film and
        // ghost all derive from printFace, so tray, placed and seat
        // prints agree; Relief keeps the unscaled silhouette, an
        // accepted residual in the tilt lighting only.
        if stickerBacked,let factor=Self.inkScale[id] {
            let centre=Self.inkCentroid(base)
            let grown=CGRect(x:centre.x-centre.x*factor,y:centre.y-centre.y*factor,
                             width:frame.width*factor,height:frame.height*factor)
            printFace=UIGraphicsImageRenderer(size:frame.size,format:format).image { _ in
                line.addClip()
                base.draw(in:grown)
            }
        } else {
            printFace=base
        }
        super.init(frame:frame)
        isUserInteractionEnabled=false
        highlight.path=die.cgPath;highlight.fillRule = .evenOdd;highlight.fillColor=UIColor(hex:0xffe799).cgColor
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
