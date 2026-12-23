import Foundation

/// Reads and replaces a Markdown file that another editor may be saving at the same moment.
enum SharedMarkdownFile {
    enum Reading {
        case missing
        /// An editor that saves in place has emptied the file and has yet to fill it.
        case midSave
        case loaded(text: String, data: Data)
    }

    private static let byteOrderMark = Data([0xEF, 0xBB, 0xBF])
    /// A note emptied for good and one about to be filled look the same; only waiting tells them apart.
    private static let inPlaceSaveWindow: TimeInterval = 1

    static func read(_ url: URL, lastText: String?) throws -> Reading {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        let data = try Data(contentsOf: url)
        if data.isEmpty, lastText?.isEmpty == false, wasJustModified(url) { return .midSave }
        let body = data.starts(with: byteOrderMark) ? data.dropFirst(byteOrderMark.count) : data
        guard let text = String(bytes: body, encoding: .utf8) else {
            throw CocoaError(.fileReadInapplicableStringEncoding, userInfo: [
                NSFilePathErrorKey: url.path,
                NSStringEncodingErrorKey: String.Encoding.utf8.rawValue
            ])
        }
        return .loaded(text: text, data: data)
    }

    /// Returns false and leaves the newer version in place when the file no longer holds `known` (`nil`: does not exist).
    static func replace(_ url: URL, with text: String, ifStill known: Data?) throws -> Bool {
        let files = FileManager.default
        let target = url.resolvingSymlinksInPath()
        // Hidden, and ".nosync" keeps iCloud Drive from uploading copies that exist for milliseconds.
        let name = ".\(target.lastPathComponent).\(UUID().uuidString)"
        let draft = target.deletingLastPathComponent().appendingPathComponent("\(name).new.nosync")
        defer { try? files.removeItem(at: draft) }

        let mark = known?.starts(with: byteOrderMark) == true ? byteOrderMark : Data()
        let ours = mark + Data(text.utf8)
        try ours.write(to: draft)
        guard let known else {
            do {
                try files.moveItem(at: draft, to: target)
                return true
            } catch CocoaError.fileWriteFileExists {
                return false
            }
        }
        // Finds nearly every competing save before anything is touched.
        guard (try? Data(contentsOf: target)) == known else { return false }
        guard let newer = try swap(target, for: draft, expecting: known) else { return true }
        try putBack(newer, at: target, over: ours)
        return false
    }

    /// A save landed in the instant before the swap. Another may land while it goes back, so each version swapped out
    /// is checked until the newest one is in place.
    private static func putBack(_ newer: URL, at target: URL, over ours: Data) throws {
        var newest = newer
        var expected = ours
        while true {
            let content = try Data(contentsOf: newest)
            guard let evenNewer = try swap(target, for: newest, expecting: expected) else { return }
            newest = evenNewer
            expected = content
        }
    }

    /// Returns the version swapped out when it is not the expected one, and removes it otherwise.
    ///
    /// Unlike a plain atomic write, this keeps the creation date, tags, and permissions of the note.
    private static func swap(_ target: URL, for replacement: URL, expecting expected: Data) throws -> URL? {
        let files = FileManager.default
        let name = ".\(target.lastPathComponent).\(UUID().uuidString).old.nosync"
        let swappedOut = target.deletingLastPathComponent().appendingPathComponent(name)
        _ = try files.replaceItemAt(
            target, withItemAt: replacement, backupItemName: name, options: .withoutDeletingBackupItem
        )
        guard let content = try? Data(contentsOf: swappedOut), content != expected else {
            try? files.removeItem(at: swappedOut)
            return nil
        }
        return swappedOut
    }

    private static func wasJustModified(_ url: URL) -> Bool {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.resolvingSymlinksInPath().path)
        guard let modified = attributes?[.modificationDate] as? Date else { return false }
        return Date().timeIntervalSince(modified) < inPlaceSaveWindow
    }
}

extension String {
    /// Swift treats differently encoded accents as equal, but to a file they are a change.
    func hasSameBytes(as other: String?) -> Bool {
        other.map { utf8.elementsEqual($0.utf8) } ?? false
    }
}
