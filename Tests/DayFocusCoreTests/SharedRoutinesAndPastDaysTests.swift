import Foundation
import Testing
@testable import DayFocusCore

@Suite("Routines and past days shared with another editor")
@MainActor
struct SharedRoutinesAndPastDaysTests: SharedFolderTesting {
    private static let richRoutines = """
    ---
    type: day-focus-routines
    tags: [habits]
    ---

    # 我的例行

    每天早上先看这段说明。

    ## 早上
    - [ ] 晨间复盘 @09:00 ^r1
      复盘三个问题
    * [x] 喝水

    ## 晚上
    ```dataview
    - [ ] 不是例行
    ```
    - 写日记

    > 坚持 21 天

    """

    @Test("Changing one routine leaves the rest of the file byte-identical")
    func routineEditKeepsEverythingElse() throws {
        let fixture = try makeFixture(routines: Self.richRoutines)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        #expect(store.routines.map(\.text) == ["晨间复盘", "喝水", "写日记"])

        store.updateRoutine(id: store.routines[0].id, text: "晨间计划")
        store.updateRoutine(id: store.routines[1].id, text: "喝两杯水")
        store.addRoutine(text: "早睡 @22:30")
        let expected = Self.richRoutines
            .replacingOccurrences(of: "晨间复盘", with: "晨间计划")
            .replacingOccurrences(of: "喝水", with: "喝两杯水")
            .replacingOccurrences(of: "- 写日记\n", with: "- 写日记\n- [ ] 早睡 @22:30\n")
        #expect(try fixture.read(fixture.routinesURL) == expected)
    }

    @Test("Deleting then undoing a routine restores the original file")
    func routineUndoRestoresFile() throws {
        let fixture = try makeFixture(routines: Self.richRoutines)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.removeRoutine(id: store.routines[0].id)
        #expect(try !fixture.read(fixture.routinesURL).contains("晨间复盘"))
        store.undoLastAction()
        #expect(try fixture.read(fixture.routinesURL) == Self.richRoutines)
    }

    @Test("Adding a routine keeps what another editor just saved")
    func routineAddKeepsExternalEdits() throws {
        let fixture = try makeFixture(routines: "# R\n- [ ] A\n- [ ] B\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("# R\n说明\n- [ ] A 改\n- [ ] C\n", to: fixture.routinesURL)
        store.addRoutine(text: "D")
        #expect(try fixture.read(fixture.routinesURL) == "# R\n说明\n- [ ] A 改\n- [ ] C\n- [ ] D\n")
        #expect(store.routines.map(\.text) == ["A 改", "C", "D"])
    }

    @Test("A routines file that is not UTF-8 is never overwritten")
    func unreadableRoutinesAreKept() throws {
        let fixture = try makeFixture(routines: "")
        defer { fixture.cleanUp() }
        let bytes = Data([0x2D, 0x20, 0xC4, 0xE3, 0x0A])
        try bytes.write(to: fixture.routinesURL)
        let store = makeStore(fixture)

        store.addRoutine(text: "A")
        #expect(try Data(contentsOf: fixture.routinesURL) == bytes)
    }

    @Test("Edits to routines and past days show up without reopening anything")
    func otherFilesAreWatched() async throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n", routines: "- [ ] R\n")
        defer { fixture.cleanUp() }
        let past = fixture.dayURL("2026-12-20")
        try fixture.writeInPlace("## Tasks\n- [x] old\n", to: past)
        let store = makeStore(fixture)
        #expect(store.document.archives.first?.inbox.map(\.text) == ["old"])

        try fixture.writeInPlace("## Tasks\n- [x] old\n- [ ] added\n", to: past)
        try fixture.writeInPlace("- [ ] R\n- [ ] S\n", to: fixture.routinesURL)
        #expect(try await eventually { store.document.archives.first?.inbox.map(\.text) == ["old", "added"] })
        #expect(try await eventually { store.routines.map(\.text) == ["R", "S"] })
        #expect(store.document.pendingCarryover?.unfinishedTodos.map(\.text) == ["added"])
    }

    @Test("A folder that comes back is picked up on its own, with everything captured meanwhile")
    func returningFolderIsNoticed() async throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n", routines: "- [ ] R\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let away = fixture.root.appendingPathComponent("away")

        try FileManager.default.moveItem(at: fixture.notesDir, to: away)
        #expect(try await eventually { store.syncStatus == .folderMissing })
        store.capture("B")
        store.addRoutine(text: "S")
        try FileManager.default.moveItem(at: away, to: fixture.notesDir)
        #expect(try await eventually { store.syncStatus == .ready("2026-12-23.md") })
        #expect(try fixture.read().contains("- [ ] B `12:00`\n"))
        #expect(try fixture.read(fixture.routinesURL) == "- [ ] R\n- [ ] S\n")
    }
}
