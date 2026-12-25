import UIKit

enum Pulp {
    static let fibres:UIImage = {
        let size=CGSize(width:96,height:96)
        let format=UIGraphicsImageRendererFormat()
        format.scale=2
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            var seed:UInt32=181
            func unit()->CGFloat {
                seed=seed &* 1664525 &+ 1013904223
                return CGFloat(seed>>8)/16777216
            }
            let c=renderer.cgContext
            for index in 0..<2200 {
                let bright=index%2==0
                let color:UIColor=bright ? .white:UIColor(hex:0x473850)
                c.setFillColor(color.withAlphaComponent(0.02+unit()*0.08).cgColor)
                c.fill(CGRect(x:unit()*96,y:unit()*96,width:0.4+unit()*1.55,height:0.5))
            }
        }
    }()
    // A single, registration-aligned tile for the tray, parked pieces
    // and sheet. A shell, candy, flower and sparkle alternate diagonally.
    static let stock:UIImage = StudioPrint.render(rawStock(0xd1d2ca),.paper)
    // Honey Hollow's sheet is printed on the board-face cream
    // (0xFFFCF2, the cream Well.face already wears) instead of the
    // shared grey base, so the strip of paper showing around the
    // board stops reading as a grey picture frame and the sheet's
    // edge is its drop shadow. A second tile, not a change to the
    // shared one: every other sheet keeps its paper exactly.
    static let stockHoney:UIImage = StudioPrint.render(rawStock(0xfffcf2,themed:true),.paper)
    // The print alone (fibres and glyphs, no base colour): overlaid
    // inside empty seats so the exposed backing reads as the
    // sheet's printed paper in a deeper tone (1.23 spec §1,
    // route B). The bake keeps alpha, so the tile's clear field
    // stays clear and only the print lands. The generic tile is
    // uncalled after the 1.24 pass (Honey's seats use the themed
    // tile below); it stays as the generic print other sheets
    // will want if their seats ever print.
    static let stockPrint:UIImage = StudioPrint.render(rawStock(nil),.paper)
    // Honey's print alone, themed (1.24 spec §3): filled bee,
    // hexagon and honey-drop silhouettes in place of the generic
    // glyphs, overlaid inside Honey's empty seats on the same
    // origin-anchored lattice as the face paper.
    static let stockPrintHoney:UIImage = StudioPrint.render(rawStock(nil,themed:true),.paper)
    // The same fibre field at backing strength (1.25 spec R3):
    // identical seed and dot placement to `fibres`, alpha scaled
    // up so the darker backing carries the same luminance grain
    // (sigma about 3) as the paper face.
    static let fibresBacking:UIImage = {
        let size=CGSize(width:96,height:96)
        let format=UIGraphicsImageRendererFormat()
        format.scale=2
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            var seed:UInt32=181
            func unit()->CGFloat {
                seed=seed &* 1664525 &+ 1013904223
                return CGFloat(seed>>8)/16777216
            }
            let c=renderer.cgContext
            for index in 0..<2200 {
                let bright=index%2==0
                let color:UIColor=bright ? .white:UIColor(hex:0x473850)
                c.setFillColor(color.withAlphaComponent(0.026+unit()*0.104).cgColor)
                c.fill(CGRect(x:unit()*96,y:unit()*96,width:0.4+unit()*1.55,height:0.5))
            }
        }
    }()
    // The Honey motif tile (1.25 spec R1/R3): one 74-unit cell of
    // the sheet pattern, drawn once and tiled by Well.face in
    // sheet coordinates so the pattern is continuous across cuts.
    // The themed glyphs at 1.5x the old seat-print size (motifs
    // about 19x16 sheet units), solid motif tone #EBCF9A on a
    // clear field; the paper colour comes from the face fill
    // under the tile, never from the tile itself.
    static let motifTile:UIImage = {
        let size=CGSize(width:74,height:74)
        let format=UIGraphicsImageRendererFormat()
        format.scale=3;format.opaque=false
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            let c=renderer.cgContext
            c.setFillColor(UIColor(hex:0xebcf9a).cgColor)
            let offsets:[CGFloat]=[12,49,30,66]
            let angles:[CGFloat]=[-0.52,0.28,0.41,-0.33]
            for i in 0..<4 {
                c.saveGState()
                c.translateBy(x:offsets[i],y:i<2 ? 16:53)
                c.rotate(by:angles[i])
                c.scaleBy(x:1.5,y:1.5)
                switch i {
                case 0:
                    c.addEllipse(in:CGRect(x:-5.5,y:-3.05,width:11,height:8.5))
                    c.addEllipse(in:CGRect(x:-2.6,y:-7.2,width:5.2,height:5.2))
                    c.saveGState()
                    c.translateBy(x:2.2,y:-2.6);c.rotate(by:-0.5)
                    c.addEllipse(in:CGRect(x:-3.25,y:-2,width:6.5,height:4))
                    c.restoreGState()
                    for sign:CGFloat in [-1,1] {
                        c.saveGState()
                        c.translateBy(x:1.8*sign,y:-8.2);c.rotate(by:0.5*sign)
                        c.addEllipse(in:CGRect(x:-0.45,y:-1.6,width:0.9,height:3.2))
                        c.restoreGState()
                    }
                case 1:
                    hexPath(c,radius:6.35)
                case 2:
                    c.move(to:CGPoint(x:0,y:-5.75))
                    c.addCurve(to:CGPoint(x:4,y:1.75),control1:CGPoint(x:2.2,y:-3.2),control2:CGPoint(x:4,y:-0.8))
                    c.addCurve(to:CGPoint(x:0,y:5.6),control1:CGPoint(x:4,y:4.2),control2:CGPoint(x:2.2,y:5.6))
                    c.addCurve(to:CGPoint(x:-4,y:1.75),control1:CGPoint(x:-2.2,y:5.6),control2:CGPoint(x:-4,y:4.2))
                    c.addCurve(to:CGPoint(x:0,y:-5.75),control1:CGPoint(x:-4,y:-0.8),control2:CGPoint(x:-2.2,y:-3.2))
                    c.closePath()
                default:
                    hexPath(c,radius:5.2)
                }
                c.fillPath()
                c.restoreGState()
            }
        }
    }()
    // The rim's softened motif (offset-die pass, A2 treatment as
    // softened by the approved direction sample): the same four
    // themed glyphs in the same 74-unit cell and phase as
    // motifTile, but drawn as faint line work, stroked in the
    // motif tone at half alpha instead of filled silhouettes, so
    // the printed rim reads quieter than the stickers' own paper.
    // Only ReleasePaper's rim wears it; the pieces keep the
    // filled motifTile exactly as before.
    static let motifTileSoft:UIImage = {
        let size=CGSize(width:74,height:74)
        let format=UIGraphicsImageRendererFormat()
        format.scale=3;format.opaque=false
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            let c=renderer.cgContext
            c.setStrokeColor(UIColor(hex:0xebcf9a).withAlphaComponent(0.5).cgColor)
            c.setLineWidth(1.15)
            c.setLineCap(.round);c.setLineJoin(.round)
            let offsets:[CGFloat]=[12,49,30,66]
            let angles:[CGFloat]=[-0.52,0.28,0.41,-0.33]
            for i in 0..<4 {
                c.saveGState()
                c.translateBy(x:offsets[i],y:i<2 ? 16:53)
                c.rotate(by:angles[i])
                c.scaleBy(x:1.5,y:1.5)
                switch i {
                case 0:
                    c.addEllipse(in:CGRect(x:-5.5,y:-3.05,width:11,height:8.5))
                    c.addEllipse(in:CGRect(x:-2.6,y:-7.2,width:5.2,height:5.2))
                    c.saveGState()
                    c.translateBy(x:2.2,y:-2.6);c.rotate(by:-0.5)
                    c.addEllipse(in:CGRect(x:-3.25,y:-2,width:6.5,height:4))
                    c.restoreGState()
                    for sign:CGFloat in [-1,1] {
                        c.saveGState()
                        c.translateBy(x:1.8*sign,y:-8.2);c.rotate(by:0.5*sign)
                        c.addEllipse(in:CGRect(x:-0.45,y:-1.6,width:0.9,height:3.2))
                        c.restoreGState()
                    }
                case 1:
                    hexPath(c,radius:6.35)
                case 2:
                    c.move(to:CGPoint(x:0,y:-5.75))
                    c.addCurve(to:CGPoint(x:4,y:1.75),control1:CGPoint(x:2.2,y:-3.2),control2:CGPoint(x:4,y:-0.8))
                    c.addCurve(to:CGPoint(x:0,y:5.6),control1:CGPoint(x:4,y:4.2),control2:CGPoint(x:2.2,y:5.6))
                    c.addCurve(to:CGPoint(x:-4,y:1.75),control1:CGPoint(x:-2.2,y:5.6),control2:CGPoint(x:-4,y:4.2))
                    c.addCurve(to:CGPoint(x:0,y:-5.75),control1:CGPoint(x:-4,y:-0.8),control2:CGPoint(x:-2.2,y:-3.2))
                    c.closePath()
                default:
                    hexPath(c,radius:5.2)
                }
                c.strokePath()
                c.restoreGState()
            }
        }
    }()
    private static func rawStock(_ base:Int?,themed:Bool=false)->UIImage {
        let size=CGSize(width:74,height:74)
        let format=UIGraphicsImageRendererFormat()
        format.scale=3;format.opaque=base != nil
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            let c=renderer.cgContext
            let rect=CGRect(origin:.zero,size:size)
            if let baseValue=base {UIColor(hex:baseValue).setFill();c.fill(rect)}
            fibres.draw(at:.zero)
            if themed {
                c.setFillColor(UIColor(hex:0x987848).withAlphaComponent(0.25).cgColor)
            } else {
                c.setLineWidth(1.05);c.setLineCap(.round);c.setLineJoin(.round)
                c.setStrokeColor(UIColor(hex:0x987848).withAlphaComponent(0.39).cgColor)
            }
            let offsets:[CGFloat]=[12,49,30,66]
            let angles:[CGFloat]=[-0.52,0.28,0.41,-0.33]
            for i in 0..<4 {
                c.saveGState()
                c.translateBy(x:offsets[i],y:i<2 ? 16:53)
                c.rotate(by:angles[i])
                if themed {
                    // The Honey set (1.24 spec §3.1): filled
                    // silhouettes in the same four slots, one flat
                    // tone, no internal detail. The bee reads by
                    // its outline: oval body, head bump, wing bump.
                    switch i {
                    case 0:
                        c.addEllipse(in:CGRect(x:-5.5,y:-3.05,width:11,height:8.5))
                        c.addEllipse(in:CGRect(x:-2.6,y:-7.2,width:5.2,height:5.2))
                        c.saveGState()
                        c.translateBy(x:2.2,y:-2.6);c.rotate(by:-0.5)
                        c.addEllipse(in:CGRect(x:-3.25,y:-2,width:6.5,height:4))
                        c.restoreGState()
                        for sign:CGFloat in [-1,1] {
                            c.saveGState()
                            c.translateBy(x:1.8*sign,y:-8.2);c.rotate(by:0.5*sign)
                            c.addEllipse(in:CGRect(x:-0.45,y:-1.6,width:0.9,height:3.2))
                            c.restoreGState()
                        }
                    case 1:
                        hexPath(c,radius:6.35)
                    case 2:
                        c.move(to:CGPoint(x:0,y:-5.75))
                        c.addCurve(to:CGPoint(x:4,y:1.75),control1:CGPoint(x:2.2,y:-3.2),control2:CGPoint(x:4,y:-0.8))
                        c.addCurve(to:CGPoint(x:0,y:5.6),control1:CGPoint(x:4,y:4.2),control2:CGPoint(x:2.2,y:5.6))
                        c.addCurve(to:CGPoint(x:-4,y:1.75),control1:CGPoint(x:-2.2,y:5.6),control2:CGPoint(x:-4,y:4.2))
                        c.addCurve(to:CGPoint(x:0,y:-5.75),control1:CGPoint(x:-4,y:-0.8),control2:CGPoint(x:-2.2,y:-3.2))
                        c.closePath()
                    default:
                        hexPath(c,radius:5.2)
                    }
                    c.fillPath()
                } else {
                switch i {
                case 0:
                    c.move(to:CGPoint(x:-2,y:4))
                    c.addCurve(to:CGPoint(x:2,y:4),control1:CGPoint(x:-16,y:-9),control2:CGPoint(x:16,y:-9))
                    c.closePath()
                    for x in [-2,0,2] {
                        c.move(to:CGPoint(x:0,y:3));c.addLine(to:CGPoint(x:x,y:-2))
                    }
                case 1:
                    c.addEllipse(in:CGRect(x:-3,y:-3,width:6,height:6))
                    for sign:CGFloat in [-1,1] {
                        c.move(to:CGPoint(x:3*sign,y:0));c.addLine(to:CGPoint(x:6*sign,y:-2.3))
                        c.addLine(to:CGPoint(x:6*sign,y:2.3));c.closePath()
                    }
                case 2:
                    for j in 0..<5 {
                        c.rotate(by:2 * .pi/5)
                        c.addEllipse(in:CGRect(x:-1.85,y:-5.3,width:3.7,height:3.6))
                    }
                default:
                    for j in 0..<8 {
                        let a=CGFloat(j) * .pi/4
                        let r:CGFloat=j%2==0 ? 5.5:1.9
                        let p=CGPoint(x:r*cos(a),y:r*sin(a))
                        if j==0 {c.move(to:p)} else {c.addLine(to:p)}
                    }
                    c.closePath()
                }
                c.strokePath()
                }
                c.restoreGState()
            }
        }
    }
    // A regular hexagon with flat top and bottom edges, centred on
    // the origin; the radius is centre to vertex, so the width
    // across flats is radius * sqrt(3).
    private static func hexPath(_ c:CGContext,radius:CGFloat){
        for j in 0..<6 {
            let a=CGFloat(j) * .pi/3
            let p=CGPoint(x:radius*cos(a),y:radius*sin(a))
            if j==0 {c.move(to:p)} else {c.addLine(to:p)}
        }
        c.closePath()
    }
}

