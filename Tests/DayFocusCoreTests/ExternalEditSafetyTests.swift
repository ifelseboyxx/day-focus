import Foundation
import Testing
@testable import DayFocusCore

/// Everything here goes through the store and the file on disk, the way another editor sees it.
@Suite("Daily Markdown shared with another editor")
@MainActor
struct ExternalEditSafetyTests: SharedFolderTesting {
    private static let richNote = """
    ---
    date: 2026-12-23
    tags: [daily]
    ---
    > [!quote] 今日一句
    << [[2026-12-22]] | [[2026-12-24]] >>

    # 2026-12-23 周三

    ## Morning Pages
    早上写点东西。

    ## Tasks
    今天先处理发布相关：
    - [ ] 发布 v1.2 \u{1F4C5} 2026-12-23
    \t- [ ] 子任务 A
    \t- [x] 子任务 B
    - [/] 进行中的任务
    - [-] 已取消的任务
    - [ ]\u{20}
    ### Work
    - [ ] 回复 issue ^abc123
    ```dataview
    TASK WHERE !completed
    ## Notes
    ```

    ## Meeting Notes
    ### 10:00 评审会
    结论：先做同步。
    - 要点一
      - 子要点

    | a | b |
    |---|---|
    | 1 | 2 |

    ## Reflection
    收尾。

    """

    // MARK: - Only the touched lines change

    @Test("Completing a task changes only its checkbox")
    func completingTouchesOneLine() throws {
        let fixture = try makeFixture(Self.richNote)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.toggleInboxTodo(try todo("回复 issue", in: store).id)
        let expected = Self.richNote.replacingOccurrences(of: "- [ ] 回复 issue ^abc123", with: "- [x] 回复 issue ^abc123")
        #expect(try fixture.read() == expected)

        store.toggleInboxTodo(try todo("回复 issue", in: store).id)
        #expect(try fixture.read() == Self.richNote)
    }

    @Test("Capturing a task adds one line after the last task")
    func capturingAddsOneLine() throws {
        let fixture = try makeFixture(Self.richNote)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.capture("新待办")
        let expected = Self.richNote.replacingOccurrences(
            of: "- [ ] 回复 issue ^abc123\n",
            with: "- [ ] 回复 issue ^abc123\n- [ ] 新待办 `12:00`\n"
        )
        #expect(try fixture.read() == expected)
    }

    @Test("Editing a task keeps its indentation, block ID, and missing timestamp")
    func editingKeepsLineDecorations() throws {
        let fixture = try makeFixture(Self.richNote)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.updateInboxText(try todo("回复 issue", in: store).id, text: "回复两个 issue")
        store.updateInboxText(try todo("子任务 A", in: store).id, text: "子任务 A 改")
        let expected = Self.richNote
            .replacingOccurrences(of: "回复 issue ^abc123", with: "回复两个 issue ^abc123")
            .replacingOccurrences(of: "\t- [ ] 子任务 A\n", with: "\t- [ ] 子任务 A 改\n")
        #expect(try fixture.read() == expected)
    }

    @Test("Statuses DayFocus does not own stay out of the Inbox")
    func foreignStatusesStayInFile() throws {
        let fixture = try makeFixture(Self.richNote)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        #expect(try todo("进行中的任务", in: store).isDone == false)
        #expect(!store.document.inbox.contains { $0.text.contains("已取消") || $0.text.contains("[") && $0.kind == .todo })
        #expect(!store.document.inbox.contains { $0.kind == .note })
    }

    @Test("Deleting then undoing a task restores the original file, details included")
    func undoRestoresOriginalBytes() throws {
        let note = "## Tasks\n- [ ] A ^a1\n  细节说明\n\t- [ ] A1\n\t\t- [ ] A1a\n- [ ] B\n"
        let fixture = try makeFixture(note)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.deleteInboxItem(try todo("A", in: store).id)
        #expect(try fixture.read() == "## Tasks\n- [ ] A1\n\t- [ ] A1a\n- [ ] B\n")
        #expect(store.undoLastAction())
        #expect(try fixture.read() == note)
    }

