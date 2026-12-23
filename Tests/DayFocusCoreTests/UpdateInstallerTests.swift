import CryptoKit
import Foundation
import Testing
@testable import DayFocusCore

@Suite("UpdateInstaller")
struct UpdateInstallerTests {
    /// An installed 1.0.0 and a zipped, signed 2.0.0 in a folder of its own.
    private struct Fixture {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("dayfocus-update-\(UUID().uuidString)", isDirectory: true)
        var installed: URL { root.appendingPathComponent("Applications/DayFocus.app", isDirectory: true) }
        private var published: URL { root.appendingPathComponent("published/DayFocus.app", isDirectory: true) }

        init() throws {
            try makeApp(at: installed, version: "1.0.0")
        }

        func cleanUp() {
            try? FileManager.default.removeItem(at: root)
        }

        func publish(
            version: String = "2.0.0",
            bundleID: String = AppMetadata.bundleIdentifier,
            minimumSystem: String = "14.0",
            changeAfterSigning: Bool = false
        ) throws -> ReleasePackage {
            try makeApp(at: published, version: version, bundleID: bundleID, minimumSystem: minimumSystem)
            if changeAfterSigning {
                try "#!/bin/sh\necho changed\n".write(to: executable(in: published), atomically: true, encoding: .utf8)
            }
            let archive = root.appendingPathComponent("DayFocus.zip")
            try run("/usr/bin/ditto", ["-c", "-k", "--keepParent", published.path, archive.path])
            let digest = SHA256.hash(data: try Data(contentsOf: archive)).map { String(format: "%02x", $0) }.joined()
            return ReleasePackage(url: archive, sha256: digest)
        }

        func installedVersion() -> String? {
            NSDictionary(contentsOf: installed.appendingPathComponent("Contents/Info.plist"))?["CFBundleShortVersionString"] as? String
        }

        func stage(
            _ package: ReleasePackage,
            onProgress: @escaping @Sendable (Double) -> Void = { _ in }
        ) async throws -> StagedUpdate {
            try await UpdateInstaller.stage(package, version: "2.0.0", replacing: installed, onProgress: onProgress)
        }

        private func executable(in app: URL) -> URL {
            app.appendingPathComponent("Contents/MacOS/DayFocus")
        }

        private func makeApp(
            at app: URL,
            version: String,
            bundleID: String = AppMetadata.bundleIdentifier,
            minimumSystem: String = "14.0"
        ) throws {
            let files = FileManager.default
            try files.createDirectory(at: app.appendingPathComponent("Contents/MacOS"), withIntermediateDirectories: true)
            let info: NSDictionary = [
                "CFBundleExecutable": "DayFocus",
                "CFBundleIdentifier": bundleID,
                "CFBundlePackageType": "APPL",
                "CFBundleShortVersionString": version,
                "LSMinimumSystemVersion": minimumSystem
            ]
            try info.write(to: app.appendingPathComponent("Contents/Info.plist"))
            try "#!/bin/sh\necho \(version)\n".write(to: executable(in: app), atomically: true, encoding: .utf8)
            try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable(in: app).path)
            try run("/usr/bin/codesign", ["--force", "--sign", "-", app.path])
        }

        private func run(_ tool: String, _ arguments: [String]) throws {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: tool)
            process.arguments = arguments
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            try #require(process.terminationStatus == 0)
        }
    }

    @Test("A checked update replaces the installed app and leaves no files behind")
    func installsCheckedUpdate() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }

        let update = try await fixture.stage(fixture.publish())
        #expect(fixture.installedVersion() == "1.0.0")

        try UpdateInstaller.install(update, over: fixture.installed)
        #expect(fixture.installedVersion() == "2.0.0")
        #expect(!FileManager.default.fileExists(atPath: update.workDirectory.path))
    }

    @Test("A file that differs from the published checksum is refused")
    func refusesWrongChecksum() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let package = try fixture.publish()
        let other = ReleasePackage(url: package.url, sha256: String(repeating: "0", count: 64))

        UpdateInstaller.discard(try await fixture.stage(package))
        await #expect(throws: UpdateInstaller.Failure.notGenuine) { try await fixture.stage(other) }
        #expect(fixture.installedVersion() == "1.0.0")
    }

    @Test("A package that is not an intact DayFocus of the announced version is refused")
    func refusesWrongContents() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        UpdateInstaller.discard(try await fixture.stage(fixture.publish()))

        let wrong = [
            { try fixture.publish(version: "1.9.0") },
            { try fixture.publish(bundleID: "com.example.other") },
            { try fixture.publish(changeAfterSigning: true) }
        ]
        for publish in wrong {
            let package = try publish()
            await #expect(throws: UpdateInstaller.Failure.notGenuine) { try await fixture.stage(package) }
        }
        #expect(fixture.installedVersion() == "1.0.0")
    }

    @Test("An update that this macOS cannot open is refused")
    func refusesUpdateForNewerSystem() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        UpdateInstaller.discard(try await fixture.stage(fixture.publish()))

        let package = try fixture.publish(minimumSystem: "99.0")
        await #expect(throws: UpdateInstaller.Failure.needsNewerSystem) { try await fixture.stage(package) }
        #expect(fixture.installedVersion() == "1.0.0")
    }

    @Test("A download that fails leaves the installed app alone")
    func reportsFailedDownload() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let package = try fixture.publish()
        UpdateInstaller.discard(try await fixture.stage(package))

        try FileManager.default.removeItem(at: package.url)
        await #expect(throws: UpdateInstaller.Failure.downloadFailed) { try await fixture.stage(package) }
        #expect(fixture.installedVersion() == "1.0.0")
    }

    @Test("Only an app in a folder the user can write to is replaceable")
    func knowsWhetherAppIsReplaceable() throws {
        let fixture = try Fixture()
        let folder = fixture.installed.deletingLastPathComponent()
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
            fixture.cleanUp()
        }

        #expect(UpdateInstaller.canReplace(fixture.installed))
        #expect(!UpdateInstaller.canReplace(folder))
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder.path)
        #expect(!UpdateInstaller.canReplace(fixture.installed))
    }
}
