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

        #expect(MarkdownDocumentCodec.render(parsed, timeZone: tz) == md)

        // Only an edited line takes DayFocus's own field order.
        var edited = parsed
        edited.inbox[1].text = "外部顺序兼容（改）"
        let rendered = MarkdownDocumentCodec.render(edited, timeZone: tz)
        #expect(rendered == md.replacingOccurrences(of: "外部顺序兼容 `09:20` @16:00", with: "外部顺序兼容（改） @16:00 `09:20`"))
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

    @Test("Dated reminders validate date keys, format localized labels, and round-trip in Markdown")
    func datedReminderParsingLabelsAndMarkdownRoundTrip() throws {
        // Positive controls before boundary rejections
        let validDated = try #require(ReminderTime(hour: 14, minute: 30, dateKey: "2026-12-20"))
        #expect(validDated.markdownToken(relativeTo: "2026-12-15") == "@2026-12-20 14:30")
        #expect(validDated.markdownToken(relativeTo: "2026-12-20") == "@14:30")
        #expect(validDated.normalized(relativeTo: "2026-12-20").dateKey == nil)

        #expect(ReminderTime(hour: 14, minute: 30, dateKey: "2026-02-30") == nil)
        #expect(ReminderTime(hour: 14, minute: 30, dateKey: "2026-13-01") == nil)
        #expect(ReminderTime.parseInput("2026-12-20 14:30") == validDated)
        #expect(ReminderTime.parseInput("2026-02-30 14:30") == nil)

        let extracted = ReminderTime.extractAtToken(from: "提交设计评审 @2026-12-20 14:30")
        #expect(extracted.text == "提交设计评审")
        #expect(extracted.reminder == validDated)

        let tz = TimeZone(secondsFromGMT: 0)!
        let hans = L10n(.zhHans)
        let en = L10n(.en)
        let tomorrow = try #require(ReminderTime(hour: 9, minute: 30, dateKey: "2026-12-16"))
        let dayAfter = try #require(ReminderTime(hour: 18, minute: 0, dateKey: "2026-12-17"))
        let later = try #require(ReminderTime(hour: 11, minute: 15, dateKey: "2026-12-22"))

        #expect(tomorrow.displayLabel(relativeTo: "2026-12-15", timeZone: tz, l10n: hans) == "明天 09:30")
        #expect(dayAfter.displayLabel(relativeTo: "2026-12-15", timeZone: tz, l10n: hans) == "后天 18:00")
        #expect(later.displayLabel(relativeTo: "2026-12-15", timeZone: tz, l10n: hans) == "12/22 11:15")
        #expect(tomorrow.displayLabel(relativeTo: "2026-12-15", timeZone: tz, l10n: en) == "Tomorrow 09:30")
        #expect(dayAfter.displayLabel(relativeTo: "2026-12-15", timeZone: tz, l10n: en) == "12/17 18:00")

        let md = """
        ---
        date: 2026-12-15
        type: day-focus
        ---

        # DayFocus · 2026-12-15

        ## Big 3
        - [ ] 准备版本复盘 @2026-12-16 09:30

        ## Tasks
        - [ ] 发给外部合作方 @2026-12-22 14:00 `10:15`
        - [ ] 今天同日提醒 @2026-12-15 16:00 `10:20`
        """

        let parsed = MarkdownDocumentCodec.parse(md, fallbackDateKey: "2026-12-15", timeZone: tz)
        #expect(parsed.big3Items.first?.reminderTime == tomorrow)
        #expect(parsed.inbox.first?.reminderTime == ReminderTime(hour: 14, minute: 0, dateKey: "2026-12-22"))
        #expect(parsed.inbox.last?.reminderTime == ReminderTime(hour: 16, minute: 0, dateKey: nil))

        #expect(MarkdownDocumentCodec.render(parsed, timeZone: tz) == md)

        // A dated token for the note's own day is shortened once the line is edited.
        var edited = parsed
        edited.inbox[1].text = "今天同日提醒（改）"
        let rendered = MarkdownDocumentCodec.render(edited, timeZone: tz)
        #expect(rendered == md.replacingOccurrences(of: "今天同日提醒 @2026-12-15 16:00", with: "今天同日提醒（改） @16:00"))
    }

    @Test("Future dated reminder stays quiet today and survives morning carryover onto its due day")
    @MainActor
    func futureDatedReminderTriggerAndCarryover() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("day-focus-dated-reminders-\(UUID().uuidString)", isDirectory: true)
        let settingsDir = root.appendingPathComponent("settings", isDirectory: true)
        let notesDir = root.appendingPathComponent("notes", isDirectory: true)
        try FileManager.default.createDirectory(at: settingsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        var currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 15, minute: 0))!

        let settings = AppSettings(timeZoneIdentifier: "UTC", storagePath: notesDir.path)
        let store = DumpStore(
            settingsDirectoryURL: settingsDir,
            initialSettings: settings,
            nowProvider: { currentNow }
        )

        let tomorrowTime = try #require(ReminderTime(hour: 9, minute: 30, dateKey: "2026-12-16"))
        let item = try #require(store.capture("跟进发布验收", forceTodo: true, reminderTime: tomorrowTime))
        #expect(item.reminderTime == tomorrowTime)

        // At 15:00 on Dec 15, a Dec 16 09:30 reminder must not fire yet.
        store.evaluateReminders(emitTrigger: true)
        #expect(store.primaryActiveReminder == nil)

        // Roll over to Dec 16 09:30 and accept morning carryover -> reminder normalizes to today and fires.
        currentNow = utc.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 9, minute: 30))!
        #expect(store.checkMidnightRollover() == true)
        store.acceptMorningCarryover()

        let carried = try #require(store.document.inbox.first(where: { $0.text == "跟进发布验收" }))
        #expect(carried.reminderTime == ReminderTime(hour: 9, minute: 30, dateKey: nil))
        #expect(store.primaryActiveReminder?.text == "跟进发布验收")
    }

    @Test("ReminderTime.adding rolls over midnight onto the next dateKey instead of clamping at 23:59")
    func addingMinutesRollsOverMidnight() {
        var utc = Calendar(identifier: .gregorian)
        let tz = TimeZone(secondsFromGMT: 0)!
        utc.timeZone = tz

        // Positive control: daytime offset stays undated on the same day.
        let midday = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 10, minute: 0))!
        #expect(ReminderTime.adding(minutes: 30, to: midday, timeZone: tz) == ReminderTime(hour: 10, minute: 30))

        // Boundary: late-night offsets roll cleanly into tomorrow with distinct times.
        let lateNight = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 23, minute: 45))!
        #expect(
            ReminderTime.adding(minutes: 15, to: lateNight, timeZone: tz)
                == ReminderTime(hour: 0, minute: 0, dateKey: "2026-12-16")
        )
        #expect(
            ReminderTime.adding(minutes: 30, to: lateNight, timeZone: tz)
                == ReminderTime(hour: 0, minute: 15, dateKey: "2026-12-16")
        )
        #expect(
            ReminderTime.adding(minutes: 60, to: lateNight, timeZone: tz)
                == ReminderTime(hour: 0, minute: 45, dateKey: "2026-12-16")
        )
    }

    @Test("ReminderTime.isPast rejects past dates and elapsed times today while accepting future slots")
    func isPastRejectsElapsedSlots() throws {
        var utc = Calendar(identifier: .gregorian)
        let tz = TimeZone(secondsFromGMT: 0)!
        utc.timeZone = tz
        let now = utc.date(from: DateComponents(year: 2026, month: 12, day: 15, hour: 15, minute: 0, second: 10))!

        // Positive controls: future minutes today and future dates are allowed.
        let nextMinute = try #require(ReminderTime(hour: 15, minute: 1))
        let tomorrow = try #require(ReminderTime(hour: 9, minute: 0, dateKey: "2026-12-16"))
        #expect(nextMinute.isPast(relativeTo: "2026-12-15", now: now, timeZone: tz) == false)
        #expect(tomorrow.isPast(relativeTo: "2026-12-15", now: now, timeZone: tz) == false)

        // Boundary rejections: current elapsed minute, earlier today, and past dates are rejected.
        let sameMinute = try #require(ReminderTime(hour: 15, minute: 0))
        let earlierToday = try #require(ReminderTime(hour: 14, minute: 59))
        let pastDate = try #require(ReminderTime(hour: 23, minute: 59, dateKey: "2026-12-14"))
        #expect(sameMinute.isPast(relativeTo: "2026-12-15", now: now, timeZone: tz) == true)
        #expect(earlierToday.isPast(relativeTo: "2026-12-15", now: now, timeZone: tz) == true)
        #expect(pastDate.isPast(relativeTo: "2026-12-15", now: now, timeZone: tz) == true)
    }
}
