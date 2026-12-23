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

    @Test("Offers the zip for in-app updates only when GitHub lists its checksum")
    func parsesPackageWithChecksum() throws {
        func package(digest: String) throws -> ReleasePackage? {
            let json = """
            {"tag_name":"v2.0.0","html_url":"https://example.com/v2.0.0","assets":[
             {"name":"DayFocus.dmg","browser_download_url":"https://example.com/a.dmg","digest":"sha256:dd"},
             {"name":"DayFocus.zip","browser_download_url":"https://example.com/a.zip"\(digest)}]}
            """
            return try UpdateChecker.parseRelease(Data(json.utf8)).package
        }
        let url = try #require(URL(string: "https://example.com/a.zip"))
        #expect(try package(digest: #","digest":"sha256:ab12""#) == ReleasePackage(url: url, sha256: "ab12"))
        #expect(try package(digest: "") == nil)
        #expect(try package(digest: #","digest":null"#) == nil)
        #expect(try package(digest: #","digest":"md5:ab12""#) == nil)
    }

    @Test("In-app update notes leave out the help for installing by hand")
    func changesLeaveOutInstallHelp() {
        let release = AppRelease(
            version: "2.0.0",
            pageURL: AppMetadata.releasesURL,
            dmgURL: nil,
            notes: "### 新增\n- 主题\n\n### 首次安装说明\n- 执行 `xattr -cr /Applications/DayFocus.app`。"
        )
        #expect(release.localizedSections(for: .zhHans).map(\.title) == ["新增", "首次安装说明"])
        #expect(release.localizedChanges(for: .zhHans).map(\.title) == ["新增"])
    }

    @Test("Parses bilingual markdown release notes into clean localized sections")
    func parsesStructuredLocalizedReleaseNotes() {
        let body = """
        ### 新增

        - 新增 **5 套自适应主题**与外观切换。
        - 支持日历提醒选择，详见 [文档](https://example.com/docs)。

        ### 首次安装说明
        > 如系统提示无法验证，可在终端执行 `xattr -cr /Applications/DayFocus.app`。

        ---

        ### Added

        - Add **5 adaptive themes** and appearance switcher.
          Includes Light, Dark, and System modes.

        ### Fixed
        - Fix `AboutPanel` theme sync.
        """
        let release = AppRelease(
            version: "1.1.1",
            pageURL: URL(string: "https://example.com/releases/v1.1.1")!,
            dmgURL: nil,
            notes: body
        )

        let zhSections = release.localizedSections(for: .zhHans)
        #expect(zhSections.count == 2)
        #expect(zhSections[0].title == "新增")
        #expect(zhSections[0].items == [
            "新增 5 套自适应主题与外观切换。",
            "支持日历提醒选择，详见 文档。"
        ])
        #expect(zhSections[1].title == "首次安装说明")
        #expect(zhSections[1].items == [
            "如系统提示无法验证，可在终端执行 xattr -cr /Applications/DayFocus.app。"
        ])

        let enSections = release.localizedSections(for: .en)
        #expect(enSections.count == 2)
        #expect(enSections[0].title == "Added")
        #expect(enSections[0].items == [
            "Add 5 adaptive themes and appearance switcher. Includes Light, Dark, and System modes."
        ])
        #expect(enSections[1].title == "Fixed")
        #expect(enSections[1].items == ["Fix AboutPanel theme sync."])
    }
}
