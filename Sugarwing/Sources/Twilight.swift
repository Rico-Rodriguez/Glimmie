import UIKit

enum Twilight {
    static let ids = 124...159
    private static let atlas = Art.image("tour-cast","png").cgImage!
    static let band = Art.image("tour-band","png")
    static let underlays=IndexedAssets<UIImage>(2) {
        Art.image($0==0 ? "tour-underlay":"tour-underlay-wide","png")
    }
    static let stock:UIImage = {
        let tile = Art.image("tour-paper","png")
        return UIImage(cgImage:tile.cgImage!,scale:4,orientation:.up)
    }()
    // The old inverse meshes describe the silhouettes of the textured prints.
    // Use the unchanged dies and these independently fitted flat illustrations.
    static let boxes:[Int:[Int:[CGFloat]]] = {
        let url=Bundle.main.url(forResource:"tour-placements",withExtension:"json",subdirectory:"Media")!
        return try! JSONDecoder().decode([Int:[Int:[CGFloat]]].self,from:Data(contentsOf:url))
    }()
    static func sticker(_ id:Int)->UIImage {
        let i=id-ids.lowerBound, n=atlas.width/6
        let cell=CGRect(x:(i%6)*n,y:(i/6)*n,width:n,height:n)
        // Both the relief and Metal paths read packed premultiplied RGBA.
        let c=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,
            space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        c.draw(atlas.cropping(to:cell)!,in:CGRect(x:0,y:0,width:n,height:n))
        return UIImage(cgImage:c.makeImage()!)
    }
}

@MainActor enum TourMotion {
    private static var enabled:Bool {
        !UIAccessibility.isReduceMotionEnabled && UIView.areAnimationsEnabled
    }
    static func sheen(_ art:UIImageView,focused:Bool) {
        guard enabled else{return}
        let satin=CAGradientLayer()
        satin.frame=art.bounds
        satin.startPoint=CGPoint(x:-0.4,y:0.2)
        satin.endPoint=CGPoint(x:1.4,y:0.8)
        satin.colors=[0,0.03,0.20,0.04,0].map{UIColor.white.withAlphaComponent(CGFloat($0)).cgColor}
        satin.locations=[0,0.025,0.065,0.115,0.18]
        art.layer.addSublayer(satin)
        let pass=CABasicAnimation(keyPath:"locations")
        pass.fromValue=satin.locations
        pass.toValue=[0.82,0.845,0.885,0.935,1] as [NSNumber]
        pass.beginTime=satin.convertTime(CACurrentMediaTime(),from:nil)+(focused ? 0.34:0.16)
        pass.duration=0.82
        pass.timingFunction=CAMediaTimingFunction(name:.easeInEaseOut)
        satin.add(pass,forKey:"satin")
    }

    // Each mark is ink on its own stock. Only its opacity changes.
    private static func mark(_ layer:CALayer,_ p:CGPoint,_ r:CGFloat)->CAShapeLayer {
        let star=CAShapeLayer()
        let path=UIBezierPath()
        path.move(to:CGPoint(x:0,y:-r))
        for point in [CGPoint(x:r,y:0),CGPoint(x:0,y:r),CGPoint(x:-r,y:0),CGPoint(x:0,y:-r)] {
            path.addQuadCurve(to:point,controlPoint:.zero)
        }
        path.close()
        star.path=path.cgPath
        star.position=p
        star.fillColor=UIColor(hex:0xfff1aa).cgColor
        star.opacity=0
        layer.addSublayer(star)
        return star
    }
    static func printStars(_ paper:ReleasePaper) {
        let b=paper.bounds
        let coordinates:[CGPoint] = [
            CGPoint(x:0.016,y:0.15),CGPoint(x:0.984,y:0.61),
            CGPoint(x:0.016,y:0.38),CGPoint(x:0.984,y:0.86),
            CGPoint(x:0.23,y:1-0.016*b.width/b.height),CGPoint(x:0.76,y:1-0.016*b.width/b.height),
            CGPoint(x:0.699,y:0.265),CGPoint(x:0.75,y:0.316),
            CGPoint(x:0.265+0.00616*b.height/b.width,y:0.33537),
            CGPoint(x:0.693+0.008*b.height/b.width,y:0.563)
        ]
        for (i,t) in coordinates.enumerated() {
            let d=b.width*0.016
            let p=CGPoint(x:b.width*t.x,y:b.height*t.y)
            let star=mark(paper.layer,p,i<6 ? d*0.64:b.height*0.012)
            if i<6 {
                star.name="tourInk"
                star.fillColor=UIColor(hex:0xb59bdd).cgColor
            }
            star.opacity=0.48
            guard enabled else{continue}
            let glow=CAKeyframeAnimation(keyPath:"opacity")
            glow.values=[0.48,0.97,0.48,0.48]
            glow.keyTimes=[0,0.06,0.15,1]
            glow.duration=4
            glow.repeatCount = .infinity
            glow.timeOffset=Double(i)*0.66
            glow.calculationMode = .linear
            star.add(glow,forKey:"twinkle")
        }
    }
    static func finish(_ paper:UIView) {
        guard enabled else{return}
        for star in paper.layer.sublayers ?? [] where star.name=="tourInk" {
            let glint=CAKeyframeAnimation(keyPath:"transform.scale")
            glint.values=[1,1.48,1.08,1];glint.duration=0.44
            star.add(glint,forKey:"finish")
            let light=CABasicAnimation(keyPath:"fillColor")
            light.fromValue=UIColor(hex:0xfab63b).cgColor
            light.toValue=UIColor(hex:0xb59bdd).cgColor
            light.duration=0.44
            star.add(light,forKey:"sunrise")
        }
    }
    static func settle(_ piece:Vinyl,lead:Bool) {
        guard enabled else{return}
        let press=CAKeyframeAnimation(keyPath:"transform.scale.y")
        press.values=[1,0.964,1.003,1];press.keyTimes=[0,0.28,0.72,1]
        press.duration=0.18
        press.calculationMode = .cubic
        piece.layer.add(press,forKey:"settle")
        guard lead else{return}
        let box=piece.printRect.applying(CGAffineTransform(scaleX:piece.bounds.width,y:piece.bounds.height))
        for i in 0...1 {
            let p=CGPoint(x:box.midX+box.width*(i==0 ? 0.20:0.10),y:box.midY-box.height*(i==0 ? 0.13:0.19))
            let star=mark(piece.layer,p,min(box.width,box.height)*(i==0 ? 0.076:0.045))
            let pulse=CAKeyframeAnimation(keyPath:"opacity")
            pulse.values=[0,0.93,0];pulse.duration=0.24
            pulse.beginTime=star.convertTime(CACurrentMediaTime(),from:nil)+0.055*Double(i)
            CATransaction.begin()
            CATransaction.setCompletionBlock {star.removeFromSuperlayer()}
            star.add(pulse,forKey:"catchlight")
            CATransaction.commit()
        }
    }
    static func flutter(_ ribbon:UIView) {
        guard enabled else{return}
        let wave=CAKeyframeAnimation(keyPath:"transform.rotation.z")
        wave.isAdditive=true
        wave.values=[0,-0.044,0.024,-0.017,0.008,0]
        wave.duration=0.37;wave.calculationMode = .cubic
        ribbon.layer.add(wave,forKey:"flutter")
    }
}
