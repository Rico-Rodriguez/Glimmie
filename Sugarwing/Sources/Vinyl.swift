import UIKit

// Synchronize individual entries only. Opening a pack never builds other
// collections, and preloading a map cannot block a different sticker.
final class IndexedAssets<Value> {
    private final class Entry {
        let lock=NSLock()
        var value:Value?
    }
    private let entries:[Entry]
    private let build:(Int)->Value
    var indices:Range<Int> {entries.indices}
    var count:Int {entries.count}
    init(_ count:Int,build:@escaping (Int)->Value){
        self.build=build
        entries=(0..<count).map{_ in Entry()}
    }
    subscript(_ index:Int)->Value {
        let entry=entries[index]
        entry.lock.lock()
        defer { entry.lock.unlock() }
        if let cached=entry.value {return cached}
        let value=build(index);entry.value=value
        return value
    }
}

enum Art {
    static func image(_ file:String, _ ext:String = "webp") -> UIImage {
        let path=Bundle.main.url(forResource:file,withExtension:ext,subdirectory:"Media")!
        return UIImage(contentsOfFile:path.path)!
    }
    static let wrapper=image("teawrapper")
    static let packets:[UIImage] = {
        let atlas=image("parcels").cgImage!
        var result=[UIImage]()
        for x in [10,595,1181] {
            let crop=CGRect(x:x,y:0,width:583,height:887)
            result.append(UIImage(cgImage:atlas.cropping(to:crop)!))
        }
        result.append(wrapper)
        let trips=image("voyages").cgImage!
        for x in [6,596,1180] {
            result.append(UIImage(cgImage:trips.cropping(to:CGRect(x:x,y:0,width:584,height:887))!))
        }
        result.append(image("twilight"))
        let prizes=image("prizes").cgImage!
        for x in [4,728] {
            result.append(UIImage(cgImage:prizes.cropping(to:CGRect(x:x,y:0,width:716,height:1086))!))
        }
        return result
    }()
    static let desk=image("maple","jpg")
    static let names=["Princess Bun","Rose teapot","Magic kitten","Unicorn","Moon lamb","Fire dragon","Birthday cake","Balloon puppy","Cookie bear","Fairy pig","Butterfly","Jam jar","Flamingo","Hatching chick","Spoon fairy","Frog prince","Hedgehog","Heart key","Sundae","Swan family","Teacup mouse","Mermaid","Shooting star","Chocolate strawberry","Castle","Snail","Flower fox","Macaron","Bow","Panda","Ballerina bunny","Croissant",
        "Mermaid princess","Bubble dragon","Seahorse","Pink pearl","Octopus conductor","Royal seal","Whale captain","Treasure","Mermaid trumpeter","Flower fish","Sailor shark","Palace turtle",
        "Moon kitten","Rocket rabbit","Sleepy planet","Star fairy","Telescope bear","Flying saucer","Sleepy unicorn","Star lantern","Satellite robot","Camping raccoon","Star tent","Comet",
        "Red panda conductor","Berry train","Apple carriage","Balloon bunny","Picnic","Hedgehog post","Pie baker","Melon snail","Bluebird","Berry squirrel","Honey bear","Boot mouse",
        "Queen Bumble","Daisy tea","Bunny pilot","Honey nap","Bee mail","Ladybird","Sunflower cat","Honey dipper",
        "Tutu bear","Pancake stack","Frog prince","Hive cottage","Puddle bunny","Love bug","Market mouse","Honeycomb kitten",
        "Little courier","Bear cup","Dewdrop dragon","Chef Cub","Sunny daisy","Fairy fox","Puppy bee","Hedgehog picnic"]
    private static let atlases=IndexedAssets<CGImage>(6){ n in
        image(["tea16","teafriends","pearl","star","berry","honey"][n]).cgImage!
    }
    static let stickers=IndexedAssets<UIImage>(names.count){ id in
        let atlasIndex=id>=68 ? 5:(id<32 ? id/16:2+(id-32)/12)
        return cut(atlases[atlasIndex],id)
    }

