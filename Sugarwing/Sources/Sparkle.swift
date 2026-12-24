import UIKit

enum Sparkle {
    // The placement router. Only the two placement call sites (the drop
    // handler and Vinyl.confirmFit) come through here: on a themed sheet
    // a fit puffs its own particles, everywhere else it is exactly the
    // shipped scatter. Packet, album and prize sparkles call scatter
    // directly and never see an ambience.
    static func burst(on layer:CALayer,around rect:CGRect,count:Int=6){
        guard let ambience=Ambience.current,ambience.style == .honey else {
            scatter(on:layer,around:rect,count:count);return
        }
        guard !UIAccessibility.isReduceMotionEnabled,UIView.areAnimationsEnabled else{return}
        let total=min(9,max(6,count+2))
        let phase=CGFloat.random(in:0...1)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let plane=CALayer()
        plane.frame=layer.bounds
        CATransaction.setCompletionBlock {plane.removeFromSuperlayer()}
        layer.addSublayer(plane)
        for i in 0..<total {
            let d=CGFloat.random(in:3...7)
            let dot=CAShapeLayer()
            dot.path=UIBezierPath(ovalIn:CGRect(x:-d/2,y:-d/2,width:d,height:d)).cgPath
            let a=phase+CGFloat(i)*2 * .pi/CGFloat(total)
            let p=CGPoint(x:rect.midX+cos(a)*rect.width*0.36,y:rect.midY+sin(a)*rect.height*0.36)
            dot.position=p;dot.opacity=0
            dot.fillColor=(i%2==0 ? ambience.moteGold:ambience.puffCream).cgColor
            dot.shadowColor=ambience.moteGold.cgColor
            dot.shadowOpacity=0.8;dot.shadowRadius=2.5;dot.shadowOffset = .zero
            let fade=CAKeyframeAnimation(keyPath:"opacity")
            fade.values=[0,1,1,0];fade.keyTimes=[0,0.14,0.6,1]
            let pop=CAKeyframeAnimation(keyPath:"transform.scale")
            pop.values=[0.4,1.15,0.9,0.3]
            let drift=CABasicAnimation(keyPath:"position")
            drift.fromValue=p;drift.toValue=p.offset(cos(a)*13,sin(a)*13-5)
            for effect in [fade,pop,drift] as [CAAnimation] {
                effect.duration=0.35
                dot.add(effect,forKey:nil)
            }
            plane.addSublayer(dot)
        }
        CATransaction.commit()
    }
    // Always composite above the Metal ink plane, including on a busy deal.
    static func scatter(on layer:CALayer,around rect:CGRect,count:Int=6){
        guard !UIAccessibility.isReduceMotionEnabled,UIView.areAnimationsEnabled else{return}
        let phase=CGFloat.random(in:0...1)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let plane=CALayer()
        plane.frame=layer.bounds
        CATransaction.setCompletionBlock {plane.removeFromSuperlayer()}
        layer.addSublayer(plane)
        for i in 0..<count {
            let star=CAShapeLayer(),path=UIBezierPath()
            let a=phase+CGFloat(i)*2 * .pi/CGFloat(count)
            let r=(min(rect.width,rect.height)*0.10).clamped(6,14)*(i%2==0 ? 1:0.73)
            let p=CGPoint(x:rect.midX+cos(a)*rect.width*0.39,y:rect.midY+sin(a)*rect.height*0.39)
            for k in 0..<8 {
                let t=CGFloat(k) * .pi/4
                let l=r*(k%2==0 ? 1:0.26)
                let q=CGPoint(x:l*cos(t),y:1.2*l*sin(t))
                if k==0 {path.move(to:q)} else {path.addLine(to:q)}
            }
            path.close()
            star.path=path.cgPath;star.position=p;star.opacity=0
            star.fillColor=UIColor.white.cgColor;star.shadowColor=UIColor(hex:0xffb645).cgColor
            star.shadowOpacity=0.94;star.shadowRadius=3;star.shadowOffset = .zero
            let fade=CAKeyframeAnimation(keyPath:"opacity")
            fade.values=[0,1,1,0];fade.keyTimes=[0,0.14,0.6,1]
            let pop=CAKeyframeAnimation(keyPath:"transform.scale")
            pop.values=[0.12,1.16,0.88,0.05]
            let drift=CABasicAnimation(keyPath:"position")
            drift.fromValue=p;drift.toValue=p.offset(cos(a)*8,sin(a)*8-4)
            for effect in [fade,pop,drift] as [CAAnimation] {
                effect.duration=0.35
                star.add(effect,forKey:nil)
            }
            plane.addSublayer(star)
        }
        CATransaction.commit()
    }
}
