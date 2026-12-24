import UIKit

// Only constructed at finger-up. The released and fixed dies are expressed
// in the same screen coordinates, including zoom and landscape layouts.
struct Footprint {
    let box:CGRect
    private let segments:[(CGPoint,CGPoint)]
    let area:CGFloat

    init(_ edge:UIBezierPath, in frame:CGRect) {
        box=frame
        let source=edge.bounds
        let sx=frame.width/source.width, sy=frame.height/source.height
        // Each interior hole has its own closed ring. Never connect the
        // last point of one ring to the first point of another.
        var edges=[(CGPoint,CGPoint)]()
        var start=CGPoint.zero,last=CGPoint.zero
        var sum:CGFloat=0,ring:CGFloat=0
        func append(_ p:CGPoint) {
            edges.append((last,p))
            ring+=last.x*p.y-last.y*p.x
            last=p
        }
        edge.cgPath.applyWithBlock { e in
            if e.pointee.type == .closeSubpath {
                append(start)
                sum += sum==0 ? abs(ring):-abs(ring)
                ring=0
                return
            }
            let p=e.pointee.points[0]
            let point=CGPoint(x:frame.minX+(p.x-source.minX)*sx,y:frame.minY+(p.y-source.minY)*sy)
            if e.pointee.type == .moveToPoint {start=point;last=point}
            else {append(point)}
        }
        segments=edges
        area=sum*0.5
    }

    private func crossings(_ y:CGFloat, into result:inout [CGFloat]) {
        result.removeAll(keepingCapacity:true)
        for (a,b) in segments {
            if (a.y>y) != (b.y>y) {
                result.append(a.x+(y-a.y)*(b.x-a.x)/(b.y-a.y))
            }
        }
        result.sort()
    }

    func couldTouch(_ frame:CGRect)->Bool {
        box.minX<=frame.maxX && frame.minX<=box.maxX && box.minY<=frame.maxY && frame.minY<=box.maxY
    }

    // A glancing edge counts even when the shared area is zero. Test
    // the cut segments, since neighbouring bounding boxes often overlap.
    func touches(_ other:Footprint)->Bool {
        guard couldTouch(other.box),let first=segments.first?.0,let last=other.segments.first?.0 else{return false}
        func side(_ a:CGPoint,_ b:CGPoint,_ p:CGPoint)->CGFloat {
            (b.x-a.x)*(p.y-a.y)-(b.y-a.y)*(p.x-a.x)
        }
        for (a,b) in segments {
            let x=min(a.x,b.x),y=min(a.y,b.y),right=max(a.x,b.x),bottom=max(a.y,b.y)
            for (c,d) in other.segments {
                if x<=max(c.x,d.x),right>=min(c.x,d.x),y<=max(c.y,d.y),bottom>=min(c.y,d.y),
                   side(a,b,c)*side(a,b,d)<=0,side(c,d,a)*side(c,d,b)<=0 {return true}
            }
        }
        // One cut can be completely inside the other without crossing it.
        return containsPoint(last) || other.containsPoint(first)
    }

    private func containsPoint(_ p:CGPoint)->Bool {
        var xs=[CGFloat]()
        crossings(p.y,into:&xs)
        return xs.filter{$0>p.x}.count % 2 == 1
    }

    func overlap(_ other:Footprint)->CGFloat {
        let shared=box.intersection(other.box)
        guard !shared.isEmpty, area>0, other.area>0 else{return 0}
        // Integrate horizontal spans, retaining separate intervals through
        // concave cuts. Rectangular overlap alone counts empty corners.
        let step=shared.height/192
        var total:CGFloat=0
        var left=[CGFloat](),right=[CGFloat]()
        for row in 0..<192 {
            let y=shared.minY+(CGFloat(row)+0.5)*step
            crossings(y,into:&left)
            other.crossings(y,into:&right)
            var i=0,j=0
            while i+1<left.count && j+1<right.count {
                total+=max(0,min(left[i+1],right[j+1])-max(left[i],right[j]))
                if left[i+1]<right[j+1] {i+=2} else {j+=2}
            }
        }
        return min(area,other.area,total*step)
    }
}

