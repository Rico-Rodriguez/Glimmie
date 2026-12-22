import MetalKit
import UIKit

final class Foil:MTKView {
    private let queue:MTLCommandQueue
    private let pipeline:MTLRenderPipelineState
    private let texture:MTLTexture
    private var params=[Float](repeating:0,count:8)
    private static let shader:MTLRenderPipelineState? = {
        guard let gpu=PuffEngine.shared?.device,let lib=gpu.makeDefaultLibrary() else{return nil}
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"foilVertex")
        d.fragmentFunction=lib.makeFunction(name:"foilFragment")
        d.colorAttachments[0].pixelFormat = .bgra8Unorm
        return try? gpu.makeRenderPipelineState(descriptor:d)
    }()
    init?(_ image:UIImage,size:CGSize){
        guard let engine=PuffEngine.shared,let program=Self.shader,let cg=image.cgImage,
              let ink=try? MTKTextureLoader(device:engine.device).newTexture(cgImage:cg,options:[.SRGB:false]) else{return nil}
        texture=ink;pipeline=program;queue=engine.queue
        let extra=size.width*0.73
        let h=extra+size.height*0.145
        super.init(frame:CGRect(x:0,y:-extra,width:size.width,height:h),device:engine.device)
        params[4]=Float(size.width);params[5]=Float(size.height);params[6]=Float(extra);params[7]=Float(h)
        isPaused=true;enableSetNeedsDisplay=false;isOpaque=false
        isUserInteractionEnabled=false;backgroundColor = .clear
        clearColor=MTLClearColorMake(0,0,0,0)
        contentScaleFactor=min(2,UIScreen.main.scale)
    }
    required init(coder:NSCoder){fatalError()}
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { draw() }
    }
    func bend(_ fraction:CGFloat,_ reverse:Bool,_ strength:CGFloat){
        params[0]=Float(fraction);params[1]=reverse ? 1:0;params[2]=Float(strength)
        // Packet's display link owns the frame clock, including release.
        if window != nil { draw() }
    }
    override func draw(_ rect:CGRect){
        guard let target=currentRenderPassDescriptor,let drawable=currentDrawable,
              let cmd=queue.makeCommandBuffer(),let encoder=cmd.makeRenderCommandEncoder(descriptor:target) else{return}
        encoder.setRenderPipelineState(pipeline)
        params.withUnsafeBytes { b in encoder.setVertexBytes(b.baseAddress!,length:b.count,index:0) }
        encoder.setFragmentTexture(texture,index:0)
        encoder.drawPrimitives(type:.triangleStrip,vertexStart:0,vertexCount:386 * 8)
        encoder.endEncoding();cmd.present(drawable);cmd.commit()
    }
}
