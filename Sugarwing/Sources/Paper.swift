import UIKit

func lettering(_ size:CGFloat) -> UIFont {
    UIFont(name:"Georgia-BoldItalic",size:size) ?? .systemFont(ofSize:size,weight:.bold)
}
func label(_ text:String,_ size:CGFloat,_ ink:UIColor,_ frame:CGRect)->UILabel {
    let l=UILabel(frame:frame)
    l.text=text;l.font=lettering(size);l.textColor=ink;l.textAlignment = .center
    l.adjustsFontSizeToFitWidth=true;l.minimumScaleFactor=0.55
    return l
}

final class Paper:UIView {
    let ink:UIColor
    let carrier:Bool
    init(_ frame:CGRect,ink:UIColor,carrier:Bool=false){
        self.ink=ink;self.carrier=carrier
        super.init(frame:frame)
        backgroundColor = .clear;isOpaque=false
        shade(5)
        layer.shadowPath=UIBezierPath(roundedRect:bounds,cornerRadius:19).cgPath
    }
    required init?(coder:NSCoder){fatalError()}
    override func draw(_ rect:CGRect){
        let ctx=UIGraphicsGetCurrentContext()!
        let base=UIBezierPath(roundedRect:bounds,cornerRadius:19)
        UIColor(hex:0xbe8959).setFill();base.fill()
        let page=UIBezierPath(roundedRect:bounds.insetBy(dx:0,dy:1.8).offsetBy(dx:0,dy:-1.8),cornerRadius:19)
        page.addClip()
        let colors=carrier ? [0xfffdfa,0xffefd4]:[0xfff7dc,0xfffef7,0xffedcf]
        let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors.map{UIColor(hex:$0).cgColor} as CFArray,locations:nil)!
        ctx.drawLinearGradient(gradient,start:.zero,end:CGPoint(x:bounds.width,y:bounds.height),options:[])
        for y in stride(from:13,to:Int(bounds.height),by:28) {
            for x in stride(from:13+(y/28%2)*14,to:Int(bounds.width),by:28){
                ink.withAlphaComponent(carrier ? 0.13:0.065).setFill()
                let s=(x+y)%3==0 ? 2.6:1.8
                UIBezierPath(ovalIn:CGRect(x:Double(x),y:Double(y),width:s,height:s)).fill()
            }
        }
        let frame=bounds.insetBy(dx:5,dy:6).offsetBy(dx:0,dy:-1.5)
        let rim=UIBezierPath(roundedRect:frame,cornerRadius:14)
        ink.withAlphaComponent(0.51).setStroke();rim.lineWidth=1.4;rim.stroke()
        let stitch=UIBezierPath(roundedRect:frame.insetBy(dx:3,dy:3),cornerRadius:11)
        UIColor(hex:0xcfa15a).setStroke();stitch.lineWidth=0.7
        stitch.setLineDash([2,3],count:2,phase:0);stitch.stroke()
    }
}

final class Well:UIView {
    let id:Int
    let highlight=UIImageView()
    init(_ place:Place,_ frame:CGRect,ink:UIColor){
        id=place.id;super.init(frame:frame)
        let shape=Art.stickers[id].withRenderingMode(.alwaysTemplate)
        // Lower lip, shadowed cut edge, soft flocked center.
        for (dy,inset,color) in [(1.8,0.0,0xffffff),(-0.7,0.0,0x967b62),(0.45,1.05,0xded1bd)] {
            let layer=UIImageView(image:shape)
            layer.frame=bounds.insetBy(dx:inset,dy:inset).offsetBy(dx:0,dy:dy)
            layer.tintColor=UIColor(hex:color);addSubview(layer)
        }
        highlight.image=shape;highlight.frame=bounds;highlight.tintColor=ink
        highlight.alpha=0;addSubview(highlight)
        isAccessibilityElement=true;accessibilityLabel="Space for "+Art.names[id]
        accessibilityTraits = .button
    }
    required init?(coder:NSCoder){fatalError()}
    func hint(){
        highlight.layer.removeAllAnimations()
        highlight.alpha=0.56
        UIView.animate(withDuration:UIAccessibility.isReduceMotionEnabled ? 1.8:0.68,delay:0.1,options:[.allowUserInteraction,.curveEaseOut]){
            self.highlight.alpha=0
        }
    }
}

