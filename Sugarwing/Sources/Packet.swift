import UIKit

// Only forward motion tears fresh foil. Pulling back slackens the
// detached ribbon without resealing the opening.
struct Tear {
    static let idleDelay:TimeInterval=1.2
    private(set) var fraction:CGFloat=0
    private(set) var reverse=false
    private(set) var lift:CGFloat=0
    private var anchor=CGPoint.zero
    private(set) var distance: CGFloat = 0
    private var baseline:CGFloat=0
    mutating func begin(_ p:CGPoint,width:CGFloat){
        if fraction==0 {reverse=p.x>width*0.5}
        anchor=p;distance=0;baseline=fraction
    }
    mutating func pull(_ p:CGPoint,width:CGFloat){
        guard width>0 else{return}
        let sign:CGFloat=reverse ? -1:1
        let travel=sign*(p.x-anchor.x)
        let d=max(travel,abs(p.y-anchor.y)*0.51)
        distance = max(distance, p.distance(anchor))
        lift=((anchor.y-p.y)/width).clamped(-0.19,0.35)
        fraction=max(fraction,min(1,baseline+d/(width*0.83)))
    }
    var shouldFinish: Bool {
        fraction >= 0.78 || distance < 5
    }
    // Advance only the intact portion. A faster pull always wins.
    mutating func assist(from start:CGFloat,elapsed:TimeInterval) {
        let u=CGFloat((elapsed-Self.idleDelay)/1.32).clamped(0,1)
        fraction=max(fraction,start+(1-start)*u)
    }
    mutating func relax() { lift = 0 }
}

// Sample extension, not the number of touch events. A stalled finger
// relaxes the free strip while the crack tip stays exactly where it was.
struct RibbonMotion {
    private(set) var fraction: CGFloat = 0
    private(set) var force: CGFloat = 0
    private(set) var lift: CGFloat = 0
    private(set) var speed: CGFloat = 0

    mutating func step(to target: CGFloat, lift height: CGFloat, elapsed: CGFloat) -> Bool {
        let dt = elapsed.clamped(1/240, 0.10)
        let gap = max(0, target - fraction)
        // Exact critically damped response between samples. Carry velocity
        // across sparse touches without ever pulling ahead of the finger.
        let rate: CGFloat = 42
        let decay = exp(-dt * rate)
        let residual = rate * gap - speed
        let advance = (gap - (gap + residual*dt)*decay).clamped(0,gap)
        let blend = 1 - exp(-dt * 22)
        speed = advance >= gap ? 0 : max(0,(speed + rate*residual*dt)*decay)
        force += (min(1, speed * 0.48) - force) * blend
        lift += (height - lift) * blend
        fraction += advance
        if gap < 0.0003 && abs(height-lift) < 0.001 && force < 0.003 {
            fraction = max(fraction, target)
            force = 0; lift = height; speed = 0
            return true
        }
        return false
    }

    func finish(at t: CGFloat, duration: CGFloat) -> CGFloat {
        let u = t.clamped(0,1)
        let remaining = 1 - fraction
        if u >= 1 { return 1 }
        // The strip still has momentum when its last thread gives way.
        let slope = min(2.25 * remaining, speed * duration)
        let tail = remaining * 0.75
        let blend = remaining*u*u*(3-2*u) + slope*u*(1-u)*(1-u)
        return min(1, fraction + blend - tail*u*u*(1-u))
    }
}

