import Foundation
import Testing
@testable import DayFocusCore

@Suite("AppMetadata")
struct AppMetadataTests {
    @Test("Exposes DayFocus app metadata and configured release endpoint")
    func metadataDefaults() {
        #expect(AppMetadata.appName == "DayFocus")
        #expect(AppMetadata.executableName == "DayFocus")
        #expect(AppMetadata.bundleIdentifier == "com.ifelseboyxx.dayfocus")
        #expect(AppMetadata.directoryWatcherQueueLabel == "com.ifelseboyxx.dayfocus.directory-watcher")
        #expect(AppMetadata.settingsDirectoryName == "DayFocus")
        #expect(AppMetadata.markdownDocumentType == "day-focus")
        #expect(AppMetadata.routineDocumentType == "day-focus-routines")
        #expect(
            AppMetadata.latestReleaseURL?.absoluteString
                == "https://api.github.com/repos/ifelseboyxx/day-focus/releases/latest"
        )
        #expect(AppSettings().hoverDwellMilliseconds == 60)
    }
}

@Suite("UpdateChecker")
struct UpdateCheckerTests {
    @Test("Reports configured endpoint by default and rejects nil endpoint override")
    func configuredEndpointAndNilGuard() async {
        #expect(UpdateChecker.isConfigured == true)
        #expect(UpdateChecker.latestReleaseURL == AppMetadata.latestReleaseURL)
        await #expect(throws: UpdateChecker.CheckError.unconfigured) {
            try await UpdateChecker.fetchLatestRelease(currentVersion: "1.0.0", endpointURL: nil)
        }
    }

    @Test("Compares dotted versions numerically, ignoring a v prefix")
    func versionComparison() {
        #expect(UpdateChecker.isNewer("v0.1.3", than: "0.1.2"))
        #expect(UpdateChecker.isNewer("0.1.10", than: "0.1.9"))
        #expect(UpdateChecker.isNewer("1.0", than: "0.9.9"))
        #expect(UpdateChecker.isNewer("0.2.0-beta", than: "0.1.9"))
        #expect(!UpdateChecker.isNewer("0.1.2", than: "0.1.2"))
        #expect(!UpdateChecker.isNewer("v0.1.2", than: "0.1.3"))
        #expect(!UpdateChecker.isNewer("0.1", than: "0.1.0"))
        #expect(!UpdateChecker.isNewer("garbage", than: "0.1.0"))
    }

    @Test("Parses the GitHub latest-release payload and picks the DMG")
    func parsesRelease() throws {
        let json = """
        {"tag_name":"v0.1.3","html_url":"https://example.com/releases/tag/v0.1.3",
         "body":"中文说明\\n\\n---\\n\\nEnglish notes","draft":false,"prerelease":false,
         "assets":[{"name":"DayFocus-0.1.3-macOS-arm64.zip","browser_download_url":"https://example.com/a.zip"},
                   {"name":"DayFocus-0.1.3-macOS-arm64.dmg","browser_download_url":"https://example.com/a.dmg"}]}
        """
        let release = try UpdateChecker.parseRelease(Data(json.utf8))
        #expect(release.version == "0.1.3")
        #expect(release.dmgURL?.absoluteString == "https://example.com/a.dmg")
        #expect(release.localizedNotes(for: .zhHans) == "中文说明")
        #expect(release.localizedNotes(for: .en) == "English notes")
        #expect(throws: UpdateChecker.CheckError.malformed) { try UpdateChecker.parseRelease(Data("{}".utf8)) }
    }
}