    // A few contours cross the nominal cell edge. Sample a gutter, then keep
    // only the connected vinyl containing the center of this cell.
    static func cut(_ atlas:CGImage,_ id:Int) -> UIImage {
        let cell=CGFloat(atlas.width)/CGFloat(id<32 ? 4:3)
        let x=Int((CGFloat(id%4)+0.5)*cell)
        let y=Int((CGFloat((id/4)%4)+0.5)*cell)
        let n=id>=68 ? 288:(id>=32 ? 396:(id == 14 ? 338:318))
        let ox=(id>=68 ? (id-68)%4*256+128:(id>=32 ? (id-32)%3*362+181:(id == 14 ? 777:x)))-n/2
        let oy=(id>=68 ? (id-68)/4*256+128:(id>=32 ? (id-32)%12/3*362+181:(id == 14 ? 1087:y)))-n/2
        let r=CGRect(x:ox,y:oy,width:n,height:n).intersection(CGRect(x:0,y:0,width:atlas.width,height:atlas.height))
        let ctx=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        ctx.draw(atlas.cropping(to:r)!,in:CGRect(x:r.minX-CGFloat(ox),y:CGFloat(n+oy)-r.maxY,width:r.width,height:r.height))
        let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)
        // Four cream borders touch in the new atlas. Isolate each pair
        // before walking alpha so no neighbouring sticker enters its mesh.
        if id>=68 {
            let cell=id-68
            for row in 0..<n {
                // The bitmap's first row is the top of the cropped CGImage.
                let y=row-144
                for col in 0..<n {
                    let x=col-144
                    var trim=abs(x)>=143 || abs(y)>=143
                    switch cell {
                    case 6: trim = trim || x>=131
                    case 7: trim = trim || x < -125
                    case 17,20: trim = trim || x>=128
                    case 18,21: trim = trim || x < -128
                    case 8: trim = trim || y>=130
                    case 12: trim = trim || y < -126
                    default:break
                    }
                    if trim {
                        let i = (row*n+col)*4
                        for channel in 0..<4 {bytes[i+channel]=0}
                    }
                }
            }
        }
        var seen=[Bool](repeating:false,count:n*n)
        var queue=[n/2*n+n/2]
        seen[queue[0]]=true
        var cursor=0
        while cursor<queue.count {
            let i=queue[cursor];cursor+=1
            for j in [i-1,i+1,i-n,i+n] where j>=0 && j<n*n && !seen[j] {
                if abs(i%n-j%n)>1 {continue}
                seen[j]=true
                if bytes[j*4+3]>58 {queue.append(j)}
            }
        }
        for i in 0..<n*n where !seen[i] {
            for j in 0..<4 {bytes[i*4+j]=0}
        }
        // The atlas includes a soft cast shadow outside the cream bleed.
        // Trim both together so it can't leave a detached dark ring. The
        // live vinyl supplies its own shadow. Protect opaque colored ink.
        let radius = id >= 68 ? 6 : 4
        let diagonal = id >= 68 ? 4 : 3
        let vertical = radius*n
        let left = diagonal*(n-1), right = diagonal*(n+1)
        let offsets:[Int] = [-radius,radius,-vertical,vertical,-left,left,-right,right]
        let alpha = (0..<n*n).map { bytes[$0*4+3] }
        for i in 0..<n*n where alpha[i] > 0 {
            let j = 4*i
            let a = Int(alpha[i])
            // Keep dark, partially covered brush strokes connected to
            // solid pigment. A detached soft shadow has no opaque core.
            let luma=Int(bytes[j])*3+Int(bytes[j+1])*6+Int(bytes[j+2])
            if a>=80 && luma<5*a && i>=n && i<n*n-n &&
                max(alpha[i-1],alpha[i+1],alpha[i-n],alpha[i+n])>=195 {continue}
            guard a <= 190 || Int(min(bytes[j],bytes[j+1],bytes[j+2]))*100 >= a*78 else {continue}
            let x = i % n, y = i / n
            var inset = a
            if min(x,y,n-1-x,n-1-y) < radius {inset=0}
            else {for step in offsets {inset=min(inset,Int(alpha[i+step]))}}
            if inset < a {
                for k in j...j+3 {bytes[k]=UInt8((Int(bytes[k])*inset+a/2)/a)}
            }
        }
        printInk(bytes,side:n)
        return UIImage(cgImage:ctx.makeImage()!)
    }
    // Turn the painted atlas into broad colour regions once, at decode.
    // Four overlapping windows compete on luminance variance. This keeps
    // the edge of a cheek sharp while suppressing speckles inside it.
    private static func printInk(_ bytes:UnsafeMutablePointer<UInt8>,side n:Int) {
        let stride=n+1
        var sums=[SIMD4<Int>](repeating:.zero,count:stride*stride)
        for y in 0..<n {
            var line=SIMD4<Int>.zero
            for x in 0..<n {
                let j=(y*n+x)*4
                let r=Int(bytes[j]),g=Int(bytes[j+1]),b=Int(bytes[j+2])
                let l=r+2*g+b
                line = line &+ SIMD4(r,g,b,l*l)
                let p=y*stride+x+1
                sums[p+stride]=sums[p] &+ line
            }
        }
        let stroke=max(4,n/60)
        let diag=Int((Double(stroke)*0.707).rounded())
        let u=diag*(n-1),v=diag*(n+1)
        let probes=[stroke,-stroke,stroke*n,-stroke*n,u,-u,v,-v]
        let size=stroke+1, area=size*size
        let corners=[0,-stroke,-stroke*stride,-stroke*(stride+1)]
        for i in 0..<n*n {
            let j=i*4, a=Int(bytes[j+3])
            if a==0 {continue}
            let x=i%n, y=i/n
            var inner=0
            let source=SIMD4(Int(bytes[j]),Int(bytes[j+1]),Int(bytes[j+2]),0)
            var fill=source
            if min(x,y,n-1-x,n-1-y)>=stroke {
                inner=a
                for k in probes {inner=min(inner,Int(bytes[(i+k)*4+3]))}
                let l=source.x+2*source.y+source.z
                var best=Int.max
                for corner in corners {
                    let p=y*stride+x+corner
                    let bottom=p+size*stride
                    let box=(sums[bottom+size] &- sums[bottom]) &- (sums[p+size] &- sums[p])
                    let total=box.x+2*box.y+box.z
                    let drift=total-l*area
                    let cost=box.w*area-total*total+drift*drift/3
                    if cost<best {
                        best=cost
                        fill=box
                    }
                }
                for channel in 0..<3 {
                    fill[channel]=(fill[channel]+area/2)/area
                }
            }
            // Strong interior marks (eyes and facial lines) retain their
            // original shape. Other colours get a small set of tonal steps.
            let luma=(source.x+2*source.y+source.z)/4
            let detail=luma<95 ? 85:16
            let edge=(a-inner)*97/a
            for k in 0..<3 {
                let value=(source[k]*detail+fill[k]*(100-detail))/100
                let shade=max(0,min(255,181+(value-195)*141/100))
                let flat=(shade*2+((shade+12)/24)*24*3)/5
                let pigment=min(a,flat)
                let ink=a*(k==0 ? 34:(k==1 ? 29:42))/255
                bytes[j+k]=UInt8((pigment*(100-edge)+ink*edge)/100)
            }
        }
    }
}

