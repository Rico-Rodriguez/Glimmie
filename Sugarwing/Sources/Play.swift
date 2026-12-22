import UIKit

final class Pickup:UIView {
    weak var game:Game?
    let id:Int
    init(_ game:Game,_ id:Int,_ frame:CGRect){
        self.id=id;self.game=game;super.init(frame:frame)
        isAccessibilityElement=true;accessibilityLabel=Art.names[id];accessibilityTraits = .button
        isExclusiveTouch=true
    }
    required init?(coder:NSCoder){fatalError()}
    override func touchesBegan(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let game=game,let t=touches.first else{return}
        game.start(id,t.location(in:game.view))
    }
    override func touchesMoved(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let game=game,let t=touches.first,game.grabbed?.id==id else{return}
        game.move(t.location(in:game.view))
    }
    override func touchesEnded(_ touches:Set<UITouch>,with event:UIEvent?){
        guard let game=game,let t=touches.first,game.grabbed?.id==id else{return}
        game.drop(t.location(in:game.view))
    }
    override func touchesCancelled(_ touches:Set<UITouch>,with event:UIEvent?){
        if game?.grabbed?.id==id {game?.putBack()}
    }
    override func accessibilityActivate()->Bool {
        game?.select(id);return true
    }
}

extension Game {
    func refill(_ deal:Bool=false, replacing used:Int?=nil){
        let prior=loose.mapValues { $0.center }
        rail.subviews.forEach{$0.removeFromSuperview()}
        loose=[:];choice=nil;lastHint=nil
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        let step=(span-62)/CGFloat(slotsInRail)
        let side=min(depth-17,step-4)
        for (k,id) in book.waiting.prefix(slotsInRail).enumerated(){
            let p=CGFloat(k)*step+step/2+9
            let center=landscape ? CGPoint(x:depth/2,y:p):CGPoint(x:p,y:depth/2)
            let frame=CGRect(x:center.x-side/2,y:center.y-side/2,width:side,height:side)
            let v=Vinyl(id,frame)
            loose[id]=v
            rail.addSubview(v);rail.addSubview(Pickup(self,id,frame.insetBy(dx:-2,dy:-2)))
            if used != nil, !reduced {
                if let point=prior[id] {
                    v.center=point
                    UIView.animate(withDuration:0.2,delay:0,options:[.allowUserInteraction,.curveEaseOut]){
                        v.center=center
                    }
                }else{
                    v.bump(0.55)
                    v.flash()
                }
            }else if deal && !reduced {
                v.transform=CGAffineTransform(translationX:landscape ? 0:90,y:landscape ? 90:0).scaledBy(x:0.5,y:0.5)
                v.alpha=0
                UIView.animate(withDuration:0.45,delay:0.065*Double(k),usingSpringWithDamping:0.74,initialSpringVelocity:0.5,options:[.allowUserInteraction]){
                    v.transform = .identity;v.alpha=1
                }
            }
        }
        let x=landscape ? depth/2:span-30
        let y=landscape ? span-30:depth/2
        if book.waiting.count>slotsInRail {
            button(rail,"arrow.triangle.2.circlepath","More stickers",x,y){g in
                g.book.cycle(g.slotsInRail);g.book.save();g.foley.play(.turn);g.refill(true)
            }
        }else if !book.complete {
            button(rail,"speaker.wave.2","Toggle sound",x,y){g in
                g.book.quiet.toggle();g.foley.quiet=g.book.quiet;g.book.save();g.refill()
            }.setImage(UIImage(systemName:book.quiet ? "speaker.slash.fill":"speaker.wave.2.fill"),for:.normal)
        }
    }
    func stick(_ id:Int){
        guard let well=slots[id] else{return}
        well.isHidden=true
        let v=Vinyl(id,well.frame);board.addSubview(v);stuck[id]=v
        v.isAccessibilityElement=true;v.accessibilityLabel=Art.names[id]+", placed"
    }
    func select(_ id:Int?){
        selected?.transform = .identity;selected?.shade(2)
        choice=id
        selected?.transform=CGAffineTransform(scaleX:1.09,y:1.09).rotated(by:-0.06)
        selected?.shade(6)
        selected?.flash()
    }
    func hint(){
        guard let id=choice ?? book.waiting.first,let well=slots[id] else{return}
        if zoom.zoomScale>1 {zoom.scrollRectToVisible(board.convert(well.frame,to:zoom),animated:!reduced)}
        select(id);lastHint=id;well.hint();foley.play(.tick)
    }
    func target(_ id:Int)->CGRect {
        guard let well=slots[id] else{return .zero}
        return board.convert(well.frame,to:view)
    }
    func start(_ id:Int,_ p:CGPoint){
        guard !lock,grabbed==nil,let v=loose[id] else{return}
        select(nil)
        let rect=rail.convert(v.frame,to:view)
        let copy=Vinyl(id,rect)
        v.isHidden=true;view.addSubview(copy);grabbed=copy
        pressPoint=p;origin=copy.center;dragStarted=false;near=false
        zoom.isScrollEnabled=false
        copy.shade(5);copy.peel(0.12,fromRight:p.x>origin.x)
        foley.play(.tick,weight:0.2)
    }
    func move(_ p:CGPoint){
        guard let v=grabbed else{return}
        let distance=p.distance(pressPoint)
        if !dragStarted {
            guard distance>4 else{return}
            dragStarted=true;foley.play(.peel,weight:0.48)
        }
        let r=target(v.id)
        let q=min(1,distance/40)
        let w=loose[v.id]!.bounds.width
        let d=w+(min(186,r.width*1.04)-w)*q
        let lifted=p.offset(0,-min(42,d*0.45)*min(1,max(0,(p.y-pageFrame.minY)/64)))
        var center=CGPoint(x:origin.x+q*(lifted.x-origin.x),y:origin.y+q*(lifted.y-origin.y))
        let to=CGPoint(x:r.midX,y:r.midY)
        let snap=aim(v.id,center,p) != nil
        if snap && !near {
            foley.play(.tick,weight:0.44);slots[v.id]?.hint()
        }
        near=snap
        if snap && book.helped {
            center.x+=(to.x-center.x)*0.70;center.y+=(to.y-center.y)*0.70
        }
        v.transform = .identity
        v.bounds.size=CGSize(width:d,height:d)
        v.center=center
        v.peel(q,fromRight:pressPoint.x>origin.x)
        v.shade(near ? 3:9)
        v.glint((p.x/size.width-0.5)*0.95)
        if !reduced && !near {v.transform=CGAffineTransform(rotationAngle:(p.x-pressPoint.x).clamped(-100,100)*0.00094)}
    }
    func aim(_ id:Int,_ center:CGPoint,_ finger:CGPoint)->CGPoint? {
        let r=target(id)
        guard pageFrame.intersects(r),pageFrame.insetBy(dx:-9,dy:-10).contains(finger) || pageFrame.contains(center) else{return nil}
        // Test against a copy. Commit only on release, including tap-to-place.
        var trial=book
        if trial.choose(id,center:center,slot:r) {return center}
        if trial.choose(id,center:finger,slot:r) {return finger}
        return nil
    }
    func drop(_ p:CGPoint){
        guard let v=grabbed else{return}
        if !dragStarted && p.distance(pressPoint)<6 {
            v.removeFromSuperview();grabbed=nil;loose[v.id]?.isHidden=false
            zoom.isScrollEnabled=true;select(v.id);foley.play(.lift)
            return
        }
        move(p)
        if let hit=aim(v.id,v.center,p) {land(v,hit)} else {putBack()}
    }
    func putBack(){
        guard let v=grabbed else{return}
        grabbed=nil;lock=true;zoom.isScrollEnabled=true
        v.peel(1,fromRight:true);v.transform = .identity
        foley.play(.putBack)
        let token=epoch
        UIView.animate(withDuration:reduced ? 0.1:0.35,delay:0,usingSpringWithDamping:0.71,initialSpringVelocity:0.7,options:[]){
            v.center=self.origin;v.bounds.size=self.loose[v.id]?.bounds.size ?? v.bounds.size
        }completion:{_ in
            guard token==self.epoch else{return}
            v.removeFromSuperview();self.loose[v.id]?.isHidden=false;self.lock=false
            if self.lastHint==v.id {self.slots[v.id]?.hint()}
        }
    }
    func land(_ v:Vinyl,_ hit:CGPoint){
        let r=target(v.id)
        guard book.choose(v.id,center:hit,slot:r) else {putBack();return}
        // Let a fresh sticker take the vacated spot, leaving the other choices still.
        let sorted=(book.order[book.page] ?? []).filter { loose[$0] != nil }
        var waiting=book.waiting
        if let vacancy=sorted.firstIndex(of:v.id),waiting.count>=slotsInRail {
            let next=waiting.remove(at:slotsInRail-1)
            waiting.insert(next,at:vacancy)
            book.order[book.page]=Array(book.placed)+waiting
        }
        book.save();lock=true;grabbed=nil
        v.peel(1,fromRight:true);v.transform = .identity
        let token=epoch
        UIView.animate(withDuration:reduced ? 0.07:0.15,delay:0,options:.curveEaseIn){
            v.frame=r;v.shade(1)
        }completion:{_ in
            guard token==self.epoch else{return}
            self.foley.play(.press,weight:0.82)
            self.stick(v.id);v.removeFromSuperview()
            self.stuck[v.id]?.bump(0.92);self.stuck[v.id]?.flash()
            self.lock=false;self.zoom.isScrollEnabled=true
            self.counter();self.refill(replacing:v.id)
            if self.book.complete {self.finish(true)}
        }
    }
    @objc func tapBoard(_ t:UITapGestureRecognizer){
        guard grabbed==nil,!lock else{return}
        let p=t.location(in:view)
        if let id=choice,let v=loose[id] {
            if let hit=aim(id,p,p){
                start(id,rail.convert(v.center,to:view))
                if let copy=grabbed {foley.play(.peel);land(copy,hit)}
            }else {v.bump();foley.play(.putBack);if lastHint==id {slots[id]?.hint()}}
        }else if let piece=stuck.values.filter({$0.frame.contains(t.location(in:board))}).min(by:{$0.center.distance(t.location(in:board))<$1.center.distance(t.location(in:board))}) {
            piece.bump();piece.flash();foley.play(.press,weight:0.52)
        }else if let well=slots.values.first(where:{!$0.isHidden && $0.frame.contains(t.location(in:board))}) {
            well.hint()
            if book.helped {loose[well.id]?.flash()}
        }
    }
    @objc func unpeel(_ hold:UILongPressGestureRecognizer){
        guard hold.state == .began,!lock,grabbed==nil else{return}
        let p=hold.location(in:board)
        guard let v=stuck.values.filter({$0.frame.contains(p)}).min(by:{$0.center.distance(p)<$1.center.distance(p)}) else{return}
        book.filled[book.page]?.remove(v.id)
        book.order[book.page]?.removeAll{$0==v.id}
        book.order[book.page]?.insert(v.id,at:0)
        book.save();foley.play(.peel,weight:0.57)
        slots[v.id]?.isHidden=false;stuck[v.id]=nil
        counter();refill()
        let rect=board.convert(v.frame,to:view)
        view.addSubview(v);v.frame=rect
        if let end=loose[v.id] {
            end.isHidden=true;lock=true
            let token=epoch
            UIView.animate(withDuration:reduced ? 0.1:0.32){
                v.frame=self.rail.convert(end.frame,to:self.view)
            }completion:{_ in
                guard token==self.epoch else{return}
                v.removeFromSuperview();end.isHidden=false;self.lock=false;end.bump()
            }
        }
    }
}
