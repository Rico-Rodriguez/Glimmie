import UIKit

func lettering(_ size:CGFloat) -> UIFont {
    let base=UIFont.systemFont(ofSize:size,weight:.heavy)
    return UIFont(descriptor:base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor,size:size)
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