final class Packet:UIView {
    var ripped:((CGFloat)->Void)?
    var tearStarted:(()->Void)?
    private var hold:Timer?
    private var assisted:CFTimeInterval?
    private var assistFrom:CGFloat=0
    var onGrip:(()->Void)?
    var opened:(()->Void)?
    let image:UIImage
    private let flutters:Bool
    private let pouch=UIView()
    private let body=CALayer()
    private let glossWindow=CALayer()
    private let glimmer=CAGradientLayer()
    private var tilt:CGFloat=0
    private var pullLight:CGFloat=0
    private let ribbon=UIView()
    private let lip=CAShapeLayer()
    private let mouth=CAShapeLayer()
    private let silver=CAShapeLayer()
    private(set) var foil:Foil?
    private let fallback=UIImageView()
    private let count=192
    private var tear=Tear()
    private var progress:CGFloat=0
    private var done=false
    private var startTime:CFTimeInterval=0
    private var motion = RibbonMotion()
    private var previousFrame: CFTimeInterval = 0
    private var soundMark: CGFloat = 0
    private var finishing=false
    private var link:CADisplayLink?
    private var lastSound:CFTimeInterval=0
    private var y:CGFloat {bounds.height*0.135}
    private var reduced:Bool {UIAccessibility.isReduceMotionEnabled}
    init(_ rect:CGRect,page:Int){
        let design=PackDesign(page)
        flutters=page == Sheet.tour.rawValue || page == Sheet.honey.rawValue
        image=Art.packets[design.index]
        super.init(frame:rect)
        isAccessibilityElement=true;accessibilityTraits = .button
        accessibilityLabel="Open "+design.title
        accessibilityHint="Pull across the top seam, or double tap to open."
        pouch.isUserInteractionEnabled=false
        ribbon.isUserInteractionEnabled=false
        pouch.frame=bounds;ribbon.frame=bounds
        addSubview(pouch);addSubview(ribbon)
        let line=UIBezierPath()
        let dx=bounds.width/CGFloat(count)
        line.move(to:CGPoint(x:0,y:y))
        for i in 1...count {
            line.addLine(to:CGPoint(x:CGFloat(i)*dx,y:y+fray(i)))
        }
        let outline=line.copy() as! UIBezierPath
        outline.addLine(to:CGPoint(x:bounds.width,y:bounds.height))
        outline.addLine(to:CGPoint(x:0,y:bounds.height));outline.close()
        // The body never changes shape. Clip it once at print resolution
        // instead of nesting full-size masks under every moving reflection.
        let format=UIGraphicsImageRendererFormat()
        format.scale=min(UIScreen.main.scale,image.size.width/bounds.width)
        let printImage=UIGraphicsImageRenderer(size:bounds.size,format:format).image { _ in
            outline.addClip()
            self.image.draw(in:self.bounds)
        }
        body.frame=bounds;body.contents=printImage.cgImage
        StudioPrint.illuminate(printImage,as:.foil) { [weak self] lit in
            CATransaction.begin();CATransaction.setDisableActions(true)
            self?.body.contents=lit.cgImage
            CATransaction.commit()
        }
        pouch.layer.addSublayer(mouth);pouch.layer.addSublayer(silver)
        pouch.layer.addSublayer(body)
        mouth.fillColor=UIColor(hex:0x3d2144).cgColor
        silver.fillColor=UIColor(hex:0xdbdee8).cgColor
        let alpha=CALayer();alpha.frame=bounds;alpha.contents=printImage.cgImage
        glossWindow.frame=bounds;glossWindow.mask=alpha
        pouch.layer.addSublayer(glossWindow)
        glossWindow.addSublayer(glimmer)
        glimmer.frame=bounds.insetBy(dx:-bounds.width,dy:0)
        glimmer.startPoint=CGPoint(x:0.20,y:0.11)
        glimmer.endPoint=CGPoint(x:1.97/3,y:0.66)
        glimmer.colors=[0,0.01,0.15,0.03,0.08,0,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        glimmer.locations=[0,0.33,0.44,0.48,0.51,0.59,1]
        shine(0)
        lip.strokeColor=UIColor(hex:0xfffce6).cgColor;lip.fillColor=nil;lip.lineWidth=1.5
        lip.path=line.cgPath;pouch.layer.addSublayer(lip)
        pouch.shade(9,0.42)
        pouch.layer.shadowPath=UIBezierPath(roundedRect:bounds.insetBy(dx:6,dy:4),cornerRadius:8).cgPath
        if let canvas=Foil(image,size:bounds.size) {
            foil=canvas;ribbon.addSubview(canvas)
        }else{
            fallback.frame=CGRect(x:0,y:0,width:bounds.width,height:y+2)
            fallback.image=image;fallback.layer.contentsRect=CGRect(x:0,y:0,width:1,height:(y+2)/bounds.height)
            ribbon.addSubview(fallback)
        }
        drawTear(0,force:0,lift:0)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMoveToWindow(){
        super.didMoveToWindow()
        if window==nil {hold?.invalidate();hold=nil;link?.invalidate();link=nil}
    }
    func shine(_ angle:CGFloat){
        tilt=angle
        updateReflection()
    }
    private func updateReflection(){
        // Motion samples and the tearing finger share one reflection.
        // Neither input can reset the other's progress between frames.
        let angle=(tilt*0.66+pullLight).clamped(-0.90,0.90)
        CATransaction.begin();CATransaction.setDisableActions(true)
        glimmer.setAffineTransform(CGAffineTransform(translationX:angle*bounds.width,y:0))
        CATransaction.commit()
    }
    private func fray(_ i:Int)->CGFloat {
        sin(CGFloat(i)*13.7)*0.88+sin(CGFloat(i)*2.31)*0.53
    }
    private func drawTear(_ fraction:CGFloat,force:CGFloat,lift:CGFloat){
        let width=bounds.width
        let sign:CGFloat=tear.reverse ? -1:1
        let split=fraction
        let t=CACurrentMediaTime()
        // Start at the first broken crimp. Leave the last few millimetres
        // quiet for the separate pop that accompanies the open mouth.
        let spacing:CGFloat=soundMark==0 ? 0.008:0.035
        if fraction < 0.96 && fraction-soundMark >= spacing && t-lastSound > 0.061 {
            ripped?(force);lastSound=t;soundMark=fraction
        }
        if fraction>0 && progress==0 {
            tearStarted?()
            if !reduced {Sparkle.scatter(on:layer,around:CGRect(x:(tear.reverse ? width*0.95:width*0.05)-12,y:y-12,width:24,height:24),count:5)}
        }
        progress=fraction
        let root=width*(tear.reverse ? 1-fraction:fraction)
        let bend=reduced ? 0:(0.37+force*0.31+lift*1.25).clamped(0.13,0.98)
        foil?.bend(fraction,tear.reverse,bend)
        if foil==nil {fallback.transform=CGAffineTransform(translationX:0,y:-fraction*y*0.9).rotated(by:sign*fraction*0.18)}
        CATransaction.begin();CATransaction.setDisableActions(true)
        defer {CATransaction.commit()}
        lip.strokeStart=tear.reverse ? 1-fraction:0;lip.strokeEnd=tear.reverse ? 1:fraction
        func opening(_ height:CGFloat)->CGPath {
            let a=tear.reverse ? width-0.055*width:0.055*width
            let b=tear.reverse ? min(a,max(0.055*width,root)):max(a,min(width*0.945,root))
            let v=UIBezierPath();v.move(to:CGPoint(x:a,y:y+2))
            v.addQuadCurve(to:CGPoint(x:b,y:y+2),controlPoint:CGPoint(x:(a+b)/2,y:y-height*fraction))
            v.close();return v.cgPath
        }
        // The inner foil bows with the pull, then relaxes around the opening.
        let strain:CGFloat = reduced ? 0 : (force*0.55+lift*1.4).clamped(-0.18,0.8)
        mouth.path=opening(width*(0.088+0.051*strain))
        silver.path=opening(width*(0.048+0.038*strain))
        mouth.isHidden=split==0;silver.isHidden=split==0
        pullLight=sign*(fraction*0.46+lift*0.72)
        updateReflection()
    }
    // PLAY leaves the seam in the player's hands. A tap can skip the
    // pause, and an uninterrupted slow pull never races a countdown.
    func offerPull() {
        guard !reduced,window != nil,UIView.areAnimationsEnabled else {autoTear();return}
        UIAccessibility.post(notification:.screenChanged,argument:self)
        waitForPull()
    }
    private func waitForPull() {
        guard !done,!finishing,window != nil else{return}
        assisted=nil
        let deadline=Date(timeIntervalSinceNow:Tear.idleDelay)
        if let hold {
            hold.fireDate=deadline
            return
        }
        let timer=Timer(fireAt:deadline,interval:0,target:self,selector:#selector(idle(_:)),userInfo:nil,repeats:false)
        hold=timer
        RunLoop.main.add(timer,forMode:.common)
    }
    @objc private func idle(_ timer:Timer) {
        guard timer === hold else{return}
        hold=nil
        guard !done,!finishing,window != nil else{return}
        guard !reduced,UIView.areAnimationsEnabled else {finish();return}
        assisted=CACurrentMediaTime()-Tear.idleDelay
        assistFrom=tear.fraction
        startLink()
    }
    func begin(_ p:CGPoint){
        guard !done,!finishing else{return}
        onGrip?()
        tear.begin(p,width:bounds.width)
        waitForPull()
    }
    func pull(_ p:CGPoint){
        guard !done,!finishing else{return}
        let before=tear.fraction
        tear.pull(p,width:bounds.width)
        if tear.fraction>before {waitForPull()}
        if reduced || window==nil || !UIView.areAnimationsEnabled {
            drawTear(tear.fraction,force:0.4,lift:tear.lift)
            if progress>=0.985 {finish()}
        } else if tear.fraction>=0.985 {
            autoTear()
        } else {
            startLink()
        }
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let t=touches.first else{return};begin(t.location(in:self))
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let t=touches.first else{return};pull(t.location(in:self))
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        if let t=touches.first {pull(t.location(in:self))}
        if assisted != nil {return}
        if tear.shouldFinish { autoTear() } else { slacken() }
    }
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?) {
        slacken()
    }
    private func slacken() {
        guard !done,!finishing,assisted==nil else{return}
        tear.relax()
        waitForPull()
        if !reduced && window != nil && UIView.areAnimationsEnabled { startLink() }
    }
    override func accessibilityActivate()->Bool {autoTear();return true}
    func autoTear(){
        hold?.invalidate();hold=nil
        guard !done,!finishing else{return}
        if reduced || window == nil || !UIView.areAnimationsEnabled {finish();return}
        finishing=true
        startTime=CACurrentMediaTime()
        startLink()
    }
    private func startLink(){
        guard link==nil else{return}
        previousFrame = CACurrentMediaTime()
        let timer=CADisplayLink(target:self,selector:#selector(tick(_:)))
        timer.preferredFrameRateRange=CAFrameRateRange(minimum:60,maximum:120,preferred:120)
        link=timer;timer.add(to:.main,forMode:.common)
    }
    @objc private func tick(_ timer:CADisplayLink){
        guard !reduced,UIView.areAnimationsEnabled else {finish();return}
        let dt = CGFloat(timer.targetTimestamp - previousFrame)
        previousFrame = timer.targetTimestamp
        if !finishing {
            if let assisted {
                tear.assist(from:assistFrom,elapsed:timer.targetTimestamp-assisted)
                if tear.fraction>=0.985 {autoTear();return}
            }
            let settled = motion.step(to:tear.fraction, lift:tear.lift, elapsed:dt)
            drawTear(motion.fraction, force:motion.force, lift:motion.lift)
            if settled && assisted==nil {timer.invalidate();link=nil}
            return
        }
        // Carry the current pull velocity into the final release. When a
        // quick swipe outruns the display, don't replay it at tap speed.
        let duration = 0.105 + (tear.fraction > 0.5 ? 0.20 : 0.34) * (1-motion.fraction)
        let t = CGFloat((timer.targetTimestamp-startTime)/Double(duration)).clamped(0,1)
        let value = motion.finish(at:t, duration:duration)
        let eased=t*t*(3-2*t)
        let force = motion.force*(1-eased) + 0.34*sin(.pi*t)+0.68*eased
        drawTear(value,force:force,lift:motion.lift*(1-eased)+0.12*eased)
        if t>=1 {finish()}
    }
    private func finish(){
        guard !done else{return}
        hold?.invalidate();hold=nil
        done=true;link?.invalidate();link=nil
        if progress<1 {drawTear(1,force:0.62,lift:0.14)}
        opened?()
    }
    func discard(){
        let sign:CGFloat=tear.reverse ? -1:1
        let h=bounds.height
        if reduced {
            UIView.animate(withDuration:0.15,animations:{self.alpha=0}){_ in self.removeFromSuperview()}
            return
        }
        // A short fan of glints escapes along the open seam. These ride
        // the compositor while the paper expands, with no display link.
        let star=UIBezierPath()
        for j in 0..<8 {
            let a=CGFloat(j)*CGFloat.pi/4
            let r:CGFloat=j%2==0 ? 1:0.27
            let p=CGPoint(x:cos(a)*r,y:sin(a)*r)
            if j==0 {star.move(to:p)} else {star.addLine(to:p)}
        }
        star.close()
        let inks=[0xffdd57,0xfffdf3,0x76ecc2,0xc9a1ff,0xffb55d]
        if flutters {TourMotion.flutter(ribbon)}
        for i in 0..<13 {
            let f=CGFloat(i+1)/14
            let spark=CAShapeLayer()
            let radius=CGFloat(4+(i*7)%9)
            var scale=CGAffineTransform(scaleX:radius,y:radius*1.24)
            spark.path=star.cgPath.copy(using:&scale)
            spark.fillColor=UIColor(hex:inks[i%inks.count]).cgColor
            let start=CGPoint(x:bounds.width*(tear.reverse ? 1-f:f),y:y)
            spark.position=start;spark.opacity=0
            layer.addSublayer(spark)
            let fly=CABasicAnimation(keyPath:"position")
            fly.fromValue=start
            fly.toValue=start.offset(sign*(f-0.5)*h*0.44,-h*(0.11+0.06*CGFloat(i%3)))
            fly.duration=0.36
            fly.timingFunction=CAMediaTimingFunction(name:.easeOut)
            let glow=CAKeyframeAnimation(keyPath:"opacity")
            glow.values=[0,1,0.74,0];glow.keyTimes=[0,0.17,0.42,1];glow.duration=fly.duration
            let group=CAAnimationGroup()
            group.animations=[fly,glow];group.duration=fly.duration
            group.beginTime=CACurrentMediaTime()+0.09*Double(f)
            spark.add(group,forKey:"unseal")
        }
        UIView.animate(withDuration:0.47,delay:0,options:.curveEaseOut){
            self.ribbon.transform=CGAffineTransform(translationX:sign*h*0.43,y:-h*0.96).rotated(by:sign*0.53)
            self.ribbon.alpha=0
        }
        UIView.animate(withDuration:0.60,delay:0,options:.curveEaseIn){
            self.pouch.transform=CGAffineTransform(translationX:-h*0.08,y:max(h*1.47,(self.superview?.bounds.height ?? h)*0.87)).rotated(by:-0.16)
        }completion:{_ in self.removeFromSuperview()}
    }
}
