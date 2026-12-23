import Foundation
import Observation

public enum Big3PinResult: Equatable, Sendable {
    case pinned(index: Int)
    case full
    case notFound
}

public struct FolderMigrationReport: Equatable, Sendable {
    public let movedCount: Int
    public let skippedCount: Int

    public init(movedCount: Int, skippedCount: Int) {
        self.movedCount = movedCount
        self.skippedCount = skippedCount
    }
}

@MainActor
@Observable
public final class DumpStore {
    public internal(set) var document: DumpDocument
    public var settings: AppSettings {
        didSet {
            guard settings != oldValue else { return }
            persistSettings()
            if settings.storagePath != oldValue.storagePath || settings.timeZoneIdentifier != oldValue.timeZoneIdentifier {
                reconfigureStorageAndReload(createFolder: settings.storagePath != oldValue.storagePath)
            } else if settings.midnightResetEnabled != oldValue.midnightResetEnabled {
                refreshMorningCarryoverIfNeeded()
            } else if settings.focusPreviewMaxChars != oldValue.focusPreviewMaxChars
                || settings.focusPreviewEllipsis != oldValue.focusPreviewEllipsis {
                onBig3DidChange?()
            }
        }
    }
    var isStorageFolderMissing = false
    /// Why a file could not be read or written, by its path in the storage folder.
    var storageFailures: [String: String] = [:]
    public internal(set) var detectedObsidianVault: DetectedObsidianVault?
    public private(set) var transientMessage: String?
    public internal(set) var activeDueReminders: [ActiveReminder] = []
    public internal(set) var routines: [RoutineItem] = []
    public internal(set) var transientMessageIsUndoable: Bool = false
    var undoStack: [UndoEntry] = []

    /// Invoked whenever Big 3 items, completion states, or top-bar reminder state change.
    @ObservationIgnored public var onBig3DidChange: (() -> Void)?
    /// Invoked once when a scheduled reminder newly becomes due (used for Dynamic Island pop-out & sound).
    @ObservationIgnored public var onReminderTriggered: ((ActiveReminder) -> Void)?
    /// Invoked when reminder trigger dates or active day boundaries change so AppDelegate can schedule a single one-shot wakeup.
    @ObservationIgnored public var onScheduleStateDidChange: (() -> Void)?

    @ObservationIgnored public let settingsDirectoryURL: URL
    @ObservationIgnored private let settingsFileURL: URL
    @ObservationIgnored private let unsavedFilesURL: URL
    @ObservationIgnored private let overrideCalendar: Calendar?
    @ObservationIgnored let nowProvider: () -> Date
    @ObservationIgnored let watcher = DirectoryChangeWatcher()

    public var activeCalendar: Calendar {
        if let id = settings.timeZoneIdentifier, !id.isEmpty, let tz = TimeZone(identifier: id) {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = tz
            return cal
        }
        return overrideCalendar ?? settings.resolvedCalendar
    }

    public var activeTimeZone: TimeZone {
        activeCalendar.timeZone
    }

    struct ArchiveCacheEntry {
        let modificationDate: Date?
        let fileSize: Int?
        let archive: DayArchive?
    }

    /// The active file as last read or written; `nil` while the day has no file.
    @ObservationIgnored var syncedLayout: DailyMarkdownLayout?
    /// `Routines/routines.md` as last read or written; `nil` while it does not exist.
    @ObservationIgnored var syncedRoutines: DailyMarkdownLayout?
    /// What files have not received yet, by their path in the storage folder.
    @ObservationIgnored var unsavedFiles: [String: UnsavedText] = [:] {
        didSet { if unsavedFiles != oldValue { UnsavedText.store(unsavedFiles, at: unsavedFilesURL) } }
    }
    @ObservationIgnored var heldItems: [UUID: HeldItem] = [:]
    @ObservationIgnored var pendingChange: StorageChange = []
    @ObservationIgnored private var messageTask: Task<Void, Never>?
    @ObservationIgnored var externalReloadTask: Task<Void, Never>?
    @ObservationIgnored var dismissedRemindersByID: [UUID: ReminderTime] = [:]
    @ObservationIgnored var triggeredReminderKeys: Set<String> = []
    @ObservationIgnored var archiveCache: [URL: ArchiveCacheEntry] = [:]
    @ObservationIgnored var lastReportedWakeDate: Date?

