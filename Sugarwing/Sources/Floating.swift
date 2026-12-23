import UIKit

// Keep the original group center format. Small per-member differences
// preserve real contact positions when a new seam joins two groups.
struct FloatingGroup: Codable {
    var ids:[Int]
    var x,y:CGFloat
    var wide:Bool
    var offsets:[Int:CGPoint]? = nil
}

// The path includes both sides of every shared cut in one fill. Only
// the outside edge casts a shadow. A narrow underprint covers AA gaps
// between the separately hit-tested faces, even at fractional zoom.
final class JoinedBacking: UIView {
    let ids: [Int]
    let frames:[Int:CGRect]
    init(_ ids:[Int], wells:[Int:Well], frames:[Int:CGRect], frame:CGRect, lifted:Bool) {
        self.frames=frames
        let box=frames.values.reduce(CGRect.null){$0.union($1)}
        self.ids=ids
        super.init(frame:frame)
        isUserInteractionEnabled=false
        let path=CGMutablePath()
        let sx=frame.width/box.width, sy=frame.height/box.height
        for id in ids {
            guard let w=wells[id],let rect=frames[id] else{continue}
            let t=CGAffineTransform(a:sx,b:0,c:0,d:sy,
                                    tx:(rect.minX-box.minX)*sx,ty:(rect.minY-box.minY)*sy)
            path.addPath(w.edge.cgPath,transform:t)
        }
        for (depth,color) in [(lifted ? CGFloat(1.7):1.2,0xb39d87),(0,0xc7c7be)] {
            let ply=CAShapeLayer()
            ply.frame=bounds.offsetBy(dx:depth*0.2,dy:depth)
            ply.path=path
            ply.fillColor=UIColor(hex:color).cgColor
            ply.strokeColor=ply.fillColor
            ply.lineJoin = .round
            ply.lineWidth=0.65
            layer.addSublayer(ply)
        }
        layer.shadowPath=path
        shade(lifted ? 7:4,0.49)
    }
    required init?(coder:NSCoder){fatalError()}
}

