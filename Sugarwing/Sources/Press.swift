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

// Older layouts tile a rectangle. Continue only its exposed edges into
// the paper allowance, preserving every shared seam and print anchor.
// The profile is sampled in sheet units so adjacent pieces see the same
// curve. Short arcs join the four sides outside the original print area.
private enum Rim {
    static func contour(_ ring:[CGFloat],wide:Bool,sheet:Int)->[CGFloat] {
        let width:CGFloat=wide ? 976:640
        let points=stride(from:0,to:ring.count,by:2).map {CGPoint(x:ring[$0],y:ring[$0+1])}
        var output=[CGFloat]()
        func add(_ p:CGPoint) {
            output.append(p.x);output.append(p.y)
        }
        func corner(_ p:CGPoint)->Bool {
            (p.x==0 || p.x==width) && (p.y==0 || p.y==640)
        }
        func outside(_ p:CGPoint,_ normal:CGPoint)->CGPoint {
            let horizontal=normal.y != 0
            let t=horizontal ? p.x:p.y
            let length:CGFloat=horizontal ? width:640
            let phase=CGFloat(sheet)*0.79+normal.x*1.39+normal.y*2.83
            let swell=4.6*sin(t/29+phase)+2.6*cos(t/16.7-phase)+1.5*sin(t/9.3+phase)
            let delta=10+swell*min(1,min(t,length-t)/34)
            return p.offset(normal.x*delta,normal.y*delta)
        }
        for i in points.indices {
            let a=points[i],b=points[(i+1)%points.count]
            if !corner(a) {add(a)}
            let normal:CGPoint
            if a.x==b.x && (a.x==0 || a.x==width) {
                normal=CGPoint(x:a.x==0 ? -1:1,y:0)
            } else if a.y==b.y && (a.y==0 || a.y==640) {
                normal=CGPoint(x:0,y:a.y==0 ? -1:1)
            } else {continue}
            if corner(a) {
                let adjacent=CGPoint(x:normal.x==0 ? (a.x==0 ? -1:1):0,
                                     y:normal.y==0 ? (a.y==0 ? -1:1):0)
                for j in 1..<9 {
                    let angle=CGFloat(j)*CGFloat.pi/18
                    add(a.offset(10*(adjacent.x*cos(angle)+normal.x*sin(angle)),
                                 10*(adjacent.y*cos(angle)+normal.y*sin(angle))))
                }
            }
            let steps=max(1,Int(ceil(a.distance(b)/2)))
            for j in 0...steps {
                let t=CGFloat(j)/CGFloat(steps)
                let p=j==steps ? b:a.offset((b.x-a.x)*t,(b.y-a.y)*t)
                add(outside(p,normal))
            }
        }
        return output
    }
}

