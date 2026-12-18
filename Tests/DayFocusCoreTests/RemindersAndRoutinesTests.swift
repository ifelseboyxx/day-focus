import Foundation
import Testing
@testable import DayFocusCore

@Suite("Reminders")
struct ReminderTests {
    @Test("Parses flexible manual reminder time inputs and rejects invalid values")
    func parsesManualInputs() {
        #expect(ReminderTime.parseInput("10:00") == ReminderTime(hour: 10, minute: 0))
        #expect(ReminderTime.parseInput("9:30") == ReminderTime(hour: 9, minute: 30))
        #expect(ReminderTime.parseInput("10：05") == ReminderTime(hour: 10, minute: 5))
        #expect(ReminderTime.parseInput("@14:20") == ReminderTime(hour: 14, minute: 20))
        #expect(ReminderTime.parseInput("1000") == ReminderTime(hour: 10, minute: 0))
        #expect(ReminderTime.parseInput("930") == ReminderTime(hour: 9, minute: 30))
        #expect(ReminderTime.parseInput("10") == ReminderTime(hour: 10, minute: 0))
        #expect(ReminderTime.parseInput("10点") == ReminderTime(hour: 10, minute: 0))
        #expect(ReminderTime.parseInput("10点半") == ReminderTime(hour: 10, minute: 30))
        #expect(ReminderTime.parseInput("10点30分") == ReminderTime(hour: 10, minute: 30))

        #expect(ReminderTime.parseInput("25:00") == nil)
        #expect(ReminderTime.parseInput("10:60") == nil)
        #expect(ReminderTime.parseInput("abc") == nil)
        #expect(ReminderTime.parseInput("") == nil)
    }

    @Test("Extracts inline @HH:mm tokens while ignoring emails and invalid tokens")
    func extractsInlineAtTokens() {
        let a = ReminderTime.extractAtToken(from: "开周会 @10:00")
        #expect(a.text == "开周会")
        #expect(a.reminder == ReminderTime(hour: 10, minute: 0))

        let b = ReminderTime.extractAtToken(from: "开周会@9:30")
        #expect(b.text == "开周会")
        #expect(b.reminder == ReminderTime(hour: 9, minute: 30))

        let c = ReminderTime.extractAtToken(from: "@14:05 产品评审")
        #expect(c.text == "产品评审")
        #expect(c.reminder == ReminderTime(hour: 14, minute: 5))

        let d = ReminderTime.extractAtToken(from: "提交日报 @18")
        #expect(d.text == "提交日报")
        #expect(d.reminder == ReminderTime(hour: 18, minute: 0))

        let email = ReminderTime.extractAtToken(from: "发邮件给 alice@12.com")
        #expect(email.text == "发邮件给 alice@12.com")
        #expect(email.reminder == nil)

        let invalidMin = ReminderTime.extractAtToken(from: "检查 @10:99")
        #expect(invalidMin.reminder == nil)

        let invalidNum = ReminderTime.extractAtToken(from: "编号 @100")
        #expect(invalidNum.reminder == nil)
    }

    @Test("CaptureParser extracts @time for Todos only, leaving Notes literal")
    func captureParserTodoOnly() {
        let todo = CaptureParser.parse("开周会 @10:00", forceTodo: true)
        #expect(todo == ParsedCapture(kind: .todo, text: "开周会", isDone: false, reminderTime: ReminderTime(hour: 10, minute: 0)))

        let prefixedTodo = CaptureParser.parse("[] 约牙医 @15:30", forceTodo: false)
        #expect(prefixedTodo == ParsedCapture(kind: .todo, text: "约牙医", isDone: false, reminderTime: ReminderTime(hour: 15, minute: 30)))

        let note = CaptureParser.parse("记录一下 @10:00 的灵感", forceTodo: false)
        #expect(note == ParsedCapture(kind: .note, text: "记录一下 @10:00 的灵感", isDone: false, reminderTime: nil))
    }

