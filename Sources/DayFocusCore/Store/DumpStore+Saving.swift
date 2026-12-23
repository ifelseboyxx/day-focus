import Foundation

/// The two files DayFocus edits while it runs. Each is saved, and can fail, on its own.
enum EditedFile {
    case today
    case routines

    var change: StorageChange {
        switch self {
        case .today: .today
        case .routines: .routines
        }
    }
}

@MainActor
extension DumpStore {
    private static let maxSaveAttempts = 5

    func writeActiveMarkdown() {
        save(.today)
    }

    public func writeRoutinesMarkdown() {
        save(.routines)
    }

    /// Merges what another editor saved, then writes, and starts over when the file changed in between.
    func save(_ file: EditedFile) {
        guard ensureStorageFolder() else { return keepUnsaved(file) }
        do {
            for _ in 0..<Self.maxSaveAttempts {
                let known: Data?
                switch try absorbExternalEdits(to: file).reading {
                case .midSave: return saveLater(file)
                case .missing: known = nil
                case .loaded(_, let data): known = data
                }
                guard let next = pendingLayout(of: file) else { return finishSaving(file, as: nil) }
                let text = next.text
                if known != nil, text.hasSameBytes(as: syncedLayout(of: file)?.text) { return finishSaving(file, as: next) }
                if file == .routines, known == nil {
                    try? FileManager.default.createDirectory(at: routineFolderURL, withIntermediateDirectories: false)
                }
                if try SharedMarkdownFile.replace(url(of: file), with: text, ifStill: known) {
                    return finishSaving(file, as: next)
                }
            }
            saveLater(file)
        } catch {
            keepUnsaved(file)
            setFailure(error, of: fileName(of: file))
        }
    }

    /// `nil` when the file cannot be read, or has to be looked at again once another editor is done saving.
    func load(_ file: EditedFile) -> (exists: Bool, hasChanged: Bool)? {
        do {
            let (reading, hasChanged) = try absorbExternalEdits(to: file)
            setFailure(nil, of: fileName(of: file))
            switch reading {
            case .missing: return (false, false)
            case .loaded: return (true, hasChanged)
            case .midSave:
                scheduleReload(file.change)
                return nil
            }
        } catch {
            setFailure(error, of: fileName(of: file))
            return nil
        }
    }

    /// Folds whatever another editor saved since the last sync into the items in memory.
    /// Throws when the file exists but cannot be read, so callers never overwrite content they have not seen.
    private func absorbExternalEdits(to file: EditedFile) throws -> (reading: SharedMarkdownFile.Reading, hasChanged: Bool) {
        let synced = syncedLayout(of: file)?.text
        let reading = try SharedMarkdownFile.read(url(of: file), lastText: synced)
        guard case .loaded(let text, _) = reading, !text.hasSameBytes(as: synced) else { return (reading, false) }
        switch file {
        case .today: adopt(parseDay(text, dateKey: document.activeDateKey))
        case .routines: adopt(routines: RoutineDocumentCodec.layout(of: text))
        }
        return (reading, true)
    }

    private func saveLater(_ file: EditedFile) {
        keepUnsaved(file)
        scheduleReload(file.change)
    }

    private func finishSaving(_ file: EditedFile, as layout: DailyMarkdownLayout?) {
        if let layout {
            let previous = syncedLayout(of: file)
            switch file {
            case .today: syncedLayout = layout
            case .routines: syncedRoutines = layout
            }
            noteHeldRemovals(from: nil, to: layout)
            if file == .today { showUncoveredLines(since: previous) }
        }
        unsavedFiles[fileName(of: file)] = nil
        setFailure(nil, of: fileName(of: file))
    }

    // MARK: - Files

    func fileName(of file: EditedFile) -> String {
        switch file {
        case .today: activeMarkdownFileURL.lastPathComponent
        case .routines: Self.routineFilePath
        }
    }

    func syncedLayout(of file: EditedFile) -> DailyMarkdownLayout? {
        switch file {
        case .today: syncedLayout
        case .routines: syncedRoutines
        }
    }

    /// What the file should say now; `nil` for a day that has neither a file nor items.
    func pendingLayout(of file: EditedFile) -> DailyMarkdownLayout? {
        switch file {
        case .today:
            let entries = writable(DailyItemEntry.entries(big3Items: document.big3Items, inbox: document.inbox))
            guard syncedLayout != nil || !entries.isEmpty else { return nil }
            return (syncedLayout ?? DailyMarkdownLayout())
                .applying(entries, dateKey: document.activeDateKey, timeZone: activeTimeZone)
        case .routines:
            let entries = writable(DailyItemEntry.entries(routines: routines))
            return RoutineDocumentCodec.apply(entries, to: syncedRoutines ?? RoutineDocumentCodec.template)
        }
    }

    private func url(of file: EditedFile) -> URL {
        activeStorageDirectoryURL.appendingPathComponent(fileName(of: file))
    }

    // MARK: - Status

    public var syncStatus: StorageSyncStatus {
        if isStorageFolderMissing { return .folderMissing }
        let today = fileName(of: .today)
        if let reason = storageFailures[today] ?? storageFailures.min(by: { $0.key < $1.key })?.value { return .failed(reason) }
        return .ready(today)
    }

    func setFailure(_ error: (any Error)?, of name: String) {
        let reason = error?.localizedDescription
        if storageFailures[name] != reason { storageFailures[name] = reason }
    }

    /// Only the default folder is created on demand. Recreating a folder the user chose would hide that it moved.
    func ensureStorageFolder() -> Bool {
        let folder = activeStorageDirectoryURL
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDirectory) && isDirectory.boolValue
        let isAvailable = exists || (
            settings.storagePath == AppSettings.defaultDocumentsFolderPath()
                && (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil
        )
        if isStorageFolderMissing == isAvailable { isStorageFolderMissing = !isAvailable }
        return isAvailable
    }
}
