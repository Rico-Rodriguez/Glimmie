import UIKit

// The sheet is always bare until a sticker is earned. A single pressed
// recess shows the area to fill, without revealing the seams unless asked.
final class ReleasePaper:UIView {
    private(set) var active=Set<Int>()
    var tint=UIColor(hex:0x0c7882)
    private var entire=UIBezierPath()
    private var pocket=UIBezierPath()
    private var seams=[UIBezierPath]()
    func showGroup(_ ids:[Int],slots:[Int:Well],outlines:Bool){
        let next=Set(ids)
        if entire.isEmpty {
            entire.usesEvenOddFillRule=true
            for well in slots.values {
                let edge=UIBezierPath(cgPath:well.edge.cgPath)
                edge.apply(CGAffineTransform(translationX:well.frame.minX,y:well.frame.minY))
                entire.append(edge)
            }
        } else if next==active && outlines == !seams.isEmpty {return}
        active=next
        let shape=UIBezierPath()
        seams=[]
        for id in ids {
            guard let well=slots[id] else{continue}
            let edge=UIBezierPath(cgPath:well.edge.cgPath)
            edge.apply(CGAffineTransform(translationX:well.frame.minX,y:well.frame.minY))
            shape.append(edge)
            if outlines {seams.append(edge)}
        }
        shape.usesEvenOddFillRule=true
        pocket=shape
        setNeedsDisplay()
    }
    private static let fibres:UIImage = {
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
    override func draw(_ rect:CGRect){
        let c=UIGraphicsGetCurrentContext()!
        func wash(_ colors:[Int]){
            let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{UIColor(hex:$0).cgColor} as CFArray,locations:nil)!
            c.drawLinearGradient(gradient,start:.zero,end:CGPoint(x:bounds.maxX*0.6,y:bounds.maxY),options:[.drawsAfterEndLocation])
            UIColor(patternImage:Self.fibres).setFill()
            c.fill(bounds)
        }
        wash([0xfff6dd,0xf4fff7,0xffefd0])
        tint.withAlphaComponent(0.075).setFill();c.fill(bounds)
        let pitch=(min(bounds.width,bounds.height)/8).clamped(34,60)
        let emboss=UIBezierPath()
        for j in 0...Int(bounds.height/pitch) {
            for i in 0...Int(bounds.width/pitch) {
                let x=(CGFloat(i)+(j%2==0 ? 0.25:0.75))*pitch
                let y=(CGFloat(j)+0.5)*pitch
                let r:CGFloat=(i+j*3)%4==0 ? pitch*0.125:pitch*0.056
                emboss.move(to:CGPoint(x:x,y:y-r))
                for k in 0..<4 {
                    let a=CGFloat(k)*CGFloat.pi*0.5
                    let b=a+CGFloat.pi*0.25
                    emboss.addQuadCurve(to:CGPoint(x:x+r*cos(a),y:y+r*sin(a)),controlPoint:CGPoint(x:x+r*0.18*sin(b),y:y-r*0.18*cos(b)))
                }
                emboss.close()
            }
        }
        UIColor(hex:0xdab584).withAlphaComponent(0.38).setFill();emboss.fill()
        let trim=UIBezierPath(roundedRect:bounds.insetBy(dx:5,dy:5),cornerRadius:5)
        UIColor(hex:0xcba477).withAlphaComponent(0.59).setStroke()
        c.saveGState();c.setLineDash(phase:0,lengths:[2,3]);trim.stroke();c.restoreGState()
        // This substrate stays in place even when every piece is loose
        // or the last hand has landed. Only the light pool can change.
        c.saveGState()
        entire.addClip()
        wash([0xb7b1a2,0xd1cbbb,0xc2b9a9,0xb1aa9f])
        tint.withAlphaComponent(0.145).setFill();c.fill(bounds)
        UIColor.white.withAlphaComponent(0.085).setFill()
        pocket.fill()
        c.setShadow(offset:CGSize(width:1,height:2),blur:4,color:UIColor(hex:0x312c36).withAlphaComponent(0.84).cgColor)
        let rim=UIBezierPath(rect:bounds)
        rim.append(entire);rim.usesEvenOddFillRule=true
        UIColor.black.setFill();rim.fill()
        c.restoreGState()
        if !seams.isEmpty {
            c.saveGState();c.setLineDash(phase:0,lengths:[4,3])
            UIColor(hex:0xfff9da).withAlphaComponent(0.88).setStroke()
            for seam in seams {seam.lineWidth=1.3;seam.stroke()}
            c.restoreGState()
        }
    }
}

// Derive a rounded edge from the printed character's own alpha. Distance
// increases inward until the vinyl flattens. Opposing lights are rendered
// once per character, then cross-faded as the phone tilts.
struct Relief {
    let depth:[UInt8]
    let side:Int
    let left:UIImage
    let right:UIImage
    static let all=IndexedAssets<Relief>(Art.names.count){ Relief(Art.stickers[$0]) }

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
                distance[i]=min(straight,diagonal,30)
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
        var z=distance.map { d -> Float in
            let u=min(1,d/14),crown=min(1,d/30)
            return 0.72*sqrt(max(0,u*(2-u))) + 0.28*crown*(2-crown)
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
    func makePiece(_ frame:CGRect)->Vinyl {
        let v=Vinyl(id,frame,image:printFace)
        v.fitEmboss(artRect,rotation:rotation)
        return v
    }
}