// The sheet is always bare until a sticker is earned. A single pressed
// recess shows the area to fill, without revealing the seams unless asked.
final class ReleasePaper:UIView {
    static let liner=[0xbeb4aa,0xc7beb4,0xbfb5aa,0xb3a89f]
    private(set) var active=Set<Int>()
    private(set) var missing = UIBezierPath()
    // The exposed boundary of the missing union (1.25 spec R4):
    // edges of open dies not shared with another open die. The
    // resting board strokes nothing else; this path only carries
    // the optional inner shadow inside the recess.
    private var unionEdge=UIBezierPath()
    private var remaining:Set<Int>?
    var design=PackDesign(4)
    // The layout index Game is showing, set beside design;
    // -1 in tests and previews, where the portrait Honey
    // outline is the fallback.
    var layout = -1
    private var outline:PrintFit.SheetOutline? {
        guard design.page == Sheet.honey.rawValue else{return nil}
        if layout >= 0 {return PrintFit.outlines[layout]}
        return PrintFit.outlines[PrintFit.layout(page:Sheet.honey.rawValue,wide:false)]
    }
    private var guides=[Int:CAShapeLayer]()
    func showGroup(_ ids:[Int],slots:[Int:Well],outlines:Bool){
        active = Set(ids)
        // Empty spaces, guides and stickers share the exact same cut.
        let open=Set(slots.values.filter{!$0.isHidden}.map(\.id))
        func path(_ well:Well)->UIBezierPath {
            let line=UIBezierPath(cgPath:well.die.cgPath)
            line.apply(CGAffineTransform(translationX:well.frame.minX,y:well.frame.minY))
            return line
        }
        if remaining != open {
            remaining=open
            missing=UIBezierPath()
            missing.usesEvenOddFillRule=true
            for id in open {
                if let well=slots[id] {missing.append(path(well))}
            }
            unionEdge=DieEdges.boundary(of:open.compactMap{slots[$0]})
            setNeedsDisplay()
        }
        let shown=outlines ? active.intersection(open):Set<Int>()
        for id in Set(guides.keys).subtracting(shown) {
            guard let line=guides.removeValue(forKey:id) else{continue}
            if !open.contains(id),UIView.areAnimationsEnabled,window != nil {
                CATransaction.begin()
                CATransaction.setCompletionBlock {line.removeFromSuperlayer()}
                let fade=CABasicAnimation(keyPath:"opacity")
                fade.fromValue=1;fade.toValue=0;fade.duration=0.20
                fade.fillMode = .forwards;fade.isRemovedOnCompletion=false
                line.add(fade,forKey:"land")
                CATransaction.commit()
            } else {line.removeFromSuperlayer()}
        }
        for id in shown where guides[id]==nil {
            guard let well=slots[id] else{continue}
            let line=CAShapeLayer()
            line.frame=bounds;line.path=path(well).cgPath;line.lineDashPattern=[4,3]
            line.fillColor=nil;line.lineWidth=1.2
            line.strokeColor=UIColor(hex:0xfff9da).withAlphaComponent(0.33).cgColor
            layer.insertSublayer(line,at:0);guides[id]=line
        }
    }
    static func printStock(in c:CGContext,rect:CGRect){
        printStock(in:c,rect:rect,honey:false)
    }
    static func printStock(in c:CGContext,rect:CGRect,honey:Bool){
        c.saveGState();defer{c.restoreGState()}
        c.clip(to:rect)
        tileStock(honey ? Pulp.stockHoney:Pulp.stock,in:c,rect:rect)
    }
    // One lattice for every tiling of the sheet's papers: the
    // stride is anchored to the context origin (floor of the
    // rect), never to a clip or a call site, so a second pass
    // inside a seat lands glyph for glyph on the face paper's
    // print and the two can never drift apart.
    private static func tileStock(_ stock:UIImage,in c:CGContext,rect:CGRect){
        let step=stock.size.width
        for y in stride(from:floor(rect.minY/step)*step,to:rect.maxY,by:step) {
            for x in stride(from:floor(rect.minX/step)*step,to:rect.maxX,by:step) {
                stock.draw(at:CGPoint(x:x,y:y))
            }
        }
    }
    // Tile the fibre field over a rect, anchored to the context
    // origin like every other lattice in this file.
    private static func tileFibres(_ tile:UIImage,in c:CGContext,rect:CGRect){
        let step=tile.size.width
        for y in stride(from:floor(rect.minY/step)*step,to:rect.maxY,by:step) {
            for x in stride(from:floor(rect.minX/step)*step,to:rect.maxX,by:step) {
                tile.draw(at:CGPoint(x:x,y:y))
            }
        }
    }
    // Tile the softened rim motif in sheet phase: the cell is
    // 74 sheet units, anchored to this view's origin (the sheet
    // origin), the same phase Well.face uses for the pieces'
    // filled motif, so rim and stickers share one print.
    private func tileSoftMotif(unit:CGFloat){
        let step=74*unit
        guard step>0 else{return}
        for y in stride(from:0,to:bounds.height,by:step) {
            for x in stride(from:0,to:bounds.width,by:step) {
                Pulp.motifTileSoft.draw(in:CGRect(x:x,y:y,width:step,height:step))
            }
        }
    }
    // A2's inner shadow along the contour, lit from the top
    // left: layered strokes, widest and faintest first, so the
    // band fades with depth. About 20u at 20 percent along the
    // top, 8u at 15 percent along the left, a whisper of 5
    // percent on the right, none on the bottom. The caller
    // clips to the contour's interior, so only the inner half
    // of each stroke lands.
    private func contourShadow(_ outline:PrintFit.SheetOutline){
        let v=outline.vertices(in:bounds)
        guard v.count>8,outline.splits.count==3 else{return}
        let s=outline.splits
        let unit=bounds.width/outline.size[0]
        func pathOf(_ pts:[CGPoint])->UIBezierPath {
            let p=UIBezierPath()
            for (k,pt) in pts.enumerated() {
                if k==0 {p.move(to:pt)} else {p.addLine(to:pt)}
            }
            return p
        }
        func stroke(_ path:UIBezierPath,band:CGFloat,total:CGFloat){
            let passes=6
            for k in 0..<passes {
                path.lineWidth=2*band*(1-CGFloat(k)/CGFloat(passes))
                UIColor.black.withAlphaComponent(total/CGFloat(passes)).setStroke()
                path.stroke()
            }
        }
        stroke(pathOf(Array(v[0...s[0]])),band:20*0.54*unit,total:0.20)
        stroke(pathOf(Array(v[s[2]...])+[v[0]]),band:8*0.54*unit,total:0.15)
        stroke(pathOf(Array(v[s[0]...s[1]])),band:8*0.54*unit,total:0.05)
    }
    // The offset-die Honey board (A2): a rectangular card of
    // printed paper. The rim between the card edge and the
    // organic contour wears the softened motif in sheet phase
    // and never moves; inside the contour the field is one
    // plain recess of backing carrying the A2 inner shadow.
    // The stickers sit on the backing wherever their dies
    // land, so the recess no longer follows the missing set.
    private func drawHoneyContour(_ c:CGContext,_ outline:PrintFit.SheetOutline){
        UIColor(hex:0xfff3d6).setFill();c.fill(bounds)
        Self.tileFibres(Pulp.fibres,in:c,rect:bounds)
        let contour=outline.path(in:bounds)
        c.saveGState()
        let rim=UIBezierPath(rect:bounds)
        rim.append(contour)
        rim.usesEvenOddFillRule=true
        rim.addClip()
        tileSoftMotif(unit:bounds.width/outline.size[0])
        c.restoreGState()
        c.saveGState()
        contour.addClip()
        UIColor(hex:0xcdb98c).setFill();c.fill(bounds)
        Self.tileFibres(Pulp.fibresBacking,in:c,rect:bounds)
        contourShadow(outline)
        c.restoreGState()
    }
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        let honey=design.page == Sheet.honey.rawValue
        if honey,let outline=self.outline {
            drawHoneyContour(c,outline)
            return
        }
        if honey {
            // 1.25 spec R1/R3: the sheet's own surface is the flat
            // paper token plus fibre grain. The motif pattern
            // lives on the stickers (Well.face), never on the
            // sheet surround and never on the backing.
            UIColor(hex:0xfff3d6).setFill();c.fill(bounds)
            Self.tileFibres(Pulp.fibres,in:c,rect:bounds)
        } else {
            Self.printStock(in:c,rect:bounds,honey:false)
        }
        guard !missing.isEmpty else{return}
        // The unfilled page is one flat sheet of backing. Nothing
        // is printed, tinted or shaded into the gaps: the stickers
        // themselves are the picture, the page under them stays
        // plain (1.25 spec R4: no per-seat outline, no motif, no
        // picture of the missing piece).
        c.saveGState()
        missing.addClip()
        if honey {
            UIColor(hex:0xcdb98c).setFill();c.fill(bounds)
            Self.tileFibres(Pulp.fibresBacking,in:c,rect:bounds)
        } else {
            UIColor(hex:Self.liner[1]).setFill();c.fill(bounds)
        }
        // The one allowed depth cue: a faint inner shadow along
        // the exposed boundary of the missing union, inside the
        // recess only (2.6pt of a 5.2pt stroke, 4% black, within
        // the spec's 4u / 8% limits).
        if !unionEdge.isEmpty {
            unionEdge.lineWidth=5.2
            UIColor.black.withAlphaComponent(0.04).setStroke()
            unionEdge.stroke()
        }
        c.restoreGState()
    }
}