final class Packet:UIView {
    var ripped:((CGFloat)->Void)?
    var opened:(()->Void)?
    private let top=UIImageView(image:Art.wrapper)
    private let sealed=UIImageView(image:Art.wrapper)
    private let bottom=UIImageView(image:Art.wrapper)
    private let arrow=UIImageView(image:UIImage(systemName:"chevron.forward.2"))
    private var start:CGPoint = .zero
    private var reverse=false
    private var initial:CGFloat=0
    private var progress:CGFloat=0
    private var done=false
    private let seam:CGFloat=0.135
    init(_ rect:CGRect){
        super.init(frame:rect)
        isAccessibilityElement=true;accessibilityTraits = .button;accessibilityLabel="Tear open Sugarwing Tea Party"
        for v in [bottom,sealed,top]{v.frame=bounds;addSubview(v)}
        arrow.frame=CGRect(x:bounds.width*0.095,y:bounds.height*seam-11,width:29,height:22)
        arrow.contentMode = .scaleAspectFit;arrow.tintColor=UIColor(hex:0xb6254c)
        arrow.backgroundColor=UIColor(hex:0xfff6de);arrow.layer.cornerRadius=11;arrow.clipsToBounds=true
        addSubview(arrow)
        if !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(withDuration:1,delay:0.2,options:[.autoreverse,.repeat,.allowUserInteraction]){
                self.arrow.center.x+=self.bounds.width*0.15
            }
        }
        update(0)
    }
    required init?(coder:NSCoder){fatalError()}
    func update(_ p:CGFloat){
        if Int(p*16)>Int(progress*16){ripped?(p)}
        progress=p
        let y=seam*bounds.height
        let edge=bounds.width*(reverse ? 1-p:p)
        let lifted=CGRect(x:reverse ? edge:0,y:0,width:bounds.width*p,height:y)
        let closed=CGRect(x:reverse ? 0:edge,y:0,width:bounds.width*(1-p),height:y)
        let path=UIBezierPath(rect:lifted)
        let lid=CAShapeLayer();lid.path=path.cgPath;top.layer.mask=lid
        let fixed=CAShapeLayer();fixed.path=UIBezierPath(rect:closed).cgPath;sealed.layer.mask=fixed
        let body=CAShapeLayer();body.path=UIBezierPath(rect:CGRect(x:0,y:y,width:bounds.width,height:bounds.height-y)).cgPath
        bottom.layer.mask=body
        let sign:CGFloat=reverse ? -1:1
        top.transform = .identity
        top.layer.anchorPoint=CGPoint(x:reverse ? 1-p:p,y:seam)
        top.layer.position=CGPoint(x:top.layer.anchorPoint.x*bounds.width,y:y)
        top.transform=CGAffineTransform(rotationAngle:sign*p*0.29)
        if p>0 {arrow.isHidden=true}
    }
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let t=touches.first,!done else{return}
        start=t.location(in:self);initial=progress
        if initial==0 {reverse=start.x>bounds.midX}
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let t=touches.first,!done else{return}
        let q=t.location(in:self)
        let d=max(abs(q.x-start.x),abs(q.y-start.y)*0.65)
        update(max(progress,min(1,initial+d/(bounds.width*0.72))))
        if progress>0.87 {finish()}
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        if progress>0.65 || progress-initial<0.04 {finish()}
    }
    override func accessibilityActivate()->Bool {finish();return true}
    private func finish(){
        guard !done else{return}
        done=true;update(1)
        UIView.animate(withDuration:UIAccessibility.isReduceMotionEnabled ? 0.12:0.44,animations:{
            self.top.center.y-=self.bounds.height*0.35
            self.top.alpha=0
            self.bottom.center.y+=self.bounds.height
            self.bottom.transform=CGAffineTransform(rotationAngle:-0.12)
            self.bottom.alpha=0
        }){_ in self.opened?()}
    }
}
