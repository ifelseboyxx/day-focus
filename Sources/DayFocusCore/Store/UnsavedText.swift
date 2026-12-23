import Foundation

/// What a file in the storage folder should say but could not be given yet.
///
/// Kept next to `settings.json` rather than in the storage folder, which is the very thing that may be gone, and as
/// plain text, so a later version of DayFocus can still read it after an update.
struct UnsavedText: Codable, Equatable, Sendable {
    /// The file as last read or written; `nil` when it did not exist or was never readable.
    let base: String?
    let text: String

    static func load(from url: URL) -> [String: UnsavedText] {
        guard let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: UnsavedText].self, from: data)) ?? [:]
    }

    static func store(_ files: [String: UnsavedText], at url: URL) {
        guard !files.isEmpty else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? encoder.encode(files).write(to: url, options: .atomic)
    }
}

@MainActor
extension DumpStore {
    private static let maxDeliveryAttempts = 5

    func keepUnsaved(_ file: EditedFile) {
        let synced = syncedLayout(of: file)
        let next = pendingLayout(of: file)
        let isUnsaved = next.map { synced == nil ? !$0.items.isEmpty : !$0.text.hasSameBytes(as: synced?.text) } ?? false
        unsavedFiles[fileName(of: file)] = isUnsaved ? next.map { UnsavedText(base: synced?.text, text: $0.text) } : nil
    }

    /// Puts back what the active day's file has not received yet, for example after a relaunch.
    func restoreUnsavedDay() {
        guard let waiting = unsavedFiles[fileName(of: .today)] else { return }
        let day = parse(waiting, dateKey: document.activeDateKey)
        document.big3Items = day.big3Items + document.big3Items
        document.inbox = day.inbox + document.inbox
        syncedLayout = waiting.base == nil ? nil : day.layout
        alignBig3Focus()
    }

    func restoreUnsavedRoutines() {
        guard let waiting = unsavedFiles[Self.routineFilePath] else { return }
        let base = RoutineDocumentCodec.layout(of: waiting.base ?? "")
        let known = base.items.map { RoutineItem(id: $0.id, text: $0.value.text, reminderTime: $0.value.reminder) }
        let restored = DailyMarkdownMerge.merge(
            synced: base, routines: known, incoming: RoutineDocumentCodec.layout(of: waiting.text), held: []
        )
        routines = restored.routines
        syncedRoutines = waiting.base == nil ? nil : base.remembering(restored.layout.items)
    }

    // MARK: - Earlier days

    /// Hands earlier days what their files could not take at the time.
    func saveEarlierDays() {
        guard !isStorageFolderMissing else { return }
        let edited = [fileName(of: .today), fileName(of: .routines)]
        for (name, waiting) in unsavedFiles where !edited.contains(name) {
            do {
                if try deliver(waiting, to: name) {
                    unsavedFiles[name] = nil
                    setFailure(nil, of: name)
                } else {
                    scheduleReload(.pastDays)
                }
            } catch {
                setFailure(error, of: name)
            }
        }
    }

    /// Earlier days as they will read once saved, so nothing captured seems lost in the meantime.
    var unsavedEarlierDays: [(dateKey: String, text: String)] {
        unsavedFiles.compactMap { name, waiting in
            guard name != fileName(of: .today), name != fileName(of: .routines) else { return nil }
            return (Self.dateKey(ofFile: name), waiting.text)
        }
    }

    private func deliver(_ waiting: UnsavedText, to name: String) throws -> Bool {
        let url = activeStorageDirectoryURL.appendingPathComponent(name)
        for _ in 0..<Self.maxDeliveryAttempts {
            switch try SharedMarkdownFile.read(url, lastText: waiting.base) {
            case .midSave:
                return false
            case .missing:
                if try SharedMarkdownFile.replace(url, with: waiting.text, ifStill: nil) { return true }
            case .loaded(let text, let data):
                let next = text.hasSameBytes(as: waiting.base)
                    ? waiting.text
                    : merge(waiting, into: text, dateKey: Self.dateKey(ofFile: name))
                if try next.hasSameBytes(as: text) || SharedMarkdownFile.replace(url, with: next, ifStill: data) { return true }
            }
        }
        return false
    }

    private func merge(_ waiting: UnsavedText, into text: String, dateKey: String) -> String {
        let ours = parse(waiting, dateKey: dateKey)
        let merged = DailyMarkdownMerge.merge(
            synced: ours.layout, big3Items: ours.big3Items, inbox: ours.inbox,
            incoming: parseDay(text, dateKey: dateKey), held: []
        )
        let entries = DailyItemEntry.entries(big3Items: merged.big3Items, inbox: merged.inbox)
        return merged.layout.applying(entries, dateKey: dateKey, timeZone: activeTimeZone).text
    }

    /// The items a waiting text stands for, bound to the lines of the file it was based on.
    private func parse(_ waiting: UnsavedText, dateKey: String) -> ParsedMarkdownDay {
        let base = parseDay(waiting.base ?? "", dateKey: dateKey)
        var day = DailyMarkdownMerge.merge(
            synced: base.layout, big3Items: base.big3Items, inbox: base.inbox,
            incoming: parseDay(waiting.text, dateKey: dateKey), held: []
        )
        day.layout = base.layout.remembering(day.layout.items)
        return day
    }

    private static func dateKey(ofFile name: String) -> String {
        URL(fileURLWithPath: name).deletingPathExtension().lastPathComponent
    }
}

private extension DailyMarkdownLayout {
    /// Remembers how new items were written, so one reworded beyond recognition still brings its details along.
    func remembering(_ items: [DailyItemBlock]) -> DailyMarkdownLayout {
        let own = Set(self.items.map(\.id))
        var layout = self
        for item in items where !own.contains(item.id) { layout.retired[item.id] = item }
        return layout
    }
}
