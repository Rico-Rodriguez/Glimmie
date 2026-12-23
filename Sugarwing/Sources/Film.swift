import UIKit

// Measure the actual printed alpha after rotation and layout, including small
// companion illustrations. There is deliberately no puzzle path in this API.
struct Film {
    let rim:CGImage
    let inset:CGFloat

    init(ink:CGImage) {
        // Leave room outside the slot's bounds for a full-width weld.
        let scale=256.0/Double(max(ink.width,ink.height))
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
                let gap=radius+0.5-d[i]
                let alpha:Float
                if gap<0 {alpha=0}
                else if gap<1.25 {alpha=0.34*min(1,gap*2)}
                else if gap<2.35 {alpha=0.38}
                else {alpha=0.105}
                let a=Int(255*alpha)
                g[j]=UInt8(gap<1.25 ? a*56/255:a*241/255)
                g[j+1]=UInt8(gap<1.25 ? a*47/255:a*250/255)
                g[j+2]=UInt8(gap<1.25 ? a*68/255:a)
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
