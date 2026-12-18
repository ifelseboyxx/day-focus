import Foundation

@MainActor
extension DumpStore {
    // MARK: - Cherry-Pick Sync from Past Days to Today

    /// Syncs a single item from a past day's Big 3 into today (to Big 3 if preferred & space permits, else today's Inbox).
    @discardableResult
    public func syncArchivedBig3ToToday(_ item: Big3Item, preferBig3: Bool = true) -> Bool {
        checkMidnightRollover()
        if preferBig3 && document.big3Items.count < 3 {
            document.big3Items.append(
                Big3Item(
                    text: item.text,
                    isDone: false,
                    sourceKind: item.sourceKind,
                    createdAt: nowProvider()
                )
            )
            writeActiveMarkdown()
            onBig3DidChange?()
            showMessage(l10n.msgSyncedToTodayBig3)
            return true
        } else {
            document.inbox.append(
                InboxItem(
                    kind: .todo,
                    text: item.text,
                    isDone: false,
                    createdAt: nowProvider()
                )
            )
            writeActiveMarkdown()
            showMessage(l10n.msgSyncedToTodayInbox)
            return true
        }
    }

    /// Syncs a single Task or Note from a past day into today's Inbox (or directly to today's Big 3 if requested).
    @discardableResult
    public func syncArchivedInboxItemToToday(_ item: InboxItem, toBig3: Bool = false) -> Bool {
        checkMidnightRollover()
        if toBig3 {
            guard document.big3Items.count < 3 else {
                showMessage(l10n.msgBig3Full)
                return false
            }
            document.big3Items.append(
                Big3Item(
                    text: item.text,
                    isDone: false,
                    sourceKind: item.kind,
                    createdAt: nowProvider()
                )
            )
            writeActiveMarkdown()
            onBig3DidChange?()
            showMessage(l10n.msgSyncedToTodayBig3)
            return true
        } else {
            document.inbox.append(
                InboxItem(
                    kind: item.kind,
                    text: item.text,
                    isDone: false,
                    createdAt: nowProvider()
                )
            )
            writeActiveMarkdown()
            showMessage(l10n.msgSyncedToTodayInbox)
            return true
        }
    }

    // MARK: - Midnight Rollover & Morning Whisper (Pure Markdown)

    @discardableResult
    public func checkMidnightRollover() -> Bool {
        let todayKey = DateKeyFormatter.dateKey(for: nowProvider(), calendar: activeCalendar)
        guard todayKey != document.activeDateKey else { return false }

        document.activeDateKey = todayKey
        undoStack.removeAll()
        resetReminderSessionStateForNewDay()

        if settings.midnightResetEnabled {
            document.big3Items = []
            document.inbox = []
            document.frontmatterBlock = nil
            document.titleLine = nil
            document.extraTrailingContent = nil
            lastSyncedMarkdown = nil

            loadActiveFileFromDiskIfPresent()
            applyRoutinesForActiveDayIfNeeded()
            refreshArchivesFromFolder()
            refreshMorningCarryoverIfNeeded()
            evaluateReminders(emitTrigger: false)
            syncStatus = .ready(activeMarkdownFileURL.lastPathComponent)
            onBig3DidChange?()
            return true
        } else {
            document.pendingCarryover = nil
            settings.handledCarryoverDateKey = todayKey
            if settings.focusedBig3Text != nil {
                settings.focusedBig3DateKey = todayKey
            }
            if !document.big3Items.isEmpty
                || !document.inbox.isEmpty
                || FileManager.default.fileExists(atPath: activeMarkdownFileURL.path) {
                writeActiveMarkdown()
            } else {
                syncStatus = .ready(activeMarkdownFileURL.lastPathComponent)
            }
            applyRoutinesForActiveDayIfNeeded()
            refreshArchivesFromFolder()
            evaluateReminders(emitTrigger: false)
            onBig3DidChange?()
            return true
        }
    }

