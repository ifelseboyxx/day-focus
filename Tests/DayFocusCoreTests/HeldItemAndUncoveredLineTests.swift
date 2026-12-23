import Foundation
import Testing
@testable import DayFocusCore

@Suite("Rows being edited and lines that come into view")
@MainActor
struct HeldItemAndUncoveredLineTests: SharedFolderTesting {
    // MARK: - Rows being edited

    @Test("Typed text survives another editor deleting the row")
    func typedTextSurvivesDeletion() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A ^a1\n- [ ] B\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let a = try todo("A", in: store).id

        store.holdItem(a)
        try fixture.writeInPlace("## Tasks\n- [ ] B\n")
        store.reloadFromDisk()
        #expect(store.document.inbox.map(\.text) == ["A", "B"])

        // Saving something else must not bring the deleted line back while the edit is still open.
        store.toggleInboxTodo(try todo("B", in: store).id)
        #expect(try fixture.read() == "## Tasks\n- [x] B\n")

        store.updateInboxText(a, text: "A 写完了")
        store.releaseItem(a)
        #expect(try fixture.read() == "## Tasks\n- [ ] A 写完了 ^a1\n- [x] B\n")
        #expect(store.document.inbox.map(\.text) == ["A 写完了", "B"])
    }

    @Test("A row deleted elsewhere goes away once an edit ends without changes")
    func unchangedRowFollowsDeletion() throws {
        let fixture = try makeFixture("## Big 3\n- [ ] X\n\n## Tasks\n- [ ] A\n- [ ] B\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let held = [store.document.big3Items[0].id, try todo("A", in: store).id]

        held.forEach(store.holdItem)
        try fixture.writeInPlace("## Tasks\n- [ ] B\n")
        store.reloadFromDisk()
        #expect(store.document.big3Items.count == 1)
        store.updateInboxText(held[1], text: "A")
        held.forEach(store.releaseItem)
        #expect(store.document.big3Items.isEmpty)
        #expect(store.document.inbox.map(\.text) == ["B"])
        #expect(try fixture.read() == "## Tasks\n- [ ] B\n")
    }

    @Test("Leaving an edit without typing keeps a rewording made elsewhere")
    func untouchedDraftKeepsRewording() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] 写发布文档\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let id = try todo("写发布文档", in: store).id

        store.holdItem(id)
        try fixture.writeInPlace("## Tasks\n- [ ] 写发布文档初稿\n")
        store.reloadFromDisk()
        store.updateInboxText(id, text: "写发布文档")
        store.releaseItem(id)
        #expect(try fixture.read() == "## Tasks\n- [ ] 写发布文档初稿\n")
        #expect(store.document.inbox.map(\.text) == ["写发布文档初稿"])
    }

    @Test("Text typed across midnight lands in the new day")
    func typedTextSurvivesMidnight() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n- [ ] B\n")
        defer { fixture.cleanUp() }
        var now = noon()
        let store = makeStore(fixture, now: { now })
        let a = try todo("A", in: store).id

        store.holdItem(a)
        now = noon(24)
        #expect(store.checkMidnightRollover())
        #expect(store.document.inbox.map(\.text) == ["A"])
        store.updateInboxText(a, text: "A 接着写")
        store.releaseItem(a)
        #expect(try fixture.read(fixture.dayURL("2026-12-24")).contains("] A 接着写"))
        #expect(try fixture.read() == "## Tasks\n- [ ] A\n- [ ] B\n")
    }

    @Test("A routine being edited is kept the same way")
    func heldRoutineSurvivesDeletion() throws {
        let fixture = try makeFixture(routines: "- [ ] R\n- [ ] S\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let r = store.routines[0].id

        store.holdItem(r)
        try fixture.writeInPlace("- [ ] S\n", to: fixture.routinesURL)
        store.reloadRoutinesFromDisk()
        store.updateRoutine(id: r, text: "R 改")
        store.releaseItem(r)
        #expect(try fixture.read(fixture.routinesURL) == "- [ ] R 改\n- [ ] S\n")
    }

    // MARK: - Lines that come into view

    @Test("A fourth Big 3 moves up as soon as there is room, and undo puts everything back")
    func fourthBig3MovesUp() throws {
        let content = "## Big 3\n- [ ] 1\n- [ ] 2\n- [ ] 3\n- [ ] 4\n"
        let fixture = try makeFixture(content)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.removeBig3(id: store.document.big3Items[0].id)
        #expect(store.document.big3Items.map(\.text) == ["2", "3", "4"])
        store.undoLastAction()
        #expect(store.document.big3Items.map(\.text) == ["1", "2", "3"])
        #expect(store.document.inbox.isEmpty)
        #expect(try fixture.read() == content)
    }

    @Test("Details under a task show at once when it becomes a note, and are kept on the way back")
    func convertedTaskShowsDetails() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n  1. 细节\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let id = try todo("A", in: store).id

        store.convertTodoToNote(id)
        #expect(store.document.inbox.map(\.text) == ["A\n1. 细节"])
        store.convertNoteToTodo(id)
        #expect(try fixture.read().contains("- [ ] A 1. 细节"))
    }

    @Test("A time in a note becomes a reminder as soon as it is a task, even if its line was just deleted elsewhere")
    func convertedNoteGetsReminder() throws {
        let fixture = try makeFixture("## Notes\n- 和 Bob 开会 @14:30\n- n\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let id = store.document.inbox[0].id

        try fixture.writeInPlace("## Notes\n- n\n")
        store.convertNoteToTodo(id)
        #expect(try todo("和 Bob 开会", in: store).reminderTime?.formatted == "14:30")
    }

    @Test("A multi-line note turned into a task still follows a deletion made elsewhere")
    func flattenedNoteFollowsDeletion() throws {
        let fixture = try makeFixture("## Notes\n- 第一行\n  第二行\n- n\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.convertNoteToTodo(store.document.inbox[0].id)
        try fixture.writeInPlace("前言\n" + (try fixture.read()))
        store.reloadFromDisk()
        try fixture.writeInPlace("## Notes\n- n\n")
        store.reloadFromDisk()
        #expect(store.document.inbox.map(\.text) == ["n"])
    }

    @Test("Pinning a multi-line note and back keeps its line breaks")
    func pinnedNoteKeepsLines() throws {
        let content = "## Notes\n- 第一行\n  第二行\n"
        let fixture = try makeFixture(content)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let id = store.document.inbox[0].id

        store.pinInboxItemToBig3(id)
        try fixture.writeInPlace("外部加的一行\n" + (try fixture.read()))
        store.reloadFromDisk()
        store.unpinBig3ToInbox(id: id)
        #expect(store.document.inbox.map(\.text) == ["第一行\n第二行"])
        #expect(try fixture.read().contains(" 第一行\n  第二行\n"))
    }
}