    @Test("MarkdownDocumentCodec round-trips @HH:mm reminders on Big 3 and Tasks")
    func markdownRoundTrip() throws {
        let md = """
        ---
        date: 2026-12-15
        type: day-focus
        ---

        # DayFocus · 2026-12-15

        ## Big 3
        - [ ] 完成发布评审 @10:00
        - [ ] 普通大事

        ## Tasks
        - [ ] 给客户回电话 @14:30 `09:15`
        - [ ] 外部顺序兼容 `09:20` @16:00

        ## Notes
        - `09:25` 闪念里的 @10:00 保持原样
        """

        let tz = TimeZone(secondsFromGMT: 0)!
        let parsed = MarkdownDocumentCodec.parse(md, fallbackDateKey: "2026-12-15", timeZone: tz)

        #expect(parsed.big3Items.count == 2)
        #expect(parsed.big3Items[0].text == "完成发布评审")
        #expect(parsed.big3Items[0].reminderTime == ReminderTime(hour: 10, minute: 0))
        #expect(parsed.big3Items[1].reminderTime == nil)

        let tasks = parsed.inbox.filter { $0.kind == .todo }
        #expect(tasks.count == 2)
        #expect(tasks[0].text == "给客户回电话")
        #expect(tasks[0].reminderTime == ReminderTime(hour: 14, minute: 30))
        #expect(DateKeyFormatter.timeString(for: tasks[0].createdAt, timeZone: tz) == "09:15")
        #expect(tasks[1].text == "外部顺序兼容")
        #expect(tasks[1].reminderTime == ReminderTime(hour: 16, minute: 0))
        #expect(DateKeyFormatter.timeString(for: tasks[1].createdAt, timeZone: tz) == "09:20")

        let notes = parsed.inbox.filter { $0.kind == .note }
        #expect(notes.count == 1)
        #expect(notes[0].text == "闪念里的 @10:00 保持原样")
        #expect(notes[0].reminderTime == nil)

        let rendered = MarkdownDocumentCodec.render(parsed, timeZone: tz)
        #expect(rendered.contains("- [ ] 完成发布评审 @10:00"))
        #expect(rendered.contains("- [ ] 给客户回电话 @14:30 `09:15`"))
        #expect(rendered.contains("- [ ] 外部顺序兼容 @16:00 `09:20`"))
    }