    public func acceptMorningCarryover() {
        guard let carryover = document.pendingCarryover else { return }

        func carriedReminder(_ reminder: ReminderTime?) -> ReminderTime? {
            guard let reminder, let dk = reminder.dateKey, dk >= document.activeDateKey else { return nil }
            return reminder.normalized(relativeTo: document.activeDateKey)
        }

        for item in carryover.unfinishedBig3 {
            let keptReminder = carriedReminder(item.reminderTime)
            if document.big3Items.count < 3 {
                document.big3Items.append(
                    Big3Item(
                        text: item.text,
                        isDone: false,
                        sourceKind: item.sourceKind,
                        reminderTime: keptReminder,
                        createdAt: nowProvider()
                    )
                )
            } else {
                document.inbox.append(
                    InboxItem(
                        kind: .todo,
                        text: item.text,
                        isDone: false,
                        reminderTime: keptReminder,
                        createdAt: nowProvider()
                    )
                )
            }
        }

        for todo in carryover.unfinishedTodos {
            document.inbox.append(
                InboxItem(
                    kind: .todo,
                    text: todo.text,
                    isDone: false,
                    reminderTime: carriedReminder(todo.reminderTime),
                    createdAt: todo.createdAt
                )
            )
        }

        document.pendingCarryover = nil
        settings.handledCarryoverDateKey = document.activeDateKey
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        onBig3DidChange?()
        showMessage(l10n.msgCarriedOver(carryover.totalCount))
    }

    public func dismissMorningCarryover() {
        guard let carryover = document.pendingCarryover else { return }
        let previousHandled = settings.handledCarryoverDateKey
        document.pendingCarryover = nil
        settings.handledCarryoverDateKey = document.activeDateKey
        recordUndo(.restoreCarryover(carryover: carryover, previousHandledDateKey: previousHandled))
        showUndoableMessage(l10n.msgWhisperDismissedUndoable)
    }

    public func refreshArchivesAndCarryover() {
        refreshArchivesFromFolder()
        refreshMorningCarryoverIfNeeded()
    }

    func refreshArchivesFromFolder() {
        let folderURL = activeStorageDirectoryURL
        let resourceKeys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey]
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: resourceKeys,
            options: [.skipsHiddenFiles]
        ) else {
            archiveCache.removeAll()
            document.archives = []
            return
        }

        let dateRegex = "^\\d{4}-\\d{2}-\\d{2}$"
        var loaded: [DayArchive] = []
        var validURLs = Set<URL>()

        for url in files where url.pathExtension.lowercased() == "md" {
            let stem = url.deletingPathExtension().lastPathComponent
            guard stem != document.activeDateKey,
                  stem.range(of: dateRegex, options: .regularExpression) != nil else {
                continue
            }
            validURLs.insert(url)

            let values = try? url.resourceValues(forKeys: Set(resourceKeys))
            let modDate = values?.contentModificationDate
            let fileSize = values?.fileSize

            if let cached = archiveCache[url],
               cached.modificationDate == modDate,
               cached.fileSize == fileSize {
                if let archive = cached.archive {
                    loaded.append(archive)
                }
                continue
            }

            guard let content = try? String(contentsOf: url, encoding: .utf8) else {
                archiveCache.removeValue(forKey: url)
                continue
            }

            let parsed = MarkdownDocumentCodec.parse(
                content,
                fallbackDateKey: stem,
                referenceDate: nowProvider(),
                timeZone: activeTimeZone
            )
            let candidate = DayArchive(
                dateKey: stem,
                fileURL: url,
                big3: parsed.big3Items,
                inbox: parsed.inbox
            )
            let resolvedArchive: DayArchive? = candidate.isEmpty ? nil : candidate
            archiveCache[url] = ArchiveCacheEntry(
                modificationDate: modDate,
                fileSize: fileSize,
                archive: resolvedArchive
            )
            if let resolvedArchive {
                loaded.append(resolvedArchive)
            }
        }

        archiveCache = archiveCache.filter { validURLs.contains($0.key) }
        document.archives = loaded.sorted { $0.dateKey > $1.dateKey }
    }

    func refreshMorningCarryoverIfNeeded() {
        guard settings.midnightResetEnabled,
              settings.handledCarryoverDateKey != document.activeDateKey else {
            document.pendingCarryover = nil
            return
        }

        guard let latestArchive = document.archives.first(where: { $0.dateKey < document.activeDateKey }) else {
            document.pendingCarryover = nil
            return
        }

        let unfinishedBig3 = latestArchive.big3.filter { !$0.isDone }
        let unfinishedTodos = latestArchive.inbox.filter { $0.kind == .todo && !$0.isDone }

        if !unfinishedBig3.isEmpty || !unfinishedTodos.isEmpty {
            document.pendingCarryover = MorningCarryover(
                fromDateKey: latestArchive.dateKey,
                unfinishedBig3: unfinishedBig3,
                unfinishedTodos: unfinishedTodos
            )
        } else {
            document.pendingCarryover = nil
        }
    }
}
