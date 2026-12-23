import UIKit

enum PaperSlip {
    static func image(_ size:CGSize)->UIImage {
        UIGraphicsImageRenderer(size:size).image { output in
            let c=output.cgContext
            let rect=CGRect(origin:.zero,size:size)
            let edge=UIBezierPath()
            for side in 0...1 {
                let n=Int(size.width/4)
                for i in 0...n {
                    let x=CGFloat(side==0 ? i:n-i)*size.width/CGFloat(n)
                    let rag=2+sin(x*0.19+CGFloat(side))+cos(x*0.69)
                    let point=CGPoint(x:x,y:side==0 ? rag:size.height-rag)
                    if side==0 && i==0 {edge.move(to:point)} else {edge.addLine(to:point)}
                }
            }
            edge.close();edge.addClip()
            UIColor(hex:0xfff3d7).setFill();c.fill(rect)
            UIColor(patternImage:Pulp.fibres).setFill();c.fill(rect)
        }
    }
}

extension Game {
    func transition(deal:Bool=false){
        guard !reduced,view.window != nil,UIView.areAnimationsEnabled else {rebuild(deal:deal);return}
        UIView.transition(with:view,duration:0.25,options:[.transitionCrossDissolve,.allowAnimatedContent]){
            self.rebuild(deal:deal)
        }
    }
    func goHome(){
        guard !lock else{return}
        func arrive(){
            self.catalogOpen=false;self.isAlbum=true;self.foley.play(.turn);self.transition()
        }
        guard book.opened,!book.complete,!reduced,view.window != nil else{arrive();return}
        lock=true
        let token=epoch
        overview(true)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.60){[weak self] in
            guard let self,self.epoch==token else{return}
            arrive()
        }
    }
    func presentPage(_ id:Int,rewrap:Bool=false){
        guard !lock,book.openPage(id) else{return}
        if rewrap {book.opened=false}
        book.save()
        let previous = !book.opened && !reduced ? view.snapshotView(afterScreenUpdates:false):nil
        catalogOpen=false;isAlbum=false
        foley.play(.tick,weight:0.17)
        guard let previous else {transition(deal:true);return}
        rebuild(deal:true)
        guard let packet=wrapper else{return}
        previous.frame=view.bounds
        let blur=UIVisualEffectView(effect:nil)
        blur.frame=previous.bounds
        previous.addSubview(blur)
        previous.isUserInteractionEnabled=false
        view.insertSubview(previous,belowSubview:packet)
        menuBackdrop=previous
        packet.transform=CGAffineTransform(scaleX:0.92,y:0.92);packet.alpha=0
        UIView.animate(withDuration:0.25,delay:0,options:[.curveEaseOut,.allowUserInteraction]){
            blur.effect=UIBlurEffect(style:.systemThinMaterialDark)
            packet.transform = .identity;packet.alpha=1
        }
    }
}
