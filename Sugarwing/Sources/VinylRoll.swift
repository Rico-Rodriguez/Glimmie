import Foundation

// One material for the entire sheet. No print, slot, pack or orientation
// enters the shader. Distances and contact dimensions are in sheet units.
enum VinylRoll {
    private static let radius:CGFloat=5
    // Keep the print shadow local to the ink. Scaling it indefinitely
    // with the artwork darkens even wide gutters on large cuts.
    static func inkContact(edge:CGFloat,unit:CGFloat)->(offset:CGFloat,blur:CGFloat) {
        let blur=min(edge*0.009,unit*0.8)
        return (blur*2/9,blur)
    }
    static let backing=0x685363
    static let bridge=0x786170
    static let shadow=0x372236
    static let opacity:CGFloat=0.4
    static func shadowOffset(unit:CGFloat)->CGSize {CGSize(width:0.24*unit,height:0.46*unit)}
    static func shadowBlur(unit:CGFloat)->CGFloat {1.44*unit}

    // RGB transmission through the vinyl, light reflected off it and
    // geometric coverage. These values do not depend on the underlying ink.
    struct Sample {
        let transmission,tint,white,contact,coverage:Float
        static let outside=Sample(transmission:0,tint:0,white:0,contact:0,coverage:0)
        func composite(_ pixels:UnsafeMutableBufferPointer<UInt8>,at p:Int) {
            func channel(_ c:Int,_ cool:Float,_ dark:Float)->UInt8 {
                let value=transmission*Float(pixels[p+c])+cool*tint+white+contact*dark
                return UInt8(min(255,value*coverage+0.5))
            }
            pixels[p]=channel(0,87,52)
            pixels[p+1]=channel(1,69,36)
            pixels[p+2]=channel(2,100,53)
            pixels[p+3]=UInt8(255*coverage+0.5)
        }
    }

    // Exact distance to the continuous segments, limited to a narrow band.
    // Crossings supply the sign, including in concavities and at shared tips.
    private static func field(_ points:[CGPoint],_ w:Int,_ h:Int,_ band:Float)->[Float] {
        var d=[Float](repeating:band*band,count:w*h)
        var parity=[UInt8](repeating:0,count:w*h)
        var a=points.last!
        for b in points {
            let x=Float(a.x)-0.5,y=Float(a.y)-0.5
            let u=Float(b.x)-0.5,v=Float(b.y)-0.5
            a=b
            let dx=u-x,dy=v-y
            let length2=dx*dx+dy*dy
            if length2==0 {continue}
            let ix=1/length2
            let left=max(0,Int(min(x,u)-band)), right=min(w,Int(max(x,u)+band)+1)
            let top=max(0,Int(min(y,v)-band)), bottom=min(h,Int(max(y,v)+band)+1)
            for j in top..<bottom {
                let row=j*w, py=Float(j)-y
                if (y>Float(j)) != (v>Float(j)) {
                    let cross=max(0,Int(ceil(x+py*dx/dy)))
                    if cross<w {parity[row+cross] ^= 1}
                }
                for i in left..<right {
                    let px=Float(i)-x
                    let t=max(0,min(1,(px*dx+py*dy)*ix))
                    let ax=px-t*dx,ay=py-t*dy
                    d[row+i]=min(d[row+i],ax*ax+ay*ay)
                }
            }
        }
        for j in 0..<h {
            var inside:UInt8=0
            for k in j*w..<(j+1)*w {
                inside ^= parity[k]
                d[k]=d[k].squareRoot()*(inside==1 ? 1 : -1)
            }
        }
        return d
    }