final class Well:UIView {
    let id:Int
    let artID:Int
    let fitted:FittedPrint?
    private var pixelsPerPoint:CGFloat=1
    private var longEdge:CGFloat {max(bounds.width,bounds.height)}
    private var printTier:Int? {fitted?.tier(for:longEdge*pixelsPerPoint)}
    func preparePrint(pixelsPerPoint:CGFloat) {
        self.pixelsPerPoint=pixelsPerPoint
    }
    private func renderer()->UIGraphicsImageRenderer {
        let format=UIGraphicsImageRendererFormat()
        format.preferredRange = .standard
        format.scale=printTier.map{CGFloat($0)/longEdge} ?? (470/longEdge).clamped(1.6,6)
        return UIGraphicsImageRenderer(size:bounds.size,format:format)
    }
    private func drawPigment(in c:CGContext,contact:Bool) {
        if let fitted,let tier=printTier {
            let print=fitted.pigment(tier)
            // The short edge rounds up at export. Use the same factor on
            // both axes, preserving the subpixel transparent gutter.
            let factor=longEdge/CGFloat(tier)
            let size=CGSize(width:print.size.width*factor,height:print.size.height*factor)
            c.saveGState()
            if contact {
                let ink=VinylRoll.inkContact(edge:longEdge,unit:unitPt)
                c.setShadow(offset:CGSize(width:0,height:ink.offset),blur:ink.blur,
                            color:UIColor(hex:0x693a48).withAlphaComponent(0.38).cgColor)
            }
            print.draw(in:CGRect(origin:.zero,size:size))
            c.restoreGState()
        } else {
            Mould.images[printKey].draw(in:artRect.applying(CGAffineTransform(scaleX:bounds.width,y:bounds.height)))
        }
    }
    // Film and the print QA need isolated pigment. The game keeps just
    // the composited face and never caches a second full-size print.
    var printFace:UIImage {
        renderer().image { context in
            self.die.addClip()
            self.drawPigment(in:context.cgContext,contact:false)
        }
    }
    let printField:CGRect
    let sheetOffset:CGPoint
    let unitPt:CGFloat
    private let page:Int
    let die:UIBezierPath
    // The authored die remains authoritative for placement and hit testing.
    // Liner, backing and illuminated face all use the same visual boundary.
    let boardDie:UIBezierPath
    let vinylDie:UIBezierPath
    // Cache geometry once per immutable sheet, before orientation-specific
    // screen transforms. New art on a cut needs no additional edge asset.
    private static var contours=[Int:[Int:[CGFloat]]]()
    private static func contour(_ sheet:Int,_ slot:Int,padded:Bool,wide:Bool)->[CGFloat] {
        let key=2*sheet+(padded ? 1:0)
        if let cached=contours[key] {return cached[slot]!}
        let cuts=PrintFit.lines[sheet].mapValues { cell -> [CGFloat] in
            let ring=cell.die[0]
            return padded ? Rim.contour(ring,wide:wide,sheet:sheet):ring
        }
        let curves=VinylContour.sheet(cuts)
        contours[key]=curves
        return curves[slot]!
    }
    let contacts:Set<Int>
    let printKey:Int
    let stickerBacked=true
    lazy var film=Film(ink:printFace.cgImage!,resolution:page == Sheet.honey.rawValue ? 768:256)
    static let inkScale:[Int:CGFloat] = [:]

    // Hold the print in its home coordinates even when this sticker is
    // travelling in the tray or parked elsewhere on the table.
    private func stock()->UIImage {
        renderer().image { render in
            if self.fitted==nil {self.die.addClip()}
            let origin=CGPoint(x:self.printField.minX-self.frame.minX,
                               y:self.printField.minY-self.frame.minY)
            // Cover the fractional last pixel on the shorter axis.
            let paper=self.fitted==nil ? self.bounds:self.bounds.insetBy(dx:-1,dy:-1)
            Pulp.printPaper(in:render.cgContext,rect:paper,origin:origin,
                            unit:self.unitPt,page:self.page)
            self.drawPigment(in:render.cgContext,contact:true)
            let c=render.cgContext
            if self.fitted != nil {return}
            c.setStrokeColor(DieEdges.ink.cgColor)
            c.setLineJoin(.round)
            c.setLineWidth(DieEdges.width(unit:self.unitPt))
            c.addPath(self.die.cgPath);c.strokePath()
        }
    }

    // One transient display cache per well. Reuse it through drag, foil,
    // peel strips and reseating, without touching the print or its light maps.
    lazy var face:UIImage = {
        let paper=stock()
        guard fitted != nil else{return paper}
        return VinylRoll.present(paper,cut:vinylDie,bounds:bounds,unit:unitPt)
    }()