    @Test("DumpStore triggers reminders on time, persists dismissals, and handles priority & pin/unpin")
    @MainActor
    func reminderEngineLifecycle() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("day-focus-reminders-\(UUID().uuidString)", isDirectory: true)
        let settingsDir = root.appendingPathComponent("settings", isDirectory: true)
        let notesDir = root.appendingPathComponent("notes", isDirectory: true)
        try FileManager.default.createDirectory(at: settingsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        var currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 9, minute: 50))!

        let settings = AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            nowProvider: { currentNow }
        )

        var triggeredEvents: [ActiveReminder] = []
        store.onReminderTriggered = { triggeredEvents.append($0) }

        // Add Big 3 and Inbox Todo with inline @HH:mm
        #expect(store.addBig3(text: "早会同步 @10:00"))
        let inboxTodo = try #require(store.capture("发版本邮件 @10:15", forceTodo: true))

        #expect(store.document.big3Items[0].text == "早会同步")
        #expect(store.document.big3Items[0].reminderTime == ReminderTime(hour: 10, minute: 0))
        #expect(inboxTodo.text == "发版本邮件")
        #expect(inboxTodo.reminderTime == ReminderTime(hour: 10, minute: 15))
        #expect(store.primaryActiveReminder == nil)
        #expect(triggeredEvents.isEmpty)

        // Advance clock to 10:00 -> Big 3 reminder fires once
        currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 0))!
        store.evaluateReminders(emitTrigger: true)
        #expect(store.primaryActiveReminder?.text == "早会同步")
        #expect(store.primaryActiveReminder?.reminderTime == ReminderTime(hour: 10, minute: 0))
        #expect(triggeredEvents.count == 1)

        // Subsequent tick does not re-trigger pop-out
        store.evaluateReminders(emitTrigger: true)
        #expect(triggeredEvents.count == 1)

        // Advance clock to 10:15 while 10:00 is still unhandled -> 10:15 takes spotlight
        currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 15))!
        store.evaluateReminders(emitTrigger: true)
        #expect(store.primaryActiveReminder?.text == "发版本邮件")
        #expect(store.activeDueReminders.count == 2)
        #expect(triggeredEvents.count == 2)

        // Dismiss 10:15 -> falls back to 10:00
        store.dismissReminder(inboxID: inboxTodo.id)
        #expect(store.primaryActiveReminder?.text == "早会同步")
        #expect(store.activeDueReminders.count == 1)

        // Reload from disk preserves dismissal of 10:15
        store.reloadFromDisk(force: true)
        #expect(store.primaryActiveReminder?.text == "早会同步")
        #expect(store.activeDueReminders.count == 1)

        // Completing Big 3 clears the red Dynamic Island
        let big3ID = store.document.big3Items[0].id
        #expect(store.toggleBig3(id: big3ID) == true)
        #expect(store.primaryActiveReminder == nil)

        // Rescheduling dismissed inbox item to 10:20 re-arms it
        let reloadedInboxID = try #require(store.document.inbox.first(where: { $0.text == "发版本邮件" })?.id)
        store.setInboxReminder(id: reloadedInboxID, time: ReminderTime(hour: 10, minute: 20))
        #expect(store.primaryActiveReminder == nil)

        currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 20))!
        store.evaluateReminders(emitTrigger: true)
        #expect(store.primaryActiveReminder?.text == "发版本邮件")
        #expect(store.primaryActiveReminder?.reminderTime == ReminderTime(hour: 10, minute: 20))

        // Pinning preserves reminderTime
        #expect(store.pinInboxItemToBig3(reloadedInboxID) == .pinned(index: 1))
        #expect(store.document.big3Items[1].reminderTime == ReminderTime(hour: 10, minute: 20))
        #expect(store.primaryActiveReminder?.isBig3 == true)
    }

    @Test("Detects @ mention queries and builds smart upcoming reminder suggestions")
    func mentionQueryAndSuggestions() throws {
        // Active trailing mentions
        let m1 = try #require(ReminderTime.activeMention(in: "开周会 @"))
        #expect(m1.query == "")
        #expect(m1.isCompleteClockTime == false)

        let m2 = try #require(ReminderTime.activeMention(in: "开周会 @14"))
        #expect(m2.query == "14")
        #expect(m2.isCompleteClockTime == false)

        let m3 = try #require(ReminderTime.activeMention(in: "开周会 @14:30"))
        #expect(m3.query == "14:30")
        #expect(m3.isCompleteClockTime == true)

        // Ignores emails and already-followed-by-space tokens
        #expect(ReminderTime.activeMention(in: "发给 alice@") == nil)
        #expect(ReminderTime.activeMention(in: "开周会 @14:30 ") == nil)
        #expect(ReminderTime.activeMention(in: "普通待办") == nil)

        // Smart suggestions at 11:38
        var utc = Calendar(identifier: .gregorian)
        let tz = TimeZone(secondsFromGMT: 0)!
        utc.timeZone = tz
        let now = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 11, minute: 38))!

        let emptySug = ReminderTime.suggestions(forQuery: "", now: now, timeZone: tz)
        #expect(emptySug.count == 4)
        #expect(emptySug[0].time == ReminderTime(hour: 11, minute: 53))
        #expect(emptySug[0].subtitle == "+15m")
        #expect(emptySug[1].time == ReminderTime(hour: 12, minute: 8))
        #expect(emptySug[1].subtitle == "+30m")
        #expect(emptySug[2].time == ReminderTime(hour: 12, minute: 38))
        #expect(emptySug[2].subtitle == "+60m")
        #expect(emptySug[3].time == ReminderTime(hour: 12, minute: 0))
        #expect(emptySug[3].kind == .nextHour)

        let singleDigitSug = ReminderTime.suggestions(forQuery: "6", now: now, timeZone: tz)
        #expect(singleDigitSug.map(\.time) == [
            ReminderTime(hour: 6, minute: 0)!,
            ReminderTime(hour: 6, minute: 15)!,
            ReminderTime(hour: 6, minute: 30)!,
            ReminderTime(hour: 6, minute: 45)!
        ])

        let hourSug = ReminderTime.suggestions(forQuery: "14", now: now, timeZone: tz)
        #expect(hourSug.map(\.time) == [
            ReminderTime(hour: 14, minute: 0)!,
            ReminderTime(hour: 14, minute: 15)!,
            ReminderTime(hour: 14, minute: 30)!,
            ReminderTime(hour: 14, minute: 45)!
        ])

        let minutePrefixSug = ReminderTime.suggestions(forQuery: "14:2", now: now, timeZone: tz)
        #expect(minutePrefixSug.map(\.time) == [
            ReminderTime(hour: 14, minute: 20)!,
            ReminderTime(hour: 14, minute: 25)!
        ])

        let exactSug = ReminderTime.suggestions(forQuery: "14:35", now: now, timeZone: tz)
        #expect(exactSug.map(\.time) == [ReminderTime(hour: 14, minute: 35)!])
    }

    @Test("RoutineDocumentCodec round-trips routine templates and DumpStore auto-inserts them on a new day")
    @MainActor
    func routineCodecAndDailyAutoInsert() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("day-focus-routines-\(UUID().uuidString)", isDirectory: true)
        let settingsDir = root.appendingPathComponent("settings", isDirectory: true)
        let notesDir = root.appendingPathComponent("notes", isDirectory: true)
        try FileManager.default.createDirectory(at: settingsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let day1 = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 0))!
        let day2 = utc.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 8, minute: 30))!
        var currentNow = day1

        let settings = AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            nowProvider: { currentNow }
        )

        // Add routines — persisted into <storagePath>/Routines/routines.md
        _ = try #require(store.addRoutine(text: "晨间复盘 @09:00"))
        _ = try #require(store.addRoutine(text: "喝水拉伸"))

        let routineFile = notesDir.appendingPathComponent("Routines/routines.md")
        #expect(FileManager.default.fileExists(atPath: routineFile.path))
        let mdContent = try String(contentsOf: routineFile, encoding: .utf8)
        #expect(mdContent.contains("- [ ] 晨间复盘 @09:00"))
        #expect(mdContent.contains("- [ ] 喝水拉伸"))

        // Manual apply inserts both, and calling again deduplicates (0 inserted)
        #expect(store.applyRoutinesToToday() == 2)
        #expect(store.applyRoutinesToToday() == 0)
        #expect(store.document.inbox.filter { $0.kind == .todo }.map(\.text) == ["晨间复盘", "喝水拉伸"])
        #expect(store.document.inbox.first?.reminderTime == ReminderTime(hour: 9, minute: 0))

        // Roll over to next day -> automatically loads Routines/routines.md into Day 2's Tasks!
        currentNow = day2
        #expect(store.checkMidnightRollover() == true)
        #expect(store.document.activeDateKey == "2026-12-16")

        let day2Todos = store.document.inbox.filter { $0.kind == .todo }
        #expect(day2Todos.map(\.text) == ["晨间复盘", "喝水拉伸"])
        #expect(day2Todos[0].reminderTime == ReminderTime(hour: 9, minute: 0))
        #expect(day2Todos[1].reminderTime == nil)

        // Verify Day 2 markdown file contains the auto-inserted routine tasks
        let day2MD = try String(contentsOf: notesDir.appendingPathComponent("2026-12-16.md"), encoding: .utf8)
        #expect(day2MD.contains("- [ ] 晨间复盘 @09:00"))
        #expect(day2MD.contains("- [ ] 喝水拉伸"))
    }
}
