import UIKit

// The proof can ship with Media/Hand alone. Remove its marker to enable
// the other 456 fits and return to the normal album and save namespace.
final class FittedPrint {
    static let handOnly = Bundle.main.url(forResource:"Proof",withExtension:"txt",subdirectory:"Media/Hand") != nil

    struct Entry:Decodable {
        let art:Int
        let tiers:[Int]
    }
    private static func index(_ directory:String)->[String:Entry] {
        let url=Bundle.main.url(forResource:"index",withExtension:"json",subdirectory:"Media/"+directory)!
        return try! JSONDecoder().decode([String:Entry].self,from:Data(contentsOf:url))
    }
    static let hand=index("Hand")
    static let catalog=index("Fitted")
    let directory:String
    let stem:String
    let entry:Entry

    init?(layout:Int,slot:Int,art:Int) {
        let key="\(layout)-\(slot)"
        stem=key
        if let pose=Self.hand[key] {
            directory="Media/Hand"
            entry=pose
        } else {
            guard !Self.handOnly else{return nil}
            guard let pose=Self.catalog[key] else{return nil}
            directory="Media/Fitted"
            entry=pose
        }
        precondition(entry.art==art && !entry.tiers.isEmpty)
    }
    func tier(for pixels:CGFloat)->Int {
        entry.tiers.first(where:{CGFloat($0)>=pixels}) ?? entry.tiers.last!
    }
    private func image(_ file:String,_ ext:String)->UIImage {
        let url=Bundle.main.url(forResource:file,withExtension:ext,subdirectory:directory)!
        return UIImage(contentsOfFile:url.path)!
    }
    func pigment(_ tier:Int)->UIImage {
        image("\(stem)-\(tier)","webp")
    }
    // Both grazing lights use the same trimmed coordinate space as the pigment.
    lazy var lights=(image(stem+"-l","png"),image(stem+"-r","png"))
}
