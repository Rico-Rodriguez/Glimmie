import Foundation

/// Each game's own save folder: Application Support/Games/<game id>/.
enum GameStorage {
    private static let retiredStableID = "unicornstable"
    static let issueChanged = Notification.Name("GlimmieSaveIssueChanged")
    enum ReadResult<T> {
        case missing, saved(T), recovered(T), protected
    }
    private enum Issue: Equatable { case recovered, recoveredWriteFailed, protected, writeFailed }
    // Access these only on saveQueue. All writes, including lifecycle saves, are ordered.
    private static var issues: [URL: Issue] = [:]
    static let saveQueue = DispatchQueue(label: "glimmie.storage.save", qos: .utility)

    static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Games", isDirectory: true)
    }

    static func folder(_ game: String) -> URL {
        let url = root.appendingPathComponent(game, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func removeRetiredGameSaves(in root: URL = Self.root) {
        // Older versions used different casing for their dedicated save folders.
        for folder in [retiredStableID, "UnicornStable"] {
            try? FileManager.default.removeItem(at: root.appendingPathComponent(folder, isDirectory: true))
        }
    }

    static func isRetiredGameRecord(_ id: String) -> Bool {
        id.hasPrefix(retiredStableID + "/")
    }

    private static func report(_ issue: Issue?, at url: URL) {
        guard issues[url] != issue else { return }
        issues[url] = issue
        DispatchQueue.main.async { NotificationCenter.default.post(name: issueChanged, object: nil) }
    }

    static var recoveryNeedsAttention: Bool {
        saveQueue.sync { issues.values.contains(.protected) || issues.values.contains(.writeFailed) || issues.values.contains(.recoveredWriteFailed) }
    }

    static func read<T: Decodable>(_ type: T.Type, game: String, file: String) -> ReadResult<T> {
        let url = folder(game).appendingPathComponent(file)
        return saveQueue.sync {
            let backup = url.appendingPathExtension("previous")
            let decoder = JSONDecoder()
            let fm = FileManager.default
            if let data = try? Data(contentsOf: url), let value = try? decoder.decode(T.self, from: data) {
                if issues[url] != .writeFailed { report(nil, at: url) }
                return .saved(value)
            }
            if let data = try? Data(contentsOf: backup), let value = try? decoder.decode(T.self, from: data) {
                // Keep the bad primary in place until the next successful write can archive it.
                if issues[url] != .recoveredWriteFailed { report(.recovered, at: url) }
                return .recovered(value)
            }
            if fm.fileExists(atPath: url.path) || fm.fileExists(atPath: backup.path) || issues[url] == .protected {
                report(.protected, at: url)
                return .protected
            }
            return .missing
        }
    }

    static func load<T: Decodable>(_ type: T.Type, game: String, file: String) -> T? {
        switch read(type, game: game, file: file) {
        case .saved(let value), .recovered(let value): return value
        case .missing, .protected: return nil
        }
    }

    private static func writeAtomically<T: Encodable>(_ value: T, to url: URL) -> Bool {
        guard issues[url] != .protected else { return false }
        let fm = FileManager.default
        do {
            // Stabilize keyed snapshots so a repeated checkpoint does not rotate
            // a distinct recovery copy merely because object keys changed order.
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(value)
            let backup = url.appendingPathExtension("previous")
            if fm.fileExists(atPath: url.path) {
                let existing = try Data(contentsOf: url)
                if issues[url] == .recovered || issues[url] == .recoveredWriteFailed {
                    let archived = url.appendingPathExtension("damaged-" + UUID().uuidString)
                    try existing.write(to: archived, options: .atomic)
                } else {
                    // Also guard against corrupt writes from a caller that has not loaded this slot.
                    guard (try? JSONSerialization.jsonObject(with: existing, options: .fragmentsAllowed)) != nil else {
                        report(.protected, at: url)
                        return false
                    }
                    // A lifecycle flush can repeat an already committed value.
                    // Don't displace the last distinct recovery point for a byte-identical save.
                    if existing == data, fm.fileExists(atPath: backup.path) {
                        report(nil, at: url)
                        return true
                    }
                    try existing.write(to: backup, options: .atomic)
                }
            }
            try data.write(to: url, options: .atomic)
            // Seed the first recovery point only AFTER the primary commit.
            // A failed primary must never publish a pending payment via its mirror.
            // A mirror failure also must not make a committed transaction look unpaid.
            if !fm.fileExists(atPath: backup.path) {
                try? data.write(to: backup, options: .atomic)
            }
            report(nil, at: url)
            return true
        } catch {
            // Preserve the recovering state so a retry never backs up the damaged primary.
            if issues[url] == .recovered || issues[url] == .recoveredWriteFailed {
                report(.recoveredWriteFailed, at: url)
            } else {
                report(.writeFailed, at: url)
            }
            return false
        }
    }

    @discardableResult
    static func save<T: Encodable>(_ value: T, game: String, file: String) -> Bool {
        let url = folder(game).appendingPathComponent(file)
        return saveQueue.sync { writeAtomically(value, to: url) }
    }

    static func saveAsync<T: Encodable>(_ value: T, game: String, file: String) {
        let url = folder(game).appendingPathComponent(file)
        saveQueue.async { _ = writeAtomically(value, to: url) }
    }

    /// SwiftUI parents and room subviews can receive scene changes in either
    /// order. Drain the current queue now and the same-turn room callbacks next.
    /// This is supplemental; there is no guaranteed callback on process kill.
    static func flushForSuspension(completion: (() -> Void)? = nil) {
        flushAsyncSaves()
        DispatchQueue.main.async {
            flushAsyncSaves()
            completion?()
        }
    }

    /// Waits for all queued background saves to finish.
    static func flushAsyncSaves() {
        saveQueue.sync {}
    }
}

/// Files bundled for one game, from App/Resources/Games/<game>/.
enum GameFiles {
    static func url(_ name: String, _ ext: String, game: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Games/\(game)")
    }

    static func sound(_ name: String, game: String) -> URL? {
        url(name, "caf", game: game) ?? url(name, "wav", game: game)
    }
}
