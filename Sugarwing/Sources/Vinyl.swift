import UIKit

// Synchronize individual entries only. Opening a pack never builds other
// collections, and preloading a map cannot block a different sticker.
final class IndexedAssets<Value> {
    private final class Entry {
        let lock=NSLock()
        final class Box {let value:Value;init(_ value:Value){self.value=value}}
    }
    private let cache=NSCache<NSNumber,Entry.Box>()
    private let entries:[Entry]
    private let build:(Int)->Value
    var indices:Range<Int> {entries.indices}
    var count:Int {entries.count}
    init(_ count:Int,build:@escaping (Int)->Value){
        self.build=build
        entries=(0..<count).map{_ in Entry()}
        cache.countLimit=count>80 ? 72:count
    }
    subscript(_ index:Int)->Value {
        let entry=entries[index]
        entry.lock.lock()
        defer { entry.lock.unlock() }
        let key=NSNumber(value:index)
        if let cached=cache.object(forKey:key) {return cached.value}
        let value=build(index);cache.setObject(Entry.Box(value),forKey:key)
        return value
    }
}

enum Art {
    static func image(_ file:String, _ ext:String = "webp") -> UIImage {
        let path=Bundle.main.url(forResource:file,withExtension:ext,subdirectory:"Media")!
        return UIImage(contentsOfFile:path.path)!
    }
    static let packets=IndexedAssets<UIImage>(Sheet.allCases.count+1){ index in
        let page=index==Sheet.allCases.count ? Scrapbook.shellPage:index
        return PackDesign(page).printPacket()
    }
    static let desk=image("maple","jpg")
    static let names=["Princess Bun","Rose teapot","Magic kitten","Unicorn","Moon lamb","Fire dragon","Birthday cake","Balloon puppy","Cookie bear","Fairy pig","Butterfly","Jam jar","Flamingo","Hatching chick","Spoon fairy","Frog prince","Hedgehog","Heart key","Sundae","Swan","Teacup mouse","Mermaid","Shooting star","Chocolate strawberry","Castle","Snail","Flower fox","Macaron","Bow","Panda","Ballerina bunny","Croissant",
        "Mermaid princess","Sea dragon","Seahorse","Pearl in a shell","Octopus captain","Seal pup","Whale","Treasure","Mermaid trumpeter","Goldfish","Sailor shark","Palace turtle",
        "Moon kitten","Rocket rabbit","Sleepy planet","Star fairy","Telescope bear","Flying saucer","Sleepy unicorn","Star lantern","Satellite robot","Camping raccoon","Star tent","Comet",
        "Red panda conductor","Berry train","Apple carriage","Balloon bunny","Picnic","Hedgehog post","Berry pie","Melon snail","Bluebird","Berry squirrel","Honey bear","Boot mouse",
        "Queen Bumble","Honey pot","Aviator bee","Bear in honey","Bee mail","Honeycomb","Sunflower bee","Honey dipper",
        "Ballerina bee","Pancake stack","Beekeeper bee","Hive cottage","Raincoat bee","Hugging bees","Pollen mouse","Tabby bee",
        "Bucket bee","Daisy nap","Skateboard bee","Chef bee","Sunny daisy","Waving bear","Puppy bee","Honey hedgehog",
        "Tuba badger","Twirling poodle","Party goose","Top hat tortoise","Dancing dachshund","Guitar raccoon","Juggling moose","Trumpet hare","Spinning peacock","Saxophone wolf","Drummer duck","Conga panda","Tambourine skunk","Crooning cat","Disco flamingo","Saxophone squirrel","Boogie bear","Tap dancing frog","Concertina pig","Ballet hippo",
        "Ribboned invitation","Maraca dancer","Birthday candle","Snappy piano","Dancing shoe","Festive horn","Twirling record","Party hat","Bouncing music note","Spinning bow tie","Party balloon","Dancing cupcake","Steam locomotive","Sleepy passenger car","Punch ticket","Railway lantern","Compass","Railroad crossing","Luggage trunk","Conductor cap",
        "Night owl conductor","Bat reading a map","Roller skating suitcase","Firefly in a lamp","Sleeping fawn","Moonlit pine tree","Yawning mountain","Sleepy cabin","Hiking possum","Puffin in goggles","Wolf howling","Napping otter","Night bus","Skipping cricket","Pilot moth","Fox with scarf","Raincoat mushroom","Thermos","Travel guitar","Sleeping bag mouse",
        "Backpack","Folded map","Lighthouse","Observatory","Night ferry","Hiking boot","Mug of cocoa","Retro camera","Teasing hermit crab","Diving pelican","Drowsy sunfish","Skateboarding prawn","Branching coral","Ukulele walrus","Roller skate squid","Jellyfish umbrella","Tuba conch","Dashing hammerhead","Sailing nautilus","Singing anglerfish",
        "Carousel horse","Roller coaster car","Bumper car","Ferris wheel","Waving turnstile","Striped circus tent","Swing ride","Prize mallet","Ring toss bottle","Helter skelter slide","Fortune wheel","Claw machine","Rocket ride","Rubber duck prize","Strongman bell","Circus unicycle","Admission ticket","Calliope","Laughing mirror","Prize bullseye",
        "Trapeze monkey","Balancing elephant","Stilt walking ibis","Cymbal chimp","Lion ringmaster","Cannonball hamster","Somersault tiger","Trumpeting seal","Bicycle ostrich","Magic hat dove","Weightlifting ant","Balancing dog","Hula hoop zebra","Tap dancing penguin","Clownfish clown","Juggling ferret","Dancing show horse","Contortionist snake","Marching band goose","Fortune telling cat",
        "Running corn dog","Dizzy pretzel","Sprinting popcorn box","Ice cream acrobat","Swirled lollipop","Pogo soda bottle","Spinning candy floss","Mustard hot dog","Dancing french fries","Pouting lemonade","Taffy twist","Toffee apple","Flexing churro","Snow cone","Waffle dancer","Donut gymnast","Spicy corn cob","Peanut juggler","Candy cane skipper","Funnel cake"]
    struct Subject: Decodable {
        let atlas,x,y,side,seed:Int
    }
    static let subjects:[Subject] = {
        let url=Bundle.main.url(forResource:"subjects",withExtension:"json",subdirectory:"Media")!
        return try! JSONDecoder().decode([Subject].self,from:Data(contentsOf:url))
    }()
    private static let atlases=IndexedAssets<CGImage>(13){
        image(["garden","parlor","tide","voyage","meadow","matinee","afterparty","nightline","moonbay","midway","sideshow","snackbar","tour-cast"][$0],"png").cgImage!
    }
    static let stickers=IndexedAssets<UIImage>(names.count){ id in
        let cell=subjects[id]
        return cut(atlases[cell.atlas],cell,isolated:Twilight.ids.contains(id))
    }