// Derive a rounded edge from the printed character's own alpha. Distance
// increases inward until the vinyl flattens. Opposing lights are rendered
// once per character, then cross-faded as the phone tilts.
struct Relief {
    let depth:[UInt8]
    let material:[UInt8] // height, tangent normal XY, perceptual roughness
    let side:Int
    let left:UIImage
    let right:UIImage
    static let all=IndexedAssets<Relief>(Mould.count){ Relief(Mould.images[$0]) }

    init(_ art:UIImage){
        let n=176
        let space=CGColorSpaceCreateDeviceRGB()
        func bitmap()->CGContext {
            CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:space,
                      bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        }
        let source=bitmap()
        source.draw(art.cgImage!,in:CGRect(x:0,y:0,width:n,height:n))
        let pixels=source.data!.assumingMemoryBound(to:UInt8.self)
        var distance=[Float](repeating:0,count:n*n)
        for y in 1..<(n-1) {
            for x in 1..<(n-1) {
                let i=y*n+x
                guard pixels[i*4+3]>135 else{continue}
                let straight=min(distance[i-1],distance[i-n])+1
                let diagonal=min(distance[i-n-1],distance[i-n+1])+1.414
                distance[i]=min(straight,diagonal,54)
            }
        }
        for y in (1..<(n-1)).reversed() {
            for x in (1..<(n-1)).reversed() {
                let i=y*n+x
                let straight=min(distance[i+1],distance[i+n])+1
                let diagonal=min(distance[i+n-1],distance[i+n+1])+1.414
                distance[i]=min(distance[i],straight,diagonal)
            }
        }
        side=n
        // Inflate each island from its welded rim toward a rounded crown.
        // Three small diffusion passes remove stair steps along diagonals.
        let radius=max(10,min(54,distance.max() ?? 54))
        var z=distance.map { d -> Float in
            let weld=min(1,d/3), shoulder=min(1,d/13), crown=min(1,d/radius)
            return 0.09*weld + 0.48*sqrt(max(0,shoulder*(2-shoulder))) + 0.43*crown*(2-crown)
        }
        for _ in 0..<3 {
            var smoothed=z
            for i in (n+1)..<(n*n-n-1) where distance[i]>0 {
                let adjacent=z[i-1]+z[i+1]+z[i+n]+z[i-n]
                smoothed[i]=0.5*z[i]+0.125*adjacent
            }
            z=smoothed
        }
        depth=z.map{UInt8(min(255,max(0,$0*255)))}
        var packed=[UInt8](repeating:0,count:n*n*4)
        for i in (n+1)..<(n*n-n-1) {
            let slope=Float(n)*0.0525
            let u=(z[i-1]-z[i+1])*slope, v=(z[i-n]-z[i+n])*slope
            let scale=127/sqrt(1+u*u+v*v)
            packed[i*4]=depth[i]
            packed[i*4+1]=UInt8(128+u*scale)
            packed[i*4+2]=UInt8(128+v*scale)
            // Smooth clear coat at the shoulder. Printed grain breaks up
            // the reflected window across the crown and the weld.
            let pigment=Float(pixels[i*4+1])/255
            let edge=1-min(1,distance[i]/4)
            packed[i*4+3]=UInt8(40+edge*44+z[i]*19+pigment*13)
        }
        material=packed
        let a=bitmap(),b=bitmap()
        let leftBytes=a.data!.assumingMemoryBound(to:UInt8.self)
        let rightBytes=b.data!.assumingMemoryBound(to:UInt8.self)
        for y in 2..<(n-2) {
            for x in 2..<(n-2) {
                let i=y*n+x
                let d=distance[i]
                if d<1 || d>=16 {continue}
                let dx=(distance[i+2]-distance[i-2])*0.25
                let dy=(distance[i+2*n]-distance[i-2*n])*0.25
                let depth=(d-4.5)/3.15
                let specular=1/(1+depth*depth)
                let strength:Float=min(1,d/2)*specular
                let l=max(-1,min(1,dx*0.68+dy*0.77))
                let r=max(-1,min(1,-dx*0.68+dy*0.77))
                for (target,normal) in [(leftBytes,l),(rightBytes,r)] {
                    let gloss=normal>0
                    let alpha=UInt8(min(255,abs(normal)*strength*(gloss ? 177:104)))
                    let v=gloss ? alpha:alpha/5
                    target[i*4]=v;target[i*4+1]=v;target[i*4+2]=gloss ? v:alpha/3
                    target[i*4+3]=alpha
                }
            }
        }
        left=UIImage(cgImage:a.makeImage()!);right=UIImage(cgImage:b.makeImage()!)
    }
}

extension Well {
    func makePiece(_ frame:CGRect,foil:Bool=false,seated:Bool=false)->Vinyl {
        let v=Vinyl(id,frame,image:face,artID:artID,printKey:printKey)
        v.fitEmboss(artRect,rotation:rotation)
        // 1.25 spec R6: on Honey pieces the baked radial reflection
        // in Vinyl is near-zeroed; the dome light comes from the
        // Metal shader's own key terms, not a second gradient.
        if stickerBacked {v.calmReflection()}
        if foil {v.gild()}
        return v
    }
}
