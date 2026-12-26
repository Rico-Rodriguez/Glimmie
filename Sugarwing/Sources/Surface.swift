import UIKit

enum Pulp {
    static let paper = 0xf5f2f4
    static let ink = 0xd6cfd7
    static let backing = 0xb1a19b
    static let fibres = grain(strength:1)
    static let fibresBacking = grain(strength:1.35)

    private static func grain(strength:CGFloat)->UIImage {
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
                let color:UIColor=index.isMultiple(of:2) ? .white:UIColor(hex:0x473850)
                c.setFillColor(color.withAlphaComponent((0.02+unit()*0.08)*strength).cgColor)
                c.fill(CGRect(x:unit()*96,y:unit()*96,width:0.4+unit()*1.55,height:0.5))
            }
        }
    }

    // The motif, fibres and colour are registered to the same field origin
    // in every context, including cropped loose faces and the outer rim.
    static func printPaper(in c:CGContext,rect:CGRect,origin:CGPoint,unit:CGFloat,page:Int) {
        let tint:Int
        switch page {
        case Sheet.tour.rawValue: tint=0xf6f3ff
        case Sheet.honey.rawValue: tint=0xfff9eb
        case Scrapbook.shellPage: tint=0xf2fff9
        case Sheet.pearl.rawValue: tint=0xf2fcff
        case Sheet.berry.rawValue: tint=0xfff8ef
        case Sheet.star.rawValue: tint=0xf6f5ff
        case Sheet.party.rawValue: tint=0xfff9e9
        case Sheet.ballroom.rawValue: tint=0xfff6ef
        case Sheet.fair.rawValue: tint=0xfff8e9
        default: tint=paper
        }
        UIColor(hex:tint).setFill()
        c.fill(rect)
        tile(fibres,over:rect,origin:origin,unit:unit)
        tile(motifs[page == Scrapbook.shellPage ? Sheet.allCases.count:page],
             over:rect,origin:origin,unit:unit)
    }
    static func tile(_ image:UIImage,over rect:CGRect,origin:CGPoint,unit:CGFloat) {
        let step=image.size.width*unit
        guard step>0 else{return}
        let x0=origin.x+floor((rect.minX-origin.x)/step)*step
        let y0=origin.y+floor((rect.minY-origin.y)/step)*step
        for y in stride(from:y0,to:rect.maxY,by:step) {
            for x in stride(from:x0,to:rect.maxX,by:step) {
                image.draw(in:CGRect(x:x,y:y,width:step,height:step))
            }
        }
    }

    // Small line drawings for each of the eleven Sugarwing packs.
    private enum Mark {
        case letter,heart,cup,candy,crown,note,shell,fish,moon,star,berry,flower,bee,comb,wheel,balloon
        func draw(in c:CGContext) {
            func oval(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat) {
                c.addEllipse(in:CGRect(x:x,y:y,width:w,height:h))
            }
            func move(_ x:CGFloat,_ y:CGFloat) { c.move(to:CGPoint(x:x,y:y)) }
            func line(_ x:CGFloat,_ y:CGFloat) { c.addLine(to:CGPoint(x:x,y:y)) }
            func bend(_ x:CGFloat,_ y:CGFloat,_ cx:CGFloat,_ cy:CGFloat) {
                c.addQuadCurve(to:CGPoint(x:x,y:y),control:CGPoint(x:cx,y:cy))
            }
            switch self {
            case .letter:
                c.addRect(CGRect(x:-8,y:-5,width:16,height:10))
                move(-8,-5);line(0,1);line(8,-5)
            case .heart:
                move(0,7);bend(-7,-2,-7,1);bend(0,-4,-7,-9)
                bend(7,-2,7,-9);bend(0,7,7,1)
            case .cup:
                move(-7,-3);line(4,-3);bend(-1,5,4,5);bend(-7,-3,-7,5)
                move(4,-2);bend(3,2,11,-2);move(-7,6);line(5,6)
                move(-2,-6);bend(-2,-9,0,-8)
            case .candy:
                oval(-4,-4,8,8)
                for s:CGFloat in [-1,1] {
                    move(4*s,0);line(8*s,-3);line(8*s,3);c.closePath()
                }
            case .crown:
                move(-6,5);line(-8,-5);line(-3,-1);line(0,-7)
                line(3,-1);line(8,-5);line(6,5);c.closePath()
                move(-6,2);line(6,2)
            case .note:
                oval(-7,2,5,4);oval(2,0,5,4)
                move(-2,4);line(-2,-5);line(7,-7);line(7,2)
            case .shell:
                move(-2,6)
                c.addCurve(to:CGPoint(x:2,y:6),control1:CGPoint(x:-23,y:-10),control2:CGPoint(x:23,y:-10))
                c.closePath()
                for x:CGFloat in [-4,0,4] {move(0,5);line(x,-3)}
            case .fish:
                oval(-8,-4.5,12,9);oval(-5,-1.3,1,1)
                move(4,0);line(9,-4);line(9,4);c.closePath()
            case .moon:
                move(3,-7)
                c.addCurve(to:CGPoint(x:7,y:4),control1:CGPoint(x:-12,y:-7),control2:CGPoint(x:-5,y:15))
                bend(3,-7,-3,4)
            case .star,.comb:
                let n=self == .star ? 10:6
                for j in 0..<n {
                    let a=CGFloat(j)*2 * .pi/CGFloat(n) - .pi/2
                    let r:CGFloat = self == .star && j%2==1 ? 3.8:7.5
                    if j==0 {move(0,-r)} else {line(r*cos(a),r*sin(a))}
                }
                c.closePath()
            case .berry:
                move(0,7);bend(-6,-2,-6,2);bend(6,-2,0,-7);bend(0,7,6,2)
                move(-4,-7);line(0,-4);line(4,-7)
                move(-2,-1);line(-2,0);move(2,-1);line(2,0);move(0,2);line(0,3)
            case .flower:
                for _ in 0..<5 {oval(-2.5,-7.5,5,5);c.rotate(by:2 * .pi/5)}
                oval(-1.5,-1.5,3,3)
            case .bee:
                oval(-7,-2.5,14,9)
                move(-4,-2);bend(0,-2,-7,-12);bend(4,-2,7,-12)
                move(-2,-2);line(-2,6);move(1,-2);line(1,6);oval(4,0,1,1)
            case .wheel:
                oval(-7,-7,14,14)
                for _ in 0..<6 {move(0,0);line(0,-7);c.rotate(by:.pi/3)}
                move(-4,9);line(0,0);line(4,9)
            case .balloon:
                oval(-5,-8,10,11);move(0,3);bend(0,9,5,6)
                move(-3,-3);bend(-1,-6,-3,-5)
            }
            c.strokePath()
        }
    }
    private static let motifs=IndexedAssets<UIImage>(Sheet.allCases.count+1) { index in
        if index == Sheet.treats.rawValue { return UIImage(cgImage:DeckScene.tea.image("paper").cgImage!,scale:4,orientation:.up) }
        if index == Sheet.invitations.rawValue { return UIImage(cgImage:DeckScene.invitations.image("paper").cgImage!,scale:4,orientation:.up) }
        if index == Sheet.tour.rawValue {return Twilight.stock}
        if index == Sheet.honey.rawValue {
            return UIImage(cgImage:DeckScene.honey.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.allCases.count {
            return UIImage(cgImage:DeckScene.remix.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.pearl.rawValue {
            return UIImage(cgImage:DeckScene.pearl.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.berry.rawValue {
            return UIImage(cgImage:DeckScene.express.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.star.rawValue {
            return UIImage(cgImage:DeckScene.camp.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.party.rawValue {
            return UIImage(cgImage:DeckScene.party.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.ballroom.rawValue {
            return UIImage(cgImage:DeckScene.ball.image("paper").cgImage!,scale:4,orientation:.up)
        }
        if index == Sheet.fair.rawValue {
            return UIImage(cgImage:DeckScene.fair.image("paper").cgImage!,scale:4,orientation:.up)
        }
        let sets:[[Mark]]=[
            [.letter,.heart,.crown,.flower], [.cup,.flower,.candy,.heart],
            [.crown,.note,.star,.heart], [.balloon,.note,.candy,.star],
            [.shell,.fish,.star,.shell], [.moon,.star,.balloon,.star],
            [.berry,.flower,.heart,.berry], [],
            [.bee,.comb,.flower,.bee], [.wheel,.balloon,.star,.candy],
            [.fish,.shell,.fish,.note]
        ]
        let format=UIGraphicsImageRendererFormat()
        format.scale=4
        return UIGraphicsImageRenderer(size:CGSize(width:76,height:76),format:format).image { renderer in
            let c=renderer.cgContext
            c.setStrokeColor(UIColor(hex:ink).cgColor)
            c.setLineWidth(1.35);c.setLineCap(.round);c.setLineJoin(.round)
            let xs:[CGFloat]=[13,51,31,64],ys:[CGFloat]=[16,21,56,54]
            let angles:[CGFloat]=[-0.38,0.24,0.42,-0.21]
            for (i,mark) in sets[index].enumerated() {
                c.saveGState()
                c.translateBy(x:xs[i],y:ys[i]);c.rotate(by:angles[i])
                mark.draw(in:c)
                c.restoreGState()
            }
        }
    }
    static var motifTile:UIImage { motifs[Sheet.honey.rawValue] }
    static var motifTileSoft:UIImage { motifTile }
    static var stockPrint:UIImage { motifs[Sheet.pearl.rawValue] }
    static var stockPrintHoney:UIImage { motifTile }
    static let stock = sample(page:Sheet.pearl.rawValue)
    static let stockHoney = sample(page:Sheet.honey.rawValue)
    private static func sample(page:Int)->UIImage {
        let size=motifs[page].size
        let format=UIGraphicsImageRendererFormat()
        format.scale=3;format.opaque=true
        return UIGraphicsImageRenderer(size:size,format:format).image {
            printPaper(in:$0.cgContext,rect:CGRect(origin:.zero,size:size),origin:.zero,unit:1,page:page)
        }
    }
}

// All open dies are clipped at once. A single shadow from their inverse
// reaches the exposed liner only. A shared cut between two open dies
// has paper on neither side and therefore casts no shadow.
final class ReleasePaper:UIView {
    static let liner=Array(repeating:Pulp.backing,count:4)
    private(set) var active=Set<Int>()
    private(set) var missing=UIBezierPath()
    private var remaining:Set<Int>?
    private var field:CGRect?
    var design=PackDesign(4)
    var layout = -1
    var linerPrint:LinerPrint?

    func showGroup(_ ids:[Int],slots:[Int:Well],outlines:Bool) {
        active=Set(ids)
        // Old saves may have enabled seat guides. Hints are transient
        // highlights on Well, never persistent marks in the recess.
        let open=Set(slots.values.filter{!$0.isHidden}.map(\.id))
        let nextField=slots.values.first?.printField
        guard remaining != open || nextField != field else{return}
        remaining=open
        field=nextField
        missing=DieEdges.recess(of:open.compactMap{slots[$0]})
        linerPrint?.expose(missing)
        setNeedsDisplay()
    }

    static func printStock(in c:CGContext,rect:CGRect) {
        printStock(in:c,rect:rect,honey:false)
    }
    static func printStock(in c:CGContext,rect:CGRect,honey:Bool) {
        c.saveGState();defer{c.restoreGState()}
        c.clip(to:rect)
        Pulp.printPaper(in:c,rect:rect,origin:.zero,unit:1,
                        page:honey ? Sheet.honey.rawValue:Sheet.pearl.rawValue)
    }
    override func draw(_ rect:CGRect) {
        guard let c=UIGraphicsGetCurrentContext() else{return}
        let printRect=field ?? bounds
        let unit=printRect.width/(PrintFit.wide(layout) ? 976:640)
        Pulp.printPaper(in:c,rect:bounds,origin:printRect.origin,unit:unit,page:design.page)
        guard !missing.isEmpty else{return}

        c.saveGState();defer{c.restoreGState()}
        missing.addClip()
        if design.page == Sheet.treats.rawValue {
            DeckScene.teaGarden[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.invitations.rawValue {
            DeckScene.writingDesk[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.tour.rawValue {
            Twilight.underlays[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.honey.rawValue {
            DeckScene.garden[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Scrapbook.shellPage {
            DeckScene.reef[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.pearl.rawValue {
            DeckScene.palace[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.berry.rawValue {
            DeckScene.orchard[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.star.rawValue {
            DeckScene.campsite[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.party.rawValue {
            DeckScene.parade[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.ballroom.rawValue {
            DeckScene.ballroom[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else if design.page == Sheet.fair.rawValue {
            DeckScene.midway[PrintFit.wide(layout) ? 1:0].draw(in:bounds)
        } else {
            UIColor(hex:Pulp.backing).setFill()
            c.fill(bounds)
        }
        Pulp.tile(Pulp.fibresBacking,over:bounds,origin:printRect.origin,unit:unit)

        // Extend the shadow caster beyond the card. Bias the light from
        // above so the top lip shades more liner than the bottom lip.
        let caster=UIBezierPath(rect:bounds.insetBy(dx:-18*unit,dy:-18*unit))
        caster.append(missing)
        caster.usesEvenOddFillRule=true
        c.setShadow(offset:CGSize(width:0.85*unit,height:3*unit),blur:6.5*unit,
                    color:UIColor(hex:0x372236).withAlphaComponent(0.36).cgColor)
        UIColor(hex:Pulp.paper).setFill()
        caster.fill()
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
        v.fitEmboss(artRect,rotation:rotation,fitted:fitted)
        v.calmReflection()
        if foil {v.gild()}
        return v
    }
}
