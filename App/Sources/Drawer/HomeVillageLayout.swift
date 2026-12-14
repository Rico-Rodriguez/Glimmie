import Foundation

/// Device-point geometry, after the safe-area chrome. Doors rest on the same
/// baseline, and the two page arrows own separate side rails.
struct HomeVillageLayout {
    let size: CGSize
    static let doorsPerPage = 3
    static let featured = ["puffy-stickers", "dressup", "petvet"]
    static let arrowSide: CGFloat = 48

    var doorWidth: CGFloat { max(44, min(186, (size.width - 120) / 3.65, size.height * 0.48)) }
    var doorHeight: CGFloat { doorWidth * 1.27 }
    var doorFoot: CGFloat { size.height * 0.76 }
    var heroSide: CGFloat { min(106, size.height * 0.22) }
    var heroCenter: CGPoint { CGPoint(x: size.width / 2, y: size.height - heroSide / 2 - 2) }

    var doorSignRect: CGRect {
        let side = doorWidth * 0.46
        return CGRect(x: (doorWidth - side) / 2, y: doorHeight * 0.66 - side / 2,
                      width: side, height: side)
    }

    func doorCenter(_ index: Int) -> CGPoint {
        CGPoint(x: size.width / 2 + CGFloat(index - 1) * doorWidth * 1.17,
                y: doorFoot - doorHeight / 2)
    }

    func arrowCenter(next: Bool) -> CGPoint {
        CGPoint(x: next ? size.width - 29 : 29, y: size.height * 0.49)
    }

    static func ordered(_ available: [String]) -> [String] {
        featured.filter { available.contains($0) } + available.filter { !featured.contains($0) }
    }

    static func page(for id: String, in ordered: [String]) -> Int? {
        ordered.firstIndex(of: id).map { $0 / doorsPerPage }
    }
}