    @Test("Reordering moves one task without disturbing other groups")
    func reorderingMovesOneLine() throws {
        let fixture = try makeFixture("## Tasks\n### Work\n- [ ] A\n- [ ] B\n\n### Home\n- [ ] C\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.moveInboxItem(fromID: try todo("C", in: store).id, toID: try todo("A", in: store).id)
        #expect(try fixture.read() == "## Tasks\n### Work\n- [ ] C\n- [ ] A\n- [ ] B\n\n### Home\n")
    }

    @Test("Pinning to Big 3 and back keeps the block ID")
    func pinningKeepsBlockID() throws {
        let fixture = try makeFixture(Self.richNote)
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        #expect(store.pinInboxItemToBig3(try todo("回复 issue", in: store).id) == .pinned(index: 0))
        #expect(try fixture.read().contains("## Big 3\n- [ ] 回复 issue ^abc123\n\n## Tasks\n"))
        store.unpinBig3ToInbox(id: try #require(store.document.big3Items.first?.id))
        #expect(try fixture.read().contains("今天先处理发布相关：\n- [ ] 回复 issue ^abc123\n- [ ] 发布 v1.2"))
    }

    @Test("A fourth Big 3 line written elsewhere stays in the file")
    func extraBig3LineSurvives() throws {
        let fixture = try makeFixture("## Big 3\n- [ ] 1\n- [ ] 2\n- [ ] 3\n- [ ] 4\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        #expect(store.activeBig3Count == 3)
        store.toggleBig3(at: 0)
        #expect(try fixture.read() == "## Big 3\n- [x] 1\n- [ ] 2\n- [ ] 3\n- [ ] 4\n")
    }

    @Test("A note without DayFocus sections gains only the section it needs")
    func missingSectionIsAppended() throws {
        let fixture = try makeFixture("# 日记\n\n今天天气不错。\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.capture("买牛奶")
        #expect(try fixture.read() == "# 日记\n\n今天天气不错。\n\n## Tasks\n- [ ] 买牛奶 `12:00`\n")
    }

    @Test("Windows line endings are kept")
    func carriageReturnsSurvive() throws {
        let fixture = try makeFixture("## Tasks\r\n- [ ] A\r\n\r\n## Journal\r\nx\r\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.toggleInboxTodo(try todo("A", in: store).id)
        store.capture("B")
        #expect(Array(try fixture.read().utf8) == Array("## Tasks\r\n- [x] A\r\n- [ ] B `12:00`\r\n\r\n## Journal\r\nx\r\n".utf8))
    }

    @Test("An indented note stays its own note when another lands above it")
    func indentedNoteStaysSeparate() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n\n## Notes\n| t |\n  - x\n  x2\n- y\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.convertTodoToNote(try todo("A", in: store).id)
        store.reloadFromDisk(force: true)
        #expect(try fixture.read() == "## Tasks\n\n## Notes\n| t |\n- A\n- x\n  x2\n- y\n")
        #expect(store.document.inbox.map(\.text) == ["A", "x\nx2", "y"])
    }

    @Test("A parent and its subtask turned into notes become two notes")
    func convertedFamilyStaysSeparate() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n\t- [ ] A1\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.convertTodoToNote(try todo("A", in: store).id)
        store.convertTodoToNote(try todo("A1", in: store).id)
        #expect(try fixture.read() == "## Tasks\n\n## Notes\n- A\n- A1\n")
    }

    @Test("A code fence still being typed does not swallow tasks below it or new captures")
    func unclosedFenceIsPlainText() throws {
        let fixture = try makeFixture("## Journal\n```js\n\n## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        store.capture("n", forceTodo: false)
        store.reloadFromDisk(force: true)
        #expect(store.document.inbox.map(\.text) == ["A", "n"])
        #expect(try fixture.read() == "## Journal\n```js\n\n## Tasks\n- [ ] A\n\n## Notes\n- `12:00` n\n")
    }

    // MARK: - Concurrent edits

    @Test("An edit saved in place by another editor shows up without reopening the drawer")
    func inPlaceWriteIsNoticed() async throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] A\n- [ ] B\n")
        for _ in 0..<40 where store.document.inbox.count < 2 {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(store.document.inbox.map(\.text) == ["A", "B"])

        // An atomic save swaps the file for a new one, which must not end the watch.
        try "## Tasks\n- [ ] A\n- [ ] B\n- [ ] C\n".write(to: fixture.fileURL, atomically: true, encoding: .utf8)
        for _ in 0..<40 where store.document.inbox.count < 3 {
            try await Task.sleep(for: .milliseconds(50))
        }
        try fixture.writeInPlace("## Tasks\n- [ ] A\n- [ ] B\n- [ ] C\n- [ ] D\n")
        for _ in 0..<40 where store.document.inbox.count < 4 {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(store.document.inbox.map(\.text) == ["A", "B", "C", "D"])
    }

    @Test("A local change right after an external save keeps both")
    func localChangeKeepsExternalEdits() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n- [ ] B\n- [ ] C\n\n## Journal\nold\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let a = try todo("A", in: store).id

        // External: A reworded, B removed, D added, prose changed. Local: A completed.
        try fixture.writeInPlace("## Tasks\n- [ ] A 第一版\n- [ ] C\n- [ ] D\n\n## Journal\nnew\n")
        store.toggleInboxTodo(a)
        #expect(try fixture.read() == "## Tasks\n- [x] A 第一版\n- [ ] C\n- [ ] D\n\n## Journal\nnew\n")
        #expect(store.document.inbox.map(\.text) == ["A 第一版", "C", "D"])
    }

    @Test("Replacing one task with an unrelated one never inherits a local completion")
    func unrelatedReplacementIsNotCompleted() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] 买牛奶\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let milk = try todo("买牛奶", in: store).id

        try fixture.writeInPlace("## Tasks\n- [ ] 给客户回电话\n")
        store.toggleInboxTodo(milk)
        #expect(try todo("给客户回电话", in: store).isDone == false)
        #expect(try todo("买牛奶", in: store).isDone == true)
    }

    @Test("Reloading keeps the identity and order of untouched rows")
    func reloadKeepsIdentity() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        store.capture("t1")
        store.capture("n1", forceTodo: false)
        store.capture("t2")
        let before = store.document.inbox

        try fixture.writeInPlace(try fixture.read().replacingOccurrences(of: "- [ ] t2", with: "- [x] t2"))
        store.reloadFromDisk()
        #expect(store.document.inbox.map(\.id) == before.map(\.id))
        #expect(store.document.inbox.map(\.isDone) == [false, false, true])
    }