    public static var isStoreOverridden: Bool {
        let env = ProcessInfo.processInfo.environment
        return !(env["APP_STORE"] ?? "").isEmpty || !(env["DAY_FOCUS_SETTINGS_DIR"] ?? "").isEmpty
    }

    public static func defaultSettingsDirectoryURL() -> URL {
        let env = ProcessInfo.processInfo.environment
        if let override = env["DAY_FOCUS_SETTINGS_DIR"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        if let storeOverride = env["APP_STORE"], !storeOverride.isEmpty {
            return URL(fileURLWithPath: storeOverride, isDirectory: true)
        }
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support", isDirectory: true)
        return base.appendingPathComponent(AppMetadata.settingsDirectoryName, isDirectory: true)
    }

    public init(
        settingsDirectoryURL: URL = DumpStore.defaultSettingsDirectoryURL(),
        initialSettings: AppSettings? = nil,
        calendar: Calendar? = nil,
        nowProvider: @escaping () -> Date = Date.init
    ) {
        self.settingsDirectoryURL = settingsDirectoryURL
        self.settingsFileURL = settingsDirectoryURL.appendingPathComponent("settings.json")
        self.unsavedFilesURL = settingsDirectoryURL.appendingPathComponent("unsaved.json")
        self.overrideCalendar = calendar
        self.nowProvider = nowProvider

        let resolvedSettings = initialSettings ?? Self.loadSettings(from: settingsFileURL) ?? AppSettings()
        self.settings = resolvedSettings

        let initialCal: Calendar = {
            if let id = resolvedSettings.timeZoneIdentifier, !id.isEmpty, let tz = TimeZone(identifier: id) {
                var cal = Calendar(identifier: .gregorian)
                cal.timeZone = tz
                return cal
            }
            return calendar ?? resolvedSettings.resolvedCalendar
        }()

        let todayKey = DateKeyFormatter.dateKey(for: nowProvider(), calendar: initialCal)
        self.document = DumpDocument(activeDateKey: todayKey)
        self.unsavedFiles = UnsavedText.load(from: unsavedFilesURL)

        restoreUnsavedDay()
        restoreUnsavedRoutines()
        reconfigureStorageAndReload(createFolder: initialSettings != nil)
    }

    // MARK: - Active File Paths (Daily Markdown Single Source of Truth)

    public var activeMarkdownFileURL: URL {
        Self.activeFileURL(for: settings, dateKey: document.activeDateKey)
    }

    public var activeStorageDirectoryURL: URL {
        URL(fileURLWithPath: settings.storagePath, isDirectory: true)
    }

    nonisolated static let routineFilePath = "Routines/routines.md"

    /// Dedicated subfolder for routine todo templates (`<storagePath>/Routines/routines.md`).
    public var routineFolderURL: URL {
        routineFileURL.deletingLastPathComponent()
    }

    public var routineFileURL: URL {
        activeStorageDirectoryURL.appendingPathComponent(Self.routineFilePath)
    }

    private static func activeFileURL(for settings: AppSettings, dateKey: String) -> URL {
        URL(fileURLWithPath: settings.storagePath, isDirectory: true)
            .appendingPathComponent("\(dateKey).md")
    }

    // MARK: - Computed Helpers

    public var l10n: L10n {
        L10n(settings.language)
    }

    public var activeBig3Count: Int {
        document.big3Items.count
    }

    public var completedBig3Count: Int {
        document.big3Items.filter(\.isDone).count
    }

    public var canAddBig3: Bool {
        document.big3Items.count < 3
    }

    public var focusedBig3Item: Big3Item? {
        document.big3Items.first(where: { $0.isFocused && !$0.isDone })
    }

    /// Formatted short label for the collapsed top bar when a Big 3 item is currently in focus.
    public var collapsedFocusLabel: String? {
        collapsedFocusLabel(maxChars: settings.focusPreviewMaxChars)
    }

    public func collapsedFocusLabel(maxChars: Int) -> String? {
        guard let focused = focusedBig3Item else { return nil }
        return Self.formatFocusPreview(
            focused.text,
            maxChars: maxChars,
            appendEllipsis: settings.focusPreviewEllipsis
        )
    }

    /// Highest-priority currently due reminder (most recently triggered, Big 3 prioritized on ties).
    public var primaryActiveReminder: ActiveReminder? {
        activeDueReminders.first
    }

    /// Formatted short label for the collapsed top bar when a reminder is actively due.
    public var collapsedReminderLabel: String? {
        collapsedReminderLabel(maxChars: settings.focusPreviewMaxChars)
    }

    public func collapsedReminderLabel(maxChars: Int) -> String? {
        guard let active = primaryActiveReminder else { return nil }
        return Self.formatFocusPreview(
            active.text,
            maxChars: maxChars,
            appendEllipsis: settings.focusPreviewEllipsis
        )
    }

    public func isReminderDue(big3ID: UUID) -> Bool {
        activeDueReminders.contains { $0.isBig3 && $0.itemID == big3ID }
    }

    public func isReminderDue(inboxID: UUID) -> Bool {
        activeDueReminders.contains { !$0.isBig3 && $0.itemID == inboxID }
    }

    public func isReminderDismissed(big3 item: Big3Item) -> Bool {
        guard let time = item.reminderTime else { return false }
        return isDismissed(itemID: item.id, text: item.text, time: time)
    }

    public func isReminderDismissed(inbox item: InboxItem) -> Bool {
        guard item.kind == .todo, let time = item.reminderTime else { return false }
        return isDismissed(itemID: item.id, text: item.text, time: time)
    }

    public func currentNow() -> Date {
        nowProvider()
    }

    nonisolated public static func formatFocusPreview(_ text: String, maxChars: Int, appendEllipsis: Bool) -> String {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let limit = AppSettings.clampedFocusPreviewMaxChars(maxChars)
        guard cleaned.count > limit else { return cleaned }
        let prefix = String(cleaned.prefix(limit))
        return appendEllipsis ? "\(prefix)…" : prefix
    }

    /// What the previous day left unfinished, offered while today's Big 3 is empty.
    public var previousDayBig3Candidates: [Big3Item] {
        guard let latest = document.archives.first(where: { $0.dateKey < document.activeDateKey && !$0.big3.isEmpty }) else {
            return []
        }
        return latest.big3.filter { !$0.isDone }
    }

    public var completedInboxTodoCount: Int {
        document.inbox.filter { $0.kind == .todo && $0.isDone }.count
    }

    /// Inbox items for a filter. With `hidingCompleted`, finished todos are left out
    /// (except IDs in `keeping`, e.g. a todo that was just checked and is still animating out).
    public func filteredInbox(
        _ filter: InboxFilter,
        hidingCompleted: Bool,
        keeping keptIDs: Set<UUID> = []
    ) -> [InboxItem] {
        let items = filteredInbox(filter)
        guard hidingCompleted else { return items }
        return items.filter { !($0.kind == .todo && $0.isDone) || keptIDs.contains($0.id) }
    }

    public func filteredInbox(_ filter: InboxFilter) -> [InboxItem] {
        switch filter {
        case .all:
            return document.inbox
        case .todo:
            return document.inbox.filter { $0.kind == .todo }
        case .note:
            return document.inbox.filter { $0.kind == .note }
        }
    }

    // MARK: - Persistence & Toast

    public func showMessage(_ text: String) {
        showMessage(text, undoable: false)
    }

    func showUndoableMessage(_ text: String) {
        showMessage(text, undoable: true)
    }

    public func clearTransientMessage() {
        messageTask?.cancel()
        messageTask = nil
        transientMessage = nil
        transientMessageIsUndoable = false
    }

    private func showMessage(_ text: String, undoable: Bool) {
        transientMessage = text
        transientMessageIsUndoable = undoable
        messageTask?.cancel()
        let seconds: Double = undoable ? 4.5 : 2.1
        messageTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.transientMessage = nil
            self?.transientMessageIsUndoable = false
        }
    }

    private func persistSettings() {
        do {
            try FileManager.default.createDirectory(at: settingsDirectoryURL, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(settings)
            try data.write(to: settingsFileURL, options: .atomic)
        } catch {
            // Non-fatal
        }
    }

    private static func loadSettings(from url: URL) -> AppSettings? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(AppSettings.self, from: data)
    }
}
