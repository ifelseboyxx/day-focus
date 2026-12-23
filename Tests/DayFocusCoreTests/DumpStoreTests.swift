import Foundation
import Testing
@testable import DayFocusCore

@Suite("DumpStore (Pure Markdown Single Source)")
@MainActor
struct DumpStoreTests {
    private func makeTempPair() throws -> (settingsDir: URL, notesDir: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("day-focus-tests-\(UUID().uuidString)", isDirectory: true)
        let settingsDir = root.appendingPathComponent("settings", isDirectory: true)
        let notesDir = root.appendingPathComponent("notes", isDirectory: true)
        try FileManager.default.createDirectory(at: settingsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)
        return (settingsDir, notesDir)
    }

    @Test("Big 3 is dynamic (1...3), supports drag reorder and pinning both Todo & Note")
    func big3DynamicReorderAndPinning() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let settings = AppSettings(storagePath: notesDir.path)
        let store = DumpStore(settingsDirectoryURL: settingsDir, initialSettings: settings)

        #expect(store.addBig3(text: "第一件大事"))
        #expect(store.activeBig3Count == 1)

        // Default capture is Todo; forceTodo: false creates Note
        let todoItem = try #require(store.capture("第二件待办"))
        #expect(todoItem.kind == .todo)
        let noteItem = try #require(store.capture("一条重要闪念", forceTodo: false))
        #expect(noteItem.kind == .note)
        let fourthItem = try #require(store.capture("第四项不能挤进去"))

        #expect(store.pinInboxItemToBig3(todoItem.id) == .pinned(index: 1))
        #expect(store.pinInboxItemToBig3(noteItem.id) == .pinned(index: 2))
        #expect(store.activeBig3Count == 3)
        #expect(store.pinInboxItemToBig3(fourthItem.id) == .full)

        // Drag-reorder item 2 to position 0
        let lastID = store.document.big3Items[2].id
        let firstID = store.document.big3Items[0].id
        store.moveBig3(fromID: lastID, toID: firstID)
        #expect(store.document.big3Items[0].text == "一条重要闪念")