extension Game {
    // Decide the complete group atomically. A near centre wins immediately,
    // then try the actual occupied area of each translated cut.
    func resolveDrop(_ face:Vinyl) {
        let ids=members(face.id)
        var updated=book
        var seats=[(Vinyl,CGRect)]()
        var prints=[Footprint]()
        var accepted=true,near=true
        let radius=Scrapbook.snapRadius(generous:book.generousSnap == true)
        for id in ids {
            guard let tile=(id==face.id ? face:friends[id]),let well=slots[id] else{putBack();return}
            let slot=target(id)
            // A short drag may still be blending from tray size. Evaluate
            // the physical cut at the release centre, independent of easing.
            let rect=CGRect(x:tile.center.x-slot.width/2,y:tile.center.y-slot.height/2,
                            width:slot.width,height:slot.height)
            let print=Footprint(well.die,in:rect)
            prints.append(print)
            seats.append((tile,slot))
            var fraction:CGFloat=0
            if !Scrapbook.fits(tile.center,slot:slot,generous:book.generousSnap == true),print.area>0 {
                fraction=print.overlap(Footprint(well.die,in:slot))/print.area
            }
            if !updated.choose(id,center:tile.center,slot:slot,joining:ids,overlap:fraction) {
                accepted=false
                // Give an almost-correct drop priority over a collision.
                // Large cuts can be close even beyond the centre radius.
                let distance=tile.center.distance(CGPoint(x:slot.midX,y:slot.midY))
                if distance>radius+24 && fraction<0.10 {near=false}
            }
        }
        if accepted {
            updated.onTable=floating.filter{!$0.ids.contains(face.id)}
            newlyScored=updated.complete && book.score==nil
            book=updated
            land(face,ids:ids,seats:seats)
            return
        }
        let pack=releasedGroup(face)
        let paper=board.convert(board.bounds,to:view)
        let onPaper=paper.contains(face.center)
        // Members of a genuine joint are supposed to touch. Ignore them
        // and the group's own hidden originals when checking other cuts.
        func hits(_ id:Int,_ frame:CGRect)->Bool {
            guard let well=slots[id],prints.contains(where:{$0.couldTouch(frame)}) else{return false}
            let fixed=Footprint(well.die,in:frame)
            return prints.contains{$0.touches(fixed)}
        }
        let collision=stuck.keys.contains{hits($0,target($0))} || parked.contains { id,other in
            !pack.ids.contains(id) && hits(id,other.convert(other.bounds,to:view))
        }
        if collision && (!near || !onPaper) {zipToTray(face,ids:ids);return}
        guard onPaper else {putBack();return}
        // Unoccupied paper is always a quiet workspace, even near home.
        leaveLoose(face,pack:pack,nearMiss:collision)
    }

    private func zipToTray(_ face:Vinyl,ids:[Int]) {
        let token=epoch
        lock=true;grabbed=nil
        var moving=friends
        moving[face.id]=face
        if parked[face.id] != nil {
            book.onTable=floating.filter{!$0.ids.contains(face.id)}
            book.save()
            refill()
        }
        for id in ids {loose[id]?.isHidden=true}
        traySurface?.setNeedsDisplay()
        foley.play(.putBack)
        UIView.animate(withDuration:reduced ? 0:0.22,delay:0,options:.curveEaseOut) {
            self.liftedBacking?.alpha=0
            for (id,tile) in moving {
                guard let destination=self.loose[id] else{continue}
                tile.center=destination.convert(CGPoint(x:destination.bounds.midX,y:destination.bounds.midY),to:self.view)
                tile.bounds.size=destination.bounds.size
                tile.transform=destination.restingTransform
                tile.shade(6.5,0.30)
            }
        } completion:{_ in
            guard self.epoch==token else{return}
            face.removeFromSuperview();self.clearGroup()
            for id in ids {self.loose[id]?.isHidden=false}
            self.traySurface?.setNeedsDisplay()
            self.lock=false;self.zoom.isScrollEnabled=true
        }
    }
}
