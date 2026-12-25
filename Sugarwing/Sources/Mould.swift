import UIKit
import simd

// A print has one artwork ID in the album, and a distinct fitted shape on
// each side of the book. Never reuse a cached normal map across those poses.
enum Mould {
    static let count = Art.names.count * 3
    static func key(_ art:Int, wide:Bool) -> Int {
        art + Art.names.count * (wide ? 2 : 1)
    }
    private static let grids:[Int:Data] = {
        var result=[Int:Data]()
        for (layout,sheet) in PrintFit.lines.enumerated() {
            for cell in sheet.values {
                result[key(cell.art,wide:PrintFit.wide(layout))]=cell.uv
            }
        }
        return result
    }()
    static let images=IndexedAssets<UIImage>(count) { key in
        let source=Art.stickers[key % Art.names.count]
        guard key >= Art.names.count,!Twilight.ids.contains(key % Art.names.count) else{return source}
        return sample(source.cgImage!,grids[key]!)
    }

    // The inverse mesh was fitted jointly with adjacent subjects offline.
    // Interpolate premultiplied ink once at load, never in a drag callback.
    private static func sample(_ image:CGImage,_ data:Data)->UIImage {
        let n=image.width,side=49
        precondition(data.count==side*side*4 && image.height==n)
        let grid:[SIMD2<Float>]=data.withUnsafeBytes { bytes in
            (0..<(side*side)).map { i in
                let pair=bytes.loadUnaligned(fromByteOffset:4*i,as:SIMD2<Int16>.self)
                return SIMD2<Float>(pair) * (Float(n)/16384) - SIMD2<Float>(repeating:0.5)
            }
        }
        let ctx=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,
            space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        ctx.clear(CGRect(x:0,y:0,width:n,height:n))
        let output=ctx.data!.assumingMemoryBound(to:SIMD4<UInt8>.self)
        let provider=image.dataProvider!.data!
        defer {withExtendedLifetime(provider) {}}
        let input=UnsafeRawPointer(CFDataGetBytePtr(provider)!).assumingMemoryBound(to:SIMD4<UInt8>.self)
        let pitch=image.bytesPerRow/4
        let step=Float(side-1)/Float(n)
        for y in 0..<n {
            let gy=(Float(y)+0.5)*step, row=Int(gy)*side
            let fy=gy-Float(Int(gy))
            for x in 0..<n {
                let gx=(Float(x)+0.5)*step,k=row+Int(gx)
                let fx=gx-Float(Int(gx))
                let a=grid[k]+(grid[k+1]-grid[k])*fx
                let b=grid[k+side]+(grid[k+side+1]-grid[k+side])*fx
                let uv=a+(b-a)*fy
                guard uv.x>=0,uv.y>=0,uv.x<Float(n-1),uv.y<Float(n-1) else{continue}
                let u=Int(uv.x),v=Int(uv.y),i=v*pitch+u
                let dx=uv.x-Float(u),dy=uv.y-Float(v)
                let p=SIMD4<Float>(input[i]),q=SIMD4<Float>(input[i+pitch])
                let top=p+(SIMD4<Float>(input[i+1])-p)*dx
                let bottom=q+(SIMD4<Float>(input[i+pitch+1])-q)*dx
                output[y*n+x]=SIMD4<UInt8>((top+(bottom-top)*dy).rounded(.toNearestOrEven))
            }
        }
        return UIImage(cgImage:ctx.makeImage()!)
    }
}
