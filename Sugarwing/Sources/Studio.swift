import MetalKit
import simd
import UIKit

/// Radiance is linear, including values above display white. Keep the same
/// incident lighting on the paper, maple, ink and crumpled foil.
final class Studio {
    let room:MTLTexture
    let post:MTLRenderPipelineState
    let bake:MTLComputePipelineState

    init?(_ gpu:MTLDevice,_ lib:MTLLibrary) {
        let spec=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba16Float,width:256,height:128,mipmapped:true)
        spec.storageMode = .shared
        spec.mipmapLevelCount=7
        spec.usage = .shaderRead
        guard let url=Bundle.main.url(forResource:"studio",withExtension:"ibl",subdirectory:"Media"),
              let data=try? Data(contentsOf:url),data.count==349504,
              let map=gpu.makeTexture(descriptor:spec) else{return nil}
        data.withUnsafeBytes { bytes in
            var offset=0
            for level in 0..<spec.mipmapLevelCount {
                let w=spec.width >> level,h=spec.height >> level
                map.replace(region:MTLRegionMake2D(0,0,w,h),mipmapLevel:level,
                            withBytes:bytes.baseAddress!.advanced(by:offset),bytesPerRow:w*8)
                offset+=w*h*8
            }
        }
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"screenVertex")
        d.fragmentFunction=lib.makeFunction(name:"studioResolve")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm
        d.colorAttachments[1].pixelFormat = .bgra8Unorm
        guard let resolve=try? gpu.makeRenderPipelineState(descriptor:d),
              let flat=lib.makeFunction(name:"stockLighting"),
              let fixed=try? gpu.makeComputePipelineState(function:flat) else{return nil}
        room=map;post=resolve;bake=fixed
    }
}

/// Translation of a surface in the window is already undone by its local
/// texture coordinates. Only the shutter needs that motion in screen space.
struct Shutter {
    private var previous:CGPoint?
    private var timestamp:Double=0
    mutating func sample(_ point:CGPoint,at time:Double)->SIMD2<Float> {
        let dt=time-timestamp
        defer {previous=point;timestamp=time}
        guard let old=previous,dt>0,dt<0.1 else{return .zero}
        let delta=SIMD2<Float>(Float(point.x-old.x),Float(point.y-old.y))
        let distance=simd_length(delta)
        guard distance<110 else{return .zero}
        let speed=distance/Float(max(dt,1.0/120))
        guard speed>130 else{return .zero}
        return delta*(min(3.2,(speed-130)/420)/distance)
    }
}

final class StudioFrame {
    private var scene:MTLTexture?
    private var z:MTLTexture?
    private var history=[MTLTexture]()
    private var index=0
    private var signature:UInt64?
    private var shutter=Shutter()
    private var phase=0
    private var last:Double=0
    private var settings=SIMD4<Float>.zero
    private(set) var needsSample=false

    func reset(){
        scene=nil;z=nil;history.removeAll()
        signature=nil;shutter=Shutter();phase=0;index=0
    }
    func begin(_ engine:PuffEngine,_ cmd:MTLCommandBuffer,_ target:MTLTexture,depth:Bool,
               anchor:CGPoint,signature key:UInt64,reduce:Bool,deforming:Bool=false)->MTLRenderCommandEncoder? {
        let w=target.width,h=target.height
        let temporal = !reduce && !ProcessInfo.processInfo.isLowPowerModeEnabled
        let count=temporal ? 2:1
        if scene?.width != w || scene?.height != h || history.count != count {
            reset()
            func texture(_ format:MTLPixelFormat)->MTLTexture? {
                let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:w,height:h,mipmapped:false)
                d.storageMode = .private
                d.usage = format == .depth32Float ? .renderTarget:[.renderTarget,.shaderRead]
                return engine.device.makeTexture(descriptor:d)
            }
            scene=texture(.rgba16Float)
            if depth {z=texture(.depth32Float)}
            history=(0..<count).compactMap{_ in texture(.bgra8Unorm)}
        }
        guard let scene,history.count==count,(!depth || z != nil) else{reset();return nil}
        let pass=MTLRenderPassDescriptor()
        let color=pass.colorAttachments[0]!
        color.texture=scene;color.loadAction = .clear;color.storeAction = .store
        color.clearColor=MTLClearColorMake(0,0,0,0)
        if depth {
            pass.depthAttachment.texture=z
            pass.depthAttachment.loadAction = .clear
            pass.depthAttachment.storeAction = .dontCare
            pass.depthAttachment.clearDepth=1
        }
        guard let encoder=cmd.makeRenderCommandEncoder(descriptor:pass) else{return nil}
        let now=CACurrentMediaTime()
        let same=signature==key
        let motion=shutter.sample(anchor,at:now)
        let valid=temporal && same && now-last<0.12
        let blur=valid ? motion:SIMD2<Float>.zero
        let weight:Float=valid && !deforming ? 0.42:0
        settings=SIMD4(blur.x,blur.y,weight,temporal ? 1:0)
        // Four subpixel phases converge on an idle surface, then sleep.
        // The tear has its own frame clock and a non-rigid silhouette.
        if !same {phase=0}
        signature=key;last=now
        let samples:[SIMD2<Float>]=[[-0.25,0.125],[0.125,0.25],[0.25,-0.125],[-0.125,-0.25]]
        var jitter=SIMD2<Float>.zero
        if temporal && !deforming {
            jitter=samples[phase%4]*SIMD2(2/Float(w),2/Float(h))
        }
        phase+=1
        needsSample=temporal && !deforming && (phase<4 || blur != .zero)
        encoder.setVertexBytes(&jitter,length:MemoryLayout<SIMD2<Float>>.stride,index:1)
        encoder.setFragmentTexture(engine.studio.room,index:2)
        return encoder
    }

    func resolve(_ engine:PuffEngine,_ cmd:MTLCommandBuffer,_ drawable:CAMetalDrawable){
        let pass=MTLRenderPassDescriptor()
        let next=(index+1)%history.count
        pass.colorAttachments[0].texture=drawable.texture
        pass.colorAttachments[1].texture=history[next]
        for i in 0...1 {
            pass.colorAttachments[i].loadAction = .dontCare
            pass.colorAttachments[i].storeAction = .store
        }
        guard let e=cmd.makeRenderCommandEncoder(descriptor:pass) else{return}
        e.setRenderPipelineState(engine.studio.post)
        e.setFragmentTexture(scene,index:0)
        e.setFragmentTexture(history.count==1 ? scene:history[index],index:1)
        e.setFragmentBytes(&settings,length:MemoryLayout<SIMD4<Float>>.stride,index:0)
        e.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        e.endEncoding()
        index=next
        cmd.present(drawable);cmd.commit()
    }
}