    // Stream samples into the renderer. Skip the level interior (identity)
    // and avoid retaining an additional RGBA overlay per sticker.
    static func rasterize(width w:Int,height h:Int,points:[CGPoint],pixelsPerUnit:CGFloat,
                          emit:(Int,Sample)->Void) {
        let radius=Float(Self.radius*pixelsPerUnit)
        precondition(w>1 && h>1 && points.count>=3 && radius>0)
        let step=max(1,Int((radius*0.14).rounded()))
        let d=field(points,w,h,radius+Float(step)+2)
        func smooth(_ x:Float)->Float {
            let t=max(0,min(1,x))
            return t*t*(3-2*t)
        }
        for j in 0..<h {
            let top=max(0,j-step),bottom=min(h-1,j+step)
            for i in 0..<w {
                let k=j*w+i,p=k*4
                let distance=d[k]
                // Retain the five-unit curvature through the reflection, then
                // ease the dim shoulder to clear stock by 3.25 sheet units.
                if distance>=radius*0.65 {continue}
                if distance <= -0.75 {
                    emit(p,.outside)
                    continue
                }
                let coverage=smooth(0.5+distance/1.5)
                let left=max(0,i-step),right=min(w-1,i+step)
                // The slope of a quarter ellipse goes vertical at the foot
                // and joins the level print with zero slope at the shoulder.
                let nx=(d[j*w+left]-d[j*w+right])/Float(right-left)
                let ny=(d[top*w+i]-d[bottom*w+i])/Float(bottom-top)
                let light=max(-1,min(1,-0.48*nx-0.877*ny))
                let t=max(0,distance/radius)
                let slope=0.66*(1-t)
                let n=slope/(slope*slope+t*(2-t)).squareRoot()
                let foot=1-smooth(t/0.125)
                let roll=(1-t)*(1-t)
                // Broad skylight, a reflected strip softbox and a weaker
                // return from the board on the side facing away from it.
                let shoulder=1-smooth((t-0.45)/0.20)
                let shade=(roll*(0.42-0.19*light)+0.12*n*n)*shoulder
                let spec=1-smooth(abs(n-0.56)/0.235)
                let bounce=1-smooth(abs(n-0.715)/0.145)
                let gloss=((0.26+0.71*max(0,light))*spec + 0.42*bounce*max(0,-light))*shoulder
                let contact=0.72*foot
                let tint=shade*(1-gloss)*(1-contact)
                let base=(1-shade)*(1-gloss)*(1-contact)
                let white=255*gloss*(1-contact)
                emit(p,Sample(transmission:base,tint:tint,white:white,contact:contact,coverage:coverage))
            }
        }
    }

    // Render onto any opaque stock in premultiplied RGBA. Fractional
    // coverage is applied once, after the stock and lights are combined.
    static func render(_ pixels:UnsafeMutableBufferPointer<UInt8>,width:Int,height:Int,
                       points:[CGPoint],pixelsPerUnit:CGFloat) {
        precondition(pixels.count==4*width*height)
        rasterize(width:width,height:height,points:points,pixelsPerUnit:pixelsPerUnit) {
            $1.composite(pixels,at:$0)
        }
    }
}

#if canImport(UIKit)
import UIKit

extension VinylRoll {
    @MainActor static func present(_ print:UIImage,cut:UIBezierPath,bounds:CGRect,unit:CGFloat)->UIImage {
        guard let image=print.cgImage else{return print}
        // Use a known RGBA byte order independent of the renderer's native
        // pixel format. No path clips, additional masks or strokes after this.
        let w=image.width,h=image.height
        let rgba=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                           space:CGColorSpaceCreateDeviceRGB(),
                           bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue |
                                      CGBitmapInfo.byteOrder32Big.rawValue)!
        rgba.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
        var points=[CGPoint]()
        // CALayer stretches the entire raster to bounds. Compensate for
        // integral short-axis rounding so neighbouring edges stay coincident.
        let sx=CGFloat(w)/bounds.width,sy=CGFloat(h)/bounds.height
        cut.cgPath.applyWithBlock { element in
            let e=element.pointee
            if e.type == .moveToPoint || e.type == .addLineToPoint {
                points.append(CGPoint(x:e.points[0].x*sx,y:e.points[0].y*sy))
            }
        }
        let bytes=rgba.data!.assumingMemoryBound(to:UInt8.self)
        render(UnsafeMutableBufferPointer(start:bytes,count:w*h*4),width:w,height:h,
               points:points,pixelsPerUnit:unit*print.scale)
        return UIImage(cgImage:rgba.makeImage()!,scale:print.scale,orientation:.up)
    }
}
#endif