    // Keep exactly the component the nesting solver used. The seed is deep
    // inside the ink even for crescents and keys with an open middle.
    private static func cut(_ atlas:CGImage,_ cell:Subject,isolated:Bool)->UIImage {
        let n=cell.side
        let rect=CGRect(x:cell.x,y:cell.y,width:n,height:n)
        let crop=rect.intersection(CGRect(x:0,y:0,width:atlas.width,height:atlas.height))
        let ctx=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,
            space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        ctx.draw(atlas.cropping(to:crop)!,in:CGRect(x:crop.minX-rect.minX,y:rect.maxY-crop.maxY,
                                                  width:crop.width,height:crop.height))
        // Tour tiles have their own transparent gutters. Keep disconnected
        // ink such as stars and steam that the legacy flood fill would drop.
        if isolated {return UIImage(cgImage:ctx.makeImage()!)}
        let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)
        var seen=[Bool](repeating:false,count:n*n)
        var queue=[cell.seed],head=0
        seen[cell.seed]=true
        while head<queue.count {
            let i=queue[head],x=i%n,y=i/n
            head+=1
            for row in max(0,y-1)...min(n-1,y+1) {
                for col in max(0,x-1)...min(n-1,x+1) {
                    let j=row*n+col
                    if !seen[j] && bytes[j*4+3]>=48 {seen[j]=true;queue.append(j)}
                }
            }
        }
        for i in seen.indices where !seen[i] {
            let j=i*4
            bytes[j]=0;bytes[j+1]=0;bytes[j+2]=0;bytes[j+3]=0
        }
        return UIImage(cgImage:ctx.makeImage()!)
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
    let artID:Int
    let printKey:Int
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
        addSubview(canvas)
        cap = canvas
    }
    // Flatten the idle radial reflection to a whisper (1.25
    // spec R6): the puffy dome is lit by the shader, and a second
    // baked sheen on top of it read as printed gloss.
    func calmReflection(){
        reflection.colors=[UIColor.white.withAlphaComponent(0.02).cgColor,
                           UIColor(hex:0xfff4cd).withAlphaComponent(0.008).cgColor,
                           UIColor.white.withAlphaComponent(0).cgColor]
    }
    func gild(){
        guard foil==nil else{return}
        let film=CAGradientLayer()
        film.colors=[0xffdc6c,0xfffcf1,0xffbf51,0xff86b3,0x95fbff,0xfffbac,0xffb53a].map{
            UIColor(hex:$0).withAlphaComponent(0.38).cgColor
        }
        let alpha=CALayer();alpha.contents=image.cgImage
        film.mask=alpha;film.frame=bounds;alpha.frame=film.bounds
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
        underside.frame=bounds.offsetBy(dx:0.1*thickness,dy:0.42*thickness)
        underside.mask?.frame=underside.bounds
    }
    private let leftLight=CALayer()
    private let rightLight=CALayer()
    private(set) var printRect:CGRect = .zero
    private(set) var angle:CGFloat=0
    var restingTransform=CGAffineTransform.identity

    private var fittedLight=false
    func fitEmboss(_ rect:CGRect,rotation:CGFloat,fitted:FittedPrint?=nil){
        printRect=rect;angle=rotation
        let shape=CALayer();shape.contents=image.cgImage
        relief.mask=shape
        layer.insertSublayer(relief,above:face)
        if let fitted {
            fittedLight=true
            let (left,right)=fitted.lights
            leftLight.contents=left.cgImage;rightLight.contents=right.cgImage
            relief.opacity=0.34
        } else {
            relief.opacity=0.12
            let lights=Relief.all[printKey]
            leftLight.contents=lights.left.cgImage;rightLight.contents=lights.right.cgImage
        }
        relief.addSublayer(leftLight);relief.addSublayer(rightLight)
        layoutRelief()
        glint(0)
    }
    private func layoutRelief(){
        guard !printRect.isEmpty else{return}
        relief.frame=bounds;relief.mask?.frame=relief.bounds
        for light in [leftLight,rightLight] {
            if fittedLight {light.frame=bounds;continue}
            light.bounds=CGRect(x:0,y:0,width:bounds.width*printRect.width,height:bounds.height*printRect.height)
            light.position=CGPoint(x:bounds.width*printRect.midX,y:bounds.height*printRect.midY)
            light.setAffineTransform(CGAffineTransform(rotationAngle:angle))
        }
    }
    init(_ id:Int, _ rect:CGRect, image:UIImage?=nil,artID:Int?=nil,printKey:Int?=nil){
        self.printKey=printKey ?? artID ?? id
        self.artID=artID ?? id
        self.id=id;self.image=image ?? Art.stickers[artID ?? id]
        super.init(frame:rect)
        isUserInteractionEnabled=false
        face.contents=self.image.cgImage
        layer.addSublayer(face)
        let mask=CALayer();mask.contents=self.image.cgImage
        sheen.mask=mask
        sheen.colors=[0,0.003,0.045,0.012,0,0.008,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        sheen.locations=[0,0.36,0.43,0.462,0.55,0.7,1]
        layer.addSublayer(sheen)
        reflection.type = .radial
        let silhouette=CALayer();silhouette.contents=self.image.cgImage
        reflection.mask=silhouette
        reflection.colors=[UIColor.white.withAlphaComponent(0.23).cgColor,UIColor(hex:0xfff4cd).withAlphaComponent(0.08).cgColor,UIColor.white.withAlphaComponent(0).cgColor]
        reflection.locations=[0,0.24,1]
        layer.addSublayer(reflection)
        shade(2.3,0.45)
        layoutSubviews()
        glint(0)
    }
    required init?(coder:NSCoder){fatalError()}
    override func layoutSubviews(){
        super.layoutSubviews()
        face.frame=bounds;sheen.frame=bounds;sheen.mask?.frame=sheen.bounds
        reflection.frame=bounds;reflection.mask?.frame=reflection.bounds
        layoutRelief();layoutUnderside()
        if let foil {foil.frame=bounds;foil.mask?.frame=foil.bounds}
    }
    func glint(_ t:CGFloat){
        CATransaction.begin();CATransaction.setDisableActions(true)
        foil?.startPoint=CGPoint(x:t*0.8-0.22,y:0.03)
        foil?.endPoint=CGPoint(x:t*0.8+0.93,y:0.99)
        foil?.opacity=Float(0.12+0.06*cos(6*t))
        let mix=Float((0.28+t*0.94).clamped(0.02,0.98))
        leftLight.opacity=1-mix;rightLight.opacity=mix
        sheen.startPoint=CGPoint(x:t-0.22,y:0.04)
        sheen.endPoint=CGPoint(x:t+0.95,y:0.74)
        let pt=CGPoint(x:0.40+t*0.94,y:0.19+CGFloat(id%7)*0.061+t*0.38)
        reflection.startPoint=pt
        reflection.endPoint=pt.offset(0.125,0.048)
        CATransaction.commit()
    }
    // A pressure wave crosses the material from the first contact point.
    // Keep the die-cut outline still so neighbouring seams never reopen.
    func press(fromRight:Bool){
        guard !UIAccessibility.isReduceMotionEnabled,UIView.areAnimationsEnabled else{return}
        let pulse=CAKeyframeAnimation(keyPath:"transform.scale")
        pulse.values=[1.0,0.95,1.007,1.0];pulse.keyTimes=[0,0.24,0.62,1]
        pulse.duration=0.26
        layer.add(pulse,forKey:"compression")
        let band=CABasicAnimation(keyPath:"startPoint")
        let end=CABasicAnimation(keyPath:"endPoint")
        let s:CGFloat=fromRight ? 1:-1
        band.fromValue=CGPoint(x:-0.22+s,y:0.04);band.toValue=CGPoint(x:-0.22-s,y:0.04)
        end.fromValue=CGPoint(x:0.95+s,y:0.74);end.toValue=CGPoint(x:0.95-s,y:0.74)
        band.duration=0.20;end.duration=0.20
        sheen.add(band,forKey:"seatStart");sheen.add(end,forKey:"seatEnd")
    }
    func wash(success:Bool) {
        // Tint only the paper cut, above its vinyl highlights. This is
        // transient feedback, never a change to its saved appearance.
        let tint=CALayer(),cut=CALayer()
        tint.name=success ? "snap":"nearMiss"
        tint.frame=bounds
        cut.frame=tint.bounds;cut.contents=image.cgImage
        tint.mask=cut
        tint.backgroundColor=UIColor(hex:success ? 0x70ffb1:0xff343e).cgColor
        tint.opacity=0
        let fade=CAKeyframeAnimation(keyPath:"opacity")
        fade.values=[0.12,0.72,0.48,0];fade.keyTimes=[0,0.15,0.42,1];fade.duration=0.32
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock {tint.removeFromSuperlayer()}
        layer.addSublayer(tint)
        tint.add(fade,forKey:"miss")
        CATransaction.commit()
    }
    func confirmFit() {
        guard let parent=superview else{return}
        let rect=CGRect(x:frame.minX+printRect.minX*bounds.width,y:frame.minY+printRect.minY*bounds.height,
                        width:printRect.width*bounds.width,height:printRect.height*bounds.height)
        Sparkle.burst(on:parent.layer,around:rect,count:6)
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
        let fraction:CGFloat = UIAccessibility.isReduceMotionEnabled ? 1:fraction
        if fraction>=1 && ribs.isEmpty {return}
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
        let w=bounds.width,h=bounds.height
        let extent=vertical ? h:w
        let sign:CGFloat=fromRight ? 1:-1
        let amplitude=sin(fraction * .pi)*fraction*0.55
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
                r.position=bounds.origin.offset(-w*0.055*z,a)
                let skew = -w*0.055*(next-z)/span
                r.setAffineTransform(CGAffineTransform(a:1+0.11*z,b:0,c:skew,d:1,tx:0,ty:0))
            } else {
                r.contentsRect=CGRect(x:u,y:0,width:v-u,height:1)
                r.bounds=CGRect(x:0,y:0,width:span+0.55,height:h)
                r.position=bounds.origin.offset(a,-h*0.34*z)
                let skew = -h*0.34*(next-z)/span
                r.setAffineTransform(CGAffineTransform(a:1,b:skew,c:0,d:1+0.065*z,tx:0,ty:0))
            }
            r.opacity=Float(1-0.13*min(1,abs(next-z)*CGFloat(count)))
            z=next
        }
    }
}
