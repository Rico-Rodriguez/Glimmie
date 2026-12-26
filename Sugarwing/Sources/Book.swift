import UIKit

extension CGFloat {
    func clamped(_ a: CGFloat, _ b: CGFloat) -> CGFloat { Swift.min(b,Swift.max(a,self)) }
}
extension CGPoint {
    func distance(_ p: CGPoint) -> CGFloat { hypot(x-p.x, y-p.y) }
    func offset(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x:x+dx,y:y+dy) }
}


struct Cut:Decodable {
    let id:Int
    let x,y,d,angle:CGFloat
    let line:[CGFloat]
    let links:[Int]
    func path(in rect:CGRect,wide:Bool)->UIBezierPath {
        DieBook.path(line, in: rect, wide: wide)
    }
}

struct DieBook:Decodable {
    let sheets:[[Cut]]
    let deals:[[[[Int]]]]
    let rims:[[CGFloat]]

    static func path(_ coordinates: [CGFloat], in rect: CGRect, wide: Bool, stage:Bool=false) -> UIBezierPath {
        let sx = rect.width / (wide ? 976 : 640)
        let sy = rect.height / (wide || stage ? 640 : 804)
        let path = UIBezierPath()
        for i in stride(from: 0, to: coordinates.count, by: 2) {
            let point = CGPoint(x: rect.minX + coordinates[i] * sx,
                                y: rect.minY + coordinates[i+1] * sy)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        return path
    }

    static let shared:DieBook = {
        func read(_ name:String)->DieBook {
            let url=Bundle.main.url(forResource:name,withExtension:"json",subdirectory:"Media")!
            return try! JSONDecoder().decode(DieBook.self,from:Data(contentsOf:url))
        }
        let original=read("cuts"),bonus=read("bonus")
        var combined=[[Cut]](), rims=[[CGFloat]]()
        for i in 0...1 {
            for volume in [original,bonus] {
                let n=volume.deals.count
                let indices = i*n..<(i+1)*n
                combined.append(contentsOf:volume.sheets[indices])
                rims.append(contentsOf:volume.rims[indices])
            }
        }
        return DieBook(sheets:combined,deals:original.deals+bonus.deals,rims:rims)
    }()
}

enum Sheet: Int, CaseIterable {
    case invitations, treats, ballroom, party, pearl, star, berry, tour, honey, fair
    var name: String { ["The invitations","Tea for two","Fairy ball","Everyone’s invited","Pearl Parade","Star Camp","Berry Express","Twilight Tour","Honey Hollow","Starlight Fair"][rawValue] }
    var color: UIColor { [UIColor(hex:0xb43060),UIColor(hex:0x096958),UIColor(hex:0x704191),UIColor(hex:0x9f4827),UIColor(hex:0x0c7882),UIColor(hex:0x493990),UIColor(hex:0xa31842),UIColor(hex:0x51448c),UIColor(hex:0xb35c11),UIColor(hex:0x343699)][rawValue] }
    static let shelf:[Sheet]=[.invitations,.treats,.pearl,.star,.berry,.ballroom,.honey,.party,.tour,.fair]
    var mascot:Int {[0,20,14,0,32,44,56,40,68,32][rawValue]}
    var coverArt:Int {PrintFit.art(mascot,page:rawValue)}
    var places:[Cut] {DieBook.shared.sheets[rawValue]}
    var deals:[[[Int]]] {
        guard self == .pearl else{return DieBook.shared.deals[rawValue]}
        // Begin with a corner, then work around the sheet. Neighbours
        // in each hand share a real cut in either orientation.
        return [
            [[32,33],[34,36,40],[35,37,38],[41,42,39,43]],
            [[43,42],[39,40,36],[41,37,38],[35,32,33,34]],
            [[34,33],[32,35,37],[36,39,40],[38,41,42,43]],
            [[41,37],[42,38,35],[43,39,40],[32,33,34,36]]
        ]
    }
}

struct SheetScore: Codable, Equatable {
    let stickers: Int
    let usedHint: Bool
    let unlocked: Int? // Legacy save key for the star milestone's featured pack.
    var joined: Int? = nil
    var priorBest: Int? = nil
    var task: Scrapbook.TaskResult? = nil
    var linkBonus: Int { (joined ?? 0) * 25 }
    var base: Int { stickers * 100 }
    var discovery: Int { usedHint ? 0 : base / 10 }
    // Legacy scores keep the amount they paid. Linked stickers still
    // contribute a separate flat award after the two percentage bonuses.
    var reward: Int { (task?.completed ?? (unlocked != nil)) ? (base + discovery) / 5 : 0 }
    var total: Int { base + discovery + reward + linkBonus }
}

struct Scrapbook: Codable {
    // Negative keys are alternate deals. The shell challenge shares the
    // Pearl dies but has its own save, loose groups, tally and replay.
    static let shellPage = -1
    static let shellDeals = [
        [[35,32,33,37],[34,36,39,40],[38,41,42,43]],
        [[42,43,39,40],[37,38,41,35],[32,33,34,36]]
    ]
    static var ladder:[Int] {
        var ids=Sheet.shelf.map(\.rawValue)
        ids.insert(shellPage,at:4)
        return ids
    }
    var shellUnlocked:Bool {available(Self.shellPage)}
    var pendingPacks:Set<Int>?
    private var inheritedPacks:Set<Int>?
    private var taskEdition:Int? = 1
    private var newFoil:[Int:Set<Int>]?
    var foilPrize:Int? {newFoil?[page]?.min()}
    func available(_ id:Int)->Bool {
        guard Self.ladder.contains(id) else{return false}
        return remainingTasks(id) == 0 || ribbons.contains(id) || unsealed?.contains(id)==true
            || filled[id]?.isEmpty==false || inheritedPacks?.contains(id)==true
    }
    var unfinished:[Int] {
        Self.ladder.filter{available($0) && !ribbons.contains($0)}
    }
    var nextPage:Int? {unfinished.first}
    var homePages:[Int] {
        var working=Array(unfinished.prefix(3))
        // Keep the newest unlock on the table even in an imported album.
        if let new=unfinished.first(where:{pendingPacks?.contains($0)==true}),!working.contains(new) {
            working=Array(working.prefix(2))+[new]
        }
        if let locked=Self.ladder.first(where:{!available($0)}) {working.append(locked)}
        return Array((working+Self.ladder.filter{ribbons.contains($0)}).prefix(6))
    }
    var catalog:[Int] {
        unfinished+Self.ladder.filter{!available($0)}+Self.ladder.filter{ribbons.contains($0)}
    }
    @discardableResult mutating func openPage(_ id:Int)->Bool {
        guard available(id) else{return false}
        enter(id)
        opened=unsealed?.contains(id)==true
        pendingPacks?.remove(id)
        return true
    }
    var isShell:Bool {page==Self.shellPage}
    var title:String {isShell ? "Pearl Remix":sheet.name}
    private var deals:[[[Int]]] {isShell ? Self.shellDeals:sheet.deals}
    var page = Sheet.pearl.rawValue
    // Old albums have no parked groups. This field belongs to Pearl Parade
    // and survives a visit to another sheet, including a reset there.
    var pearlPieces:[FloatingGroup]?
    var looseByPage:[Int:[FloatingGroup]]?
    var onTable:[FloatingGroup] {
        get {page == Sheet.pearl.rawValue ? pearlPieces ?? [] : looseByPage?[page] ?? []}
        set {
            if page == Sheet.pearl.rawValue {pearlPieces=newValue;return}
            if looseByPage==nil {looseByPage=[:]}
            looseByPage?[page]=newValue
        }
    }
    // Pressed stickers are slot IDs. Codable skips legacy seatOffsets
    // on every page, while loose groups keep their own offsets.
    var filled = [Int:Set<Int>]()
    var order = [Int:[Int]]()
    var printing:[Int:Int]?
    var groups:[Int:[[Int]]]?
    var ribbons = Set<Int>()
    // Permanent awards are independent of the current deal. Older saves
    // already track ribbons, so previously solved sheets count immediately.
    var bestLinks:[Int:Int]?
    var linkedThisRun:[Int:Set<Int>]?
    var hintedPages: Set<Int>?
    var scores: [Int:SheetScore]?
    var bestScores: [Int:Int]?
    var score: SheetScore? { scores?[page] }
    var albumScore: Int { bestScores?.values.reduce(0,+) ?? 0 }
    mutating func markHint() {
        guard !complete else { return }
        if hintedPages == nil { hintedPages = [] }
        hintedPages?.insert(page)
    }
    var gilded:Set<Int>?
    private var printEdition:Int? = 2
    private mutating func upgradeCollection() {
        guard printEdition==nil else{return}
        // Completed compilation packs used to unlock their source art.
        // Keep those older awards, including any linked foil prints.
        for key in ribbons where [3,7,9,Self.shellPage].contains(key) {
            let sheet=Sheet(rawValue:key) ?? .pearl
            legacyPrints=(legacyPrints ?? []).union(sheet.places.map(\.id))
        }
        let old=gilded ?? []
        for key in [3,7,9,Self.shellPage] {
            let linked=linkedThisRun?[key] ?? []
            let earned=linked.intersection(old)
            if !earned.isEmpty {
                gilded=(gilded ?? []).union(earned.map{PrintFit.art($0,page:key)})
            }
        }
        printEdition=2
    }
    private var legacyPrints:Set<Int>?
    var stars:Int {ribbons.intersection(Sheet.allCases.indices).count}
    func art(_ slot:Int)->Int {PrintFit.art(slot,page:page)}
    var coverArt:Int {art(sheet.mascot)}
    var collection:[Int] {
        var owned=(gilded ?? []).union(legacyPrints ?? [])
        for key in ribbons {
            guard let pack=key==Self.shellPage ? Sheet.pearl:Sheet(rawValue:key) else{continue}
            for cut in pack.places {owned.insert(PrintFit.art(cut.id,page:key))}
        }
        return owned.sorted()
    }
    mutating func award(_ ids:[Int]) {
        guard ids.count>1,Set(ids).count==ids.count,placed.isSuperset(of:ids) else{return}
        if bestLinks==nil {bestLinks=[:]}
        let record=max(bestLinks?[page] ?? 0,ids.count)
        bestLinks?[page]=record
        let fresh=Set(ids.map{art($0)}).subtracting(gilded ?? [])
        if newFoil==nil {newFoil=[:]}
        newFoil?[page,default:[]].formUnion(fresh)
        gilded=(gilded ?? []).union(fresh)
        if linkedThisRun==nil {linkedThisRun=[:]}
        linkedThisRun?[page,default:[]].formUnion(ids)
    }
    var showOutlines:Bool?
    var generousSnap:Bool?
    private var savedDistance:CGFloat?
    // Older albums only stored an explicit slider choice. Keep that
    // choice, and use the visible cut for players on the old default.
    var automaticDistance:Bool {savedDistance == nil}
    mutating func resetDistance() {savedDistance=nil}
    var stickerDistance:CGFloat {
        get {(savedDistance ?? 40).clamped(0,80)}
        set {savedDistance=newValue.clamped(0,80)}
    }
    var helped = true
    var quiet = false
    var mirror = false
    var unsealed:Set<Int>?
    var opened = false
    var sheet: Sheet { isShell ? .pearl:(Sheet(rawValue:page) ?? .invitations) }
    var placed:Set<Int> { filled[page] ?? [] }
    var complete:Bool { placed.count == sheet.places.count }
    var printedDeal:[[Int]] {
        let choices=deals
        let index=printing?[page] ?? 0
        return choices[choices.indices.contains(index) ? index:0]
    }
    // Keep seated members in the camera bounds until the entire hand is done.
    var currentHand:[Int] {
        groups?[page]?.first(where:{!placed.isSuperset(of:$0)}) ?? []
    }
    var waiting:[Int] {
        let group=currentHand
        let active=Set(group).subtracting(placed)
        return (order[page] ?? []).filter { active.contains($0) }
    }
    mutating func prepare() {
        let all=sheet.places.map(\.id)
        if Set(order[page] ?? []) != Set(all) || order[page]?.count != all.count {
            order[page] = all.shuffled()
        }
        filled[page] = placed.intersection(all)
        if page == Sheet.pearl.rawValue && pearlPieces == nil {
            pearlPieces=[]
            groups?[page]=nil
            printing?[page]=0
        }
        let saved=groups?[page]?.flatMap{$0} ?? []
        guard Set(saved) != Set(all) || saved.count != all.count else{return}
        if groups==nil {groups=[:]}
        let batches=printedDeal
        // Preserve earned placements from the old silhouette save. Split
        // any interrupted clusters into their still-connected components.
        var result=[[Int]]()
        for batch in batches {
            var todo=Set(batch).subtracting(placed)
            while let seed=todo.min(){
                var queue=[seed];todo.remove(seed)
                var i=0
                while i<queue.count {
                    let links=sheet.places.first(where:{$0.id==queue[i]})!.links
                    for id in links where todo.remove(id) != nil {queue.append(id)}
                    i+=1
                }
                result.append(queue)
            }
        }
        if !placed.isEmpty {result.append(Array(placed))}
        groups?[page]=result
    }
    mutating func enter(_ n: Int) {
        guard Sheet(rawValue:n) != nil || (n == Self.shellPage && shellUnlocked) else { return }
        page=n;prepare()
    }
    mutating func replay() {
        onTable=[]
        hintedPages?.remove(page)
        scores?[page] = nil
        linkedThisRun?[page] = nil
        newFoil?[page]=nil
        let old=printing?[page] ?? 0
        let previous=deals.indices.contains(old) ? old:0
        let options=deals.indices.filter{deals[$0].first != deals[previous].first}
        if printing==nil {printing=[:]}
        printing?[page]=options.randomElement() ?? 0
        filled[page]=[];groups?[page]=nil;order[page]=nil
        prepare()
    }
    mutating func resetCurrent(){
        // Keep the collection award and all other sheets, even if this
        // level is restarted in the middle of a deal.
        replay()
        opened=true
        if unsealed==nil {unsealed=[]}
        unsealed?.insert(page)
    }
    mutating func lift(_ id:Int){
        guard placed.contains(id) else{return}
        let pending=waiting
        filled[page]?.remove(id)
        var other=(groups?[page] ?? []).map{$0.filter{$0 != id && !pending.contains($0)}}
        other.removeAll{$0.isEmpty}
        groups?[page]=[[id]+pending]+other
        order[page]?.removeAll{$0==id};order[page]?.insert(id,at:0)
    }
    static func fits(_ center:CGPoint, slot:CGRect,generous:Bool=false,overlap:CGFloat=0) -> Bool {
        // Compare like units after zoom. A long thin tip touching its seat
        // is insufficient to pull a distant piece across the sheet.
        let radius=slot.width*(generous ? 0.45:1.0/3)
        return !slot.isEmpty && center.distance(CGPoint(x:slot.midX,y:slot.midY))<=radius
    }
    mutating func choose(_ id:Int, center:CGPoint, slot:CGRect, joining:[Int]=[],overlap:CGFloat=0) -> Bool {
        guard waiting.contains(id), Self.fits(center,slot:slot,generous:generousSnap == true,overlap:overlap)
        else {return false}
        filled[page,default:[]].insert(id)
        if joining.last == id { award(joining) }
        if complete {
            let before = ribbons
            let locked=Self.ladder.filter{!available($0)}
            ribbons.insert(page)
            let prizes=locked.filter{$0 != page && available($0)}
            pendingPacks=(pendingPacks ?? []).union(prizes)
            // A long press can lift a completed piece. Reseating it or
            // opening an old page must never award a second bonus.
            if score == nil {
                let result = SheetScore(stickers:placed.count, usedHint:hintedPages?.contains(page) == true,
                                        unlocked:nil,
                                        joined:linkedThisRun?[page]?.intersection(placed).count,
                                        priorBest:bestScores?[page],
                                        task:taskResult(from:before,packs:prizes))
                if scores == nil { scores = [:] }
                if bestScores == nil { bestScores = [:] }
                scores?[page] = result
                let best = max(result.total, bestScores?[page] ?? 0)
                bestScores?[page] = best
            }
        }
        return true
    }
    static let key=FittedPrint.handOnly ? "sugarwing.hand-proof.v1":"sugarwing.album.v1"
    func save(){
        if let data=try? JSONEncoder().encode(self) {UserDefaults.standard.set(data,forKey:Self.key)}
    }
    static func restore() -> Scrapbook {
        let data=UserDefaults.standard.data(forKey:key) ?? Data()
        var b=(try? JSONDecoder().decode(Self.self,from:data)) ?? Scrapbook()
        if b.inheritedPacks==nil {
            b.inheritedPacks=Set(b.scores?.values.compactMap{$0.unlocked} ?? [])
        }
        if b.taskEdition == nil {
            // Freeze the old star ladder once, including still-wrapped
            // packs. New stars must never bypass the visible task rules.
            let unlocked = Self.ladder.prefix(3 + b.stars)
            b.inheritedPacks?.formUnion(unlocked)
            b.taskEdition = 1
        }
        if Sheet(rawValue:b.page)==nil && !(b.isShell && b.shellUnlocked) {b.page=0}
        b.upgradeCollection()
        b.prepare()
        if b.unsealed==nil {b.unsealed=Set(b.filled.filter{!$0.value.isEmpty}.keys)}
        if b.opened {b.unsealed?.insert(b.page)}
        return b
    }
}
extension UIColor {
    convenience init(hex:Int) {
        self.init(red: CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)
    }
}
