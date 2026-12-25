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

    // The A2 sheet outlines (offset-die pass): one organic inner
    // contour per Honey layout, keyed by layout index. points is
    // the flat contour in sheet units, splits the point indices
    // where the top, right and bottom runs end (the left run
    // wraps to the start), size the sheet's unit dimensions.
    struct SheetOutline:Decodable {
        let points:[CGFloat]
        let splits:[Int]
        let size:[CGFloat]
        var wide:Bool { size[0] > 900 }
        func path(in rect:CGRect)->UIBezierPath {
            DieBook.path(points,in:rect,wide:wide,stage:true)
        }
        // The contour's vertices in a field rect, in run order.
        func vertices(in rect:CGRect)->[CGPoint] {
            let sx=rect.width/size[0],sy=rect.height/size[1]
            return stride(from:0,to:points.count,by:2).map {
                CGPoint(x:rect.minX+points[$0]*sx,y:rect.minY+points[$0+1]*sy)
            }
        }
    }
    static let outlines: [Int:SheetOutline] = {
        let url=Bundle.main.url(forResource:"sheet-outlines",withExtension:"json",subdirectory:"Media")!
        let raw=try! JSONDecoder().decode([String:SheetOutline].self,from:Data(contentsOf:url))
        return Dictionary(uniqueKeysWithValues:raw.map{(Int($0.key)!,$0.value)})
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
    // The piece's origin within the sheet, in sheet units, and
    // the points-per-sheet-unit of its field (1.25 spec R1): the
    // face pattern is phased by these, so one pattern defined in
    // sheet coordinates lands continuous across every cut.
    let sheetOffset:CGPoint
    let unitPt:CGFloat
    lazy var film=Film(ink:printFace.cgImage!,resolution:stickerBacked ? 768:256)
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
    // Offset-die pass: the table was re-proven against the new
    // offset dies. Every entry has to pass the pipeline
    // clearance test with the growth applied, on BOTH Honey
    // layouts; the offset margins (medians inside A1's 5 to 11
    // percent of the art's short side, split seams down near
    // zero) leave no piece any growth clearance on the
    // portrait layout, so the table is empty and the whole
    // cast wears its ink at natural size inside its die.
    static let inkScale:[Int:CGFloat] = [:]

    // The same clear, tightly cut film travels from tray to sheet. Its
    // shared edges stop at the neighbouring print, even inside concavities.
    lazy var face:UIImage = {
        let format=UIGraphicsImageRendererFormat()
        format.scale=printFace.scale
        return UIGraphicsImageRenderer(size:bounds.size,format:format).image { render in
            self.die.addClip()
            if self.stickerBacked {
                // 1.25 spec R1/R3: the sticker's paper is the flat
                // paper token, grained, then the sheet pattern
                // printed on the paper margin. The pattern is
                // defined once in sheet coordinates and rendered
                // per piece, phased by sheetOffset and clipped to
                // this die, so a motif crossing a cut continues
                // across the seam and the backing never carries
                // one. No baked gloss streak: the dome is lit by
                // the shader (R6), not printed.
                UIColor(hex:0xfff3d6).setFill()
                render.fill(self.bounds)
                let fstep=Pulp.fibres.size.width
                for y in stride(from:0,to:self.bounds.height,by:fstep) {
                    for x in stride(from:0,to:self.bounds.width,by:fstep) {
                        Pulp.fibres.draw(at:CGPoint(x:x,y:y))
                    }
                }
                let step=74*self.unitPt
                let startX = -(self.sheetOffset.x.truncatingRemainder(dividingBy:74))*self.unitPt
                let startY = -(self.sheetOffset.y.truncatingRemainder(dividingBy:74))*self.unitPt
                var ty=startY
                while ty<self.bounds.height {
                    var tx=startX
                    while tx<self.bounds.width {
                        Pulp.motifTile.draw(in:CGRect(x:tx,y:ty,width:step,height:step))
                        tx+=step
                    }
                    ty+=step
                }
                UIImage(cgImage:self.film.rim).draw(in:self.film.frame(in:self.bounds))
                self.printFace.draw(in:self.bounds)
            } else {
                // Other sheets keep the translucent cream face
                // they shipped with.
                UIColor(hex:0xfffcf2).withAlphaComponent(0.35).setFill()
                render.fill(self.bounds)
                UIImage(cgImage:self.film.rim).draw(in:self.film.frame(in:self.bounds))
                self.printFace.draw(in:self.bounds)
            }
        }
    }()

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
        sheetOffset=CGPoint(x:(frame.minX-field.minX)/sx,y:(frame.minY-field.minY)/sy)
        unitPt=sx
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
        // Chunkiness: on Honey layouts the fifteen tabled pieces wear
        // their ink a few percent larger, scaled about the ink's own
        // centroid and clipped by the same die, so the art fills its
        // seat the way the judged sample board does. Face and film
        // both derive from printFace, so tray and placed prints
        // agree; Relief keeps the unscaled silhouette, an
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
    // The Honey mascot lives in a subview, not in draw(_:): a
    // view's backing store is exactly its bounds, so ink drawn
    // above y=0 has nowhere to land, while a subview of a
    // non-clipping header renders over the desk freely (1.23
    // spec §2, route B). Game adds the count label after the
    // header exists, so it stays on top of the mascot.
    private var mascotView:UIImageView?
    init(_ rect:CGRect,page:Int){
        design=PackDesign(page)
        super.init(frame:rect);isOpaque=false
        backgroundColor = .clear
        if design.page == Sheet.honey.rawValue {
            let view=UIImageView(image:bakedMascot())
            view.isUserInteractionEnabled=false
            mascotView=view
            addSubview(view)
            layoutMascot()
        }
    }
    override func layoutSubviews(){
        super.layoutSubviews()
        layoutMascot()
    }
    // Ink height 1.02 of the band, bottom anchored at 0.98 of
    // the band, so about 0.04 of band height pokes above the
    // top edge onto the desk and crosses the scallop row, the
    // way the reference mascot crowds its band edge to edge.
    // Measured on piece 68's art (spun aspect 0.95): at the
    // narrowest supported widths the mascot's right edge stays
    // well clear of the shrunk title's first glyph, so the
    // spec's 0.96 title-protection cap does not fire.
    private func layoutMascot(){
        guard let view=mascotView,let image=view.image else{return}
        let w=bounds.width,h=bounds.height
        let mh=h*1.02,mw=mh*image.size.width/image.size.height
        view.frame=CGRect(x:w*0.023,y:-h*0.04,width:mw,height:mh)
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        let w=bounds.width,h=bounds.height
        // The Honey band is rebuilt to the judged header (single
        // scallop row, baked mascot, centred-stroke title, plum
        // subhead, faint depth). Every other sheet keeps the band
        // it shipped with, byte for byte.
        let honey = design.page == Sheet.honey.rawValue
        let colors=[design.ground,design.accent,design.ground,design.ground,design.accent,design.ground]
        let g=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{$0.cgColor} as CFArray,locations:nil)!
        c.drawLinearGradient(g,start:.zero,end:CGPoint(x:w,y:h*0.3),options:[])
        if honey {
            // Depth first, under everything else the band wears: a
            // faint honeycomb cluster in the top-right corner only,
            // and a soft shade along the bottom edge, ramping up
            // quadratically toward deep orange.
            let r=h*0.087
            c.setStrokeColor(UIColor.white.withAlphaComponent(0.063).cgColor)
            c.setLineWidth(h*0.016)
            for row in 0..<2 {
                for col in 0..<5 {
                    let cx=w*0.865+CGFloat(col)*w*0.026+(row%2==1 ? w*0.013:0)
                    let cy=h*0.173+CGFloat(row)*h*0.197
                    let hex=UIBezierPath()
                    for k in 0..<6 {
                        let a=CGFloat.pi/6+CGFloat(k)*CGFloat.pi/3
                        let p=CGPoint(x:cx+r*cos(a),y:cy+r*sin(a))
                        if k==0 {hex.move(to:p)} else {hex.addLine(to:p)}
                    }
                    hex.close()
                    c.addPath(hex.cgPath);c.strokePath()
                }
            }
            let zone=h*0.094
            for i in 0..<12 {
                let t=CGFloat(i)/11
                UIColor(hex:0xc45e12).withAlphaComponent(0.27*t*t).setFill()
                c.fill(CGRect(x:0,y:h-zone+zone*CGFloat(i)/12,width:w,height:zone/12+1))
            }
        }
        if honey {
            // One clean cream scallop row of 16 over a deep-orange
            // drop edge, replacing the two-row spiky fringe.
            let count=16
            let pitch=w/CGFloat(count)
            let depth=h*0.189
            for (color,dy) in [(UIColor(hex:0xcb6616),h*0.024),(UIColor(hex:0xfff6da),0)] {
                color.setFill()
                c.fill(CGRect(x:0,y:0,width:w,height:depth-h*0.063+dy))
                for i in 0..<count {
                    c.fillEllipse(in:CGRect(x:CGFloat(i)*pitch-w*0.0019,y:dy-h*0.047,
                                            width:pitch+w*0.0038,height:h*0.283))
                }
            }
        } else {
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
        }
        let foil=[0,0.18,0.02,0.19,0,0.018,0.18,0.025,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        let polish=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:foil as CFArray,locations:[0,0.12,0.16,0.18,0.26,0.73,0.78,0.82,1])!
        c.drawLinearGradient(polish,start:CGPoint(x:0,y:h),end:CGPoint(x:w,y:0),options:[])
        for i in 0...Int(w/2) {
            UIColor.white.withAlphaComponent(i%2==0 ? 0.84:0.56).setFill()
            c.fill(CGRect(x:2*i,y:0,width:2,height:5))
        }
        // The Honey mascot is not drawn here: it is the
        // mascotView subview (see init), sized past the band so
        // its ink crosses the top edge, which draw(_:) can
        // never reach. Non-Honey bands draw theirs as shipped.
        if !honey {
            let icon=Art.stickers[design.art]
            c.saveGState()
            c.translateBy(x:h*0.60,y:h*0.55);c.rotate(by:-0.16)
            icon.draw(in:CGRect(x:-h*0.47,y:-h*0.47,width:h*0.94,height:h*0.94))
            c.restoreGState()
        }
        let title=design.title.uppercased() as NSString
        let base=UIFont.systemFont(ofSize:h*(honey ? 0.52:0.49),weight:.black)
        let rounded=base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
        let sample=title.size(withAttributes:[.font:UIFont(descriptor:rounded,size:base.pointSize)])
        let font=UIFont(descriptor:rounded,size:base.pointSize*min(1,(w-2.58*h)/sample.width))
        let dim=title.size(withAttributes:[.font:font])
        let p=CGPoint(x:(w-dim.width)/2+(honey ? w*0.05:0),y:h*0.48-dim.height/2)
        if honey {
            // Centred strokes on ONE origin: a soft shadow under a
            // plum outline, a red-brown inner outline, then the
            // amber fill. No offset passes and no white pass, so the
            // old stack's muddy bottom edge is gone. Title and
            // subhead sit shifted right, centred in the space the
            // mascot leaves.
            let amber=UIColor(hex:0xffb33d)
            c.saveGState()
            c.setShadow(offset:CGSize(width:0,height:h*0.039),blur:h*0.047,
                        color:UIColor(red:160/255,green:70/255,blue:10/255,alpha:0.47).cgColor)
            title.draw(at:p,withAttributes:[.font:font,.foregroundColor:amber,.strokeColor:UIColor(hex:0x472539),.strokeWidth:-10.6])
            c.restoreGState()
            title.draw(at:p,withAttributes:[.font:font,.foregroundColor:amber,.strokeColor:UIColor(hex:0xa53824),.strokeWidth:-4.5])
            title.draw(at:p,withAttributes:[.font:font,.foregroundColor:amber,.strokeWidth:0])
        } else {
            for (width,color,off) in [(25,0xfff5df,1),(19,0x472539,1),(9,0xa53824,0),(0,0xffb33d,0)] {
                title.draw(at:p.offset(0,CGFloat(off)),withAttributes:[.font:font,.foregroundColor:UIColor(hex:color),.strokeWidth:-width])
            }
        }
        let subtitle="S U G A R W I N G" as NSString
        let attributes:[NSAttributedString.Key:Any] = honey
            ? [.font:UIFont.systemFont(ofSize:min(h*0.173,w/28),weight:.heavy),.kern:1,.foregroundColor:UIColor(hex:0x472539)]
            : [.font:UIFont.systemFont(ofSize:min(h*0.16,w/28),weight:.heavy),.kern:1,.foregroundColor:UIColor(hex:0xfff6d5)]
        let sz=subtitle.size(withAttributes:attributes)
        subtitle.draw(at:CGPoint(x:w*0.50-sz.width/2+(honey ? w*0.05:0),y:h-5-sz.height),withAttributes:attributes)
    }

    // The Honey header mascot, baked once per band: the queen's
    // tight ink crop turned -6 degrees with room to spare, so
    // the mascot subview only has to place it. Measured on the
    // current art, the old 0.94h-square draw puts the ink at
    // 0.89 of the band height, well past the judged 0.74, so
    // the crop is real.
    private var honeyMascot:UIImage?
    private func bakedMascot()->UIImage {
        if let m=honeyMascot {return m}
        let icon=Art.stickers[design.art]
        let flat=UIGraphicsImageRenderer(size:icon.size).image { _ in icon.draw(at:.zero) }
        guard let cg=flat.cgImage else{honeyMascot=icon;return icon}
        let w=cg.width,h=cg.height
        let space=CGColorSpaceCreateDeviceRGB()
        guard let ctx=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:space,
                                bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else{honeyMascot=icon;return icon}
        ctx.translateBy(x:0,y:CGFloat(h));ctx.scaleBy(x:1,y:-1)
        ctx.draw(cg,in:CGRect(x:0,y:0,width:w,height:h))
        let px=ctx.data!.assumingMemoryBound(to:UInt8.self)
        var minX=w,minY=h,maxX = -1,maxY = -1
        for y in 0..<h {
            for x in 0..<w where px[(y*w+x)*4+3]>8 {
                if x<minX {minX=x}
                if x>maxX {maxX=x}
                if y<minY {minY=y}
                if y>maxY {maxY=y}
            }
        }
        guard maxX>=minX,maxY>=minY,
              let crop=cg.cropping(to:CGRect(x:minX,y:minY,width:maxX-minX+1,height:maxY-minY+1))
        else{honeyMascot=icon;return icon}
        let cropped=UIImage(cgImage:crop,scale:flat.scale,orientation:.up)
        let cs=cropped.size
        let turn:CGFloat = -0.105
        let bw=abs(cs.width*cos(turn))+abs(cs.height*sin(turn))
        let bh=abs(cs.width*sin(turn))+abs(cs.height*cos(turn))
        let spun=UIGraphicsImageRenderer(size:CGSize(width:bw,height:bh)).image { rc in
            let cc=rc.cgContext
            cc.translateBy(x:bw/2,y:bh/2);cc.rotate(by:turn)
            cropped.draw(in:CGRect(x:-cs.width/2,y:-cs.height/2,width:cs.width,height:cs.height))
        }
        honeyMascot=spun
        return spun
    }
}