extension UIView {
    func shade(_ depth:CGFloat, _ opacity:Float=0.28) {
        layer.shadowColor=UIColor(hex:0x482118).cgColor
        layer.shadowOffset=CGSize(width:depth*0.27,height:depth)
        layer.shadowOpacity=opacity; layer.shadowRadius=depth*0.88
    }
    func bump(_ scale:CGFloat=0.89) {
        guard !UIAccessibility.isReduceMotionEnabled else {return}
        transform=CGAffineTransform(scaleX:scale,y:scale)
        UIView.animate(withDuration:0.4,delay:0,usingSpringWithDamping:0.5,initialSpringVelocity:0.6,options:[.allowUserInteraction,.beginFromCurrentState]) {
            self.transform = .identity
        }
    }
}

final class Vinyl:UIView {
    let id:Int
    let image:UIImage
    let imageRect:CGRect
    var paint:CGRect { imageRect.applying(CGAffineTransform(scaleX:bounds.width,y:bounds.height)) }
    private let face=CALayer()
    private let sheen=CAGradientLayer()
    private let reflection=CAGradientLayer()
    private var foil:CAGradientLayer?
    var isGilded: Bool { foil != nil }
    private(set) weak var cap: PuffCanvas?

    // Each loose piece travels in its own coordinate space, above any
    // stickers it covers. Keep the embossed face attached through pickup.
    func addCap(in game: Game) {
        guard cap == nil, let canvas = PuffCanvas(game, parent:self, held:self) else { return }
        canvas.frame=paint
        addSubview(canvas)
        cap = canvas
    }
    func gild(){
        guard foil==nil else{return}
        let film=CAGradientLayer()
        film.colors=[0xffdc6c,0xfffcf1,0xffbf51,0xff86b3,0x95fbff,0xfffbac,0xffb53a].map{
            UIColor(hex:$0).withAlphaComponent(0.38).cgColor
        }
        let alpha=CALayer();alpha.contents=image.cgImage
        film.mask=alpha;film.frame=paint;alpha.frame=film.bounds
        layer.addSublayer(film);foil=film;glint(0)
    }
    func foilSweep(){
        guard !UIAccessibility.isReduceMotionEnabled,let film=foil else{return}
        let a=CAKeyframeAnimation(keyPath:"opacity")
        a.values=[0,1,0.34,0.87,0.54];a.duration=0.70
        film.add(a,forKey:"gold")
        let b=CABasicAnimation(keyPath:"startPoint")
        b.fromValue=CGPoint(x:-1,y:0);b.toValue=film.startPoint;b.duration=0.8
        film.add(b,forKey:"prism")
    }
    private var ribs=[CALayer]()
    var curled:Bool {!ribs.isEmpty}
    private let relief=CALayer()
    private let underside=CALayer()
    var thickness:CGFloat=0 {
        didSet {layoutUnderside()}
    }
    private func layoutUnderside(){
        guard thickness>0 else{underside.isHidden=true;return}
        if underside.superlayer==nil {
            let silhouette=CALayer();silhouette.contents=image.cgImage;underside.mask=silhouette
            underside.backgroundColor=UIColor(hex:0x746f68).withAlphaComponent(0.63).cgColor
            layer.insertSublayer(underside,below:face)
        }
        underside.isHidden = !ribs.isEmpty
        underside.frame=paint.offsetBy(dx:0.1*thickness,dy:0.42*thickness)
        underside.mask?.frame=underside.bounds
    }
    private let leftLight=CALayer()
    private let rightLight=CALayer()
    private(set) var printRect:CGRect = .zero
    private(set) var angle:CGFloat=0
    var restingTransform=CGAffineTransform.identity

