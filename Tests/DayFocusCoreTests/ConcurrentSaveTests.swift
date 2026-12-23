import Foundation
import Testing
@testable import DayFocusCore

/// Another editor saving the same file at the same moment, down to the instant the file is empty.
@MainActor
@Suite("Concurrent saves")
struct ConcurrentSaveTests: SharedFolderTesting {
    @Test("A change made while another editor has the file emptied waits for that save and keeps both", arguments: [0, 150])
    func waitsForInPlaceSave(emptiedFor milliseconds: Int) async throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let editor = try FileHandle(forWritingTo: fixture.fileURL)
        try editor.truncate(atOffset: 0)
        try await Task.sleep(for: .milliseconds(milliseconds))

        store.toggleInboxTodo(try todo("A", in: store).id)
        store.capture("C")
        try await Task.sleep(for: .milliseconds(20))
        try editor.write(contentsOf: Data("## Tasks\n- [ ] A\n- [ ] B\n".utf8))
        try editor.close()

        #expect(try await eventually { store.document.inbox.map(\.text) == ["A", "B", "C"] })
        #expect(try await eventually { (try? fixture.read()) == "## Tasks\n- [x] A\n- [ ] B\n- [ ] C `12:00`\n" })
    }

    @Test("A note emptied for good is accepted as empty")
    func acceptsEmptiedNote() async throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("")
        #expect(try await eventually { store.document.inbox.isEmpty })
        #expect(try fixture.read().isEmpty)
    }

    @Test("Replacing a file that changed since it was read puts the newer version back")
    func replaceNoticesNewerVersion() throws {
        let fixture = try makeFixture("read")
        defer { fixture.cleanUp() }
        let url = fixture.fileURL

        #expect(try SharedMarkdownFile.replace(url, with: "ours", ifStill: Data("read".utf8)))
        #expect(try fixture.read() == "ours")

        try fixture.writeInPlace("theirs")
        #expect(try !SharedMarkdownFile.replace(url, with: "ours again", ifStill: Data("ours".utf8)))
        #expect(try fixture.read() == "theirs")
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.notesDir.path) == [url.lastPathComponent])
    }

    @Test("The other editor's last save wins however closely it competes with ours")
    func lastExternalSaveSurvives() async throws {
        let fixture = try makeFixture("start")
        defer { fixture.cleanUp() }
        let url = fixture.fileURL
        for round in 0..<200 {
            try "base \(round)".write(to: url, atomically: true, encoding: .utf8)
            let known = try Data(contentsOf: url)
            let editor = Task.detached {
                for save in 0..<3 {
                    usleep(UInt32.random(in: 5...40))
                    try "save \(save)".write(to: url, atomically: true, encoding: .utf8)
                }
            }
            _ = try SharedMarkdownFile.replace(url, with: "ours", ifStill: known)
            try await editor.value
            #expect(try fixture.read() == "save 2")
        }
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.notesDir.path) == [url.lastPathComponent])
    }

    @Test("A file that appears between looking and creating is not overwritten")
    func creatingNoticesNewFile() throws {
        let fixture = try makeFixture("theirs")
        defer { fixture.cleanUp() }
        #expect(try !SharedMarkdownFile.replace(fixture.fileURL, with: "ours", ifStill: nil))
        #expect(try fixture.read() == "theirs")
    }

    @Test("Saving keeps what the file system knows about a note: its creation date, tags, link, and byte order mark")
    func savingKeepsFileAttributes() throws {
        let fixture = try makeFixture()
        defer { fixture.cleanUp() }
        let created = Date(timeIntervalSince1970: 1_600_000_000)
        let real = fixture.root.appendingPathComponent("elsewhere.md")
        try (Data([0xEF, 0xBB, 0xBF]) + Data("## Tasks\n- [ ] A\n".utf8)).write(to: real)
        try FileManager.default.setAttributes([.creationDate: created], ofItemAtPath: real.path)
        try FileManager.default.createSymbolicLink(at: fixture.fileURL, withDestinationURL: real)
        let store = makeStore(fixture)

        store.toggleInboxTodo(try todo("A", in: store).id)
        #expect(try Data(contentsOf: real) == Data([0xEF, 0xBB, 0xBF]) + Data("## Tasks\n- [x] A\n".utf8))
        #expect(try FileManager.default.attributesOfItem(atPath: real.path)[.creationDate] as? Date == created)
        #expect(try FileManager.default.destinationOfSymbolicLink(atPath: fixture.fileURL.path) == real.path)
    }

    @Test("A change in how accents are encoded counts as a change")
    func unicodeFormIsKept() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A\n\n## Journal\ncaf\u{E9}\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] A\n\n## Journal\ncafe\u{301}\n")
        store.toggleInboxTodo(try todo("A", in: store).id)
        #expect(try Data(contentsOf: fixture.fileURL) == Data("## Tasks\n- [x] A\n\n## Journal\ncafe\u{301}\n".utf8))
    }

    // MARK: - Which row is which

    @Test("Ticking one of two same-text tasks while the other is reworded elsewhere ticks the right one")
    func sameTextReworded() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] buy milk\n- [ ] buy milk\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] buy oat milk\n- [ ] buy milk\n")
        store.toggleInboxTodo(store.document.inbox[1].id)
        #expect(try fixture.read() == "## Tasks\n- [ ] buy oat milk\n- [x] buy milk\n")
    }

    @Test("Ticking one of two same-text tasks while the other is deleted elsewhere brings nothing back", arguments: [0, 1])
    func sameTextDeleted(ticked: Int) throws {
        let fixture = try makeFixture("## Tasks\n- [ ] buy milk\n- [ ] buy milk\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] buy milk\n")
        store.toggleInboxTodo(store.document.inbox[ticked].id)
        #expect(try fixture.read() == "## Tasks\n- [x] buy milk\n")
    }

    @Test("Same-text tasks are told apart by position even when rows above them go away")
    func sameTextAfterRowsAbove() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] X\n- [ ] buy milk\n- [ ] Y\n- [ ] buy milk\n- [ ] Z\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] buy oat milk\n- [ ] Y\n- [ ] buy milk\n- [ ] Z\n")
        store.toggleInboxTodo(store.document.inbox[3].id)
        #expect(try fixture.read() == "## Tasks\n- [ ] buy oat milk\n- [ ] Y\n- [x] buy milk\n- [ ] Z\n")
    }

    @Test("A block ID says which row is which")
    func blockIDDecides() throws {
        let fixture = try makeFixture("## Tasks\n- [ ] A ^a\n- [ ] A ^b\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] A ^b\n- [ ] A ^a\n")
        store.toggleInboxTodo(store.document.inbox[0].id)
        #expect(try fixture.read() == "## Tasks\n- [ ] A ^b\n- [x] A ^a\n")
    }

    @Test("A task moved to Big 3 elsewhere and ticked here stays one item", arguments: ["", " ^id"])
    func movedAcrossSections(blockID: String) throws {
        let fixture = try makeFixture("## Big 3\n\n## Tasks\n- [ ] A\(blockID)\n- [ ] B\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)
        let a = try todo("A", in: store).id

        try fixture.writeInPlace("## Big 3\n- [ ] A\(blockID)\n\n## Tasks\n- [ ] B\n")
        store.toggleInboxTodo(a)
        #expect(try fixture.read() == "## Big 3\n- [x] A\(blockID)\n\n## Tasks\n- [ ] B\n")
        #expect(store.document.big3Items.map(\.id) == [a])
        #expect(store.document.inbox.map(\.text) == ["B"])
    }

    @Test("A Big 3 moved to Tasks elsewhere keeps its reminder set here")
    func movedOutOfBig3() throws {
        let fixture = try makeFixture("## Big 3\n- [ ] A\n\n## Tasks\n- [ ] B\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Big 3\n\n## Tasks\n- [ ] B\n- [ ] A\n")
        store.setBig3Reminder(id: store.document.big3Items[0].id, time: ReminderTime(hour: 15, minute: 0))
        #expect(try fixture.read() == "## Big 3\n\n## Tasks\n- [ ] B\n- [ ] A @15:00\n")
        #expect(store.document.big3Items.isEmpty)
    }

    @Test("The same task created on both sides keeps the reminder either side gave it", arguments: [
        ("Call Bob", "Call Bob @15:00"), ("Call Bob @15:00", "Call Bob")
    ])
    func createdOnBothSides(there: String, here: String) throws {
        let fixture = try makeFixture("## Tasks\n")
        defer { fixture.cleanUp() }
        let store = makeStore(fixture)

        try fixture.writeInPlace("## Tasks\n- [ ] \(there)\n")
        store.capture(here)
        #expect(try fixture.read() == "## Tasks\n- [ ] Call Bob @15:00\n")
    }

    @Test("Examples inside a longer outer fence are not tasks", arguments: ["`", "~"])
    func longerOuterFence(mark: String) throws {
        let outer = String(repeating: mark, count: 4), inner = String(repeating: mark, count: 3)
        let text = "## Tasks\n- [ ] A\n\n\(outer)md\n\(inner)\n- [ ] example\n\(inner)\n- [ ] example 2\n\(outer)\n- [ ] B\n"
        let fixture = try makeFixture(text)
        defer { fixture.cleanUp() }
        #expect(makeStore(fixture).document.inbox.map(\.text) == ["A", "B"])
    }

    @Test("Triple backticks around words on one line do not open a block")
    func inlineTripleBackticks() throws {
        let fixture = try makeFixture("## Tasks\n```inline```\n- [ ] A\n```\ncode\n```\n")
        defer { fixture.cleanUp() }
        #expect(makeStore(fixture).document.inbox.map(\.text) == ["A"])
    }
}
