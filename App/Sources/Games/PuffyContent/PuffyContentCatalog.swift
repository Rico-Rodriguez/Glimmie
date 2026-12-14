import Foundation

/// Data only. Resources live in the folder reference Games/PuffyContent.
/// The columns value is a suggested row-major sheet arrangement. Sticker IDs
/// remain stable when a sheet is reflowed. The PNG alpha is also its slot mask.
struct PuffyContentCatalog: Decodable, Equatable {
    struct Sticker: Decodable, Identifiable, Equatable {
        let id: Int
        let label: String
        let image: String
        /// Suggested center in the visible scene, measured from the top left.
        let x: Double
        let y: Double
        /// Square extent as a fraction of the shorter visible scene dimension.
        let side: Double
    }

    struct Board: Decodable, Identifiable, Equatable {
        let id: String
        let title: String
        /// Six RGB hex digits without a leading hash.
        let sheetColor: String
        let columns: Int
        /// Aspect-fill the plate, cropping equally from opposite sides.
        let scene: String
        let stickers: [Sticker]
    }

    let version: Int
    let boards: [Board]

    static func resourceURL(_ path: String, in bundle: Bundle = .main) -> URL? {
        bundle.resourceURL?.appendingPathComponent("Games/PuffyContent", isDirectory: true)
            .appendingPathComponent(path)
    }

    static func load(in bundle: Bundle = .main) throws -> PuffyContentCatalog {
        guard let url = resourceURL("catalog.json", in: bundle) else {
            throw CocoaError(.fileNoSuchFile)
        }
        let catalog = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        guard catalog.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
        return catalog
    }
}
