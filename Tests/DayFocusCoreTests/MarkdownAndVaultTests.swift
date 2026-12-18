import Foundation
import Testing
@testable import DayFocusCore

@Suite("ObsidianVaultDetector")
struct ObsidianVaultDetectorTests {
    @Test("Detects enclosing .obsidian Vault for nested folders and single .md files")
    func detectsParentVault() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("vault-detect-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let vaultRoot = root.appendingPathComponent("MySecondBrain", isDirectory: true)
        let obsidianDir = vaultRoot.appendingPathComponent(".obsidian", isDirectory: true)
        let nestedDir = vaultRoot.appendingPathComponent("Daily/2026/Dump", isDirectory: true)
        try FileManager.default.createDirectory(at: obsidianDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: nestedDir, withIntermediateDirectories: true)

        let detectedFromFolder = ObsidianVaultDetector.detectVault(containing: nestedDir.path)
        #expect(detectedFromFolder?.vaultName == "MySecondBrain")

        let mdFile = nestedDir.appendingPathComponent("Inbox.md")
        try "# Inbox".write(to: mdFile, atomically: true, encoding: .utf8)
        let detectedFromFile = ObsidianVaultDetector.detectVault(containing: mdFile.path)
        #expect(detectedFromFile?.vaultName == "MySecondBrain")

        let plainFolder = root.appendingPathComponent("PlainNotes", isDirectory: true)
        try FileManager.default.createDirectory(at: plainFolder, withIntermediateDirectories: true)
        #expect(ObsidianVaultDetector.detectVault(containing: plainFolder.path) == nil)
    }
}

@Suite("MarkdownDocumentCodec")
struct MarkdownDocumentCodecTests {
    @Test("Round-trips Big 3, Tasks, multi-line Notes while preserving custom frontmatter and extra sections")
    func preservesCustomSections() {
        let existingNote = """
        ---
        date: 2026-12-14
        tags: [daily, inbox]
        ---

        # 我的每日收集箱

        ## Big 3
        - [x] 打磨展开动画
        - [ ] 完成 Markdown 双向同步

        ## Tasks
        - [ ] 检查快捷键冲突 `11:20`

        ## Notes
        - `09:30` 只保留一份纯 Markdown
          支持外部编辑器直接编辑

        ## Journal
        今天想明白了一件事：[[少即是多]]。
        """

        let parsed = MarkdownDocumentCodec.parse(existingNote, fallbackDateKey: "2026-12-14")
        #expect(parsed.dateKey == "2026-12-14")
        #expect(parsed.big3Items.count == 2)
        #expect(parsed.big3Items[0].text == "打磨展开动画")
        #expect(parsed.big3Items[0].isDone == true)
        #expect(parsed.big3Items[1].text == "完成 Markdown 双向同步")

        let tasks = parsed.inbox.filter { $0.kind == .todo }
        let notes = parsed.inbox.filter { $0.kind == .note }
        #expect(tasks.count == 1)
        #expect(tasks[0].text == "检查快捷键冲突")
        #expect(notes.count == 1)
        #expect(notes[0].text == "只保留一份纯 Markdown\n支持外部编辑器直接编辑")
        #expect(parsed.extraTrailingContent?.contains("## Journal") == true)
        #expect(parsed.extraTrailingContent?.contains("[[少即是多]]") == true)

        let rendered = MarkdownDocumentCodec.render(parsed)
        #expect(rendered.contains("tags: [daily, inbox]"))
        #expect(rendered.contains("# 我的每日收集箱"))
        #expect(rendered.contains("## Journal"))
        #expect(rendered.contains("[[少即是多]]"))
    }

    @Test("Renders DayFocus metadata by default and parses both day-focus and legacy today-dump documents")
    func rendersDayFocusAndParsesLegacyTodayDump() {
        let day = ParsedMarkdownDay(
            dateKey: "2026-12-14",
            big3Items: [Big3Item(text: "核心事项")],
            inbox: [InboxItem(kind: .todo, text: "一条待办")]
        )
        let rendered = MarkdownDocumentCodec.render(day)
        #expect(rendered.contains("type: day-focus"))
        #expect(rendered.contains("# DayFocus · 2026-12-14"))

        let parsedCurrent = MarkdownDocumentCodec.parse(rendered, fallbackDateKey: "2026-12-14")
        #expect(parsedCurrent.big3Items.map(\.text) == ["核心事项"])
        #expect(parsedCurrent.inbox.map(\.text) == ["一条待办"])

        let legacyMarkdown = """
        ---
        date: 2026-12-14
        type: today-dump
        ---

        # Today Dump · 2026-12-14

        ## Big 3
        - [ ] 历史核心事项

        ## Tasks
        - [ ] 历史待办 `09:00`

        ## Notes
        - `09:10` 历史闪念
        """
        let parsedLegacy = MarkdownDocumentCodec.parse(legacyMarkdown, fallbackDateKey: "2026-12-14")
        #expect(parsedLegacy.dateKey == "2026-12-14")
        #expect(parsedLegacy.frontmatterBlock?.contains("type: today-dump") == true)
        #expect(parsedLegacy.big3Items.map(\.text) == ["历史核心事项"])
        #expect(parsedLegacy.inbox.map(\.text) == ["历史待办", "历史闪念"])

        let renderedRoutines = RoutineDocumentCodec.render([RoutineItem(text: "晨间复盘")])
        #expect(renderedRoutines.contains("type: day-focus-routines"))
    }
}
