import UIKit

extension CGFloat {
    func clamped(_ a: CGFloat, _ b: CGFloat) -> CGFloat { Swift.min(b,Swift.max(a,self)) }
}
extension CGPoint {
    func distance(_ p: CGPoint) -> CGFloat { hypot(x-p.x, y-p.y) }
    func offset(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x:x+dx,y:y+dy) }
}

struct Place {
    let id: Int
    let x,y,size: CGFloat
    init(_ id: Int, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
        self.id=id; self.x=x; self.y=y; self.size=s
    }
    func frame(in rect: CGRect) -> CGRect {
        let landscape = rect.width >= rect.height
        let sx=rect.width / (landscape ? 720:520)
        let sy=rect.height / (landscape ? 520:720)
        let d=size*min(sx,sy)
        let center=CGPoint(x:rect.minX+(landscape ? x:y)*sx, y:rect.minY+(landscape ? y:x)*sy)
        return CGRect(x:center.x-d/2,y:center.y-d/2,width:d,height:d)
    }
}

enum Sheet: Int, CaseIterable {
    case invitations, treats, ballroom, party
    var name: String { ["The invitations","Tea for two","Fairy ball","Everyone’s invited"][rawValue] }
    var color: UIColor { [UIColor(hex:0xb43060),UIColor(hex:0x096958),UIColor(hex:0x704191),UIColor(hex:0x9f4827)][rawValue] }
    var places: [Place] {
        switch self {
        case .invitations:
            return [
                Place(0,134,127,228), Place(1,362,141,196), Place(3,579,126,234),
                Place(17,248,280,119), Place(22,467,267,126),
                Place(4,114,395,206), Place(5,358,405,213), Place(2,592,397,214)]
        case .treats:
            return [
                Place(8,103,117,189),Place(11,282,103,146),Place(20,459,99,173),Place(18,628,128,182),
                Place(31,209,256,137),Place(6,377,270,171),Place(23,537,258,122),
                Place(16,101,408,185),Place(25,280,424,150),Place(27,470,428,163),Place(29,627,407,164)]
        case .ballroom:
            return [
                Place(24,106,100,181),Place(7,289,97,169),Place(15,474,99,168),Place(19,628,106,148),
                Place(12,71,265,130),Place(28,204,258,140),Place(14,366,256,161),Place(10,536,255,145),Place(13,659,260,106),
                Place(26,122,421,176),Place(21,317,422,172),Place(30,496,423,169),Place(9,643,406,129)]
        case .party:
            // The large sheet has staggered rows.
            let rows = [[3,17,24,0,21,22,7],[20,5,15,30,19,8],[28,12,31,14,11,25,13],[4,26,10,23,27,29],[16,1,2,6,18,9]]
            return rows.enumerated().flatMap { (r,row) in
                row.enumerated().map { (i,id) -> Place in
                    let w=CGFloat(720)/CGFloat(row.count)
                    let d:CGFloat = [13,17,23,28,31].contains(id) ? 83:101
                    return Place(id, (CGFloat(i)+0.5)*w,CGFloat(52+r*104),d)
                }
            }
        }
    }
}

struct Scrapbook: Codable {
    var page = 0
    var filled = [Int:Set<Int>]()
    var order = [Int:[Int]]()
    var layouts: [Int:[Int]]?
    var ribbons = Set<Int>()
    var helped = true
    var quiet = false
    var mirror = false
    var opened = false
    var sheet: Sheet { Sheet(rawValue:page) ?? .invitations }
    var layout:[Place] {
        let first=sheet.places
        guard let ids=layouts?[page],ids.count==first.count,Set(ids)==Set(first.map(\.id)) else{return first}
        // The first printing interlocks specific contours. A remix needs room
        // for any two silhouettes, even after transposing the sheet.
        return zip(first,ids).map { place,id in
            var side=place.size
            for other in first where place.id != other.id {
                let separation=max(abs(place.x-other.x),abs(place.y-other.y))
                let fraction=2*(separation-1)/(place.size+other.size)
                side=min(side,place.size*fraction)
            }
            return Place(id,place.x,place.y,side)
        }
    }
    var placed:Set<Int> { filled[page] ?? [] }
    var complete:Bool { placed.count == sheet.places.count }
    var waiting:[Int] { (order[page] ?? []).filter { !placed.contains($0) } }
    mutating func prepare() {
        let all=sheet.places.map(\.id)
        if Set(order[page] ?? []) != Set(all) || order[page]?.count != all.count {
            order[page] = all.shuffled()
        }
        filled[page] = placed.intersection(all)
    }
    mutating func enter(_ n: Int) {
        guard Sheet(rawValue:n) != nil else { return }
        page=n;prepare()
    }
    mutating func replay() {
        filled[page]=[]
        let previous=layout.map(\.id)
        var ids=previous
        repeat {ids.shuffle()} while zip(ids,previous).contains(where:{$0.0==$0.1})
        if layouts==nil {layouts=[:]}
        layouts?[page]=ids
        order[page]=ids.shuffled()
    }
    mutating func choose(_ id:Int, center: CGPoint, slot:CGRect) -> Bool {
        guard waiting.contains(id), !slot.isEmpty else { return false }
        let radius=max(helped ? 26:17,slot.width*(helped ? 0.55:0.34))
        guard center.distance(CGPoint(x:slot.midX,y:slot.midY)) <= min(radius,slot.width*0.65) else { return false }
        filled[page,default:[]].insert(id)
        if complete { ribbons.insert(page) }
        return true
    }
    mutating func cycle(_ count:Int) {
        var w=waiting
        guard w.count>count else {return}
        w=Array(w.dropFirst(count))+Array(w.prefix(count))
        order[page]=Array(placed)+w
    }
    static let key="sugarwing.album.v1"
    func save(){
        if let data=try? JSONEncoder().encode(self) {UserDefaults.standard.set(data,forKey:Self.key)}
    }
    static func restore() -> Scrapbook {
        let data=UserDefaults.standard.data(forKey:key) ?? Data()
        var b=(try? JSONDecoder().decode(Self.self,from:data)) ?? Scrapbook()
        if Sheet(rawValue:b.page)==nil {b.page=0}
        b.prepare()
        return b
    }
}
extension UIColor {
    convenience init(hex:Int) {
        self.init(red: CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)
    }
}

