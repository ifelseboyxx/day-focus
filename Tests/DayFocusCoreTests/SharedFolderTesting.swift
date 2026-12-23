import Foundation
import Testing
@testable import DayFocusCore

struct SharedFolder {
    static let dateKey = "2026-12-23"

    let root: URL
    let notesDir: URL
    let settingsDir: URL
    var fileURL: URL { dayURL(Self.dateKey) }
    var routinesURL: URL { notesDir.appendingPathComponent("Routines/routines.md") }

    func dayURL(_ dateKey: String) -> URL { notesDir.appendingPathComponent("\(dateKey).md") }
    func read(_ url: URL? = nil) throws -> String { try String(contentsOf: url ?? fileURL, encoding: .utf8) }
    func writeInPlace(_ text: String, to url: URL? = nil) throws {
        try text.write(to: url ?? fileURL, atomically: false, encoding: .utf8)
    }
    func cleanUp() { try? FileManager.default.removeItem(at: root) }
}

/// A notes folder on disk that a store and "another editor" both write to.
@MainActor
protocol SharedFolderTesting {}

extension SharedFolderTesting {
    func makeFixture(_ content: String? = nil, routines: String? = nil) throws -> SharedFolder {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("day-focus-external-\(UUID().uuidString)", isDirectory: true)
        let fixture = SharedFolder(
            root: root,
            notesDir: root.appendingPathComponent("vault/notes", isDirectory: true),
            settingsDir: root.appendingPathComponent("settings", isDirectory: true)
        )
        try FileManager.default.createDirectory(at: fixture.notesDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: fixture.settingsDir, withIntermediateDirectories: true)
        if let content { try fixture.writeInPlace(content) }
        if let routines {
            try FileManager.default.createDirectory(at: fixture.routinesURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fixture.writeInPlace(routines, to: fixture.routinesURL)
        }
        return fixture
    }

    func noon(_ day: Int = 23) -> Date {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        return utc.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12))!
    }

    func makeStore(_ fixture: SharedFolder, midnightReset: Bool = true, now: (() -> Date)? = nil) -> DumpStore {
        let fixed = noon()
        return DumpStore(
            settingsDirectoryURL: fixture.settingsDir,
            initialSettings: AppSettings(
                timeZoneIdentifier: "UTC",
                midnightResetEnabled: midnightReset,
                storagePath: fixture.notesDir.path
            ),
            nowProvider: now ?? { fixed }
        )
    }

    /// Starts from the settings on disk, like a real launch. Without a saved folder that would be the user's own notes.
    func relaunch(_ fixture: SharedFolder, now: Date? = nil) throws -> DumpStore {
        let url = fixture.settingsDir.appendingPathComponent("settings.json")
        var saved = (try? JSONDecoder().decode(AppSettings.self, from: Data(contentsOf: url))) ?? AppSettings()
        saved.timeZoneIdentifier = "UTC"
        saved.storagePath = fixture.notesDir.path
        try JSONEncoder().encode(saved).write(to: url)
        let fixed = now ?? noon()
        return DumpStore(settingsDirectoryURL: fixture.settingsDir, nowProvider: { fixed })
    }

    func todo(_ text: String, in store: DumpStore) throws -> InboxItem {
        try #require(store.document.inbox.first { $0.text == text && $0.kind == .todo })
    }

    /// Waits for the folder watcher, giving up after two seconds.
    func eventually(_ condition: () -> Bool) async throws -> Bool {
        for _ in 0..<40 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }
}
