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
        isAccessibilityElement=true;accessibilityLabel=Art.names[game.book.art(id)];accessibilityTraits = .button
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
    // Measure from the lower edge in screen points, including any pieces
    // attached below the one being carried. Leave room for a fingertip.
    static func clearance(below:CGFloat,field:CGRect,screen:CGRect)->CGFloat {
        let ideal=max(52,below+18)
        // A landscape tray runs down the side. Keep the bottom row
        // reachable without asking the player to drag past the glass.
        return min(ideal,max(0,below+screen.maxY-field.maxY-8))
    }

    static func visibleCenter(_ center:CGPoint,size:CGSize,screen:CGRect)->CGPoint {
        // Even at a corner, 64% of each axis leaves at least 40% visible.
        let dx=min(screen.width/2,size.width*0.14),dy=min(screen.height/2,size.height*0.14)
        return CGPoint(x:center.x.clamped(screen.minX+dx,screen.maxX-dx),
                       y:center.y.clamped(screen.minY+dy,screen.maxY-dy))
    }
    static func bend(distanceProgress:CGFloat,elapsed:Double)->CGFloat {
        min(distanceProgress,CGFloat(elapsed/0.18).clamped(0,1))
    }
    // A pickup can start at the very lip of the tray. End the resistance
    // before reaching playable paper, even on a mirrored landscape tray.
    static func reach(from point:CGPoint, field:CGRect, width:CGFloat)->CGFloat {
        let edge=CGPoint(x:point.x.clamped(field.minX,field.maxX),
                         y:point.y.clamped(field.minY,field.maxY))
        return min(point.distance(edge), (0.61*width).clamped(34,60))
    }

    // One clock owns the scale. No switch at the drawer lip, no
    // distance-dependent acceleration or second resize when peeling ends.
    static func carryScale(from start:CGFloat,elapsed:Double)->CGFloat {
        let t=CGFloat(elapsed/0.30).clamped(0,1)
        return start+(1-start)*t*t*(3-2*t)
    }

    // The lifted sticker can reach the sheet while the fingertip is still
    // in the drawer. A purposeful short drag must finish peeling there.
    static func shortPull(distance:CGFloat,elapsed:Double)->CGFloat {
        let travel=((distance-6)/18).clamped(0,1)
        let t=CGFloat(elapsed/0.18).clamped(0,1)
        return travel*travel*(3-2*travel)*t*t*(3-2*t)
    }
    // Adhesion resists the first few millimetres. Once lifted, a strip
    // cannot reattach until the player actually lets go.
    static func peel(distance:CGFloat,reach:CGFloat,previous:CGFloat)->CGFloat {
        let x=(distance/max(1,reach)).clamped(0,1)
        return max(previous,x*(0.65+0.35*x))
    }
}