    func fitEmboss(_ rect:CGRect,rotation:CGFloat){
        printRect=rect;angle=rotation
        let shape=CALayer();shape.contents=image.cgImage
        relief.mask=shape
        layer.insertSublayer(relief,above:face)
        let lights=Relief.all[id]
        leftLight.contents=lights.left.cgImage;rightLight.contents=lights.right.cgImage
        relief.addSublayer(leftLight);relief.addSublayer(rightLight)
        layoutRelief()
        glint(0)
    }
    private func layoutRelief(){
        guard !printRect.isEmpty else{return}
        relief.frame=paint;relief.mask?.frame=relief.bounds
        for light in [leftLight,rightLight] {
            light.bounds=CGRect(x:0,y:0,width:bounds.width*printRect.width,height:bounds.height*printRect.height)
            light.position=CGPoint(x:bounds.width*printRect.midX-paint.minX,y:bounds.height*printRect.midY-paint.minY)
            light.setAffineTransform(CGAffineTransform(rotationAngle:angle))
        }
    }
    init(_ id:Int, _ rect:CGRect, image:UIImage?=nil,imageRect:CGRect=CGRect(x:0,y:0,width:1,height:1)){
        self.imageRect=imageRect
        self.id=id;self.image=image ?? Art.stickers[id]
        super.init(frame:rect)
        isUserInteractionEnabled=false
        face.contents=self.image.cgImage
        layer.addSublayer(face)
        let mask=CALayer();mask.contents=self.image.cgImage
        sheen.mask=mask
        sheen.colors=[0,0.005,0.072,0.02,0,0.012,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        sheen.locations=[0,0.36,0.43,0.462,0.55,0.7,1]
        layer.addSublayer(sheen)
        reflection.type = .radial
        let silhouette=CALayer();silhouette.contents=self.image.cgImage
        reflection.mask=silhouette
        reflection.colors=[UIColor.white.withAlphaComponent(0.35).cgColor,UIColor(hex:0xfff4cd).withAlphaComponent(0.12).cgColor,UIColor.white.withAlphaComponent(0).cgColor]
        reflection.locations=[0,0.24,1]
        layer.addSublayer(reflection)
        shade(2.3,0.45)
        layoutSubviews()
        glint(0)
    }
    required init?(coder:NSCoder){fatalError()}
    override func layoutSubviews(){
        super.layoutSubviews()
        face.frame=paint;sheen.frame=paint;sheen.mask?.frame=sheen.bounds
        cap?.frame=paint
        reflection.frame=paint;reflection.mask?.frame=reflection.bounds
        layoutRelief();layoutUnderside()
        if let foil {foil.frame=paint;foil.mask?.frame=foil.bounds}
    }
    func glint(_ t:CGFloat){
        CATransaction.begin();CATransaction.setDisableActions(true)
        foil?.startPoint=CGPoint(x:t*0.8-0.22,y:0.03)
        foil?.endPoint=CGPoint(x:t*0.8+0.93,y:0.99)
        foil?.opacity=Float(0.46+0.24*cos(6*t))
        let mix=Float((0.28+t*0.94).clamped(0.02,0.98))
        leftLight.opacity=1-mix;rightLight.opacity=mix
        sheen.startPoint=CGPoint(x:t-0.22,y:0.04)
        sheen.endPoint=CGPoint(x:t+0.95,y:0.74)
        var pt=CGPoint(x:0.40+t*0.94,y:0.19+CGFloat(id%7)*0.061+t*0.38)
        if id==35 && !printRect.isEmpty {
            // The little crab's pearl catches a moving pin of light.
            let wide=bounds.width<bounds.height
            pt=CGPoint(x:((wide ? 0.164:0.214)-imageRect.minX)/imageRect.width+t*0.065,
                       y:((wide ? 0.836:0.894)-imageRect.minY)/imageRect.height+t*0.025)
        }
        reflection.startPoint=pt
        reflection.endPoint=id==35 && !printRect.isEmpty ? pt.offset(0.028,0.022):pt.offset(0.135,0.055)
        CATransaction.commit()
    }
    // A pressure wave crosses the material from the first contact point.
    // Keep the die-cut outline still so neighbouring seams never reopen.
    func press(fromRight:Bool){
        guard !UIAccessibility.isReduceMotionEnabled,UIView.areAnimationsEnabled else{return}
        let pulse=CAKeyframeAnimation(keyPath:"transform.scale")
        pulse.values=[1.0,0.969,1.007,1.0];pulse.keyTimes=[0,0.24,0.62,1]
        pulse.duration=0.19
        relief.add(pulse,forKey:"compression")
        let band=CABasicAnimation(keyPath:"startPoint")
        let end=CABasicAnimation(keyPath:"endPoint")
        let s:CGFloat=fromRight ? 1:-1
        band.fromValue=CGPoint(x:-0.22+s,y:0.04);band.toValue=CGPoint(x:-0.22-s,y:0.04)
        end.fromValue=CGPoint(x:0.95+s,y:0.74);end.toValue=CGPoint(x:0.95-s,y:0.74)
        band.duration=0.20;end.duration=0.20
        sheen.add(band,forKey:"seatStart");sheen.add(end,forKey:"seatEnd")
    }
    func confirmFit() {
        guard !UIAccessibility.isReduceMotionEnabled, UIView.areAnimationsEnabled else { return }
        let spark=CAShapeLayer()
        let point=CGPoint(x:printRect.midX*bounds.width,y:printRect.midY*bounds.height)
        let side=min(printRect.width*bounds.width,printRect.height*bounds.height)
        spark.position=point.offset(0.19*side,-0.24*side)
        let star=UIBezierPath()
        for j in 0..<8 {
            let angle=CGFloat(j)*CGFloat.pi/4
            let radius=(j%2==0 ? 1:0.24)*(side*0.105).clamped(5,14)
            let p=CGPoint(x:radius*cos(angle),y:radius*sin(angle)*1.22)
            if j==0 {star.move(to:p)} else {star.addLine(to:p)}
        }
        star.close()
        spark.path=star.cgPath
        spark.fillColor=UIColor(hex:0xfff9da).cgColor
        spark.opacity=0
        let fade=CAKeyframeAnimation(keyPath:"opacity")
        fade.values=[0,1,0.9,0];fade.keyTimes=[0,0.18,0.48,1]
        let pop=CAKeyframeAnimation(keyPath:"transform.scale")
        pop.values=[0.2,1.12,0.3]
        fade.duration=0.18;pop.duration=0.18
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock {spark.removeFromSuperlayer()}
        layer.addSublayer(spark)
        spark.add(fade,forKey:"gleam");spark.add(pop,forKey:"twinkle")
        CATransaction.commit()
    }
    func flash(){
        guard !UIAccessibility.isReduceMotionEnabled else {return}
        for key in ["startPoint","endPoint"] {
            let a=CABasicAnimation(keyPath:key)
            let x=key=="startPoint" ? -0.22:0.95
            let y=key=="startPoint" ? 0.04:0.74
            a.fromValue=CGPoint(x:x-1,y:y);a.toValue=CGPoint(x:x+1,y:y)
            a.duration=0.53;sheen.add(a,forKey:key)
        }
    }

    // Build strips across the direction of travel. Lift the contacted lip
    // first, hold the far side and ease the curve flat at separation.
    func peel(_ fraction:CGFloat,fromRight:Bool,vertical:Bool=false) {
        guard !UIAccessibility.isReduceMotionEnabled else {return}
        CATransaction.begin();CATransaction.setDisableActions(true)
        defer {CATransaction.commit()}
        foil?.isHidden=fraction>0 && fraction<1
        if fraction>=1 || fraction<=0 {
            ribs.forEach{$0.removeFromSuperlayer()};ribs=[]
            layoutUnderside();relief.isHidden=false;face.isHidden=false;sheen.isHidden=false;reflection.isHidden=false
            return
        }
        let count=44
        if ribs.isEmpty {
            underside.isHidden=true;relief.isHidden=true;face.isHidden=true;sheen.isHidden=true;reflection.isHidden=true
            for _ in 0..<count {
                let strip=CALayer();strip.contents=image.cgImage
                layer.addSublayer(strip);ribs.append(strip)
            }
        }
        let w=paint.width,h=paint.height
        let extent=vertical ? h:w
        let sign:CGFloat=fromRight ? 1:-1
        let amplitude=sin(fraction * .pi)*fraction
        func lift(_ x:CGFloat)->CGFloat {
            let dist=fromRight ? 1-x:x
            let t=max(0,fraction-dist)/max(0.01,fraction)
            return amplitude*(1-cos(t*1.45))
        }
        var z=lift(0)
        for (i,r) in ribs.enumerated(){
            let u=CGFloat(i)/CGFloat(count)
            let v=CGFloat(i+1)/CGFloat(count)
            let next=lift(v)
            let a=extent*(u-sign*0.34*z), b=extent*(v-sign*0.34*next)
            let span=b-a
            r.anchorPoint = .zero
            if vertical {
                r.contentsRect=CGRect(x:0,y:u,width:1,height:v-u)
                r.bounds=CGRect(x:0,y:0,width:w,height:span+0.55)
                r.position=paint.origin.offset(-w*0.055*z,a)
                let skew = -w*0.055*(next-z)/span
                r.setAffineTransform(CGAffineTransform(a:1+0.11*z,b:0,c:skew,d:1,tx:0,ty:0))
            } else {
                r.contentsRect=CGRect(x:u,y:0,width:v-u,height:1)
                r.bounds=CGRect(x:0,y:0,width:span+0.55,height:h)
                r.position=paint.origin.offset(a,-h*0.34*z)
                let skew = -h*0.34*(next-z)/span
                r.setAffineTransform(CGAffineTransform(a:1,b:skew,c:0,d:1+0.065*z,tx:0,ty:0))
            }
            r.opacity=Float(1-0.13*min(1,abs(next-z)*CGFloat(count)))
            z=next
        }
    }
}
