import Foundation

@MainActor
extension DumpStore {
    // MARK: - Storage Linking, Folder Migration & Two-Way Reload

    /// Lists existing daily `YYYY-MM-DD.md` files in the current folder so the UI can ask whether to bring them along.
    public func markdownFilesInCurrentFolder() -> [URL] {
        let folderURL = activeStorageDirectoryURL
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        let dateRegex = "^\\d{4}-\\d{2}-\\d{2}$"
        return files.filter { url in
            guard url.pathExtension.lowercased() == "md" else { return false }
            let stem = url.deletingPathExtension().lastPathComponent
            return stem.range(of: dateRegex, options: .regularExpression) != nil
        }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    @discardableResult
    public func switchDailyFolder(to destinationPath: String, migrateFiles: Bool) -> FolderMigrationReport {
        let fm = FileManager.default
        let destURL = URL(fileURLWithPath: destinationPath, isDirectory: true).standardizedFileURL
        let currentURL = activeStorageDirectoryURL.standardizedFileURL

        guard destURL.path != currentURL.path else {
            return FolderMigrationReport(movedCount: 0, skippedCount: 0)
        }

        var moved = 0
        var skipped = 0

        if migrateFiles {
            try? fm.createDirectory(at: destURL, withIntermediateDirectories: true)
            let filesToMigrate = markdownFilesInCurrentFolder()

            for sourceURL in filesToMigrate {
                let targetURL = destURL.appendingPathComponent(sourceURL.lastPathComponent)
                if fm.fileExists(atPath: targetURL.path) {
                    skipped += 1
                    continue
                }
                do {
                    try fm.moveItem(at: sourceURL, to: targetURL)
                    moved += 1
                } catch {
                    if (try? fm.copyItem(at: sourceURL, to: targetURL)) != nil {
                        try? fm.removeItem(at: sourceURL)
                        moved += 1
                    } else {
                        skipped += 1
                    }
                }
            }

            // Also migrate Routines/routines.md if present in the old folder
            let oldRoutineFile = currentURL.appendingPathComponent(Self.routineFilePath)
            let newRoutineFile = destURL.appendingPathComponent(Self.routineFilePath)
            let newRoutineFolder = newRoutineFile.deletingLastPathComponent()
            if fm.fileExists(atPath: oldRoutineFile.path), !fm.fileExists(atPath: newRoutineFile.path) {
                try? fm.createDirectory(at: newRoutineFolder, withIntermediateDirectories: true)
                if (try? fm.moveItem(at: oldRoutineFile, to: newRoutineFile)) == nil,
                   (try? fm.copyItem(at: oldRoutineFile, to: newRoutineFile)) != nil {
                    try? fm.removeItem(at: oldRoutineFile)
                }
            }
        }

        settings.storagePath = destURL.path

        if migrateFiles && moved > 0 {
            showMessage(l10n.msgMigrated(moved, skipped: skipped))
        }

        return FolderMigrationReport(movedCount: moved, skippedCount: skipped)
    }

    public func setDailyFolder(path: String) {
        settings.storagePath = path
    }

    public func reloadFromDisk(force: Bool = false) {
        let folderReturned = isStorageFolderMissing
        guard ensureStorageFolder() else { return }
        if folderReturned || unsavedFiles[fileName(of: .today)] != nil {
            save(.today)
            if folderReturned {
                reloadRoutinesFromDisk()
                startDirectoryWatcher()
            }
            saveEarlierDays()
            refreshArchivesAndCarryover()
            evaluateReminders(emitTrigger: false)
            return
        }
        if !unsavedEarlierDays.isEmpty {
            saveEarlierDays()
            refreshArchivesAndCarryover()
        }

        guard let (exists, hasChanged) = load(.today) else { return }
        if exists {
            guard hasChanged || force else { return }
            refreshArchivesFromFolder()
            evaluateReminders(emitTrigger: !force)
        } else if force || syncedLayout != nil {
            clearDayItems()
            refreshArchivesFromFolder()
            evaluateReminders(emitTrigger: false)
            onBig3DidChange?()
        }
    }

    func reconfigureStorageAndReload(createFolder: Bool) {
        externalReloadTask?.cancel()
        externalReloadTask = nil
        pendingChange = []
        undoStack.removeAll()
        archiveCache.removeAll()
        if createFolder {
            try? FileManager.default.createDirectory(at: activeStorageDirectoryURL, withIntermediateDirectories: true)
        }
        detectedObsidianVault = ObsidianVaultDetector.detectVault(containing: settings.storagePath)

        let todayKey = DateKeyFormatter.dateKey(for: nowProvider(), calendar: activeCalendar)
        let dateChanged = document.activeDateKey != todayKey
        document.activeDateKey = todayKey
        if dateChanged {
            resetReminderSessionStateForNewDay()
        }

        // Whatever the old place has not received follows the user to the new one.
        let folderWasMissing = isStorageFolderMissing
        storageFailures = [:]
        if !dateChanged, folderWasMissing || unsavedFiles[fileName(of: .today)] != nil {
            save(.today)
        } else {
            openActiveDay()
        }
        if !folderWasMissing, unsavedFiles[fileName(of: .routines)] == nil {
            clearRoutines()
        } else if syncedRoutines != nil || !routines.isEmpty {
            save(.routines)
        }
        saveEarlierDays()
        applyRoutinesForActiveDayIfNeeded()
        refreshArchivesFromFolder()
        refreshMorningCarryoverIfNeeded()
        evaluateReminders(emitTrigger: false)

        onBig3DidChange?()
        startDirectoryWatcher()
    }

    /// Shows the active day from its file, together with anything that file has not received yet.
    func openActiveDay() {
        clearDayItems()
        restoreUnsavedDay()
        if unsavedFiles[fileName(of: .today)] != nil {
            save(.today)
        } else if ensureStorageFolder() {
            _ = load(.today)
        }
    }

    func startDirectoryWatcher() {
        watcher.watch(
            directoryURL: activeStorageDirectoryURL,
            todayFileName: activeMarkdownFileURL.lastPathComponent
        ) { [weak self] change in
            Task { @MainActor [weak self] in
                self?.scheduleReload(change)
            }
        }
    }

    func scheduleReload(_ change: StorageChange) {
        pendingChange.formUnion(change)
        externalReloadTask?.cancel()
        externalReloadTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(160))
            guard !Task.isCancelled, let self else { return }
            let change = self.pendingChange
            self.pendingChange = []
            if change.contains(.today) { self.reloadFromDisk(force: false) }
            if change.contains(.routines) { self.reloadRoutinesFromDisk() }
            if change.contains(.pastDays) {
                self.saveEarlierDays()
                self.refreshArchivesAndCarryover()
            }
        }
    }

    // MARK: - Merging

    func parseDay(_ content: String, dateKey: String) -> ParsedMarkdownDay {
        MarkdownDocumentCodec.parse(
            content,
            fallbackDateKey: dateKey,
            referenceDate: nowProvider(),
            timeZone: activeTimeZone
        )
    }

    /// Items that come, go, or change section can change how nearby lines read: a fourth Big 3 moves up, or details
    /// under a task become part of a Note. Plain edits cannot, so they skip the extra read.
    func showUncoveredLines(since previous: DailyMarkdownLayout?) {
        guard let current = syncedLayout, previous?.sectionsByID != current.sectionsByID else { return }
        let reread = parseDay(current.text, dateKey: document.activeDateKey)
        let values = reread.layout.items.map(\.value)
        guard !values.elementsEqual(current.items.map(\.value), by: { $0.isWritten(like: $1) && $0.isDone == $1.isDone }) else { return }
        adopt(reread)
    }

    func adopt(_ incoming: ParsedMarkdownDay) {
        let merged = DailyMarkdownMerge.merge(
            synced: syncedLayout,
            big3Items: document.big3Items,
            inbox: document.inbox,
            incoming: incoming,
            held: Set(heldItems.keys)
        )
        noteHeldRemovals(from: syncedLayout, to: merged.layout)
        syncedLayout = merged.layout
        document.inbox = merged.inbox
        if document.big3Items != merged.big3Items {
            document.big3Items = merged.big3Items
            alignBig3Focus()
            onBig3DidChange?()
        }
    }

    func alignBig3Focus() {
        if let focused = focusedBig3Item {
            settings.focusedBig3Text = focused.text
            return
        }
        guard settings.focusedBig3DateKey == document.activeDateKey,
              let target = settings.focusedBig3Text, !target.isEmpty,
              let index = document.big3Items.firstIndex(where: { !$0.isDone && $0.text == target }) else {
            return
        }
        document.big3Items[index].isFocused = true
    }
}
