import UIKit

// A rigid cluster has one translation from the cut sheet. Store its
// normalized center so any member can be picked up after a size change.
struct FloatingGroup: Codable {
    var ids:[Int]
    var x,y:CGFloat
    var wide:Bool
}

extension Game {
    var floating:[FloatingGroup] { book.onTable }
    func members(_ id:Int)->[Int] {
        floating.first(where:{$0.ids.contains(id)})?.ids ?? [id]
    }
    func groupRect(_ ids:[Int])->CGRect {
        ids.compactMap{slots[$0]?.frame}.reduce(CGRect.null){$0.union($1)}
    }
    func offsetFor(_ pack:FloatingGroup)->CGPoint {
        let box=groupRect(pack.ids), field=board.bounds
        let x=pack.x*field.width-box.midX, y=pack.y*field.height-box.midY
        return CGPoint(x:x.clamped(-box.minX,field.width-box.maxX),
                       y:y.clamped(-box.minY,field.height-box.maxY))
    }
    func group(_ ids:[Int],shift:CGPoint)->FloatingGroup {
        let box=groupRect(ids)
        return FloatingGroup(ids:ids,x:(box.midX+shift.x)/board.bounds.width,
                             y:(box.midY+shift.y)/board.bounds.height,wide:landscape)
    }
    func touchesParked(_ g:UIGestureRecognizer)->Bool {
        return parked.values.contains { v in
            guard let edge=slots[v.id]?.edge else{return false}
            return edge.contains(g.location(in:v))
        }
    }
    func restoreFloating() {
        for v in parked.values {v.superview?.removeFromSuperview()}
        parked=[:]
        var available=Set(book.waiting)
        var valid=[FloatingGroup]()
        for var pack in floating {
            guard !pack.ids.isEmpty,pack.ids.count==Set(pack.ids).count,
                  available.isSuperset(of:pack.ids),pack.x.isFinite,pack.y.isFinite else{continue}
            if pack.wide != landscape {
                swapCoordinates(&pack)
            }
            let shift=offsetFor(pack)
            for id in pack.ids {
                guard let well=slots[id] else{continue}
                let hit=Pickup(self,id,well.frame.offsetBy(dx:shift.x,dy:shift.y))
                hit.edge=well.edge
                hit.accessibilityHint="Drag to match. Return to the tray to separate."
                let v=well.makePiece(hit.bounds)
                v.thickness=1.8;v.shade(5,0.54)
                hit.addSubview(v);board.addSubview(hit)
                v.addCap(in:self)
                parked[id]=v
            }
            valid.append(pack);available.subtract(pack.ids)
        }
        book.onTable=valid
    }
    private func swapCoordinates(_ pack:inout FloatingGroup){
        let x=pack.x;pack.x=pack.y;pack.y=x;pack.wide=landscape
    }
    func recall(_ ids:[Int]){
        guard !ids.isEmpty else{return}
        book.onTable=floating.filter{Set($0.ids).isDisjoint(with:ids)}
        book.save();refill(true);foley.play(.peel,weight:0.32)
    }
    func addRecall(_ span:CGFloat,_ depth:CGFloat) {
        let p=landscape ? CGPoint(x:depth/2,y:span-27):CGPoint(x:span-27,y:depth/2)
        let b=button(rail,"arrow.uturn.backward","Separate loose stickers and return to tray",p.x,p.y,46){
            $0.recall(Array($0.parked.keys))
        }
        b.tintColor=ink
    }
    func beginGroup(_ id:Int) {
        joinID=nil
        for other in members(id) where other != id {
            guard let old=parked[other],let well=slots[other] else{continue}
            let copy=well.makePiece(old.convert(old.bounds,to:view))
            copy.thickness=2;copy.shade(7,0.54)
            friends[other]=copy;view.addSubview(copy)
            copy.addCap(in:self)
            old.isHidden=true
        }
    }
    func clearGroup(){
        for (id,v) in friends {v.removeFromSuperview();parked[id]?.isHidden=false}
        friends=[:];joinID=nil
    }
    func moveFriends(_ id:Int,_ p:CGPoint){
        let r=target(id)
        for (key,v) in friends {
            let frame=target(key)
            v.center=p.offset(frame.midX-r.midX,frame.midY-r.midY)
            v.cap?.setNeedsDisplay()
            v.glint(leaning+0.1)
        }
    }
    // Adjacent cuts meet when their offsets from their final positions
    // coincide. Distance is measured on screen, independent of zoom.
    func neighbor(_ id:Int,_ p:CGPoint)->(Int,CGPoint)? {
        guard  !parked.isEmpty else{return nil}
        let ids=members(id)
        let cuts=DieBook.shared.sheets[book.page+(landscape ? Sheet.allCases.count:0)]
        let links=Set(cuts.filter{ids.contains($0.id)}.flatMap{$0.links})
        let r=target(id)
        var best:(Int,CGPoint)?
        var limit:CGFloat=book.helped ? 33:18
        for group in floating where !links.isDisjoint(with:group.ids) && !group.ids.contains(id) {
            guard let key=group.ids.first,let v=parked[key] else{continue}
            let at=v.convert(CGPoint(x:v.bounds.midX,y:v.bounds.midY),to:view)
            let home=target(key)
            let destination=at.offset(r.midX-home.midX,r.midY-home.midY)
            let error=destination.distance(p)
            // Once a seam has caught, tolerate a small tremor while
            // lifting the finger. An unrelated group stays independent.
            let retained = key == joinID && error < (book.helped ? 41 : 23)
            if retained { return (key,destination) }
            if error<limit {limit=error;best=(key,destination)}
        }
        return best
    }
    func leaveLoose(_ v:Vinyl,_ p:CGPoint) {
        let id=v.id,ids=members(id)
        guard let well=slots[id] else{putBack();return}
        let wasParked=parked[id] != nil
        if wasParked && rail.frame.insetBy(dx:-8,dy:-8).contains(p) {
            v.removeFromSuperview();grabbed=nil;clearGroup()
            zoom.isScrollEnabled=true;recall(ids);return
        }
        let field=board.convert(board.bounds,to:view).intersection(pageFrame)
        guard field.contains(p) || field.contains(v.center) else{putBack();return}
        var joined=ids
        let center=board.convert(v.center,from:view)
        var shift=center.offset(-well.center.x,-well.center.y)
        if let key=joinID,let partner=floating.first(where:{$0.ids.contains(key)}) {
            joined+=partner.ids
            shift=offsetFor(partner)
        } else {
            // A small nudge keeps a near-perfect stack pickable.
            if let other=parked.values.first(where:{ tile in
                !ids.contains(tile.id) && tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:board).distance(center)<30
            }) {
                let amount:CGFloat=center.x<board.bounds.midX ? 42:-42
                shift=shift.offset(amount,other.bounds.height*0.14)
            }
        }
        let pack=group(joined,shift:shift)
        let clamped=offsetFor(pack)
        let isJoin=joined.count>ids.count
        var next=floating.filter{Set($0.ids).isDisjoint(with:joined)}
        next.append(group(joined,shift:clamped))
        book.onTable=next;book.save()
        let token=epoch
        carried?.removeFromSuperview();grabbed=nil;lock=true
        v.transform = .identity;v.peel(1,fromRight:false)
        var moving=friends;moving[id]=v
        let paper=board
        UIView.animate(withDuration:reduced ? 0:0.16,delay:0,options:[.curveEaseOut]){
            for (key,tile) in moving {
                guard let w=self.slots[key] else{continue}
                tile.frame=paper.convert(w.frame.offsetBy(dx:clamped.x,dy:clamped.y),to:self.view)
                tile.shade(5,0.54)
            }
            for key in joined where moving[key]==nil {
                if let w=self.slots[key] {self.parked[key]?.superview?.center=w.center.offset(clamped.x,clamped.y)}
            }
        }completion:{_ in
            guard token==self.epoch else{return}
            v.removeFromSuperview();self.clearGroup();self.refill(replacing:id)
            self.zoom.isScrollEnabled=true;self.lock=false
            if isJoin {
                for key in joined {self.parked[key]?.press(fromRight:key==id)}
                self.foley.play(.click,weight:0.57)
            } else {self.foley.play(.grip,weight:0.17)}
        }
    }
}

extension Game:UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer:UIGestureRecognizer,shouldReceive touch:UITouch)->Bool {
        !(touch.view is Pickup)
    }
}