    @Test("An order set in another editor is adopted and survives the next local change")
    func externalReorderIsAdopted() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n- [ ] B\n- [ ] C\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] C\n- [ ] A\n- [ ] B\n")
        store.toggleInboxTodo(try todo("A", in: store).id)
        #expect(try fixture.read() == "## Tasks\n- [ ] C\n- [x] A\n- [ ] B\n")
        #expect(store.document.inbox.map(\.text) == ["C", "A", "B"])
    }

    @Test("Violet Focus follows a Big 3 item reworded in another editor")
    func focusFollowsRewording() throws {
        let fixture = try makeFixture("## Big 3\n- [ ] 写发布文档\n- [ ] 复盘\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        store.toggleBig3Focus(id: store.document.big3Items[0].id)

        try fixture.writeInPlace("## Big 3\n- [ ] 写发布文档初稿\n- [ ] 复盘\n")
        store.reloadFromDisk()
        #expect(store.focusedBig3Item?.text == "写发布文档初稿")
        #expect(store.settings.focusedBig3Text == "写发布文档初稿")
    }

    @Test("Rolling over without reset keeps a note already started for the new day")
    func rolloverKeepsExistingNote() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] 延续\n")
        defer { fixture.cleanUp() }
        var now = noon()
        let store = makeStore(fixture, midnightReset: false, now: { now })

        let tomorrow = fixture.notesDir.appendingPathComponent("2026-12-24.md")
        try "# 新的一天\n\n早安。\n".write(to: tomorrow, atomically: true, encoding: .utf8)
        now = noon(24)
        #expect(store.checkMidnightRollover())
        let text = try String(contentsOf: tomorrow, encoding: .utf8)
        #expect(text.hasPrefix("# 新的一天\n\n早安。\n"))
        #expect(text.contains("- [ ] 延续"))
    }

    // MARK: - Missing folder and unreadable files

    @Test("A vanished folder is reported, not recreated, and unsaved items land once it returns")
    func vanishedFolderIsNotRecreated() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let vault = fixture.notesDir.deletingLastPathComponent()
        let moved = fixture.root.appendingPathComponent("moved")

        try FileManager.default.moveItem(at: vault, to: moved)
        store.capture("B")
        store.addRoutine(text: "R")
        #expect(!FileManager.default.fileExists(atPath: vault.path))
        #expect(store.syncStatus == .folderMissing)
        #expect(store.document.inbox.map(\.text) == ["A", "B"])

        try FileManager.default.moveItem(at: moved, to: vault)
        store.reloadFromDisk()
        #expect(try fixture.read() == "## Tasks\n- [ ] A\n- [ ] B `12:00`\n")
        #expect(store.syncStatus == .ready(fixture.fileURL.lastPathComponent))
    }

    @Test("Picking the moved folder keeps items captured while it was missing, without duplicates")
    func pickingMovedFolderKeepsUnsavedItems() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let moved = fixture.root.appendingPathComponent("moved")

        try FileManager.default.moveItem(at: fixture.notesDir, to: moved)
        store.capture("B")
        store.switchDailyFolder(to: moved.path, migrateFiles: false)
        let text = try String(contentsOf: moved.appendingPathComponent(fixture.fileURL.lastPathComponent), encoding: .utf8)
        #expect(text == "## Tasks\n- [ ] A\n- [ ] B `12:00`\n")
        #expect(store.document.inbox.map(\.text) == ["A", "B"])
    }

    @Test("A saved folder missing at launch is not recreated")
    func missingFolderAtLaunch() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        _ = makeStore(fixture)
        let vault = fixture.notesDir.deletingLastPathComponent()
        try FileManager.default.removeItem(at: vault)

        let relaunched = try relaunch(fixture)
        #expect(relaunched.settings.storagePath == fixture.notesDir.path)
        #expect(!FileManager.default.fileExists(atPath: vault.path))
    }

    @Test("A file that is not UTF-8 is never overwritten")
    func unreadableFileIsLeftAlone() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        let bytes = Data([0x23, 0x20, 0xC4, 0xE3, 0xBA, 0xC3, 0x0A])
        try bytes.write(to: fixture.fileURL)
        let store = makeStore(fixture)

        store.capture("A")
        #expect(try Data(contentsOf: fixture.fileURL) == bytes)
    }
}
