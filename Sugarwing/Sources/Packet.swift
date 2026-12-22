import UIKit

// Only forward motion tears fresh foil. Pulling back slackens the
// detached ribbon without resealing the opening.
struct Tear {
    private(set) var fraction:CGFloat=0
    private(set) var reverse=false
    private(set) var lift:CGFloat=0
    private(set) var tension:CGFloat=0
    private var anchor=CGPoint.zero
    private var previous=CGPoint.zero
    private var baseline:CGFloat=0
    mutating func begin(_ p:CGPoint,width:CGFloat){
        if fraction==0 {reverse=p.x>width*0.5}
        anchor=p;previous=p;baseline=fraction
    }
    mutating func pull(_ p:CGPoint,width:CGFloat){
        guard width>0 else{return}
        let sign:CGFloat=reverse ? -1:1
        let travel=sign*(p.x-anchor.x)
        let d=max(travel,abs(p.y-anchor.y)*0.51)
        let forward=sign*(p.x-previous.x)/width
        tension=(tension*0.59+forward*6).clamped(0,1)
        lift=((anchor.y-p.y)/width).clamped(-0.19,0.35)
        fraction=max(fraction,min(1,baseline+d/(width*0.83)))
        previous=p
    }
}

final class Packet:UIView {
    var ripped:((CGFloat)->Void)?
    var opened:(()->Void)?
    let image:UIImage
    private let pouch=UIView()
    private let body=CALayer()
    private let glimmer=CAGradientLayer()
    private let ribbon=UIView()
    private let tab=UIImageView(image:UIImage(systemName:"chevron.forward.2"))
    private let lip=CAShapeLayer()
    private let mouth=CAShapeLayer()
    private let silver=CAShapeLayer()
    private var slats=[CALayer]()
    private let count=72
    private var tear=Tear()
    private var progress:CGFloat=0
    private var done=false
    private var startTime:CFTimeInterval=0
    private var startAt:CGFloat=0
    private var touchStart:CGFloat=0
    private var link:CADisplayLink?
    private var lastSound:CFTimeInterval=0
    private var y:CGFloat {bounds.height*0.135}
    private var reduced:Bool {UIAccessibility.isReduceMotionEnabled}
    init(_ rect:CGRect,sheet:Sheet){
        image=Art.packets[sheet.rawValue]
        super.init(frame:rect)
        isAccessibilityElement=true;accessibilityTraits = .button
        accessibilityLabel="Open "+sheet.name
        accessibilityHint="Swipe across the top seam, or double tap."
        pouch.frame=bounds;ribbon.frame=bounds
        addSubview(pouch);addSubview(ribbon)
        let mask=CAShapeLayer()
        let line=UIBezierPath()
        let dx=bounds.width/CGFloat(count)
        line.move(to:CGPoint(x:0,y:y))
        for i in 1...count {
            line.addLine(to:CGPoint(x:CGFloat(i)*dx,y:y+fray(i)))
        }
        let outline=line.copy() as! UIBezierPath
        outline.addLine(to:CGPoint(x:bounds.width,y:bounds.height))
        outline.addLine(to:CGPoint(x:0,y:bounds.height));outline.close()
        mask.path=outline.cgPath
        body.frame=bounds;body.contents=image.cgImage;body.mask=mask
        pouch.layer.addSublayer(mouth);pouch.layer.addSublayer(silver)
        pouch.layer.addSublayer(body)
        mouth.fillColor=UIColor(hex:0x3d2144).cgColor
        silver.fillColor=UIColor(hex:0xdbdee8).cgColor
        pouch.layer.addSublayer(glimmer)
        let alpha=CALayer();alpha.frame=bounds;alpha.contents=image.cgImage
        let cut=CAShapeLayer();cut.path=outline.cgPath;alpha.mask=cut;glimmer.mask=alpha
        glimmer.frame=bounds
        glimmer.colors=[0,0.015,0.34,0.05,0.18,0,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        glimmer.locations=[0,0.33,0.44,0.48,0.51,0.59,1]
        shine(0)
        lip.strokeColor=UIColor(hex:0xfffce6).cgColor;lip.fillColor=nil;lip.lineWidth=1.5
        lip.path=line.cgPath;pouch.layer.addSublayer(lip)
        ribbon.shade(3,0.44)
        for i in 0..<count {
            let slat=CALayer()
            slat.anchorPoint=CGPoint(x:0.5,y:1)
            let h=y+fray(i)+0.5
            slat.bounds=CGRect(x:0,y:0,width:dx+0.7,height:h)
            slat.contents=image.cgImage
            slat.contentsRect=CGRect(x:CGFloat(i)/CGFloat(count),y:0,width:1/CGFloat(count),height:h/bounds.height)
            let shine=CALayer();shine.frame=slat.bounds;shine.backgroundColor=UIColor.white.cgColor
            let shadeMask=CALayer();shadeMask.contents=image.cgImage;shadeMask.contentsRect=slat.contentsRect;shadeMask.frame=slat.bounds
            shine.mask=shadeMask;slat.addSublayer(shine)
            ribbon.layer.addSublayer(slat);slats.append(slat)
        }
        tab.frame=CGRect(x:bounds.width*0.078,y:y-10,width:28,height:20)
        tab.tintColor=UIColor(hex:0xab154e);tab.contentMode = .scaleAspectFit
        tab.backgroundColor=UIColor(hex:0xfff6e0);tab.layer.cornerRadius=10;tab.clipsToBounds=true
        addSubview(tab)
        if !reduced {
            UIView.animate(withDuration:0.85,delay:0.2,options:[.autoreverse,.repeat,.allowUserInteraction]){
                self.tab.center.x+=self.bounds.width*0.15
            }
        }
        drawTear(0,force:0,lift:0)
    }
    required init?(coder:NSCoder){fatalError()}
    override func didMoveToWindow(){
        super.didMoveToWindow()
        if window==nil {link?.invalidate();link=nil}
    }
    func shine(_ angle:CGFloat){
        CATransaction.begin();CATransaction.setDisableActions(true)
        glimmer.startPoint=CGPoint(x:-0.4+angle,y:0.11)
        glimmer.endPoint=CGPoint(x:0.97+angle,y:0.66)
        CATransaction.commit()
    }
    private func fray(_ i:Int)->CGFloat {
        CGFloat((i*13+i*i*7)%17-8)*min(0.165,bounds.width/2400)
    }
    private func drawTear(_ fraction:CGFloat,force:CGFloat,lift:CGFloat){
        let width=bounds.width
        let sign:CGFloat=tear.reverse ? -1:1
        let countF=CGFloat(count),step=width/countF
        let split=min(count,Int((fraction*countF).rounded()))
        let t=CACurrentMediaTime()
        if fraction>progress && t-lastSound>0.038 {
            ripped?(force);lastSound=t
        }
        progress=fraction
        tab.isHidden=fraction>0
        let root=tear.reverse ? width-CGFloat(split)*step:CGFloat(split)*step
        var tip=CGPoint(x:root,y:y)
        CATransaction.begin();CATransaction.setDisableActions(true)
        defer {CATransaction.commit()}
        // Integrate a bent strip from the point where the seam is still
        // attached. The arc length never changes with the finger height.
        for i in 0..<count {
            let index=tear.reverse ? count-1-i:i
            let slat=slats[index]
            slat.position=CGPoint(x:(CGFloat(index)+0.5)*step,y:y+fray(index)+0.25)
            slat.setAffineTransform(.identity);slat.sublayers?.first?.opacity=0
        }
        if split>0 {
            let bend=reduced ? 0:(0.56+force*0.28+lift*1.65)
            for k in 0..<split {
                let index=tear.reverse ? count-split+k:split-1-k
                let slat=slats[index]
                let u=(CGFloat(k)+0.5)/CGFloat(split)
                let wave=sin(u*6.1+fraction*3.6)*0.17
                let angle=bend*(1-exp(-u*7))*(1-0.73*u)+wave*(reduced ? 0:1)
                let vector=CGPoint(x:-sign*cos(angle)*step,y:-sin(angle)*step)
                slat.position=tip.offset(vector.x/2,vector.y/2+fray(index))
                let thickness=1+0.076*sin(u*7.4+fraction*3)
                slat.setAffineTransform(CGAffineTransform(a:cos(angle)*1.04,b:sign*sin(angle),c:0,d:thickness,tx:0,ty:0))
                let tint=sin(angle*7+u*3)
                slat.sublayers?.first?.backgroundColor=(tint>0 ? UIColor.white:UIColor(hex:0x422247)).cgColor
                slat.sublayers?.first?.opacity=Float(abs(tint)*0.39)
                tip=tip.offset(vector.x,vector.y)
            }
        }
        lip.strokeStart=tear.reverse ? 1-fraction:0;lip.strokeEnd=tear.reverse ? 1:fraction
        func opening(_ height:CGFloat)->CGPath {
            let a=tear.reverse ? width-0.055*width:0.055*width
            let b=tear.reverse ? min(a,max(0.055*width,root)):max(a,min(width*0.945,root))
            let v=UIBezierPath();v.move(to:CGPoint(x:a,y:y+2))
            v.addQuadCurve(to:CGPoint(x:b,y:y+2),controlPoint:CGPoint(x:(a+b)/2,y:y-height*fraction))
            v.close();return v.cgPath
        }
        mouth.path=opening(width*0.082);silver.path=opening(width*0.037)
        mouth.isHidden=split==0;silver.isHidden=split==0
        shine((fraction-0.25)*0.6+lift)
    }
    func begin(_ p:CGPoint){
        guard !done,link==nil else{return}
        touchStart=progress;tear.begin(p,width:bounds.width)
    }
    func pull(_ p:CGPoint){
        guard !done,link==nil else{return}
        tear.pull(p,width:bounds.width)
        drawTear(tear.fraction,force:tear.tension,lift:tear.lift)
        if progress>=0.985 {finish()}
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let t=touches.first else{return};begin(t.location(in:self))
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let t=touches.first else{return};pull(t.location(in:self))
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        if progress>0.78 || progress==0 || abs(progress-touchStart)<0.015 {autoTear()}
    }
    override func accessibilityActivate()->Bool {autoTear();return true}
    func autoTear(){
        guard !done,link==nil else{return}
        if reduced || !UIView.areAnimationsEnabled {finish();return}
        startAt=progress;startTime=CACurrentMediaTime()
        let timer=CADisplayLink(target:self,selector:#selector(tick(_:)))
        link=timer;timer.add(to:.main,forMode:.common)
    }
    @objc private func tick(_ timer:CADisplayLink){
        let duration=0.14+0.52*(1-startAt)
        let t=CGFloat((CACurrentMediaTime()-startTime)/Double(duration)).clamped(0,1)
        drawTear(startAt+(1-startAt)*t*t*(3-2*t),force:sin(.pi*t),lift:0.12)
        if t>=1 {finish()}
    }
    private func finish(){
        guard !done else{return}
        done=true;link?.invalidate();link=nil
        drawTear(1,force:0.62,lift:0.14)
        opened?()
    }
    func discard(){
        let sign:CGFloat=tear.reverse ? -1:1
        let h=bounds.height
        if reduced {
            UIView.animate(withDuration:0.15,animations:{self.alpha=0}){_ in self.removeFromSuperview()}
            return
        }
        UIView.animate(withDuration:0.47,delay:0,options:.curveEaseOut){
            self.ribbon.transform=CGAffineTransform(translationX:sign*h*0.24,y:-h*0.39).rotated(by:sign*0.53)
            self.ribbon.alpha=0
        }
        UIView.animate(withDuration:0.67,delay:0.04,options:.curveEaseIn){
            self.pouch.transform=CGAffineTransform(translationX:-h*0.08,y:h*1.47).rotated(by:-0.16)
        }completion:{_ in self.removeFromSuperview()}
    }
}