        // Unpinning returns the pinned Note back to Inbox as a Note
        store.unpinBig3ToInbox(id: lastID)
        #expect(store.activeBig3Count == 2)
        #expect(store.document.inbox.first?.text == "一条重要闪念")
        #expect(store.document.inbox.first?.kind == .note)
    }

    @Test("Writes ONLY a single Markdown file and supports two-way reload from external edits")
    func singleMarkdownSourceAndTwoWaySync() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let fixedDate = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12, minute: 0))!

        let settings = AppSettings(storagePath: notesDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            calendar: cal,
            nowProvider: { fixedDate }
        )

        store.addBig3(text: "发布 DayFocus")
        store.capture("极简不是简陋", forceTodo: false)
        store.capture("推送到 GitHub")

        #expect(!FileManager.default.fileExists(atPath: settingsDir.appendingPathComponent("store.json").path))
        let mdURL = notesDir.appendingPathComponent("2026-12-14.md")
        #expect(FileManager.default.fileExists(atPath: mdURL.path))

        let editedExternally = """
        ---
        date: 2026-12-14
        type: day-focus
        ---

        # DayFocus · 2026-12-14

        ## Big 3
        - [x] 发布 DayFocus

        ## Tasks
        - [ ] 推送到 GitHub `12:00`
        - [ ] 外部编辑器新增任务 `12:30`

        ## Notes
        - `12:00` 极简不是简陋
        """
        try editedExternally.write(to: mdURL, atomically: true, encoding: .utf8)

        store.reloadFromDisk(force: false)
        #expect(store.document.big3Items[0].isDone == true)
        #expect(store.document.inbox.contains(where: { $0.text == "外部编辑器新增任务" && $0.kind == .todo }))
    }

    @Test("Completed todos can be hidden from the Inbox without being deleted")
    func hidingCompletedInboxTodos() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let store = DumpStore(settingsDirectoryURL: settingsDir, initialSettings: AppSettings(storagePath: notesDir.path))
        let done = try #require(store.capture("已完成的待办"))
        store.capture("还没做的待办")
        store.capture("一条闪念", forceTodo: false)
        store.toggleInboxTodo(done.id)

        #expect(store.completedInboxTodoCount == 1)
        #expect(store.filteredInbox(.all, hidingCompleted: false).count == 3)
        #expect(store.filteredInbox(.all, hidingCompleted: true).map(\.text) == ["还没做的待办", "一条闪念"])
        #expect(store.filteredInbox(.todo, hidingCompleted: true).map(\.text) == ["还没做的待办"])
        #expect(store.filteredInbox(.todo, hidingCompleted: true, keeping: [done.id]).count == 2)
        // Hiding never removes anything from the document
        #expect(store.document.inbox.count == 3)
    }

    @Test("Midnight rollover supports filling empty Big 3 directly from yesterday")
    func midnightRolloverAndFillFromYesterday() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let day1 = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 15, minute: 0))!
        let day2 = cal.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 8, minute: 30))!

        var currentNow = day1
        let settings = AppSettings(storagePath: notesDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            calendar: cal,
            nowProvider: { currentNow }
        )

        store.addBig3(text: "已完成的大事")
        _ = store.toggleBig3(at: 0)
        store.addBig3(text: "未完成的大事")
        store.capture("昨天的闪念", forceTodo: false)
        store.capture("昨天未完成的待办")

        // Advance to next day
        currentNow = day2
        #expect(store.checkMidnightRollover() == true)
        #expect(store.document.activeDateKey == "2026-12-15")
        #expect(store.activeBig3Count == 0)
        #expect(store.previousDayBig3Candidates.map(\.text) == ["未完成的大事"])

        // Fill empty Big 3 directly from yesterday
        let filled = store.fillBig3FromPreviousDay()
        #expect(filled == 1)
        #expect(store.document.big3Items.map(\.text) == ["未完成的大事"])
        #expect(FileManager.default.fileExists(atPath: notesDir.appendingPathComponent("2026-12-15.md").path))
    }

    @Test("Yesterday's Big 3 is offered while something is left, and no longer once all of it is done")
    func finishedBig3IsNotOfferedAgain() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let day1 = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12))!
        var now = day1
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: AppSettings(storagePath: notesDir.path),
            calendar: cal,
            nowProvider: { now }
        )

        store.addBig3(text: "写周报")
        now = day1.addingTimeInterval(24 * 60 * 60)
        #expect(store.checkMidnightRollover())
        #expect(store.previousDayBig3Candidates.map(\.text) == ["写周报"])

        store.addBig3(text: "发版")
        _ = store.toggleBig3(at: 0)
        now = day1.addingTimeInterval(48 * 60 * 60)
        #expect(store.checkMidnightRollover())
        #expect(store.previousDayBig3Candidates.isEmpty)
        #expect(store.fillBig3FromPreviousDay() == 0)
        #expect(store.document.big3Items.isEmpty)
    }

    @Test("Switching folder migrates existing daily Markdown notes without overwriting collisions")
    func folderMigrationSafety() throws {
        let (settingsDir, oldDir) = try makeTempPair()
        let newDir = oldDir.deletingLastPathComponent().appendingPathComponent("new-notes", isDirectory: true)
        try FileManager.default.createDirectory(at: newDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = cal.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12, minute: 0))!

        // Pre-existing note in target folder to verify collision preservation
        let collidingFile = newDir.appendingPathComponent("2026-12-13.md")
        try "# Keep Me".write(to: collidingFile, atomically: true, encoding: .utf8)

        // Old folder has both 2026-12-13.md (collision) and 2026-12-14.md (active)
        try "# Old Dec 13".write(to: oldDir.appendingPathComponent("2026-12-13.md"), atomically: true, encoding: .utf8)

        let settings = AppSettings(storagePath: oldDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            calendar: cal,
            nowProvider: { day }
        )
        store.addBig3(text: "带我去新目录")

        #expect(store.markdownFilesInCurrentFolder().count == 2)
        let report = store.switchDailyFolder(to: newDir.path, migrateFiles: true)
        #expect(report == FolderMigrationReport(movedCount: 1, skippedCount: 1))

        // Active Dec 14 note moved and reloaded in new directory
        #expect(FileManager.default.fileExists(atPath: newDir.appendingPathComponent("2026-12-14.md").path))
        #expect(!FileManager.default.fileExists(atPath: oldDir.appendingPathComponent("2026-12-14.md").path))
        #expect(store.document.big3Items.first?.text == "带我去新目录")

        // Colliding Dec 13 file in destination was preserved intact
        #expect(try String(contentsOf: collidingFile, encoding: .utf8) == "# Keep Me")
    }

    @Test("Switching timezone recalculates today's dateKey and timestamps accurately (US vs China)")
    func timeZoneSwitching() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        // 2026-12-14 20:00 UTC == 2026-12-14 15:00 in America/New_York == 2026-12-15 04:00 in Asia/Shanghai
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let instant = utc.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 20, minute: 0))!

        let settings = AppSettings(
            timeZoneIdentifier: "America/New_York",
            storagePath: notesDir.path
        )
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            nowProvider: { instant }
        )
        #expect(store.document.activeDateKey == "2026-12-14")
        store.addBig3(text: "美东时间记录的任务")

        // Switch timezone to China Standard Time (Asia/Shanghai)
        store.settings.timeZoneIdentifier = "Asia/Shanghai"
        #expect(store.document.activeDateKey == "2026-12-15")
        #expect(store.document.archives.map(\.dateKey) == ["2026-12-14"])

        // Capturing in Asia/Shanghai writes 04:00 timestamp into 2026-12-15.md
        store.capture("北京时间新任务")
        let shanghaiFile = try String(contentsOf: notesDir.appendingPathComponent("2026-12-15.md"), encoding: .utf8)
        #expect(shanghaiFile.contains("`04:00`"))
    }

    @Test("Cherry-picks individual items from a past day archive into today without mutating past day")
    func cherryPickArchiveItemsToToday() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let pastMD = """
        ---
        date: 2026-12-14
        type: day-focus
        ---

        # DayFocus · 2026-12-14

        ## Big 3
        - [x] 昨天的核心目标

        ## Tasks
        - [ ] 昨天没做完的小任务 `14:20`

        ## Notes
        - `16:10` 昨天的一条好想法
        """
        let pastURL = notesDir.appendingPathComponent("2026-12-14.md")
        try pastMD.write(to: pastURL, atomically: true, encoding: .utf8)

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 9, minute: 0))!

        let settings = AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            nowProvider: { today }
        )

        let archive = try #require(store.document.archives.first(where: { $0.dateKey == "2026-12-14" }))
        let pastBig3 = try #require(archive.big3.first)
        let pastTask = try #require(archive.inbox.first(where: { $0.kind == .todo }))
        let pastNote = try #require(archive.inbox.first(where: { $0.kind == .note }))

        #expect(store.syncArchivedBig3ToToday(pastBig3, preferBig3: true))
        #expect(store.syncArchivedInboxItemToToday(pastTask, toBig3: false))
        #expect(store.syncArchivedInboxItemToToday(pastNote, toBig3: false))

        #expect(store.document.big3Items.map(\.text) == ["昨天的核心目标"])
        #expect(store.document.big3Items.first?.isDone == false)
        #expect(store.document.inbox.contains(where: { $0.text == "昨天没做完的小任务" && $0.kind == .todo }))
        #expect(store.document.inbox.contains(where: { $0.text == "昨天的一条好想法" && $0.kind == .note }))

        // Original past day file remains untouched
        #expect(try String(contentsOf: pastURL, encoding: .utf8) == pastMD)
    }

    @Test("Big 3 Violet Focus is exclusive, persists cleanly, and clears on completion")
    func big3FocusExclusiveState() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 0))!

        let settings = AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path)
        let store = DumpStore(settingsDirectoryURL: settingsDir, initialSettings: settings, nowProvider: { today })
        store.addBig3(text: "打磨拟物图标")
        store.addBig3(text: "写发布文档")

        let firstID = store.document.big3Items[0].id
        let secondID = store.document.big3Items[1].id

        // Focusing first lights it up
        #expect(store.toggleBig3Focus(id: firstID) == true)
        #expect(store.document.big3Items[0].isFocused == true)
        #expect(store.document.big3Items[1].isFocused == false)

        // Focusing second automatically moves focus exclusively to second
        #expect(store.toggleBig3Focus(id: secondID) == true)
        #expect(store.document.big3Items[0].isFocused == false)
        #expect(store.document.big3Items[1].isFocused == true)

        // Reloading from disk preserves focus cleanly without polluting Markdown
        store.reloadFromDisk(force: true)
        #expect(store.document.big3Items[1].isFocused == true)

        // Completing focused item turns off violet focus and marks item completed
        let currentSecondID = store.document.big3Items[1].id
        #expect(store.toggleBig3(id: currentSecondID) == true)
        #expect(store.document.big3Items[1].isDone == true)
        #expect(store.document.big3Items[1].isFocused == false)
    }

    @Test("Formats collapsed focus preview with configurable max chars and ellipsis")
    func focusPreviewFormatting() {
        #expect(DumpStore.formatFocusPreview("成就系统设计", maxChars: 6, appendEllipsis: true) == "成就系统设计")
        #expect(DumpStore.formatFocusPreview("成就系统设计方案评审", maxChars: 6, appendEllipsis: true) == "成就系统设计…")
        #expect(DumpStore.formatFocusPreview("成就系统设计方案评审", maxChars: 4, appendEllipsis: false) == "成就系统")
        #expect(DumpStore.formatFocusPreview("Launch keynote", maxChars: 6, appendEllipsis: true) == "Launch…")
    }

    @Test("Inbox todos and notes support editing text and drag-reordering persisted to Markdown")
    func inboxEditAndReorder() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 0))!

        let settings = AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path)
        let store = DumpStore(settingsDirectoryURL: settingsDir, initialSettings: settings, nowProvider: { today })

        let t1 = try #require(store.capture("任务一"))
        let t2 = try #require(store.capture("任务二"))
        let n1 = try #require(store.capture("闪念一", forceTodo: false))

        // Appended in chronological order (newest at the bottom)
        #expect(store.document.inbox.map(\.text) == ["任务一", "任务二", "闪念一"])

        // Locked kind strictly enforces Todo in Tasks tab and Note in Notes tab (even with todo prefixes)
        let lockedNote = try #require(store.capture("- 看起来像待办但必须在闪念里", forceTodo: true, lockedKind: .note))
        #expect(lockedNote.kind == .note)
        #expect(lockedNote.text == "- 看起来像待办但必须在闪念里")
        let lockedTodo = try #require(store.capture("纯文本但在待办分类下", forceTodo: false, lockedKind: .todo))
        #expect(lockedTodo.kind == .todo)
        #expect(store.document.inbox.last?.id == lockedTodo.id)

        // Edit text inline
        store.updateInboxText(t1.id, text: "任务一（已修改）")
        store.updateInboxText(n1.id, text: "闪念一（补充细节）")

        // Move t2 before t1 (chronologically [t1, t2, ...])
        store.moveInboxItem(fromID: t2.id, toID: t1.id)

        let todoTexts = store.document.inbox.filter { $0.kind == .todo }.map(\.text)
        #expect(todoTexts == ["任务二", "任务一（已修改）", "纯文本但在待办分类下"])

        // Verify persisted order in Markdown
        let md = try String(contentsOf: notesDir.appendingPathComponent("2026-12-15.md"), encoding: .utf8)
        let r2 = try #require(md.range(of: "任务二"))
        let r1 = try #require(md.range(of: "任务一（已修改）"))
        #expect(r2.lowerBound < r1.lowerBound)
        #expect(md.contains("闪念一（补充细节）"))
    }
}
