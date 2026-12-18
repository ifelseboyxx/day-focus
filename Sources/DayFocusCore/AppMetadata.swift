import Foundation

public enum AppMetadata {
    public static let appName = "DayFocus"
    public static let executableName = "DayFocus"
    public static let bundleIdentifier = "com.ifelseboyxx.dayfocus"
    public static let directoryWatcherQueueLabel = "com.ifelseboyxx.dayfocus.directory-watcher"
    public static let settingsDirectoryName = "DayFocus"
    public static let markdownDocumentType = "day-focus"
    public static let routineDocumentType = "day-focus-routines"
    /// GitHub Releases latest endpoint; forks can set nil to disable outbound update checks.
    public static let latestReleaseURL: URL? = URL(
        string: "https://api.github.com/repos/ifelseboyxx/day-focus/releases/latest"
    )
    public static let repositoryURL = URL(string: "https://github.com/ifelseboyxx/day-focus")!
    public static let releasesURL = URL(string: "https://github.com/ifelseboyxx/day-focus/releases")!
    public static let issuesURL = URL(string: "https://github.com/ifelseboyxx/day-focus/issues")!
    public static let copyrightText = "Copyright © 2026 DayFocus Contributors"
}
