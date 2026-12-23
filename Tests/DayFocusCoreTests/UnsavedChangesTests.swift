import Foundation
import Testing
@testable import DayFocusCore

/// What was captured while a file could not be written has to reach that file later, whatever happens in between.
@MainActor
@Suite("Unsaved changes")
struct UnsavedChangesTests: SharedFolderTesting {
    private static let notUTF8 = Data([0x23, 0x20, 0xFF, 0xFE, 0x0A])

    private func setAside(_ fixture: SharedFolder) throws -> URL {
        let away = fixture.root.appendingPathComponent("away")
        try FileManager.default.moveItem(at: fixture.notesDir, to: away)
        return away
    }

    @Test("Midnight passing while the folder is gone does not lose the evening's capture")
    func survivesMidnightWithoutFolder() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        var now = noon()
        let store = makeStore(fixture, now: { now })

        let away = try setAside(fixture)
        store.capture("明早交付")
        now = noon(24)
        store.checkMidnightRollover()
        #expect(store.document.pendingCarryover?.unfinishedTodos.map(\.text) == ["A", "明早交付"])

        try FileManager.default.moveItem(at: away, to: fixture.notesDir)
        store.reloadFromDisk()
        #expect(try fixture.read() == "## Tasks\n- [ ] A\n- [ ] 明早交付 `12:00`\n")
        #expect(store.document.inbox.isEmpty)
        #expect(store.syncStatus == .ready("2026-12-24.md"))
    }

    @Test("A capture made while the day's file is unreadable stays visible after midnight and lands once it is readable")
    func survivesMidnightWithUnreadableFile() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        try Self.notUTF8.write(to: fixture.fileURL)
        var now = noon()
        let store = makeStore(fixture, now: { now })

        store.capture("A")
        now = noon(24)
        store.checkMidnightRollover()
        #expect(store.document.archives.first?.inbox.map(\.text) == ["A"])
        #expect(try Data(contentsOf: fixture.fileURL) == Self.notUTF8)
        guard case .failed = store.syncStatus else { Issue.record("Yesterday's file still waits for A"); return }

        try fixture.writeInPlace("## Tasks\n- [ ] B\n")
        store.reloadFromDisk()
        #expect(try fixture.read() == "## Tasks\n- [ ] B\n- [ ] A `12:00`\n")
        #expect(store.syncStatus == .ready("2026-12-24.md"))
    }

    @Test("A capture the unreadable file refused follows the user to another folder")
    func followsToAnotherFolder() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        try Self.notUTF8.write(to: fixture.fileURL)
        let store = makeStore(fixture)
        let other = fixture.root.appendingPathComponent("other")

        store.capture("A")
        store.switchDailyFolder(to: other.path, migrateFiles: false)
        #expect(store.document.inbox.map(\.text) == ["A"])
        #expect(try fixture.read(other.appendingPathComponent("2026-12-23.md")).contains("- [ ] A `12:00`\n"))
    }

    @Test("Deleting the last routine while the folder is gone still deletes it when the folder returns")
    func lastRoutineDeletionLands() throws {
        let fixture = try makeFixture(routines: "- [ ] R\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        let away = try setAside(fixture)
        store.removeRoutine(id: store.routines[0].id)
        try FileManager.default.moveItem(at: away, to: fixture.notesDir)
        store.reloadFromDisk()
        #expect(try !fixture.read(fixture.routinesURL).contains("R"))
        #expect(store.routines.isEmpty)
    }

    @Test("Quitting with unsaved changes keeps them for the next launch")
    func survivesQuit() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n  a detail\n- [ ] B\n")
        defer { fixture.cleanUp() }
        let first = makeStore(fixture)
        let away = try setAside(fixture)
        first.updateInboxText(try todo("A", in: first).id, text: "完全不同的一句话")
        first.toggleInboxTodo(try todo("B", in: first).id)
        first.capture("C")
        first.addRoutine(text: "R")

        // Launched again while the folder is still away: everything is on screen, nothing is recreated.
        let second = try relaunch(fixture)
        #expect(second.syncStatus == .folderMissing)
        #expect(second.document.inbox.map(\.text) == ["完全不同的一句话", "B", "C"])
        #expect(second.document.inbox.map(\.isDone) == [false, true, false])
        #expect(second.routines.map(\.text) == ["R"])
        #expect(!FileManager.default.fileExists(atPath: fixture.notesDir.path))

        // Meanwhile another device added D to the same note.
        try fixture.writeInPlace("## Tasks\n- [ ] A\n  a detail\n- [ ] B\n- [ ] D\n", to: away.appendingPathComponent("2026-12-23.md"))
        try FileManager.default.moveItem(at: away, to: fixture.notesDir)
        second.reloadFromDisk()
        #expect(second.document.inbox.map(\.text) == ["完全不同的一句话", "B", "D", "C"])
        #expect(try fixture.read() == "## Tasks\n- [ ] 完全不同的一句话\n  a detail\n- [x] B\n- [ ] D\n- [ ] C `12:00`\n")
        #expect(try fixture.read(fixture.routinesURL).hasSuffix("- [ ] R\n"))
        #expect(second.syncStatus == .ready("2026-12-23.md"))

        // Once saved, nothing is replayed over later edits.
        try fixture.writeInPlace("## Tasks\n- [ ] only\n")
        let third = try relaunch(fixture)
        #expect(third.document.inbox.map(\.text) == ["only"])
        #expect(try fixture.read() == "## Tasks\n- [ ] only\n")
    }

    @Test("Launching a day later delivers what the previous day's file is still missing")
    func deliversAfterRelaunchOnAnotherDay() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let first = makeStore(fixture)
        let away = try setAside(fixture)
        first.capture("B")

        try FileManager.default.moveItem(at: away, to: fixture.notesDir)
        let second = try relaunch(fixture, now: noon(24))
        #expect(try fixture.read() == "## Tasks\n- [ ] A\n- [ ] B `12:00`\n")
        #expect(second.document.pendingCarryover?.unfinishedTodos.map(\.text) == ["A", "B"])
    }

    // MARK: - One status per file

    @Test("Saving the day does not hide that the routines could not be saved")
    func routineFailureStaysVisible() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        try FileManager.default.createDirectory(at: fixture.routinesURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Self.notUTF8.write(to: fixture.routinesURL)
        let store = makeStore(fixture)

        store.addRoutine(text: "R")
        store.capture("B")
        guard case .failed = store.syncStatus else { Issue.record("The routines are still unsaved"); return }

        try fixture.writeInPlace("- [ ] Q\n", to: fixture.routinesURL)
        store.reloadRoutinesFromDisk()
        #expect(store.syncStatus == .ready("2026-12-23.md"))
        #expect(try fixture.read(fixture.routinesURL) == "- [ ] Q\n- [ ] R\n")
    }

    @Test("Saving the routines does not hide that the day could not be saved")
    func dayFailureStaysVisible() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        try Self.notUTF8.write(to: fixture.fileURL)
        let store = makeStore(fixture)

        store.capture("A")
        store.addRoutine(text: "R")
        guard case .failed = store.syncStatus else { Issue.record("The day is still unsaved"); return }
    }
}
