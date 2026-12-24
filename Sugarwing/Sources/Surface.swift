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
            for index in 0..<3600 {
                let bright=index%2==0
                let color:UIColor=bright ? .white:UIColor(hex:0x473850)
                c.setFillColor(color.withAlphaComponent(0.025+unit()*0.105).cgColor)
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
    static let stockHoney:UIImage = StudioPrint.render(rawStock(0xfffcf2),.paper)
    private static func rawStock(_ base:Int)->UIImage {
        let size=CGSize(width:74,height:74)
        let format=UIGraphicsImageRendererFormat()
        format.scale=3;format.opaque=true
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            let c=renderer.cgContext
            let rect=CGRect(origin:.zero,size:size)
            UIColor(hex:base).setFill();c.fill(rect)
            fibres.draw(at:.zero)
            c.setLineWidth(1.05);c.setLineCap(.round);c.setLineJoin(.round)
            c.setStrokeColor(UIColor(hex:0x987848).withAlphaComponent(0.39).cgColor)
            let offsets:[CGFloat]=[12,49,30,66]
            let angles:[CGFloat]=[-0.52,0.28,0.41,-0.33]
            for i in 0..<4 {
                c.saveGState()
                c.translateBy(x:offsets[i],y:i<2 ? 16:53)
                c.rotate(by:angles[i])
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
                c.strokePath();c.restoreGState()
            }
        }
    }
}

// The sheet is always bare until a sticker is earned. A single pressed
// recess shows the area to fill, without revealing the seams unless asked.
final class ReleasePaper:UIView {
    static let liner=[0xbeb4aa,0xc7beb4,0xbfb5aa,0xb3a89f]
    // Ghost seats (Honey Hollow only): an empty seat keeps a pale
    // print of its own piece on the liner cream, the way a real
    // sticker sheet shows what belongs there. Alpha is per slot;
    // the cat in the comb (83) sits denser than the rest.
    static let ghostAlphaDefault:CGFloat = 0.55
    static let ghostAlpha:[Int:CGFloat] = [83:0.70]
    private struct GhostSeat { let path:UIBezierPath; let frame:CGRect; let image:UIImage; let alpha:CGFloat }
    private var ghostSeats=[GhostSeat]()
    private(set) var active=Set<Int>()
    private(set) var missing = UIBezierPath()
    private var remaining:Set<Int>?
    var design=PackDesign(4)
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
            // Ghosts rebuild exactly when the missing set rebuilds,
            // and only on the Honey Hollow sheet; every other sheet
            // keeps the flat liner fill below, untouched.
            if design.page == Sheet.honey.rawValue {
                ghostSeats=open.compactMap { id in
                    guard let well=slots[id] else{return nil}
                    return GhostSeat(path:path(well),frame:well.frame,image:well.ghostImage,
                                     alpha:Self.ghostAlpha[id] ?? Self.ghostAlphaDefault)
                }
            } else {
                ghostSeats=[]
            }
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
        let stock=honey ? Pulp.stockHoney:Pulp.stock
        let step=stock.size.width
        for y in stride(from:floor(rect.minY/step)*step,to:rect.maxY,by:step) {
            for x in stride(from:floor(rect.minX/step)*step,to:rect.maxX,by:step) {
                stock.draw(at:CGPoint(x:x,y:y))
            }
        }
    }
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        Self.printStock(in:c,rect:bounds,honey:design.page == Sheet.honey.rawValue)
        guard !missing.isEmpty else{return}
        // The unfilled page is one flat sheet of liner. Nothing is
        // printed, tinted or shaded into the gaps: the stickers
        // themselves are the picture, the page under them stays plain.
        // Honey Hollow is the one exception: its seats carry the
        // ghost print of the piece that belongs there (see showGroup).
        if ghostSeats.isEmpty {
            c.saveGState()
            missing.addClip()
            UIColor(hex:Self.liner[1]).setFill();c.fill(bounds)
            c.restoreGState()
        } else {
            for seat in ghostSeats {
                c.saveGState()
                seat.path.addClip()
                UIColor(hex:0xf8f0da).setFill();c.fill(seat.path.bounds)
                c.setAlpha(seat.alpha)
                seat.image.draw(in:seat.frame)
                c.restoreGState()
            }
        }
        let rim=UIBezierPath(rect:bounds)
        rim.append(missing);rim.usesEvenOddFillRule=true
        UIColor(hex:0x453e3b).withAlphaComponent(0.32).setStroke()
        missing.lineWidth=0.6
        // Stroke just the exposed cut, never internal lines between blanks.
        c.saveGState()
        rim.addClip()
        missing.stroke()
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
        if foil {v.gild()}
        return v
    }
}
