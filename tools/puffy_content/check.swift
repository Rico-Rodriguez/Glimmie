// Host-only test. Append to PuffyContentCatalog.swift and run with swift -
// from App/Resources so the folder reference is the root of the test bundle.
guard let resources = Bundle(path: FileManager.default.currentDirectoryPath) else {
    fatalError("Run in App/Resources")
}
let content = try PuffyContentCatalog.load(in: resources)
precondition(content.boards.count == 12)
for board in content.boards {
    precondition(board.stickers.map(\.id) == Array(0..<12))
    for path in [board.scene] + board.stickers.map(\.image) {
        let url = PuffyContentCatalog.resourceURL(path, in: resources)!
        precondition(FileManager.default.fileExists(atPath: url.path), path)
    }
}
print("Decoded \(content.boards.count) boards and resolved all PNGs")