    let artRect:CGRect
    let rotation:CGFloat
    private let highlight=CAShapeLayer()
    init(_ cut:Cut, field:CGRect, sheet:Int,ink:UIColor){
        let wide = PrintFit.wide(sheet)
        id=cut.id
        let count=Sheet.allCases.count
        page=sheet>=2*count ? Scrapbook.shellPage:sheet%count
        printField=field
        let cell=PrintFit.lines[sheet][cut.id]!
        artID=cell.art
        contacts=cell.links
        printKey=Mould.key(cell.art,wide:wide)
        let line=UIBezierPath()
        line.usesEvenOddFillRule=true
        let padded=field.minX>0 && field.minY>0 && PrintFit.outlines[sheet]==nil
        for ring in cell.die {
            let points=padded ? Rim.contour(ring,wide:wide,sheet:sheet):ring
            line.append(DieBook.path(points,in:field,wide:wide,stage:true))
        }
        fitted=FittedPrint(layout:sheet,slot:cut.id,art:cell.art)
        // Unpadded rectangular previews omit the production rim. Preserve
        // their exact authored opening, including the cut's extreme points.
        if fitted != nil && (padded || PrintFit.outlines[sheet] != nil) {
            let contour=Self.contour(sheet,cut.id,padded:padded,wide:wide)
            boardDie=DieBook.path(contour,in:field,wide:wide,stage:true)
        } else {
            boardDie=UIBezierPath(cgPath:line.cgPath)
        }
        boardDie.usesEvenOddFillRule=true
        let frame=line.bounds
        let local=CGAffineTransform(translationX:-frame.minX,y:-frame.minY)
        vinylDie=UIBezierPath(cgPath:boardDie.cgPath)
        vinylDie.usesEvenOddFillRule=true
        vinylDie.apply(local)
        line.apply(local)
        die=line
        let sx=field.width/(wide ? 976:640),sy=field.height/640
        sheetOffset=CGPoint(x:(frame.minX-field.minX)/sx,y:(frame.minY-field.minY)/sy)
        unitPt=sx
        let printBox:CGRect
        if fitted != nil {
            let side=max(frame.width,frame.height)
            printBox=CGRect(x:0,y:0,width:side,height:side)
        } else {
            let box = page == Sheet.tour.rawValue ? Twilight.boxes[sheet]![cut.id]! : cell.box
            let width=box[2],height=box.last!
            printBox=CGRect(x:field.minX+(box[0]-width/2)*sx-frame.minX,
                            y:field.minY+(box[1]-height/2)*sy-frame.minY,
                            width:width*sx,height:height*sy)
        }
        artRect=printBox.applying(CGAffineTransform(scaleX:1/frame.width,y:1/frame.height))
        rotation=0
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
    private let mascot:UIImageView

    init(_ rect:CGRect,page:Int) {
        let pack=PackDesign(page)
        design=pack
        let scene=DeckScene(page:page)
        if let scene, scene != .tour && scene != .honey {
            mascot=UIImageView(image:scene.image("runner"))
        } else {
            mascot=UIImageView(image:Art.stickers[pack.art])
        }
        super.init(frame:rect)
        isOpaque=false
        backgroundColor = .clear
        contentMode = .redraw
        mascot.contentMode = .scaleAspectFit
        mascot.transform=CGAffineTransform(rotationAngle:0.11)
        addSubview(mascot)
        layoutMascot()
    }
    required init?(coder:NSCoder){fatalError()}
    override func layoutSubviews() {
        super.layoutSubviews()
        layoutMascot()
    }
    private func layoutMascot() {
        let side=min(bounds.height*1.18,bounds.width*0.16)
        mascot.bounds=CGRect(x:0,y:0,width:side,height:side)
        mascot.center=CGPoint(x:bounds.maxX-side*0.59,y:bounds.height*0.38)
    }

    // The punched slot is clear through both the ink and the shadow mask.
    static func slot(in band:CGRect)->UIBezierPath {
        let w=band.width*0.123,h=min(band.height*0.20,w*0.25)
        let hole=CGRect(x:band.minX+band.width*0.086,y:band.minY+band.height*0.37,
                        width:w,height:h)
        return UIBezierPath(roundedRect:hole,cornerRadius:h/2)
    }
    static func cardShadowPath(board:CGRect,bar:CGFloat)->CGPath {
        let band=CGRect(x:board.minX,y:board.minY-bar,width:board.width,height:bar)
        let card=UIBezierPath(rect:board.union(band))
        card.append(slot(in:band).reversing())
        return card.cgPath
    }

    override func draw(_ rect:CGRect) {
        guard let c=UIGraphicsGetCurrentContext(),!bounds.isEmpty else{return}
        let w=bounds.width,h=bounds.height
        let hole=Self.slot(in:bounds)
        let card=UIBezierPath(rect:bounds)
        card.append(hole)
        card.usesEvenOddFillRule=true
        card.addClip()

        let honey=design.page == Sheet.honey.rawValue
        let navy=UIColor(hex:0x2b2b4f)
        let ivory=UIColor(hex:0xfff8e9)
        let gold=UIColor(hex:0xffdf59)
        let ground=honey ? design.accent:design.ground
        ground.setFill()
        c.fill(bounds)

        // A scalloped edge for the garden packs, a sprinkle of spot inks
        // for the rest. Keep the brand, title and punched slot legible.
        if design.page == Sheet.treats.rawValue {
            DeckScene.tea.image("band").draw(in:bounds)
        } else if design.page == Sheet.invitations.rawValue {
            DeckScene.invitations.image("band").draw(in:bounds)
        } else if design.page == Sheet.tour.rawValue {
            Twilight.band.draw(in:bounds)
        } else if design.page == Scrapbook.shellPage {
            DeckScene.remix.image("band").draw(in:bounds)
        } else if design.page == Sheet.fair.rawValue {
            DeckScene.fair.image("band").draw(in:bounds)
        } else if honey {
            DeckScene.honey.image("band").draw(in:bounds)
        } else if design.page == Sheet.pearl.rawValue {
            DeckScene.pearl.image("band").draw(in:bounds)
        } else if design.page == Sheet.berry.rawValue {
            DeckScene.express.image("band").draw(in:bounds)
        } else if design.page == Sheet.star.rawValue {
            DeckScene.camp.image("band").draw(in:bounds)
        } else if design.page == Sheet.party.rawValue {
            DeckScene.party.image("band").draw(in:bounds)
        } else if design.page == Sheet.ballroom.rawValue {
            DeckScene.ball.image("band").draw(in:bounds)
        } else if design.page == Sheet.treats.rawValue {
            let count=max(8,Int((w/(0.68*h)).rounded()))
            let step=w/CGFloat(count)
            design.spot.setFill()
            for i in 0..<count {
                c.fillEllipse(in:CGRect(x:CGFloat(i)*step-step*0.03,y:-h*0.37,
                                        width:step*1.06,height:h*0.54))
            }
        }
        let palette=[ivory,design.spot,honey ? design.ground:design.accent,UIColor(hex:0x91e8ca)]
        for i in 0..<54 where DeckScene(page:design.page) == nil {
            let x=CGFloat((i*37+design.index*5)%101)/100*w
            let y=CGFloat((i*43+design.index*7)%97)/96*h
            if x>w*0.24 && x<w*0.87 && y>h*0.15 && y<h*0.87 {continue}
            if x>w*0.04 && x<w*0.25 && y>h*0.24 && y<h*0.92 {continue}
            let r=h*(0.025+0.012*CGFloat(i%4))
            palette[(i+i/4)%palette.count].setFill()
            c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
        }
        Pulp.tile(Pulp.fibres,over:bounds,origin:.zero,unit:w/640)

        ivory.withAlphaComponent(0.75).setStroke()
        hole.lineWidth=h*0.053
        hole.stroke()
        c.saveGState()
        c.translateBy(x:0,y:-h*0.022)
        navy.withAlphaComponent(0.5).setStroke()
        hole.stroke()
        c.restoreGState()

        func lettering(_ text:NSString,center:CGPoint,limit:CGFloat,size:CGFloat,
                       colour:UIColor,outline:Bool) {
            let base=UIFont.systemFont(ofSize:size,weight:.black)
            let descriptor=base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
            let sample=text.size(withAttributes:[.font:UIFont(descriptor:descriptor,size:size)])
            let font=UIFont(descriptor:descriptor,size:size*min(1,limit/max(1,sample.width)))
            let measure=text.size(withAttributes:[.font:font])
            let p=center.offset(-measure.width/2,-measure.height/2)
            if outline {
                c.setLineJoin(.round)
                text.draw(at:p.offset(0,font.pointSize*0.05),
                          withAttributes:[.font:font,.strokeWidth:-19,.strokeColor:ivory,.foregroundColor:navy])
                text.draw(at:p,withAttributes:[.font:font,.strokeWidth:-15,.strokeColor:navy,.foregroundColor:navy])
            }
            text.draw(at:p,withAttributes:[.font:font,.foregroundColor:colour])
        }
        let titleEnd=mascot.center.x-mascot.bounds.width*0.58
        if !honey && design.page != Sheet.tour.rawValue {
            lettering(design.title as NSString,center:CGPoint(x:(w*0.25+titleEnd)/2,y:h*0.50),
                      limit:titleEnd-w*0.25,size:h*0.81,colour:gold,outline:true)
        }
        lettering("SUGARWING",center:CGPoint(x:hole.bounds.midX,y:h*0.76),
                  limit:w*0.165,size:h*0.21,colour:honey ? navy:ivory,outline:false)
    }
}
