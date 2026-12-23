import UIKit
import UIKit.UIGestureRecognizerSubclass
import MetalKit

final class PuffEngine {
    static let shared=PuffEngine()
    let device:MTLDevice
    let queue:MTLCommandQueue
    let studio:Studio
    let pipeline:MTLRenderPipelineState
    let depthState:MTLDepthStencilState
    let triangles:MTLBuffer
    let indexCount:Int
    private final class Tiles {
        let maps:(MTLTexture,MTLTexture)
        init(_ height:MTLTexture,_ ink:MTLTexture){maps=(height,ink)}
    }
    private let tiles=NSCache<NSNumber,Tiles>()
    private let cacheLock=NSLock()

    private init?(){
        guard let gpu=MTLCreateSystemDefaultDevice(),let q=gpu.makeCommandQueue(),
              let lib=gpu.makeDefaultLibrary(),let room=Studio(gpu,lib) else{return nil}
        studio=room
        let d=MTLRenderPipelineDescriptor()
        d.vertexFunction=lib.makeFunction(name:"vinylVertex")
        d.fragmentFunction=lib.makeFunction(name:"vinylFragment")
        d.depthAttachmentPixelFormat = .depth32Float
        let color=d.colorAttachments[0]!
        color.pixelFormat = .rgba16Float
        color.isBlendingEnabled=true
        color.sourceRGBBlendFactor = .one;color.sourceAlphaBlendFactor = .one
        color.destinationRGBBlendFactor = .oneMinusSourceAlpha
        color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        let z=MTLDepthStencilDescriptor()
        z.isDepthWriteEnabled=true;z.depthCompareFunction = .lessEqual
        var list=[UInt16]()
        for row in 0..<64 {
            for col in 0..<64 {
                let a=UInt16(row*65+col)
                list.append(contentsOf:[a,a+1,a+65,a+1,a+66,a+65])
            }
        }
        guard let mesh=gpu.makeBuffer(bytes:list,length:list.count*2,options:.storageModeShared),
              let ds=gpu.makeDepthStencilState(descriptor:z),
              let shader=try? gpu.makeRenderPipelineState(descriptor:d) else{return nil}
        device=gpu;queue=q;pipeline=shader;depthState=ds;triangles=mesh;indexCount=list.count
        tiles.countLimit=72
    }
    func maps(_ id:Int)->(MTLTexture,MTLTexture)? {
        // The first texture upload can race a very quick first touch.
        // Hold the lock for one texture pair, never for the whole sheet.
        cacheLock.lock();defer {cacheLock.unlock()}
        let key=NSNumber(value:id)
        if let cache=tiles.object(forKey:key){return cache.maps}
        let art=Mould.images[id].cgImage!
        let bump=Relief.all[id]
        let n=bump.side
        let spec=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:n,height:n,mipmapped:false)
        spec.storageMode = .shared
        let rgba=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba8Unorm,width:art.width,height:art.height,mipmapped:false)
        rgba.storageMode = .shared
        guard let depth=device.makeTexture(descriptor:spec),let ink=device.makeTexture(descriptor:rgba),
              let raw=art.dataProvider?.data,let ptr=CFDataGetBytePtr(raw) else{return nil}
        bump.material.withUnsafeBytes{data in
            depth.replace(region:MTLRegionMake2D(0,0,n,n),mipmapLevel:0,withBytes:data.baseAddress!,bytesPerRow:n*4)
        }
        ink.replace(region:MTLRegionMake2D(0,0,art.width,art.height),mipmapLevel:0,withBytes:ptr,bytesPerRow:art.bytesPerRow)
        tiles.setObject(Tiles(depth,ink),forKey:key)
        return (depth,ink)
    }
}

