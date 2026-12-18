import Foundation
import Testing
@testable import DayFocusCore

@Suite("Undo Stack & Core Fixes")
@MainActor
struct UndoAndEdgeFixTests {
    private func makeTempPair() throws -> (settingsDir: URL, notesDir: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("day-focus-undo-tests-\(UUID().uuidString)", isDirectory: true)
        let settingsDir = root.appendingPathComponent("settings", isDirectory: true)
        let notesDir = root.appendingPathComponent("notes", isDirectory: true)
        try FileManager.default.createDirectory(at: settingsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)
        return (settingsDir, notesDir)
    }

    @Test("Undo restores deleted Big 3 (including focus), Inbox items, and Routine templates")
    func undoRestoresDeletionsAcrossSurfaces() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: AppSettings(storagePath: notesDir.path)
        )
        store.addBig3(text: "打磨主目标")
        store.addBig3(text: "补充归档测试")
        let focusedID = try #require(store.document.big3Items.first?.id)
        _ = store.toggleBig3Focus(id: focusedID)

        _ = store.capture("买咖啡豆", forceTodo: true)
        let inboxID = try #require(store.document.inbox.first?.id)

        _ = try #require(store.addRoutine(text: "每日复盘 @18:00"))
        let routineID = try #require(store.routines.first?.id)

        store.removeRoutine(id: routineID)
        store.deleteInboxItem(inboxID)
        store.removeBig3(id: focusedID)

        #expect(store.canUndo)
        #expect(store.document.big3Items.count == 1)
        #expect(store.document.inbox.isEmpty)
        #expect(store.routines.isEmpty)

        // LIFO: first undo restores focused Big 3 at index 0 with focus intact
        #expect(store.undoLastAction())
        #expect(store.document.big3Items.first?.text == "打磨主目标")
        #expect(store.document.big3Items.first?.isFocused == true)

        // Second undo restores Inbox item
        #expect(store.undoLastAction())
        #expect(store.document.inbox.map(\.text) == ["买咖啡豆"])

        // Third undo restores Routine
        #expect(store.undoLastAction())
        #expect(store.routines.map(\.text) == ["每日复盘"])
        #expect(!store.canUndo)
    }

    @Test("Undo falls back to Inbox when Big 3 already refilled to 3 items and caps stack at 20")
    func undoBig3OverflowAndStackCap() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: AppSettings(storagePath: notesDir.path)
        )
        store.addBig3(text: "One")
        let firstID = try #require(store.document.big3Items.first?.id)
        store.removeBig3(id: firstID)

        store.addBig3(text: "A")
        store.addBig3(text: "B")
        store.addBig3(text: "C")
        #expect(store.undoLastAction())
        #expect(store.document.big3Items.count == 3)
        #expect(store.document.inbox.first?.text == "One")

        for idx in 1...25 {
            _ = store.capture("Item \(idx)", forceTodo: true)
            if let last = store.document.inbox.last {
                store.deleteInboxItem(last.id)
            }
        }
        var undoCount = 0
        while store.undoLastAction() { undoCount += 1 }
        #expect(undoCount == 20)
    }

    @Test("Editing Big 3 text fires onBig3DidChange and preserves dismissed reminder state")
    func editingBig3NotifiesAndPreservesDismissal() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 11, minute: 0))!

        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path),
            nowProvider: { now }
        )
        store.addBig3(text: "旧标题 @09:30")
        let itemID = try #require(store.document.big3Items.first?.id)
        _ = store.toggleBig3Focus(id: itemID)
        store.dismissReminder(big3ID: itemID)
        #expect(store.isReminderDue(big3ID: itemID) == false)

        var notifications = 0
        store.onBig3DidChange = { notifications += 1 }
        store.updateBig3(id: itemID, text: "新专注标题")

        #expect(notifications >= 1)
        #expect(store.document.big3Items.first?.text == "新专注标题")
        #expect(store.collapsedFocusLabel == "新专注标题")
        #expect(store.isReminderDue(big3ID: itemID) == false)

        // Reloading from disk keeps the dismissed state migrated to the new text
        store.reloadFromDisk(force: true)
        #expect(store.document.big3Items.first?.isFocused == true)
        let reloadedID = try #require(store.document.big3Items.first?.id)
        #expect(store.isReminderDue(big3ID: reloadedID) == false)
    }

    @Test("Disabled midnight reset carries active items into new day file cleanly without wiping")
    func disabledMidnightResetContinuesOpenItems() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        var currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 23, minute: 50))!

        let settings = AppSettings(
            timeZoneIdentifier: "UTC",
            midnightResetEnabled: false,
            storagePath: notesDir.path
        )
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            nowProvider: { currentNow }
        )

        store.addBig3(text: "持续推进项")
        _ = store.capture("延续待办", forceTodo: true)
        _ = store.capture("已完成旧项", forceTodo: true)
        let doneID = try #require(store.document.inbox.last?.id)
        store.toggleInboxTodo(doneID)

        currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 0, minute: 5))!
        #expect(store.checkMidnightRollover() == true)
        #expect(store.document.activeDateKey == "2026-12-16")
        #expect(store.document.big3Items.map(\.text) == ["持续推进项"])
        #expect(store.document.inbox.map(\.text) == ["延续待办", "已完成旧项"])
        #expect(store.document.pendingCarryover == nil)
    }

    @Test("Dismissing Morning Whisper is undoable and fillBig3FromPreviousDay keeps pending tasks")
    func carryoverUndoAndFillBig3PreservesCarryover() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let pastMD = """
        # DayFocus · 2026-12-14

        ## Big 3
        - [ ] 昨日重点

        ## Tasks
        - [ ] 昨日残留待办
        """
        try pastMD.write(to: notesDir.appendingPathComponent("2026-12-14.md"), atomically: true, encoding: .utf8)

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 9, minute: 0))!

        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path),
            nowProvider: { today }
        )

        #expect(store.fillBig3FromPreviousDay() == 1)
        #expect(store.document.big3Items.map(\.text) == ["昨日重点"])
        #expect(store.document.pendingCarryover?.unfinishedTodos.map(\.text) == ["昨日残留待办"])

        store.dismissMorningCarryover()
        #expect(store.document.pendingCarryover == nil)
        #expect(store.undoLastAction())
        #expect(store.document.pendingCarryover?.unfinishedTodos.map(\.text) == ["昨日残留待办"])
    }

    @Test("moveBig3 and moveInboxItem shift items deterministically within filter")
    func moveHelpersReorderCorrectly() throws {
        let (settingsDir, notesDir) = try makeTempPair()
        defer { try? FileManager.default.removeItem(at: settingsDir.deletingLastPathComponent()) }

        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: AppSettings(storagePath: notesDir.path)
        )
        store.addBig3(text: "First")
        store.addBig3(text: "Second")
        let firstBig3 = store.document.big3Items[0].id
        store.moveBig3(id: firstBig3, by: 1)
        #expect(store.document.big3Items.map(\.text) == ["Second", "First"])

        _ = store.capture("Task A", forceTodo: true)
        _ = store.capture("Note 1", forceTodo: false)
        _ = store.capture("Task B", forceTodo: true)
        let taskAID = store.document.inbox[0].id
        store.moveInboxItem(id: taskAID, by: 1, within: .todo)
        #expect(store.document.inbox.filter { $0.kind == .todo }.map(\.text) == ["Task B", "Task A"])
        #expect(store.document.inbox[1].text == "Note 1")
    }

    @Test("Reminder parser ignores URL @ tokens, late-night overflow, and bare todo @ prefix")
    func reminderParserEdgeCases() {
        #expect(ReminderTime.activeMention(in: "Check https://example.com/@12") == nil)
        #expect(ReminderTime.activeMention(in: "Check mastodon user@12") == nil)
        #expect(ReminderTime.activeMention(in: "Call client @10") != nil)

        #expect(CaptureParser.detectReminderPreview("- @10:00", isTodo: true) == nil)
        #expect(CaptureParser.detectReminderPreview("[] @09:30", isTodo: true) == nil)
        #expect(CaptureParser.detectReminderPreview("- 买牛奶 @09:30", isTodo: true) == ReminderTime(hour: 9, minute: 30))

        var utc = Calendar(identifier: .gregorian)
        let tz = TimeZone(secondsFromGMT: 0)!
        utc.timeZone = tz
        let lateNight = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 23, minute: 55))!
        let suggestions = ReminderTime.suggestions(forQuery: "", now: lateNight, timeZone: tz)
        #expect(suggestions.allSatisfy { $0.subtitle == nil || !$0.subtitle!.hasPrefix("+") })
    }

    @Test("L10n extras expose localized strings for all UI languages")
    func l10nExtrasCoverage() {
        for lang in [ResolvedLanguage.zhHans, .zhHant, .en] {
            let t = L10n(resolved: lang)
            #expect(t.todayBadge == (lang == .en ? "Today" : "今日"))
            #expect(!t.todayShort.isEmpty)
            #expect(!t.tomorrowShort.isEmpty)
            #expect(!t.dayAfterTomorrowShort.isEmpty)
            #expect(!t.undoButton.isEmpty)
            #expect(!t.shortcutsTabTitle.isEmpty)
            #expect(!t.toNoteAction.isEmpty)
            #expect(!t.msgHotKeyUnavailable("⌥␣").isEmpty)
        }
    }
}
