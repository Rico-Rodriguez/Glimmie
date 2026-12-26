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
        restoreFloating()
        let waiting=book.waiting.filter{parked[$0]==nil}
        if trayContent.superview==nil {rail.insertSubview(trayContent,at:0)}
        (board as? ReleasePaper)?.showGroup(book.waiting,slots:slots,outlines:false)
        cutLines?.update(slots:slots,placed:Set(stuck.keys))
        refreshHint()
        let changingHands = deal && used != nil
        let prior=loose.mapValues { $0.convert(CGPoint(x:$0.bounds.midX,y:$0.bounds.midY),to:view) }
        let old=loose
        trayContent.subviews.forEach{$0.removeFromSuperview()}
        loose=[:]
        trayOrder=waiting
        let depth=landscape ? rail.bounds.width:rail.bounds.height
        let sizes=waiting.compactMap {slots[$0]?.bounds.size}
        let widths=sizes.map{landscape ? $0.height:$0.width}
        let padding:CGFloat=10
        let overlap=min(8,(widths.min() ?? 0)*0.06)
        trayExtent=2*padding+widths.reduce(0,+)-overlap*CGFloat(max(0,widths.count-1))
        trayContent.bounds=CGRect(origin:.zero,size:landscape
            ? CGSize(width:depth*2,height:trayExtent)
            : CGSize(width:trayExtent,height:depth*2))
        if deal || used != nil {trayShift=0}
        applyTrayShift()
        var cursor=padding
        for (k,id) in waiting.enumerated(){
            guard let well=slots[id] else{continue}
            let d=well.bounds.size
            let extent=landscape ? d.height:d.width
            let p=cursor+extent/2
            cursor+=extent-overlap
            let center=landscape ? CGPoint(x:depth,y:p):CGPoint(x:p,y:depth)
            let frame=CGRect(x:center.x-d.width/2,y:center.y-d.height/2,width:d.width,height:d.height)
            let v=old[id] ?? well.makePiece(frame,foil:book.gilded?.contains(well.artID)==true)
            v.layer.removeAllAnimations()
            v.frame=frame;v.isHidden=false;v.thickness=1.1
            v.shade(5,0.35)
            loose[id]=v
            let hit=Pickup(self,id,frame)
            hit.edge=well.die
            trayContent.addSubview(v);trayContent.addSubview(hit)
            if well.fitted != nil {lightPiece(v)}
            // On hand changes the whole rail enters with the camera.
            if !reduced && !changingHands && (deal || used != nil) {
                if let point=prior[id] {
                    v.center=trayContent.convert(point,from:view)
                } else {
                    let span=landscape ? rail.bounds.height:rail.bounds.width
                    let start=span/zoom.zoomScale+extent/2
                    v.center=landscape ? CGPoint(x:depth,y:max(start,p+extent))
                                       : CGPoint(x:max(start,p+extent),y:depth)
                }
                UIView.animate(withDuration:0.26,delay:prior[id]==nil ? 0.035*Double(k):0,
                               options:[.allowUserInteraction,.curveEaseOut]) {v.center=center}
            }
        }
    }
    func dealFromPacket(_ mouth:CGPoint) {
        guard !reduced,UIView.areAnimationsEnabled else{return}
        // Animate the real pieces in tray coordinates. The transparent pickups
        // stay at their final positions until the opening lock is released.
        let visible=trayOrder.compactMap { loose[$0] }.filter {
            trayContent.convert($0.frame,to:view).intersects(view.bounds)
        }
        let start=trayContent.convert(mouth,from:view)
        let span=CGFloat(max(1,visible.count-1))
        for (index,tile) in visible.enumerated() {
            let end=tile.center
            let lane=CGFloat(index)/span
            let fan=visible.count==1 ? 0:lane*2-1
            let apex=trayContent.convert(mouth.offset(fan*min(view.bounds.width*0.22,105),
                -min(64,mouth.y*0.40)),from:view)
            tile.center=start
            tile.transform=CGAffineTransform(rotationAngle:fan*0.32).scaledBy(x:0.35,y:0.35)
            UIView.animateKeyframes(withDuration:0.54,delay:Double(lane)*0.14,options:.calculationModeCubic) {
                UIView.addKeyframe(withRelativeStartTime:0,relativeDuration:0.29) {
                    tile.center=apex
                    tile.transform=CGAffineTransform(rotationAngle:fan*0.17).scaledBy(x:0.68,y:0.68)
                }
                UIView.addKeyframe(withRelativeStartTime:0.29,relativeDuration:0.71) {
                    tile.center=end
                    tile.transform = .identity
                }
            }
        }
    }
    func stick(_ id:Int){
        guard book.placed.contains(id),stuck[id]==nil,let well=slots[id] else{return}
        well.isHidden=true
        let v=well.makePiece(well.frame,seated:true)
        v.shade(0,0) // 1.25 spec R8: a placed sticker casts no paper shadow.
        if book.gilded?.contains(well.artID)==true {v.gild()}
        board.addSubview(v);stuck[id]=v
        if well.fitted != nil {lightPiece(v)}
        if let cuts=cutLines,well.fitted==nil {board.bringSubviewToFront(cuts)}
        if let layer=surface {board.bringSubviewToFront(layer);layer.setNeedsDisplay()}
        v.isAccessibilityElement=true;v.accessibilityLabel=Art.names[well.artID]+", on sheet"
    }
    func select(_ id:Int?){
        if let item=selected {item.transform=item.restingTransform;item.shade(6.5,0.30)}
        choice=id
        selected?.shade(6.5,0.30)
        selected?.flash();traySurface?.setNeedsDisplay()
    }
    func hint(){
        guard !lock,grabbed==nil,let id=choice ?? book.waiting.first,let well=slots[id] else{return}
        book.markHint();book.save()
        refreshHint(active:true)
        let token=epoch
        DispatchQueue.main.asyncAfter(deadline:.now()+1.2){ [weak self] in
            guard let self,self.epoch==token else{return}
            self.refreshHint()
        }
        // Every seat in the hand is already visible. A hint only marks it.
        let ids=members(id)
        for key in ids { parked[key]?.flash() }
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
        zoom.isScrollEnabled=false
        directPlacement=direct
        pressPoint=p;liftDistance=0
        dragStarted=false;peelProgress=0
        select(nil)
        if parked[id] != nil {beginGroup(id)}
        let source=v.convert(v.bounds,to:view)
        let copy=well.makePiece(source,foil:v.isGilded)
        v.isHidden=true;view.addSubview(copy);grabbed=copy
        if well.fitted != nil {lightPiece(copy)}
        origin=copy.center
        if liftedBacking != nil {copy.shade(0,0)}
        else {copy.shade(7,0.38);copy.thickness=1.5}
        foley.play(.grip,weight:0.18)
    }
    func move(_ p:CGPoint,frame:Bool=false){
        guard let v=grabbed else{return}
        if !dragStarted {
            guard directPlacement || p.distance(pressPoint)>4 else{return}
            dragStarted=true
            foley.play(.peel,weight:0.22)
        }
        if peelProgress<1 && !directPlacement && parked[v.id]==nil && friends.isEmpty {
            let reach=Grip.reach(from:pressPoint,field:pageFrame,width:v.bounds.width)
            let next=Grip.peel(distance:p.distance(pressPoint),reach:reach,previous:peelProgress)
            if next>peelProgress {
                peelProgress=next
                if !reduced && UIView.areAnimationsEnabled {
                    v.peel(next,fromRight:landscape && book.mirror,vertical:!landscape)
                }
            }
        }
        let center=directPlacement ? p:origin.offset(p.x-pressPoint.x,p.y-pressPoint.y)
        if !directPlacement {foley.drag(center.distance(v.center))}
        if !friends.isEmpty {moveFriends(dx:center.x-v.center.x,dy:center.y-v.center.y)}
        v.center=center
        lightPiece(v)
    }
    func drop(_ p:CGPoint){
        guard let v=grabbed else{return}
        move(p)
        if !dragStarted {
            v.removeFromSuperview();grabbed=nil;sourcePiece(v.id)?.isHidden=false;clearGroup()
            lockPlayCamera();select(v.id);foley.play(.lift)
            return
        }
        v.peel(1,fromRight:false)
        resolveDrop(v)
    }
    func putBack(){
        guard let v=grabbed else{return}
        v.peel(1,fromRight:false)
        if let old=parked[v.id] {
            old.isHidden=false;clearGroup();v.removeFromSuperview()
            grabbed=nil;lockPlayCamera()
            return
        }
        grabbed=nil;lock=true;lockPlayCamera()
        foley.play(.putBack)
        let token=epoch
        UIView.animate(withDuration:reduced ? 0.1:0.35,delay:0,usingSpringWithDamping:0.71,initialSpringVelocity:0.7,options:[]){
            v.center=self.origin
            v.transform=self.loose[v.id]?.restingTransform ?? .identity
        }completion:{_ in
            guard token==self.epoch else{return}
            v.removeFromSuperview();self.loose[v.id]?.isHidden=false;self.traySurface?.setNeedsDisplay();self.lock=false
            if self.lastHint==v.id {self.slots[v.id]?.hint()}
        }
    }
    func land(_ v:Vinyl,ids:[Int],seats:[(Vinyl,CGRect)]){
        let newBatch = !book.complete && Set(ids).isDisjoint(with:book.currentHand)
        book.save();lock=true;grabbed=nil
        let token=epoch
        let scene = DeckScene(page:book.page)
        let customLanding = scene == .camp || scene == .express || scene == .pearl || scene == .tea || scene == .invitations
        let r=target(v.id)
        let dx=r.midX-v.center.x,dy=r.midY-v.center.y
        UIView.animate(withDuration:reduced ? 0:0.085,delay:0,options:.curveEaseOut){
            if let back=self.liftedBacking {back.center=back.center.offset(dx,dy)}
            self.liftedBacking?.shade(0,0)
            for (tile,frame) in seats {
                tile.frame=frame;tile.thickness=0;tile.shade(0,0)
            }
        }completion:{_ in
            guard token==self.epoch else{return}
            self.foley.play(.press,weight:0.82)
            self.clearGroup()
            for id in ids {
                self.parked.removeValue(forKey:id)?.superview?.removeFromSuperview()
                self.stick(id)
                self.stuck[id]?.wash(success:true)
                if self.book.sheet == .honey,let piece=self.stuck[id] {
                    TourMotion.press(piece)
                } else if self.book.sheet == .tour,let piece=self.stuck[id] {
                    TourMotion.settle(piece,lead:id==v.id)
                }
            }
            if let scene, customLanding, let seat=self.stuck[v.id] {
                DeckMotion.land(scene, on:self.board, at:seat.frame, placed:self.book.placed.count, landing:ids.count)
            } else if self.book.sheet == .party, let seat=self.stuck[v.id] {
                PartyParade.play(on:self.board, at:seat.frame, placed:self.book.placed.count, landing:ids.count)
            } else if self.book.sheet == .ballroom, let seat=self.stuck[v.id] {
                FairyBall.dance(on:self.board, at:seat.frame, placed:self.book.placed.count, landing:ids.count)
            }
            v.removeFromSuperview()
            self.counter()
            self.refill(newBatch,replacing:v.id)
            if self.book.complete {
                self.completeSheet()
            } else {
                self.lock=false;self.lockPlayCamera()
                if newBatch {
                    self.foley.play(.deal,weight:0.34)
                    self.frameGroup()
                }
            }
        }
    }
    private func completeSheet(){
        let token=epoch
        let animate = !reduced && UIView.areAnimationsEnabled && view.window != nil
        overview(animate)
        if animate,let scene=DeckScene(page:book.page) {
            tableRunner=scene.completionRunner(in:view,behind:stage,wide:landscape,mirror:book.mirror)
            scene.arrive(tableRunner)
        }
        if book.sheet == .tour && animate {
            DispatchQueue.main.asyncAfter(deadline:.now()+0.52){[weak self] in
                guard let self,self.epoch==token,self.book.complete else{return}
                TourMotion.finish(self.board)
            }
        }
        func showScore(){
            guard token==epoch,book.complete else{return}
            lock=false
            lockPlayCamera()
            finish(true)
        }
        guard animate else{showScore();return}
        UIView.animate(withDuration:0.27){self.rail.alpha=0;self.toolsBar.alpha=0}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.84){showScore()}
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
            tableRunner?.removeFromSuperview()
            rail.alpha=1;toolsBar.alpha=1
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
            if well.fitted != nil {lightPiece(lifted)}
            end.isHidden=true;lock=true
            let token=epoch
            UIView.animate(withDuration:reduced ? 0.1:0.32){
                lifted.center=end.convert(CGPoint(x:end.bounds.midX,y:end.bounds.midY),to:self.view)
                lifted.bounds.size=end.convert(end.bounds,to:self.view).size
            }completion:{_ in
                guard token==self.epoch else{return}
                lifted.removeFromSuperview();end.isHidden=false;self.lock=false;end.flash();self.traySurface?.setNeedsDisplay()
                // A lifted die can extend the pending group beyond the old crop.
                if !self.pageFrame.contains(rect) {self.frameGroup()}
            }
        }
    }
}
