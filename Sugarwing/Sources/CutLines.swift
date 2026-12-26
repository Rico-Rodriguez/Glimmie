import UIKit

// Match in board coordinates before each die is translated into its
// own view. An approximate match can swallow short, distinct segments.
enum DieEdges {
    private struct Vertex:Hashable {
        let x,y:CGFloat
        init(_ p:CGPoint) { x=p.x;y=p.y }
        var point:CGPoint { CGPoint(x:x,y:y) }
    }
    private struct Edge:Hashable {
        let start,end:Vertex
    }

    private static func exposed(_ wells:[Well],shared:UIBezierPath?=nil)->Set<Edge> {
        var seen=Set<Edge>()
        func visit(_ a:CGPoint,_ b:CGPoint) {
            let start=Vertex(a),end=Vertex(b)
            guard start != end else{return}
            let reverse=Edge(start:end,end:start)
            if seen.remove(reverse) != nil {
                shared?.move(to:a);shared?.addLine(to:b)
            } else {
                seen.insert(Edge(start:start,end:end))
            }
        }
        for well in wells {
            var first=CGPoint.zero,last=CGPoint.zero
            well.boardDie.cgPath.applyWithBlock { element in
                let e=element.pointee
                switch e.type {
                case .moveToPoint:
                    first=e.points[0];last=first
                case .addLineToPoint:
                    visit(last,e.points[0]);last=e.points[0]
                case .closeSubpath:
                    visit(last,first)
                default:
                    break
                }
            }
        }
        return seen
    }
    // A bridge may run only along coincident, oppositely wound die segments.
    static func shared(_ a:Well,_ b:Well)->UIBezierPath {
        let path=UIBezierPath()
        _=exposed([a,b],shared:path)
        return path
    }
    static func boundary(of wells:[Well])->UIBezierPath { lines(wells,includeShared:false) }
    static func allEdges(of wells:[Well])->UIBezierPath { lines(wells,includeShared:true) }
    private static func lines(_ wells:[Well],includeShared:Bool)->UIBezierPath {
        let result=UIBezierPath()
        for edge in exposed(wells,shared:includeShared ? result:nil) {
            result.move(to:edge.start.point)
            result.addLine(to:edge.end.point)
        }
        return result
    }

    // Trace just the open area's outer and inner loops. This eliminates
    // shared segments from the shadow caster, including at triple joins.
    // Honey also has tiny enclosed slivers from independently rounded
    // corners (all under one square sheet unit). Ignore those loops so
    // they cannot scatter paper or little shadows across the liner.
    static func recess(of wells:[Well],boundary:UIBezierPath?=nil)->UIBezierPath {
        let path=UIBezierPath()
        path.usesEvenOddFillRule=true
        guard let unit=wells.first?.unitPt else{return path}
        var exits=[Vertex:[Vertex]]()
        for edge in exposed(wells) {
            boundary?.move(to:edge.start.point)
            boundary?.addLine(to:edge.end.point)
            exits[edge.start,default:[]].append(edge.end)
        }
        for start in exits.keys {
            while exits[start]?.isEmpty == false {
                var current=start
                var loop=[start]
                var twiceArea:CGFloat=0
                while let next=exits[current]?.popLast() {
                    twiceArea+=current.x*next.y-current.y*next.x
                    current=next
                    if current==start {break}
                    loop.append(current)
                }
                guard abs(twiceArea)>4*unit*unit else{continue}
                path.move(to:start.point)
                for point in loop.dropFirst() {path.addLine(to:point.point)}
                path.close()
            }
        }
        return path
    }
    static func width(unit:CGFloat)->CGFloat { (unit*0.92).clamped(0.46,1.05) }
    static let ink=UIColor(hex:0x5d5362)
}

// The fitted layer sits beneath the vinyl. One filled caster eliminates
// seams in its own shadow. Only the faces themselves describe the join.
final class CutLines:UIView {
    private(set) var edgePath=UIBezierPath()
    private var contact:UIBezierPath?
    private var unit:CGFloat=1
    override init(frame:CGRect) {
        super.init(frame:frame)
        isOpaque=false;backgroundColor = .clear
        isUserInteractionEnabled=false
    }
    required init?(coder:NSCoder){fatalError()}
    func update(slots:[Int:Well],placed:Set<Int>) {
        let wells=placed.compactMap{slots[$0]}
        unit=wells.first?.unitPt ?? 1
        if wells.allSatisfy({$0.fitted != nil}) {
            edgePath=UIBezierPath()
            contact=DieEdges.recess(of:wells,boundary:edgePath)
        } else {
            edgePath=DieEdges.allEdges(of:wells)
            contact=nil
        }
        setNeedsDisplay()
    }
    override func draw(_ rect:CGRect) {
        guard !edgePath.isEmpty,let c=UIGraphicsGetCurrentContext() else{return}
        if let contact {
            c.saveGState()
            c.setShadow(offset:VinylRoll.shadowOffset(unit:unit),blur:VinylRoll.shadowBlur(unit:unit),
                        color:UIColor(hex:VinylRoll.shadow).withAlphaComponent(VinylRoll.opacity).cgColor)
            UIColor(hex:VinylRoll.backing).setFill()
            contact.fill()
            c.restoreGState()
        } else {
            let edge=edgePath
            edge.lineWidth=DieEdges.width(unit:unit)
            edge.lineCapStyle = .round
            DieEdges.ink.setStroke()
            edge.stroke()
        }
    }
}
