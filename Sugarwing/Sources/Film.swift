import UIKit

// Measure the actual printed alpha after rotation and layout.
// There is deliberately no puzzle path in this API.
struct Film {
    let rim:CGImage
    let inset:CGFloat
    // Grid pixels per ink pixel of the rim measurement, exposed
    // so tests can rebuild the rim's geometry exactly.
    let gridScale:Double

    init(ink:CGImage,resolution:CGFloat=256) {
        // Leave room outside the slot's bounds for a full-width weld.
        // Honey faces measure their rim on a 768 grid (1.25 spec
        // R5) so the bevel registers to the print within a point
        // at face scale; other sheets keep the 256 grid.
        let scale=Double(resolution)/Double(max(ink.width,ink.height))
        gridScale=scale
        let w=Int((Double(ink.width)*scale).rounded())
        let h=Int((Double(ink.height)*scale).rounded())
        let pad=Int(ceil(Double(w)*0.065))+2
        inset=CGFloat(pad)/CGFloat(w)
        let stride=w+2*pad, rows=h+2*pad
        func bitmap()->CGContext {
            CGContext(data:nil,width:stride,height:rows,bitsPerComponent:8,bytesPerRow:4*stride,
                      space:CGColorSpaceCreateDeviceRGB(),
                      bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        }
        let glass=bitmap()
        glass.draw(ink,in:CGRect(x:pad,y:pad,width:w,height:h))
        let g=glass.data!.assumingMemoryBound(to:UInt8.self)
        var first=stride,last=0
        var d=[Float](repeating:1000,count:rows*stride)
        // Eight-neighbour distance to the closest printed pixel. Account
        // for the diagonal approximation in the midpoint of the 4–6% band.
        for y in 1..<(rows-1) {
            for x in 1..<(stride-1) {
                let i=y*stride+x
                if g[4*i+3]>=128 {
                    d[i]=0; first=min(first,x);last=max(last,x)
                } else {
                    let straight=min(d[i-1],d[i-stride])+1
                    let diagonal=min(d[i-stride-1],d[i-stride+1])+1.4142
                    d[i]=min(straight,diagonal)
                }
            }
        }
        let width=Float(max(1,last-first+1))
        let radius=width*0.048
        for y in (1..<(rows-1)).reversed() {
            for x in (1..<(stride-1)).reversed() {
                let i=y*stride+x, j=4*i
                let straight=min(d[i+1],d[i+stride])+1
                let diagonal=min(d[i+stride-1],d[i+stride+1])+1.4142
                d[i]=min(d[i],straight,diagonal)
                // 1.25 spec R5: the bevel band outside the ink
                // fades over 0.45 of the old radius, so the weld
                // hugs the print instead of haloing past it.
                let band=radius*0.45
                let gap=band+0.5-d[i]
                // Clear bevel, with light strongest on the ink side and
                // fading outwards. Never draw a second closed keyline.
                let light=max(0,min(1,gap/max(1,band)))
                let a=gap<0 ? 0:Int(3+light*26)
                g[j]=UInt8(a*238/255)
                g[j+1]=UInt8(a*248/255)
                g[j+2]=UInt8(a)
                g[j+3]=UInt8(a)
            }
        }
        rim=glass.makeImage()!
    }

    func frame(in rect:CGRect)->CGRect {
        let pad=rect.width*inset
        return rect.insetBy(dx:-pad,dy:-pad)
    }
}