// One shared HDR buffer per surface. Draw only as the scene changes.
// The existing die-cut art is the flat fallback when Metal is unavailable.
final class PuffCanvas:MTKView {
    weak var game:Game?
    weak var held:Vinyl?
    private let engine:PuffEngine
    private let framePass=StudioFrame()
    private let isHand:Bool
    private var point=CGPoint.zero
    private var down=false
    private var compression:CGFloat=0
    private var speed:CGFloat=0
    private var previous:CFTimeInterval=0
    private var lastTilt:CGFloat = -99
    private var lastPitch:CGFloat = -99
    private var lastOffset = CGPoint.zero
    private var lastZoom:CGFloat = -99
    private var seatTime:CFTimeInterval?
    private var timer:CADisplayLink?
    init?(_ game:Game,parent:UIView,held:Vinyl?=nil) {
        guard let renderer=PuffEngine.shared else{return nil}
        engine=renderer;self.game=game;self.held=held;isHand=held != nil
        super.init(frame:parent.bounds,device:renderer.device)
        isUserInteractionEnabled=false
        isOpaque=false;backgroundColor = .clear;clearColor=MTLClearColorMake(0,0,0,0)
        colorPixelFormat = .bgra8Unorm
        // Limit transient buffers on large displays and zoomed sheets.
        let pixels=max(1,bounds.width*bounds.height)
        contentScaleFactor=min(UIScreen.main.scale,sqrt(1_650_000/pixels))
        isPaused=true;enableSetNeedsDisplay=true
        autoresizingMask=[.flexibleWidth,.flexibleHeight]
        setNeedsDisplay()
    }
    required init(coder:NSCoder){fatalError()}
    override func didMoveToWindow(){
        super.didMoveToWindow()
        if window==nil {timer?.invalidate();timer=nil;framePass.reset()}
    }
    func updateLighting(_ tilt:CGFloat,_ zoom:CGFloat){
        guard let game else {return}
        let offset = game.zoom.contentOffset
        guard abs(lastTilt-tilt)>0.005 || abs(lastPitch-game.pitch)>0.005 ||
              abs(lastZoom-zoom)>0.01 || lastOffset.distance(offset)>3 else{return}
        lastTilt=tilt;lastPitch=game.pitch;lastOffset=offset;lastZoom=zoom;setNeedsDisplay()
    }
    func compress(at p:CGPoint,pressed:Bool){
        guard !UIAccessibility.isReduceMotionEnabled else{return}
        seatTime=nil
        if pressed {
            point=p
            if !down {speed=2.8}
        }
        down=pressed
        startSpring()
    }
    func seat(at p:CGPoint){
        guard !UIAccessibility.isReduceMotionEnabled else{return}
        seatTime=CACurrentMediaTime()
        point=p;down=false;compression=0.55;speed=1
        startSpring()
    }
    private func startSpring(){
        guard timer==nil,window != nil else{return}
        previous=CACurrentMediaTime()
        let link=CADisplayLink(target:self,selector:#selector(step(_:)))
        link.add(to:.main,forMode:.common);timer=link
    }
    @objc private func step(_ link:CADisplayLink){
        let dt=CGFloat(max(0.001,min(0.033,link.timestamp-previous)))
        previous=link.timestamp
        let goal:CGFloat=down ? 0.86:0
        for _ in 0..<4 {
            speed+=((goal-compression)*710-speed*32)*dt/4
            compression+=speed*dt/4
        }
        if let start=seatTime {
            let tail=CGFloat((link.targetTimestamp-start)/0.20)
            if tail>0.75 {compression*=max(0,4*(1-tail))}
            if tail>=1 {seatTime=nil;speed=0;compression=0}
        }
        setNeedsDisplay()
        if abs(speed)<0.025 && abs(compression-goal)<0.003 {
            compression=goal;timer?.invalidate();timer=nil
        }
    }
    override func draw(_ rect:CGRect){
        guard let g=game,bounds.width>0,bounds.height>0,
              let drawable=currentDrawable,let command=engine.queue.makeCommandBuffer() else{return}
        let list:[Vinyl]
        if isHand {list=held.map{[$0]} ?? []}
        else if superview === g.board {list=Array(g.stuck.values)}
        else {list=Array(g.loose.values)}
        let visible=list.filter{!$0.isHidden && !$0.curled && $0.layer.animation(forKey:"compression")==nil && !$0.printRect.isEmpty}
        let ids=visible.reduce(UInt64(0)) { bits,tile in
            bits ^ (UInt64(tile.artID+1) &* 0x9e3779b97f4a7c15)
        }
        let anchor=convert(CGPoint(x:bounds.midX,y:bounds.midY),to:g.view)
        guard let e=framePass.begin(engine,command,drawable.texture,depth:true,
                                   anchor:anchor,signature:ids,reduce:g.reduced) else{return}
        e.setRenderPipelineState(engine.pipeline);e.setDepthStencilState(engine.depthState)
        for tile in visible {
            guard let maps=engine.maps(tile.printKey) else{continue}
            let art=tile.printRect
            let p=CGPoint(x:art.midX*tile.bounds.width,y:art.midY*tile.bounds.height)
            let a=tile.angle, s=sin(a),c=cos(a)
            let u=tile.convert(p,to:self)
            let x=tile.convert(p.offset(c,s),to:self)
            let y=tile.convert(p.offset(-s,c),to:self)
            let axisX=CGPoint(x:x.x-u.x,y:x.y-u.y),axisY=CGPoint(x:y.x-u.x,y:y.y-u.y)
            let w=art.width*tile.bounds.width,h=art.height*tile.bounds.height
            let delta=CGPoint(x:point.x-u.x,y:point.y-u.y)
            let px=0.5+(delta.x*axisX.x+delta.y*axisX.y)/max(1,w)
            let py=0.5+(delta.x*axisY.x+delta.y*axisY.y)/max(1,h)
            let onSheet = superview === g.board || g.parked[tile.id] === tile
            // When a joined cluster is lifted, retain the viewing angle of
            // the sheet. A change in parent view must not flip the gloss.
            let fromBoard = onSheet || (isHand && g.parked[tile.id] != nil)
            let zoom = fromBoard ? (g.zoom.zoomScale-1).clamped(0,1) : 0
            let screen = convert(u, to:g.view)
            let travel = ((screen.x-g.area.midX)/max(1,g.area.width)).clamped(-0.7,0.7)
            let rise = ((screen.y-g.area.midY)/max(1,g.area.height)).clamped(-0.7,0.7)
            let vx: CGFloat = g.reduced ? 0 : g.leaning*0.63 + travel*0.38
            let vy: CGFloat = g.reduced ? -0.12 : -0.12 - zoom*0.15 + g.pitch*0.58 + rise*0.26
            let amplitude = min(w,h)*(fromBoard ? 0.105:0.124)
            let floats:[CGFloat]=[u.x,u.y,w,h,axisX.x,axisX.y,axisY.x,axisY.y,
                bounds.width,bounds.height,vx,vy,px,py,compression,amplitude,
                tile.isGilded ? 1:0, onSheet ? 0:1, travel, rise]
            var data=floats.map{Float($0)}
            data.withUnsafeMutableBytes { buffer in
                e.setVertexBytes(buffer.baseAddress!,length:buffer.count,index:0)
                e.setFragmentBytes(buffer.baseAddress!,length:buffer.count,index:0)
            }
            e.setVertexTexture(maps.0,index:0)
            e.setFragmentTexture(maps.0,index:0);e.setFragmentTexture(maps.1,index:1)
            e.drawIndexedPrimitives(type:.triangle,indexCount:engine.indexCount,indexType:.uint16,indexBuffer:engine.triangles,indexBufferOffset:0)
        }
        e.endEncoding()
        framePass.resolve(engine,command,drawable)
        if framePass.needsSample {
            DispatchQueue.main.async { [weak self] in self?.setNeedsDisplay() }
        }
    }
}

final class TouchDepth:UIGestureRecognizer {
    weak var canvas:PuffCanvas?
    override func canPrevent(_ preventedGestureRecognizer:UIGestureRecognizer)->Bool {false}
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent){
        guard let surface=canvas,let touch=touches.first else{return}
        surface.compress(at:touch.location(in:surface),pressed:true)
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent){
        if let surface=canvas,let touch=touches.first {
            surface.compress(at:touch.location(in:surface),pressed:true)
        }
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent){end()}
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent){end()}
    private func end(){canvas?.compress(at:.zero,pressed:false);state = .failed}
}
