import UIKit

// Segment bookkeeping over the shipped die polygons. The two
// sides of a cut come from one polygonize pass, but the pipeline
// rounds spiky corners per polygon afterwards, so the two sides
// of a shared edge can drift apart by up to about two points at
// the corners. Matching is therefore by proximity: an edge is
// shared when another die in the set carries its reverse with
// both endpoints within MATCH points.
enum DieEdges {
    private static let match:CGFloat=2.0
    private static func rings(of well:Well)->[[CGPoint]] {
        var rings:[[CGPoint]]=[]
        var current:[CGPoint]=[]
        well.die.cgPath.applyWithBlock { element in
            let e=element.pointee
            switch e.type {
            case .moveToPoint:
                if !current.isEmpty {rings.append(current)}
                current=[e.points[0]]
            case .addLineToPoint:
                current.append(e.points[0])
            case .closeSubpath:
                if !current.isEmpty {rings.append(current);current=[]}
            default:
                break
            }
        }
        if !current.isEmpty {rings.append(current)}
        return rings
    }
    // Every die edge of the set, in the wells' parent (board)
    // coordinates.
    private static func segments(of wells:[Well])->[(CGPoint,CGPoint)] {
        var out:[(CGPoint,CGPoint)]=[]
        for well in wells {
            let ox=well.frame.minX,oy=well.frame.minY
            for ring in rings(of:well) {
                for i in ring.indices {
                    let a=CGPoint(x:ring[i].x+ox,y:ring[i].y+oy)
                    let nxt=ring[(i+1)%ring.count]
                    let b=CGPoint(x:nxt.x+ox,y:nxt.y+oy)
                    out.append((a,b))
                }
            }
        }
        return out
    }
    // For each segment, the index of its reverse twin in the set,
    // or nil. Endpoints are bucketed on a MATCH-wide grid so the
    // search stays linear in practice.
    private static func twins(of segs:[(CGPoint,CGPoint)])->[Int?] {
        var buckets=[String:[Int]]()
        for (i,s) in segs.enumerated() {
            let k="\(Int(floor(s.0.x/match))),\(Int(floor(s.0.y/match)))"
            buckets[k,default:[]].append(i)
        }
        func near(_ p:CGPoint,_ q:CGPoint)->Bool {
            abs(p.x-q.x)<=match && abs(p.y-q.y)<=match
                && (p.x-q.x)*(p.x-q.x)+(p.y-q.y)*(p.y-q.y)<=match*match
        }
        return segs.enumerated().map { i,s in
            let bx=Int(floor(s.1.x/match)),by=Int(floor(s.1.y/match))
            for dx in -1...1 {
                for dy in -1...1 {
                    for j in buckets["\(bx+dx),\(by+dy)"] ?? [] where j != i {
                        if near(segs[j].0,s.1) && near(segs[j].1,s.0) {return j}
                    }
                }
            }
            return nil
        }
    }
    // Edges no other well in the set shares: the exposed boundary
    // of the union. Used for the backing's inner shadow (R4).
    static func boundary(of wells:[Well])->UIBezierPath {
        let segs=segments(of:wells)
        let twin=twins(of:segs)
        let path=UIBezierPath()
        for (i,s) in segs.enumerated() where twin[i]==nil {
            path.move(to:s.0);path.addLine(to:s.1)
        }
        return path
    }
    // Every edge of the set with shared edges kept once (the
    // lower-indexed twin wins): the placed union's outline plus
    // the seams between neighbours. Used for the cut lines (R7).
    static func allEdges(of wells:[Well])->UIBezierPath {
        let segs=segments(of:wells)
        let twin=twins(of:segs)
        let path=UIBezierPath()
        for (i,s) in segs.enumerated() {
            if let t=twin[i],t<i {continue}
            path.move(to:s.0);path.addLine(to:s.1)
        }
        return path
    }
}

// The die-cut lines of the placed stickers (1.25 spec R7): a
// hairline a step darker than the paper, drawn once per shared
// edge, over the placed union only. Loose and missing dies wear
// no line; the backing stays plain (R4).
final class CutLines:UIView {
    private var edgePath=UIBezierPath()
    override init(frame:CGRect){
        super.init(frame:frame)
        isOpaque=false;backgroundColor = .clear
        isUserInteractionEnabled=false
    }
    required init?(coder:NSCoder){fatalError()}
    func update(slots:[Int:Well],placed:Set<Int>){
        edgePath=DieEdges.allEdges(of:placed.compactMap{slots[$0]})
        setNeedsDisplay()
    }
    override func draw(_ rect:CGRect){
        guard !edgePath.isEmpty else{return}
        // Each channel sits at 65 percent of the paper token
        // #FFF3D6, inside the spec's 55 to 75 percent band.
        UIColor(hex:0xa69e8b).setStroke()
        edgePath.lineWidth=0.85
        edgePath.stroke()
    }
}
