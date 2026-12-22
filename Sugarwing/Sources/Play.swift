import UIKit

final class Pickup:UIView {
    weak var game:Game?
    let id:Int
    var edge:UIBezierPath?
    override func point(inside point:CGPoint,with event:UIEvent?)->Bool {
        edge?.contains(point) ?? super.point(inside:point,with:event)
    }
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

enum Grip {
    // Adhesion resists the first few millimetres. Once lifted, a strip
    // cannot reattach until the player actually lets go.
    static func peel(distance:CGFloat,reach:CGFloat,previous:CGFloat)->CGFloat {
        let x=(distance/max(1,reach)).clamped(0,1)
        return max(previous,x*(0.65+0.35*x))
    }
    static func attraction(distance:CGFloat,radius:CGFloat)->CGFloat {
        let x=(1-distance/max(1,radius)).clamped(0,1)
        return x*x*(3-2*x)
    }
}

extension Game {
    func refill(_ deal:Bool=false, replacing used:Int?=nil){
        choice=nil;lastHint=nil
        let hadRecall = !parked.isEmpty
        restoreFloating()
        let waiting=book.waiting.filter{parked[$0]==nil}
        (board as? ReleasePaper)?.showGroup(book.waiting,slots:slots,outlines:book.showOutlines == true)
        // Leave holes in the hand. Keep both the faces and their hit
        // targets in place unless the return button needs its own space.
        if let used, !waiting.isEmpty, hadRecall == !parked.isEmpty,
           Set(loose.keys).subtracting([used]) == Set(waiting) {
            loose.removeValue(forKey:used)?.removeFromSuperview()
            rail.subviews.compactMap{$0 as? Pickup}.filter{$0.id==used}.forEach{$0.removeFromSuperview()}
            traySurface?.setNeedsDisplay()
            return
        }
        let prior=loose.mapValues { $0.center }
        rail.subviews.forEach{$0.removeFromSuperview()}
        loose=[:]
        if used==nil || !Set(trayOrder).isSuperset(of:waiting) {trayOrder=waiting}
        let fullSpan=landscape ? rail.bounds.height:rail.bounds.width
        let span=fullSpan-(parked.isEmpty ? 0:56)
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        if !parked.isEmpty {addRecall(fullSpan,depth)}
        let step=min(span/CGFloat(max(1,trayOrder.count)),depth*1.26)
        let side=min(depth-4,step-4)
        let start=(span-step*CGFloat(trayOrder.count))*0.5
        for (k,id) in trayOrder.enumerated(){
            guard waiting.contains(id),let well=slots[id] else{continue}
            let p=start+(CGFloat(k)+0.5)*step
            let stagger:CGFloat=trayOrder.count>1 ? (k%2==0 ? -1:1)*min(5,depth*0.04):0
            let center=landscape ? CGPoint(x:depth/2+stagger,y:p):CGPoint(x:p,y:depth/2+stagger)
            let limit=side/max(well.bounds.width,well.bounds.height)
            // Maintain the relative sizes of the pieces in small hands.
            let ratio=min(limit,zoom.zoomScale*1.1)
            let d=CGSize(width:well.bounds.width*ratio,height:well.bounds.height*ratio)
            let frame=CGRect(x:center.x-d.width/2,y:center.y-d.height/2,width:d.width,height:d.height)
            let v=well.makePiece(frame,foil:book.gilded?.contains(id)==true)
            let tilt:CGFloat=trayOrder.count>1 ? (k%2==0 ? -0.067:0.074):0
            v.restingTransform=CGAffineTransform(rotationAngle:tilt)
            v.transform=v.restingTransform;v.thickness=1.55
            v.shade(3.5,0.64)
            loose[id]=v
            var hit=landscape ? CGRect(x:0,y:p-step/2,width:depth,height:step):CGRect(x:p-step/2,y:0,width:step,height:depth)
            hit=hit.intersection(rail.bounds)
            rail.addSubview(v);rail.addSubview(Pickup(self,id,hit))
            if let point=prior[id],used != nil,!reduced {
                v.center=point
                UIView.animate(withDuration:0.21,delay:0,options:[.allowUserInteraction,.curveEaseOut]){v.center=center}
            }else if deal && !reduced {
                // Each piece slides into its own lane as the sheet pans.
                v.center = landscape
                    ? center.offset(book.mirror ? -depth*1.5:depth*1.5,0)
                    : center.offset(0,depth*1.5)
                v.transform=CGAffineTransform(rotationAngle:k%2==0 ? 0.16:-0.16).scaledBy(x:0.82,y:0.82)
                UIView.animate(withDuration:0.43,delay:0.075+0.038*Double(k),usingSpringWithDamping:0.86,initialSpringVelocity:0.5,options:[.allowUserInteraction]){
                    v.transform = v.restingTransform;v.center=center;v.bounds.size=d
                }
            }
        }
        guard !waiting.isEmpty else{return}
        if let canvas=PuffCanvas(self,parent:rail) {
            rail.addSubview(canvas)
            traySurface=canvas
        }
        if !reduced && (deal || used != nil),let canvas=traySurface {
            canvas.isHidden=true
            DispatchQueue.main.asyncAfter(deadline:.now()+(deal ? 0.74 : 0.23)){[weak canvas] in
                canvas?.isHidden=false
                canvas?.setNeedsDisplay()
            }
        }
    }
    // Reuse the preloaded pieces. Keep their Metal overlay hidden until
    // UIKit finishes moving the individual faces into the tray.
    func dealFromPacket(_ mouth: CGPoint) {
        let start = rail.convert(mouth, from:view)
        let canvas = traySurface
        canvas?.isHidden = true
        let hand = book.waiting
        for (index,id) in hand.enumerated() {
            guard let tile = loose[id] else { continue }
            let end = tile.center
            // Clear the crimp first, then let the pieces fan out in the air.
            // Keep the high point on screen even on a short landscape phone.
            let side = CGFloat(2*index - hand.count + 1) / CGFloat(max(1,hand.count-1))
            let rise = min(area.height*0.15, max(0, mouth.y - area.minY - tile.bounds.height*0.76))
            let apex = start.offset(side*min(area.width*0.17,105), -rise)
            let delay = min(0.105, Double(index)*0.035)
            tile.center = start
            tile.transform = CGAffineTransform(rotationAngle:side*0.13).scaledBy(x:0.90,y:0.90)
            tile.alpha = 0
            UIView.animateKeyframes(withDuration:0.68,delay:delay,options:[.calculationModeCubic],animations:{
                UIView.addKeyframe(withRelativeStartTime:0,relativeDuration:0.13) { tile.alpha=1 }
                UIView.addKeyframe(withRelativeStartTime:0,relativeDuration:0.31) {
                    tile.center = apex
                    tile.transform = CGAffineTransform(rotationAngle:side*0.34).scaledBy(x:1.20,y:1.20)
                }
                UIView.addKeyframe(withRelativeStartTime:0.31,relativeDuration:0.50) {
                    tile.center = end.offset(0,3)
                    tile.transform = tile.restingTransform.scaledBy(x:1.035,y:0.96)
                }
                UIView.addKeyframe(withRelativeStartTime:0.81,relativeDuration:0.19) {
                    tile.center = end
                    tile.transform = tile.restingTransform
                }
            })
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.80) { [weak canvas] in
            canvas?.isHidden=false
            canvas?.setNeedsDisplay()
        }
    }
    func stick(_ id:Int){
        guard book.placed.contains(id),stuck[id]==nil,let well=slots[id] else{return}
        well.isHidden=true
        let v=well.makePiece(well.frame)
        v.shade(0,0) // The sheet supplies the shared contact shadow.
        if book.gilded?.contains(id)==true {v.gild()}
        board.addSubview(v);stuck[id]=v
        if let layer=surface {board.bringSubviewToFront(layer);layer.setNeedsDisplay()}
        v.isAccessibilityElement=true;v.accessibilityLabel=Art.names[id]+", on sheet"
    }
    func select(_ id:Int?){
        if let item=selected {item.transform=item.restingTransform;item.shade(3.5,0.64)}
        choice=id
        selected?.transform=CGAffineTransform(scaleX:1.09,y:1.09).rotated(by:-0.06)
        selected?.shade(6)
        selected?.flash();traySurface?.setNeedsDisplay()
    }
    func hint(){
        guard let id=choice ?? book.waiting.first,let well=slots[id] else{return}
        book.markHint();book.save()
        if parked[id] != nil {recall(members(id))}
        frameGroup(region:well.frame)
        select(id);lastHint=id;well.hint();foley.play(.tick)
    }
    func target(_ id:Int)->CGRect {
        guard let well=slots[id] else{return .zero}
        return board.convert(well.frame,to:view)
    }
    func start(_ id:Int,_ p:CGPoint){
        guard !lock,grabbed==nil,let v=sourcePiece(id),let well=slots[id] else{return}
        stopCamera()
        select(nil)
        if parked[id] != nil {
            beginGroup(id)
            let copy=well.makePiece(v.convert(v.bounds,to:view),foil:v.isGilded)
            v.isHidden=true;view.addSubview(copy);grabbed=copy
            copy.addCap(in:self);carried=copy.cap
            if liftedBacking != nil {copy.shade(0,0)} else {copy.shade(6);copy.thickness=2}
            carried?.compress(at:copy.convert(p,from:view),pressed:true)
            pressPoint=p;origin=copy.center;dragStarted=false;near=false;peelStep=4;peelProgress=1
            zoom.isScrollEnabled=false;foley.play(.grip,weight:0.18)
            return
        }
        let source=rail.convert(v.center,to:view)
        let rect=CGRect(x:source.x-v.bounds.midX,y:source.y-v.bounds.midY,width:v.bounds.width,height:v.bounds.height)
        let copy=well.makePiece(rect,foil:v.isGilded)
        copy.transform=v.restingTransform;copy.thickness=1.45
        v.isHidden=true;view.addSubview(copy);grabbed=copy
        traySurface?.setNeedsDisplay()
        copy.addCap(in:self);carried=copy.cap
        pressPoint=p;origin=copy.center;dragStarted=false;near=false;peelStep=0;lastRelease=0
        zoom.isScrollEnabled=false
        peelProgress=0
        copy.shade(2.1,0.42)
        carried?.compress(at:copy.convert(p,from:view),pressed:true)
        foley.play(.grip,weight:0.17)
    }
    func move(_ p:CGPoint){
        guard let v=grabbed,let source=sourcePiece(v.id) else{return}
        let distance=p.distance(pressPoint)
        if !dragStarted {
            guard distance>4 else{return}
            dragStarted=true;lastRelease=CACurrentMediaTime()
            carried?.compress(at:.zero,pressed:false)
            foley.play(parked[v.id]==nil ? .peel:.lift,weight:0.22)
        }
        let r=target(v.id)
        let reach=min(60,max(34,0.61*source.bounds.width))
        let q=Grip.peel(distance:distance,reach:reach,previous:peelProgress)
        peelProgress=q
        let step=Int(q*4)
        if step>peelStep {
            peelStep=step
            let now=CACurrentMediaTime()
            if step==4 || now-lastRelease>0.04 {
                let speed=CGFloat(0.068/max(0.025,now-lastRelease)).clamped(0.5,1.4)
                foley.play(step==4 ? .release:.tack,weight:step==4 ? 0.44:0.14,speed:speed)
                lastRelease=now
            }
        }
        let w=source.bounds.width
        let d=w+(r.width-w)*q
        let lifted=p.offset(0,-min(42,d*0.45)*min(1,max(0,(p.y-pageFrame.minY)/64)))
        let follow=q*q*(3-2*q)
        var center=CGPoint(x:origin.x+follow*(lifted.x-origin.x),y:origin.y+follow*(lifted.y-origin.y))
        if parked[v.id] != nil {center=origin.offset(p.x-pressPoint.x,p.y-pressPoint.y)}
        let home=q>=0.8 && aim(v.id,center,p) != nil
        let match=home || q<0.8 ? nil:(neighbor(v.id,center) ?? (parked[v.id]==nil ? neighbor(v.id,p):nil))
        let to=match?.1 ?? CGPoint(x:r.midX,y:r.midY)
        let snap=home || match != nil
        if match?.0 != joinID {
            joinID=match?.0
            if let id=joinID {parked[id]?.flash()}
        }
        if snap && !near {
            foley.play(.grip,weight:0.33)
        }
        near=snap
        if snap {
            // Small finger tremors near the catch leave the seam seated.
            // A deliberate pull away still breaks the magnetic contact.
            let radius = match == nil ? max(32,min(r.width,r.height)*0.64) : (book.helped ? 41:23)
            let strength:CGFloat = book.helped ? 1:0.68
            let pull = strength*Grip.attraction(distance:center.distance(to),radius:radius)
            center.x+=(to.x-center.x)*pull;center.y+=(to.y-center.y)*pull
        }
        v.transform = .identity
        v.bounds.size=CGSize(width:d,height:d*r.height/r.width)
        v.center=center
        if !friends.isEmpty {moveFriends(v.id,center)}
        if parked[v.id]==nil {
            v.thickness=near ? 1.1:1.45+0.8*q
            v.peel(q,fromRight:pressPoint.x>origin.x)
        }
        carried?.setNeedsDisplay()
        let shadow = (liftedBacking as UIView?) ?? v
        shadow.shade(near ? 2.4:4+6*q,near ? 0.45:0.58)
        v.glint((p.x/size.width-0.5)*0.95)
        if !reduced && !near && friends.isEmpty {
            let lift=(p.x-pressPoint.x).clamped(-100,100)*0.00094
            let angle=atan2(source.restingTransform.b,source.restingTransform.a)
            v.transform=CGAffineTransform(rotationAngle:angle*(1-q)+q*lift)
        }
    }
    func aim(_ id:Int,_ center:CGPoint,_ finger:CGPoint)->CGPoint? {
        let r=target(id)
        guard pageFrame.intersects(r),pageFrame.insetBy(dx:-9,dy:-10).contains(finger) || pageFrame.contains(center) else{return nil}
        guard let well=slots[id],book.waiting.contains(id) else{return nil}
        let centerPoint=CGPoint(x:r.midX,y:r.midY)
        let tolerance:CGFloat=book.helped ? min(11,r.width*0.15):2
        let points=parked[id] == nil ? [center,finger]:[center]
        for point in points {
            let local=well.convert(point,from:view)
            if well.edge.contains(local) {return centerPoint}
            if point.distance(centerPoint)<min(r.width,r.height)*0.43+tolerance {return centerPoint}
        }
        return nil
    }
    func drop(_ p:CGPoint){
        guard let v=grabbed else{return}
        if !dragStarted && p.distance(pressPoint)<6 {
            v.removeFromSuperview();grabbed=nil;sourcePiece(v.id)?.isHidden=false;clearGroup()
            traySurface?.setNeedsDisplay()
            zoom.isScrollEnabled=true;select(v.id);foley.play(.lift)
            return
        }
        move(p)
        if peelProgress<0.8 && rail.frame.contains(p) {putBack();return}
        if joinID==nil,let hit=aim(v.id,v.center,p) {land(v,hit)}
        else {leaveLoose(v,p)}
    }
    func putBack(){
        guard let v=grabbed else{return}
        carried?.removeFromSuperview()
        if let old=parked[v.id] {
            old.isHidden=false;clearGroup();v.removeFromSuperview()
            grabbed=nil;zoom.isScrollEnabled=true
            return
        }
        grabbed=nil;lock=true;zoom.isScrollEnabled=true
        v.peel(1,fromRight:true);v.transform = .identity
        foley.play(.putBack)
        let token=epoch
        UIView.animate(withDuration:reduced ? 0.1:0.35,delay:0,usingSpringWithDamping:0.71,initialSpringVelocity:0.7,options:[]){
            v.center=self.origin;v.bounds.size=self.loose[v.id]?.bounds.size ?? v.bounds.size
            v.transform=self.loose[v.id]?.restingTransform ?? .identity
        }completion:{_ in
            guard token==self.epoch else{return}
            v.removeFromSuperview();self.loose[v.id]?.isHidden=false;self.traySurface?.setNeedsDisplay();self.lock=false
            if self.lastHint==v.id {self.slots[v.id]?.hint()}
        }
    }
    func land(_ v:Vinyl,_ hit:CGPoint){
        let r=target(v.id)
        let ids=members(v.id)
        var updated=book
        for id in ids {
            let frame=target(id)
            let point=id==v.id ? hit:CGPoint(x:frame.midX,y:frame.midY)
            guard updated.choose(id,center:point,slot:frame) else {putBack();return}
        }
        updated.award(ids)
        updated.onTable=floating.filter{!$0.ids.contains(v.id)}
        book=updated
        let newBatch=book.waiting.contains(where:{sourcePiece($0)==nil})
        let right=v.center.x>r.midX
        carried?.removeFromSuperview()
        book.save();lock=true;grabbed=nil
        v.peel(1,fromRight:true);v.transform = .identity
        let token=epoch
        let gap=v.center.distance(hit)
        let settle=Double((0.105+gap*0.0013).clamped(0.105,0.22))
        UIView.animate(withDuration:reduced ? 0.07:settle,delay:0,options:.curveEaseOut){
            self.liftedBacking?.frame=self.board.convert(self.groupRect(ids),to:self.view)
            self.liftedBacking?.shade(0,0)
            v.frame=r;v.thickness=0;v.shade(0,0)
            for (id,tile) in self.friends {
                tile.frame=self.target(id);tile.thickness=0;tile.shade(0,0)
            }
        }completion:{_ in
            guard token==self.epoch else{return}
            self.foley.play(.press,weight:0.82)
            self.clearGroup()
            for id in ids {
                self.parked.removeValue(forKey:id)?.superview?.removeFromSuperview()
                self.stick(id);self.stuck[id]?.press(fromRight:right)
                self.stuck[id]?.confirmFit()
                if ids.count>1 {self.stuck[id]?.foilSweep()}
            }
            v.removeFromSuperview()
            if let item=self.stuck[v.id] {self.surface?.seat(at:item.center)}
            if ids.count>1 && !self.reduced {
                let badge=label("✦  ×"+String(ids.count),15,UIColor(hex:0x522049),CGRect(x:0,y:0,width:64,height:30))
                badge.layer.cornerRadius=15;badge.clipsToBounds=true;badge.backgroundColor=UIColor(hex:0xffdf80)
                badge.center=CGPoint(x:r.midX.clamped(35,self.size.width-35),y:max(self.area.minY+75,r.minY))
                self.view.addSubview(badge)
                UIView.animate(withDuration:0.69,delay:0.12,options:[.curveEaseOut,.allowUserInteraction]){
                    badge.center.y-=42;badge.alpha=0
                }completion:{_ in badge.removeFromSuperview()}
            }
            self.counter()
            // Commit the landing and the next hand in one transaction.
            // Never clear the liner or jump to an overview between deals.
            self.refill(newBatch,replacing:newBatch ? nil:v.id)
            self.lock=false;self.zoom.isScrollEnabled=true
            if self.book.complete {self.finish(true)}
            else if newBatch {
                self.foley.play(.peel,weight:0.34)
                self.frameGroup()
            }
        }
    }
    @objc func tapBoard(_ t:UITapGestureRecognizer){
        guard grabbed==nil,!lock,!touchesParked(t) else{return}
        let p=t.location(in:view)
        if let id=choice,let v=sourcePiece(id) {
            if let hit=aim(id,p,p){
                start(id,v.convert(CGPoint(x:v.bounds.midX,y:v.bounds.midY),to:view))
                if let copy=grabbed {foley.play(.peel);land(copy,hit)}
            }else {v.bump();foley.play(.putBack);if lastHint==id {slots[id]?.hint()}}
        }else if let well=slots.values.first(where:{$0.edge.contains(t.location(in:$0))}) {
            if book.complete {previewSticker(well.id);return}
            if let piece=stuck[well.id]{surface?.seat(at:t.location(in:board));piece.flash();foley.play(.press,weight:0.52)}
            else if book.helped {loose[well.id]?.flash()}
        }
    }
    @objc func unpeel(_ hold:UILongPressGestureRecognizer){
        guard hold.state == .began,!lock,grabbed==nil,!touchesParked(hold),book.waiting.count<6 else{return}
        guard let well=slots.values.first(where:{$0.edge.contains(hold.location(in:$0))}),let v=stuck[well.id] else{return}
        if book.complete {
            tally?.removeFromSuperview()
            toolsBar.subviews.forEach { $0.isHidden = false }
        }
        book.lift(v.id)
        book.save();foley.play(.peel,weight:0.57)
        slots[v.id]?.isHidden=false;stuck[v.id]=nil;surface?.setNeedsDisplay()
        counter();refill()
        let rect=board.convert(v.frame,to:view)
        view.addSubview(v);v.frame=rect
        if let end=loose[v.id] {
            end.isHidden=true;lock=true
            let token=epoch
            UIView.animate(withDuration:reduced ? 0.1:0.32){
                v.center=self.rail.convert(end.center,to:self.view)
                v.bounds.size=end.bounds.size;v.transform=end.restingTransform
            }completion:{_ in
                guard token==self.epoch else{return}
                v.removeFromSuperview();end.isHidden=false;self.lock=false;end.flash();self.traySurface?.setNeedsDisplay()
            }
        }
    }
}
