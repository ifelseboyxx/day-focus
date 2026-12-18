import DayFocusCore
import Foundation

@MainActor
enum SeedData {
    static func seedIfRequested(store: DumpStore) {
        let env = ProcessInfo.processInfo.environment
        guard env["APP_SEED"] == "1", DumpStore.isStoreOverridden else { return }

        let notesDir = store.settingsDirectoryURL.appendingPathComponent("notes", isDirectory: true)
        try? FileManager.default.createDirectory(at: notesDir, withIntermediateDirectories: true)

        if store.activeStorageDirectoryURL.standardizedFileURL != notesDir.standardizedFileURL {
            store.switchDailyFolder(to: notesDir.path, migrateFiles: false)
        }

        guard store.document.big3Items.isEmpty && store.document.inbox.isEmpty else { return }

        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: store.currentNow())
            ?? store.currentNow().addingTimeInterval(-86_400)
        let yesterdayKey = DateKeyFormatter.dateKey(for: yesterday, calendar: store.activeCalendar)
        let yesterdayMD = """
        ---
        date: \(yesterdayKey)
        type: \(AppMetadata.markdownDocumentType)
        ---

        # \(AppMetadata.appName) · \(yesterdayKey)

        ## Big 3
        - [x] Finalize Liquid Glass app icon layers
        - [ ] Audit VoiceOver labels across Drawer

        ## Tasks
        - [ ] Review release checklist notes `16:00`

        ## Notes
        - `14:20` Keep top bezel strip flush with MacBook camera bay.
        """
        try? yesterdayMD.write(
            to: notesDir.appendingPathComponent("\(yesterdayKey).md"),
            atomically: true,
            encoding: .utf8
        )

        _ = store.addBig3(text: "Polish 4pt layout grid across Settings")
        _ = store.addBig3(text: "Ship DayFocus optimization")
        _ = store.addBig3(text: "Measure idle energy and binary size")
        if !store.document.big3Items.isEmpty {
            store.toggleBig3(id: store.document.big3Items[0].id)
        }
        if store.document.big3Items.count > 1 {
            store.toggleBig3Focus(id: store.document.big3Items[1].id)
        }

        if let doneTask = store.capture("Compile Assets.car icon cleanly", forceTodo: true) {
            store.toggleInboxTodo(doneTask.id)
        }
        _ = store.capture("Verify light and dark window snapshots", forceTodo: true, reminderTime: ReminderTime(hour: 16, minute: 30))
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: store.currentNow())
            ?? store.currentNow().addingTimeInterval(86_400)
        let tomorrowKey = DateKeyFormatter.dateKey(for: tomorrow, calendar: store.activeCalendar)
        _ = store.capture(
            "Prepare tomorrow release notes",
            forceTodo: true,
            reminderTime: ReminderTime(hour: 9, minute: 30, dateKey: tomorrowKey)
        )
        _ = store.capture("Calm tools stay invisible until you need them.", forceTodo: false)

        if store.routines.isEmpty {
            _ = store.addRoutine(text: "Morning top-three triage", reminderTime: ReminderTime(hour: 9, minute: 30))
            _ = store.addRoutine(text: "Hydrate and posture reset", reminderTime: ReminderTime(hour: 15, minute: 0))
        }

        store.refreshArchivesAndCarryover()
    }
}
