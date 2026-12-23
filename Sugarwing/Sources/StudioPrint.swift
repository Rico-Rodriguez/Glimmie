import MetalKit
import UIKit

// Immutable surfaces are lit once, off the animation clock. Coalesce
// repeated visits to the album and keep the original print as a fallback.
enum StudioPrint {
    enum Stock:UInt32 {case maple,paper,foil}
    private static let worker=DispatchQueue(label:"sugarwing.print",qos:.userInitiated)
    private static let cache=NSCache<NSString,UIImage>()

    static func illuminate(_ image:UIImage,as stock:Stock,key:String?=nil,
                           apply:@escaping (UIImage)->Void) {
        if let key,let lit=cache.object(forKey:key as NSString) {apply(lit);return}
        worker.async {
            let output:UIImage
            if let key,let lit=cache.object(forKey:key as NSString) {
                output=lit
            } else {
                output=render(image,stock,thumbnail:key?.hasPrefix("pack")==true)
                if let key {cache.setObject(output,forKey:key as NSString)}
            }
            DispatchQueue.main.async {apply(output)}
        }
    }
    @MainActor static func cover(_ id:Int,saturation:CGFloat=1)->UIImageView {
        let image=Art.packets[PackDesign(id).index]
        func toned(_ image:UIImage)->UIImage {
            guard saturation<1 else{return image}
            let format=UIGraphicsImageRendererFormat()
            format.scale=1;format.opaque=true
            let size=CGSize(width:320,height:480)
            return UIGraphicsImageRenderer(size:size,format:format).image{ output in
                let r=CGRect(origin:.zero,size:size)
                image.draw(in:r)
                output.cgContext.setBlendMode(.saturation)
                UIColor.gray.withAlphaComponent(1-saturation).setFill()
                output.cgContext.fill(r)
            }
        }
        let view=UIImageView(image:toned(image))
        illuminate(image,as:.foil,key:"pack-\(id)") { [weak view] lit in view?.image=toned(lit) }
        return view
    }

    // Only immutable stock uses readback. Moving faces, zoom and the tear
    // always stay on the GPU. The shared 222px fibre tile is warmed at launch.
    static func render(_ image:UIImage,_ stock:Stock,thumbnail:Bool=false)->UIImage {
        guard let engine=PuffEngine.shared,let cg=image.cgImage,
              let input=try? MTKTextureLoader(device:engine.device).newTexture(cgImage:cg,options:[.SRGB:false]) else{return image}
        let scale=thumbnail ? min(1,320.0/Double(cg.width)):1
        let w=Int(Double(cg.width)*scale),h=Int(Double(cg.height)*scale)
        let spec=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:w,height:h,mipmapped:false)
        spec.usage = .shaderWrite;spec.storageMode = .shared
        guard let output=engine.device.makeTexture(descriptor:spec),let cmd=engine.queue.makeCommandBuffer(),
              let e=cmd.makeComputeCommandEncoder() else{return image}
        let kernel=engine.studio.bake
        e.setComputePipelineState(kernel)
        e.setTexture(input,index:0);e.setTexture(output,index:1);e.setTexture(engine.studio.room,index:2)
        var kind=stock.rawValue
        e.setBytes(&kind,length:4,index:0)
        e.dispatchThreadgroups(MTLSize(width:(w+7)/8,height:(h+7)/8,depth:1),
                               threadsPerThreadgroup:MTLSize(width:8,height:8,depth:1))
        e.endEncoding();cmd.commit();cmd.waitUntilCompleted()
        guard cmd.status == .completed,
              let bitmap=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                    space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue),
              let pixels=bitmap.data else{return image}
        output.getBytes(pixels,bytesPerRow:w*4,from:MTLRegionMake2D(0,0,w,h),mipmapLevel:0)
        guard let result=bitmap.makeImage() else{return image}
        return UIImage(cgImage:result,scale:image.scale,orientation:.up)
    }
}
