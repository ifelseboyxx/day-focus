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
            let oldRoutineFile = currentURL.appendingPathComponent("Routines/routines.md")
            let newRoutineFolder = destURL.appendingPathComponent("Routines", isDirectory: true)
            let newRoutineFile = newRoutineFolder.appendingPathComponent("routines.md")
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
        let fileURL = activeMarkdownFileURL

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            if force {
                refreshArchivesFromFolder()
            }
            if force || lastSyncedMarkdown != nil {
                document.big3Items = []
                document.inbox = []
                document.frontmatterBlock = nil
                document.titleLine = nil
                document.extraTrailingContent = nil
                lastSyncedMarkdown = nil
                if !force {
                    refreshArchivesFromFolder()
                }
                evaluateReminders(emitTrigger: false)
                syncStatus = .ready(fileURL.lastPathComponent)
                onBig3DidChange?()
            }
            return
        }

        do {
            let content = try String(contentsOf: fileURL, encoding: .utf8)
            if !force && content == lastSyncedMarkdown {
                return
            }

            refreshArchivesFromFolder()
            let parsed = MarkdownDocumentCodec.parse(
                content,
                fallbackDateKey: document.activeDateKey,
                referenceDate: nowProvider(),
                timeZone: activeTimeZone
            )
            document.big3Items = parsed.big3Items
            reapplyPersistedBig3Focus()
            document.inbox = parsed.inbox
            document.frontmatterBlock = parsed.frontmatterBlock
            document.titleLine = parsed.titleLine
            document.extraTrailingContent = parsed.extraTrailingContent
            lastSyncedMarkdown = content

            syncStatus = force ? .ready(fileURL.lastPathComponent) : .reloadedFromDisk(nowProvider())
            evaluateReminders(emitTrigger: !force)
            onBig3DidChange?()
        } catch {
            syncStatus = .failed(error.localizedDescription)
        }
    }

    func reconfigureStorageAndReload() {
        externalReloadTask?.cancel()
        externalReloadTask = nil
        undoStack.removeAll()
        archiveCache.removeAll()
        ensureStorageDirectoryExists()
        lastSyncedMarkdown = nil
        detectedObsidianVault = ObsidianVaultDetector.detectVault(containing: settings.storagePath)

        let todayKey = DateKeyFormatter.dateKey(for: nowProvider(), calendar: activeCalendar)
        let dateChanged = document.activeDateKey != todayKey
        document.activeDateKey = todayKey
        if dateChanged {
            resetReminderSessionStateForNewDay()
        }
        document.big3Items = []
        document.inbox = []
        document.frontmatterBlock = nil
        document.titleLine = nil
        document.extraTrailingContent = nil

        loadActiveFileFromDiskIfPresent()
        applyRoutinesForActiveDayIfNeeded()
        refreshArchivesFromFolder()
        refreshMorningCarryoverIfNeeded()
        evaluateReminders(emitTrigger: false)

        syncStatus = .ready(activeMarkdownFileURL.lastPathComponent)
        onBig3DidChange?()
        startDirectoryWatcher()
    }

    func loadActiveFileFromDiskIfPresent() {
        let fileURL = activeMarkdownFileURL
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let content = try? String(contentsOf: fileURL, encoding: .utf8) else {
            return
        }

        let parsed = MarkdownDocumentCodec.parse(
            content,
            fallbackDateKey: document.activeDateKey,
            referenceDate: nowProvider(),
            timeZone: activeTimeZone
        )
        document.big3Items = parsed.big3Items
        reapplyPersistedBig3Focus()
        document.inbox = parsed.inbox
        document.frontmatterBlock = parsed.frontmatterBlock
        document.titleLine = parsed.titleLine
        document.extraTrailingContent = parsed.extraTrailingContent
        lastSyncedMarkdown = content
    }

    private func reapplyPersistedBig3Focus() {
        guard settings.focusedBig3DateKey == document.activeDateKey,
              let targetText = settings.focusedBig3Text, !targetText.isEmpty else {
            return
        }
        var matched = false
        for i in document.big3Items.indices {
            if !matched && !document.big3Items[i].isDone && document.big3Items[i].text == targetText {
                document.big3Items[i].isFocused = true
                matched = true
            } else {
                document.big3Items[i].isFocused = false
            }
        }
    }

    private func startDirectoryWatcher() {
        let dir = activeStorageDirectoryURL
        watcher.watch(directoryURL: dir) { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.externalReloadTask?.cancel()
                self.externalReloadTask = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(160))
                    guard !Task.isCancelled else { return }
                    self?.reloadFromDisk(force: false)
                }
            }
        }
    }

    private func ensureStorageDirectoryExists() {
        try? FileManager.default.createDirectory(at: activeStorageDirectoryURL, withIntermediateDirectories: true)
    }

    func writeActiveMarkdown() {
        ensureStorageDirectoryExists()
        let day = ParsedMarkdownDay(
            dateKey: document.activeDateKey,
            big3Items: document.big3Items,
            inbox: document.inbox,
            frontmatterBlock: document.frontmatterBlock,
            titleLine: document.titleLine,
            extraTrailingContent: document.extraTrailingContent
        )
        let markdown = MarkdownDocumentCodec.render(day, timeZone: activeTimeZone)
        let fileURL = activeMarkdownFileURL

        do {
            guard let data = markdown.data(using: .utf8) else { return }
            try data.write(to: fileURL, options: .atomic)
            lastSyncedMarkdown = markdown
            syncStatus = .ready(fileURL.lastPathComponent)
        } catch {
            syncStatus = .failed(error.localizedDescription)
        }
    }
}