extension Game {
    func refill(_ deal:Bool=false, replacing used:Int?=nil){
        choice=nil;lastHint=nil
        if deal {trayPoses.removeAll();trayShift=0}
        let hadRecall = !parked.isEmpty
        restoreFloating()
        let waiting=book.waiting.filter{parked[$0]==nil}
        // The finish ceremony clears the rail itself; if it took
        // the tray strip with it, put the strip back underneath.
        if trayContent.superview==nil {rail.insertSubview(trayContent,at:0)}
        (board as? ReleasePaper)?.showGroup(book.waiting,slots:slots,outlines:book.showOutlines == true)
        cutLines?.update(slots:slots,placed:Set(stuck.keys))
        // Leave holes in the hand. Keep both the faces and their hit
        // targets in place when a piece is parked or seated.
        if let used, !waiting.isEmpty, !hadRecall, parked.isEmpty,
           Set(loose.keys).subtracting([used]) == Set(waiting) {
            loose.removeValue(forKey:used)?.removeFromSuperview()
            trayContent.subviews.compactMap{$0 as? Pickup}.filter{$0.id==used}.forEach{$0.removeFromSuperview()}
            traySurface?.setNeedsDisplay()
            return
        }
        let prior=loose.mapValues { $0.center }
        trayContent.subviews.forEach{$0.removeFromSuperview()}
        loose=[:]
        if used==nil || !Set(trayOrder).isSuperset(of:book.waiting) {trayOrder=book.waiting}
        let span=landscape ? rail.bounds.height:rail.bounds.width
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        // 1.25 spec R9: tray pieces rest at board scale (ratio
        // exactly 1) and rotation 0, in a single strip. The old
        // fit-ratio shrink and the random resting tilt are gone;
        // a hand wider than the rail slides under a pan instead
        // of shrinking (see Game.trayPan).
        let gap:CGFloat=8,pad:CGFloat=10
        var along=[Int:CGFloat]()
        for id in trayOrder {
            let well=slots[id]
            along[id]=well.map{landscape ? $0.bounds.height:$0.bounds.width} ?? 64
        }
        let total=along.values.reduce(0,+)+gap*CGFloat(max(0,trayOrder.count-1))+pad*2
        trayExtent=max(span,total)
        trayShift=trayShift.clamped(min(0,span-trayExtent),0)
        trayContent.frame=landscape
            ? CGRect(x:0,y:trayShift,width:depth,height:trayExtent)
            : CGRect(x:trayShift,y:0,width:trayExtent,height:depth)
        let recallID=trayOrder.first{parked[$0] != nil}
        var cursor=total<=span ? (span-total)/2+pad:pad
        for (k,id) in trayOrder.enumerated(){
            let extent=along[id] ?? 64
            let p=cursor+extent/2
            cursor+=extent+gap
            let center=landscape ? CGPoint(x:depth/2,y:p):CGPoint(x:p,y:depth/2)
            trayPoses[id]=(0,0)
            if id==recallID {addRecall(center,width:extent);continue}
            guard waiting.contains(id),let well=slots[id] else{continue}
            let d=well.bounds.size
            let frame=CGRect(x:center.x-d.width/2,y:center.y-d.height/2,width:d.width,height:d.height)
            let v=well.makePiece(frame,foil:book.gilded?.contains(well.artID)==true)
            v.restingTransform = .identity
            v.transform = .identity;v.thickness=1.1
            v.shade(6.5,0.30)
            loose[id]=v
            var hit=frame.insetBy(dx:-6,dy:-6)
            hit=hit.intersection(trayContent.bounds)
            trayContent.addSubview(v);trayContent.addSubview(Pickup(self,id,hit))
            if let point=prior[id],used != nil,!reduced {
                v.center=point
                UIView.animate(withDuration:0.21,delay:0,options:[.allowUserInteraction,.curveEaseOut]){v.center=center}
            }else if deal && !reduced {
                // Each piece slides into its own lane as the sheet pans.
                v.center = landscape
                    ? center.offset(book.mirror ? -depth*1.5:depth*1.5,0)
                    : center.offset(0,depth*1.5)
                v.transform=CGAffineTransform(scaleX:0.82,y:0.82)
                UIView.animate(withDuration:0.43,delay:0.075+0.038*Double(k),usingSpringWithDamping:0.86,initialSpringVelocity:0.5,options:[.allowUserInteraction]){
                    v.transform = v.restingTransform;v.center=center;v.bounds.size=d
                }
            }
        }
        guard !waiting.isEmpty else{return}
        if let canvas=PuffCanvas(self,parent:trayContent) {
            trayContent.addSubview(canvas)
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
        let start = trayContent.convert(mouth, from:view)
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
                    tile.transform = CGAffineTransform(rotationAngle:side*0.34).scaledBy(x:1.025,y:1.025)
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
        let v=well.makePiece(well.frame,seated:true)
        v.shade(0,0) // 1.25 spec R8: a placed sticker casts no paper shadow.
        if book.gilded?.contains(well.artID)==true {v.gild()}
        board.addSubview(v);stuck[id]=v
        if let cuts=cutLines {board.bringSubviewToFront(cuts)}
        if let layer=surface {board.bringSubviewToFront(layer);layer.setNeedsDisplay()}
        v.isAccessibilityElement=true;v.accessibilityLabel=Art.names[well.artID]+", on sheet"
    }
    func select(_ id:Int?){
        if let item=selected {item.transform=item.restingTransform;item.shade(6.5,0.30)}
        choice=id
        // 1.25 spec R9: the selection pop scales only; rotation
        // stays 0 in the tray as everywhere else.
        selected?.transform=CGAffineTransform(scaleX:1.09,y:1.09)
        selected?.shade(6.5,0.30)
        selected?.flash();traySurface?.setNeedsDisplay()
    }
    func hint(){
        guard !lock,grabbed==nil,let id=choice ?? book.waiting.first,let well=slots[id] else{return}
        book.markHint();book.save()
        // Keep the workbench intact. Frame the joint and its destination
        // together, even if the player panned away from a parked pair.
        let ids=members(id)
        var region=groupRect(ids)
        for key in ids {
            if let piece=parked[key] {
                region=region.union(piece.convert(piece.bounds,to:board))
                piece.flash()
            }
        }
        frameGroup(region:region)
        select(parked[id] == nil ? id:nil)
        lastHint=id;well.hint();foley.play(.hint)
        beeGuide?.guide(to:well)
    }
    func target(_ id:Int)->CGRect {
        guard let well=slots[id] else{return .zero}
        return board.convert(well.frame,to:view)
    }
    func start(_ id:Int,_ p:CGPoint,direct:Bool=false){
        guard !lock,grabbed==nil,let v=sourcePiece(id),let well=slots[id] else{return}
        stopCamera()
        if zoom.isDecelerating {zoom.setContentOffset(zoom.contentOffset,animated:false)}
        gripPoint=p;gripTime=CACurrentMediaTime()
        directPlacement=direct
        liftProgress=0
        // Freeze the grip at pickup. Resizing the tray preview or passing
        // over other slots must never change the aiming point mid-drag.
        let half=target(id).height/2
        var below=half
        if let group=backingByPiece[id] {
            let tile=v.convert(v.bounds,to:view)
            let bottom=group.convert(group.bounds,to:view).maxY
            below=max(half,min(bottom-tile.midY,pageFrame.height*0.42))
        }
        let automatic=Grip.clearance(below:below,field:pageFrame,screen:view.bounds)
        liftDistance=direct ? 0:(book.automaticDistance ? automatic:book.stickerDistance)
        let startPose=v.transform
        gripAngle=atan2(startPose.b,startPose.a)
        startScale=1;carryTilt=0;tiltGoal=0
        select(nil)
        if parked[id] != nil {
            beginGroup(id)
            let copy=well.makePiece(v.convert(v.bounds,to:view),foil:v.isGilded)
            v.isHidden=true;view.addSubview(copy);grabbed=copy
            if liftedBacking != nil {copy.shade(0,0)} else {copy.shade(6.5,0.30);copy.thickness=2}
            pressPoint=p;origin=copy.center;dragStarted=false;peelStep=4;peelProgress=1
            zoom.isScrollEnabled=false;foley.play(.grip,weight:0.18)
            return
        }
        let source=v.convert(CGPoint(x:v.bounds.midX,y:v.bounds.midY),to:view)
        // Render a single face at its final resolution. Scaling its parent
        // transform never resizes a Metal drawable or lags the UIKit ink.
        let rect=target(id)
        let copy=well.makePiece(rect,foil:v.isGilded)
        copy.center=source
        startScale=v.bounds.width*hypot(startPose.a,startPose.b)/rect.width
        copy.transform=CGAffineTransform(rotationAngle:gripAngle).scaledBy(x:startScale,y:startScale)
        copy.thickness=1.45
        v.isHidden=true;view.addSubview(copy);grabbed=copy
        traySurface?.setNeedsDisplay()
        pressPoint=p;origin=copy.center;dragStarted=false;peelStep=0;lastRelease=0
        zoom.isScrollEnabled=false
        peelProgress=0
        copy.shade(6.5,0.30)
        foley.play(.grip,weight:0.17)
    }
    func stopLift(){
        gripLink?.invalidate();gripLink=nil
    }
    // A slow re-grip can pause after just a few points. Finish lifting
    // under a still finger, without advancing the gesture at finger-up.
    @objc private func liftFrame(_ link:CADisplayLink){
        guard grabbed != nil else{stopLift();return}
        let t=CGFloat((link.targetTimestamp-gripStart)/0.16).clamped(0,1)
        liftProgress=max(liftProgress,t*t*(3-2*t))
        move(gripPoint,frame:true)
        // Idle fingers need no redraw. A new touch sample restarts the clock.
        if link.timestamp-gripStart>0.32 && link.timestamp-gripTime>0.14 && abs(carryTilt)<0.001 {
            link.isPaused=true
        }
    }
    func move(_ p:CGPoint,frame:Bool=false){
        guard let v=grabbed,let source=sourcePiece(v.id) else{return}
        let distance=p.distance(pressPoint)
        if !dragStarted {
            guard distance>4 else{return}
            dragStarted=true;lastRelease=CACurrentMediaTime()
            gripStart=lastRelease
            if !directPlacement,!reduced,
               UIView.areAnimationsEnabled,view.window != nil {
                let link=CADisplayLink(target:self,selector:#selector(liftFrame(_:)))
                link.preferredFrameRateRange=CAFrameRateRange(minimum:60,maximum:120,preferred:120)
                gripLink=link
                link.add(to:.main,forMode:.common)
            }
            foley.play(.peel,weight:0.22)
        }
        let r=target(v.id)
        let reach=Grip.reach(from:pressPoint,field:pageFrame,width:source.bounds.width)
        let now=CACurrentMediaTime()
        if !frame,let link=gripLink {
            let speed=(p.x-gripPoint.x)/CGFloat(max(now-gripTime,1.0/120))
            tiltGoal=(speed/1450).clamped(-1,1) * .pi/36
            gripPoint=p;gripTime=now;link.isPaused=false
            return
        }
        var q=Grip.peel(distance:distance,reach:reach,previous:peelProgress)
        if parked[v.id]==nil && gripLink != nil {
            q=max(q,Grip.shortPull(distance:distance,elapsed:now-gripStart))
        }
        peelProgress=q
        let visual=gripLink==nil ? q:Grip.bend(distanceProgress:q,elapsed:now-gripStart)
        let step=Int(visual*4)
        if step>peelStep {
            peelStep=step
            let now=CACurrentMediaTime()
            if step==4 || now-lastRelease>0.04 {
                let speed=CGFloat(0.068/max(0.025,now-lastRelease)).clamped(0.5,1.4)
                // The last strip releases more sharply on a fast peel.
                let weight:CGFloat = step==4 ? 0.25+0.17*speed : 0.07+0.03*CGFloat(step)
                foley.play(step==4 ? .release:.tack,weight:weight,speed:speed)
                lastRelease=now
            }
        }
        let scale=gripLink == nil ? 1:Grip.carryScale(from:startScale,elapsed:now-gripStart)
        let follow=gripLink == nil ? q*q*(3-2*q):liftProgress
        var center:CGPoint
        if directPlacement {
            center=p
        } else if parked[v.id] != nil {
            // Ease out of the original grip instead of jumping on touch.
            // Keep the horizontal grab point and move the group as one.
            let reach=(liftDistance*0.42).clamped(24,54)
            let t=(distance/reach).clamped(0,1)
            liftProgress=max(liftProgress,t*t*(3-2*t))
            let grab=origin.offset(p.x-pressPoint.x,p.y-pressPoint.y)
            let rise=liftDistance>0 ? (grab.y-p.y+liftDistance)*liftProgress:0
            center=grab.offset(0,-rise)
        } else {
            // Translate 1:1 from the original point of contact. Only the
            // extra clearance and off-centre grip ease in over the lift.
            let dx=(origin.x-pressPoint.x)*(1-follow)
            let dy=(origin.y-pressPoint.y)*(1-follow)-liftDistance*follow
            center=p.offset(dx,dy)
        }
        let carriedSize=CGSize(width:r.width*scale,height:r.height*scale)
        center=Grip.visibleCenter(center,size:carriedSize,screen:view.bounds)
        if !friends.isEmpty {moveFriends(dx:center.x-v.center.x,dy:center.y-v.center.y)}
        v.center=center
        if parked[v.id]==nil {
            v.thickness=1.0+0.75*q
            // The tray determines the axis for the entire peel. A grip
            // near the center lifts the edge facing the board.
            let farEdge = landscape
                ? (abs(pressPoint.x-origin.x)<5 ? book.mirror : pressPoint.x>origin.x)
                : pressPoint.y>origin.y+5
            v.peel(visual,fromRight:farEdge,vertical:!landscape)
        } else if !directPlacement && friends.isEmpty {
            v.peel(min(1,liftProgress*4),fromRight:pressPoint.x>origin.x)
        }
        let shadow = (liftedBacking as UIView?) ?? v
        shadow.shade(3+3.5*q,0.30)
        lightPiece(v)
        if now-gripTime>0.035 {tiltGoal=0}
        let dt=gripLink.map{$0.targetTimestamp-$0.timestamp} ?? 0
        carryTilt+=(tiltGoal-carryTilt)*CGFloat(1-exp(-dt/0.033))
        // 1.25 spec R9: rotation is 0 in the drag, as in the tray
        // and the seat. The carry only scales, and at board scale
        // (tray ratio 1) Grip.carryScale holds it at 1.
        v.transform=CGAffineTransform(scaleX:scale,y:scale)
    }

    // Hand over the currently displayed size to the landing animation.
    // A fast finger-up must not jump straight to the final scale.
    private func releasePose(_ v:Vinyl) {
        let scale=hypot(v.transform.a,v.transform.b)
        v.transform = .identity
        v.peel(1,fromRight:false)
        if abs(scale-1)>0.0001 {
            v.bounds.size=CGSize(width:v.bounds.width*scale,height:v.bounds.height*scale)
            v.layoutIfNeeded()
        }
    }
    func drop(_ p:CGPoint){
        guard let v=grabbed else{return}
        if !dragStarted && p.distance(pressPoint)<=4 {
            v.removeFromSuperview();grabbed=nil;sourcePiece(v.id)?.isHidden=false;clearGroup()
            traySurface?.setNeedsDisplay()
            zoom.isScrollEnabled=true;select(v.id);foley.play(.lift)
            return
        }
        if gripLink != nil && p.distance(pressPoint)>24 {liftProgress=1}
        move(p,frame:true)
        stopLift()
        releasePose(v)
        // The fingertip may enter the top of the drawer while positioning
        // a bottom-row sticker. Drag deeper to put the sticker away.
        let returning = parked[v.id]==nil && p.distance(pressPoint)<10
        if rail.frame.contains(p) && (returning || !pageFrame.contains(v.center)) {
            if parked[v.id] != nil {
                v.removeFromSuperview();grabbed=nil;clearGroup()
                zoom.isScrollEnabled=true;recall(members(v.id))
            } else {putBack()}
            return
        }
        if pageFrame.contains(v.center) {resolveDrop(v)} else {putBack()}
    }
    func putBack(){
        stopLift()
        guard let v=grabbed else{return}
        if let old=parked[v.id] {
            old.isHidden=false;clearGroup();v.removeFromSuperview()
            grabbed=nil;zoom.isScrollEnabled=true
            return
        }
        grabbed=nil;lock=true;zoom.isScrollEnabled=true
        releasePose(v)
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
    func land(_ v:Vinyl,ids:[Int],seats:[(Vinyl,CGRect)]){
        let r=target(v.id)
        let newBatch=book.waiting.contains(where:{sourcePiece($0)==nil})
        let right=v.center.x>r.midX
        book.save();lock=true;grabbed=nil
        v.peel(1,fromRight:true);v.transform = .identity
        let token=epoch
        // Finger-up is the first frame allowed to correct a close drop.
        // Carry the shared shadow and close tiny joint offsets together.
        let dx=r.midX-v.center.x,dy=r.midY-v.center.y
        if !reduced,UIView.areAnimationsEnabled,view.window != nil {
            // Start the sparkle during the glide. It lasts through the
            // press while the entire positive cue stays under 400 ms.
            DispatchQueue.main.asyncAfter(deadline:.now()+0.04){[weak self] in
                guard let self,self.epoch==token else{return}
                for id in ids {
                    guard let well=self.slots[id] else{continue}
                    Sparkle.burst(on:self.board.layer,around:well.frame)
                }
            }
        }
        UIView.animate(withDuration:reduced ? 0:0.13,delay:0,options:.curveEaseOut){
            if let back=self.liftedBacking {back.center=back.center.offset(dx,dy)}
            self.liftedBacking?.shade(0,0)
            for (tile,frame) in seats {
                tile.frame=frame
                tile.thickness=0;tile.shade(0,0)
            }
        }completion:{_ in
            guard token==self.epoch else{return}
            self.foley.play(.press,weight:0.82)
            self.clearGroup()
            for id in ids {
                self.parked.removeValue(forKey:id)?.superview?.removeFromSuperview()
                self.stick(id);self.stuck[id]?.press(fromRight:right)
            }
            v.removeFromSuperview()
            if let item=self.stuck[v.id] {self.surface?.seat(at:item.center)}
            DispatchQueue.main.asyncAfter(deadline:.now()+0.28){[weak self] in
                guard let self,self.epoch==token else{return}
                self.surface?.setNeedsDisplay()
            }
            if ids.count>1 && !self.reduced {
                let badge=label("✦  ×"+String(ids.count),15,UIColor(hex:0x522049),CGRect(x:0,y:0,width:64,height:30))
                badge.layer.cornerRadius=15;badge.clipsToBounds=true;badge.backgroundColor=UIColor(hex:0xffdf80)
                badge.center=CGPoint(x:r.midX.clamped(35,self.size.width-35),y:max(self.area.minY+75,r.minY))
                self.view.addSubview(badge)
                UIView.animate(withDuration:0.195,delay:0.015,options:[.curveEaseOut,.allowUserInteraction]){
                    badge.center.y-=16;badge.alpha=0
                }completion:{_ in badge.removeFromSuperview()}
            }
            self.counter()
            if let layer=self.ambienceLayer {
                let total=max(1,self.book.sheet.places.count)
                layer.notePlacement(x:self.slots[v.id]?.frame.midX ?? r.midX,
                                    progress:CGFloat(self.book.placed.count)/CGFloat(total))
            }
            // Commit the landing and the next hand in one transaction.
            // Never clear the liner or jump to an overview between deals.
            self.refill(newBatch,replacing:newBatch ? nil:v.id)
            self.lock=false;self.zoom.isScrollEnabled=true
            if self.book.complete {self.finish(true)}
            else {
                if newBatch {self.foley.play(.peel,weight:0.34)}
                // A hand spanning the whole sheet can narrow as it clears.
                // Leave a parked arrangement and any closer manual zoom alone.
                if newBatch || (self.parked.isEmpty && self.zoom.zoomScale<1.30) {
                    self.frameGroup()
                }
            }
        }
    }
    @objc func tapBoard(_ t:UITapGestureRecognizer){
        guard grabbed==nil,!lock,!touchesParked(t) else{return}
        let p=t.location(in:view)
        if let id=choice,let v=sourcePiece(id) {
            start(id,v.convert(CGPoint(x:v.bounds.midX,y:v.bounds.midY),to:view),direct:true)
            drop(p)
        }else if let piece=seatedPiece(at:t) {
            if book.complete {previewSticker(piece.artID);return}
            surface?.seat(at:t.location(in:board));piece.flash();foley.play(.paper,weight:0.52)
        }else if book.helped,let well=slots.values.first(where:{$0.die.contains(t.location(in:$0))}) {
            loose[well.id]?.flash()
        }
    }
    private func seatedPiece(at gesture:UIGestureRecognizer)->Vinyl? {
        for case let tile as Vinyl in board.subviews.reversed() {
            if slots[tile.id]?.die.contains(gesture.location(in:tile)) == true {return tile}
        }
        return nil
    }
    @objc func unpeel(_ hold:UILongPressGestureRecognizer){
        guard hold.state == .began,!lock,grabbed==nil,!touchesParked(hold),book.waiting.count<6 else{return}
        guard let v=seatedPiece(at:hold) else{return}
        if book.complete {
            tally?.removeFromSuperview()
            toolsBar.subviews.forEach { $0.isHidden = false }
        }
        book.lift(v.id)
        book.save();foley.play(.peel,weight:0.57)
        slots[v.id]?.isHidden=false;stuck[v.id]=nil;surface?.setNeedsDisplay()
        counter();refill()
        let rect=board.convert(v.frame,to:view)
        v.removeFromSuperview()
        if let end=loose[v.id],let well=slots[v.id] {
            let lifted=well.makePiece(rect,foil:v.isGilded)
            view.addSubview(lifted)
            end.isHidden=true;lock=true
            let token=epoch
            UIView.animate(withDuration:reduced ? 0.1:0.32){
                lifted.center=end.convert(CGPoint(x:end.bounds.midX,y:end.bounds.midY),to:self.view)
                lifted.bounds.size=end.bounds.size;lifted.transform=end.restingTransform
            }completion:{_ in
                guard token==self.epoch else{return}
                lifted.removeFromSuperview();end.isHidden=false;self.lock=false;end.flash();self.traySurface?.setNeedsDisplay()
            }
        }
    }
}