extension Game {
    var floating:[FloatingGroup] { book.onTable }
    func members(_ id:Int)->[Int] {
        floating.first(where:{$0.ids.contains(id)})?.ids ?? [id]
    }
    func groupRect(_ ids:[Int])->CGRect {
        ids.compactMap{slots[$0]?.frame}.reduce(CGRect.null){$0.union($1)}
    }
    func normalizedShift(_ p:CGPoint)->CGPoint {
        let x=p.x/board.bounds.width, y=p.y/board.bounds.height
        return landscape ? CGPoint(x:y,y:x) : CGPoint(x:x,y:y)
    }
    func boardShift(_ p:CGPoint)->CGPoint {
        CGPoint(x:(landscape ? p.y:p.x)*board.bounds.width,
                y:(landscape ? p.x:p.y)*board.bounds.height)
    }
    private func frames(for pack:FloatingGroup)->[Int:CGRect] {
        let box=groupRect(pack.ids)
        let x=pack.x*board.bounds.width-box.midX, y=pack.y*board.bounds.height-box.midY
        var frames=[Int:CGRect]()
        for id in pack.ids {
            let delta=boardShift(pack.offsets?[id] ?? .zero)
            frames[id]=slots[id]?.frame.offsetBy(dx:x+delta.x,dy:y+delta.y)
        }
        return frames
    }
    func touchesParked(_ g:UIGestureRecognizer)->Bool {
        return parked.values.contains { v in
            guard let edge=slots[v.id]?.edge else{return false}
            return edge.contains(g.location(in:v))
        }
    }
    func restoreFloating() {
        for v in parked.values {v.superview?.removeFromSuperview()}
        for back in backingByPiece.values {back.removeFromSuperview()}
        backingByPiece=[:]
        parked=[:]
        var available=Set(book.waiting)
        var valid=[FloatingGroup]()
        for var pack in floating {
            guard !pack.ids.isEmpty,pack.ids.count==Set(pack.ids).count,
                  available.isSuperset(of:pack.ids),pack.x.isFinite,pack.y.isFinite else{continue}
            if pack.wide != landscape {
                swapCoordinates(&pack)
            }
            let positions=frames(for:pack)
            if pack.ids.count>1 {
                let box=positions.values.reduce(CGRect.null){$0.union($1)}
                let back=JoinedBacking(pack.ids,wells:slots,frames:positions,frame:box,lifted:false)
                board.addSubview(back)
                for id in pack.ids {backingByPiece[id]=back}
            }
            for id in pack.ids {
                guard let well=slots[id],let rect=positions[id] else{continue}
                let hit=Pickup(self,id,rect)
                hit.edge=well.edge
                hit.accessibilityHint="Drag to match. Return to the tray to separate."
                let v=well.makePiece(hit.bounds,foil:book.gilded?.contains(id)==true)
                if pack.ids.count>1 {v.shade(0,0)} else {v.thickness=1.8;v.shade(5,0.54)}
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
        if let back=backingByPiece[id] {
            let copy=JoinedBacking(back.ids,wells:slots,frames:back.frames,
                                   frame:back.convert(back.bounds,to:view),lifted:true)
            view.addSubview(copy)
            liftedBacking=copy
            back.isHidden=true
        }
        for other in members(id) where other != id {
            guard let old=parked[other],let well=slots[other] else{continue}
            let copy=well.makePiece(old.convert(old.bounds,to:view),foil:old.isGilded)
            copy.shade(0,0)
            friends[other]=copy;view.addSubview(copy)
            copy.addCap(in:self)
            old.isHidden=true
        }
    }
    func clearGroup(){
        if let liftedBacking {
            if let first=liftedBacking.ids.first {backingByPiece[first]?.isHidden=false}
            liftedBacking.removeFromSuperview()
            self.liftedBacking=nil
        }
        for (id,v) in friends {v.removeFromSuperview();parked[id]?.isHidden=false}
        friends=[:]
    }
    func moveFriends(dx:CGFloat,dy:CGFloat){
        if let back=liftedBacking {back.center=back.center.offset(dx,dy)}
        for tile in friends.values {
            tile.center=tile.center.offset(dx,dy)
            tile.cap?.setNeedsDisplay()
            lightPiece(tile)
        }
    }
    // Matching cuts coincide only when their translations agree. Measure
    // actual face centers at release, including any earlier seam offsets.
    private func releasedGroup(_ v:Vinyl)->FloatingGroup {
        let ids=members(v.id)
        let cuts=DieBook.shared.sheets[book.sheet.rawValue+(landscape ? Sheet.allCases.count:0)]
        var shifts=[Int:CGPoint]()
        for id in book.waiting {
            guard let tile = (id == v.id ? v : (friends[id] ?? parked[id])),
                  let well=slots[id] else{continue}
            let center=tile.convert(CGPoint(x:tile.bounds.midX,y:tile.bounds.midY),to:board)
            shifts[id]=center.offset(-well.center.x,-well.center.y)
        }
        var joined=ids
        for group in floating where !group.ids.contains(v.id) {
            let contact=cuts.contains { cut in
                guard ids.contains(cut.id),let a=shifts[cut.id] else{return false}
                return cut.links.contains { other in
                    guard group.ids.contains(other),let b=shifts[other] else{return false}
                    return a.distance(b)*zoom.zoomScale <= 1.5
                }
            }
            if contact {joined += group.ids}
        }
        let anchor=shifts[v.id] ?? .zero
        let box=groupRect(joined)
        var pack=FloatingGroup(ids:joined,x:(box.midX+anchor.x)/board.bounds.width,
                               y:(box.midY+anchor.y)/board.bounds.height,wide:landscape)
        if joined.count>1 {
            var offsets=[Int:CGPoint]()
            for id in joined {
                if let shift=shifts[id] {
                    offsets[id]=normalizedShift(shift.offset(-anchor.x,-anchor.y))
                }
            }
            pack.offsets=offsets
        }
        return pack
    }
    func leaveLoose(_ v:Vinyl) {
        let id=v.id,pack=releasedGroup(v)
        let isJoin=pack.ids.count>members(id).count
        var next=floating.filter{Set($0.ids).isDisjoint(with:pack.ids)}
        next.append(pack)
        book.onTable=next;book.save()
        let token=epoch
        carried?.removeFromSuperview();grabbed=nil;lock=true
        v.transform = .identity;v.peel(1,fromRight:false)
        UIView.animate(withDuration:reduced ? 0:0.11,delay:0,options:[.curveEaseOut]){
            self.liftedBacking?.shade(4,0.49)
            if self.friends.isEmpty {v.shade(5,0.54)}
        }completion:{_ in
            guard token==self.epoch else{return}
            v.removeFromSuperview();self.clearGroup();self.refill(replacing:id)
            self.zoom.isScrollEnabled=true;self.lock=false
            if isJoin {
                for key in pack.ids {self.parked[key]?.press(fromRight:key==id)}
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
