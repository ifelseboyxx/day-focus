import CryptoKit
import Foundation
import Security

/// The zipped app of a release, with the SHA-256 GitHub publishes for it.
public struct ReleasePackage: Equatable, Sendable {
    public let url: URL
    public let sha256: String

    public init(url: URL, sha256: String) {
        self.url = url
        self.sha256 = sha256
    }
}

/// A new version that was downloaded and checked, waiting to replace the running app.
public struct StagedUpdate: Equatable, Sendable {
    public let app: URL
    let workDirectory: URL
}

/// Downloads a new version, checks it, and puts it in place of the current app.
/// Nothing touches the installed app before every check has passed.
public enum UpdateInstaller {
    public enum Failure: Error, Equatable {
        case downloadFailed
        /// The file is not the one GitHub published, or not an intact DayFocus of that version.
        case notGenuine
        case needsNewerSystem
        case cannotReplace
    }

    /// False for apps run from a disk image or a folder the user cannot write to.
    public static func canReplace(_ app: URL) -> Bool {
        let files = FileManager.default
        return app.pathExtension == "app"
            && files.isWritableFile(atPath: app.path)
            && files.isWritableFile(atPath: app.deletingLastPathComponent().path)
    }

    public static func stage(
        _ package: ReleasePackage,
        version: String,
        replacing app: URL,
        session: URLSession = .shared,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> StagedUpdate {
        // On the app's own volume, so putting it in place is a rename that cannot stop halfway.
        guard let workDirectory = try? FileManager.default.url(
            for: .itemReplacementDirectory,
            in: .userDomainMask,
            appropriateFor: app,
            create: true
        ) else {
            throw Failure.cannotReplace
        }
        do {
            let archive = workDirectory.appendingPathComponent("update.zip")
            try await download(package.url, to: archive, session: session, onProgress: onProgress)
            guard try sha256(of: archive) == package.sha256.lowercased() else { throw Failure.notGenuine }

            let unpacked = workDirectory.appendingPathComponent("unpacked", isDirectory: true)
            try unzip(archive, into: unpacked)
            let contents = try FileManager.default.contentsOfDirectory(at: unpacked, includingPropertiesForKeys: nil)
            guard let newApp = contents.first(where: { $0.pathExtension == "app" }) else { throw Failure.notGenuine }
            try verify(newApp, version: version)
            try Task.checkCancellation()
            return StagedUpdate(app: newApp, workDirectory: workDirectory)
        } catch {
            try? FileManager.default.removeItem(at: workDirectory)
            throw error
        }
    }

    public static func install(_ update: StagedUpdate, over app: URL) throws {
        defer { discard(update) }
        do {
            _ = try FileManager.default.replaceItemAt(app, withItemAt: update.app, options: .usingNewMetadataOnly)
        } catch {
            throw Failure.cannotReplace
        }
    }

    public static func discard(_ update: StagedUpdate) {
        try? FileManager.default.removeItem(at: update.workDirectory)
    }

    // MARK: - Steps

    private static func download(
        _ url: URL,
        to destination: URL,
        session: URLSession,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws {
        do {
            let (file, response) = try await session.download(from: url, delegate: DownloadProgress(onProgress))
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw Failure.downloadFailed
            }
            try FileManager.default.moveItem(at: file, to: destination)
        } catch {
            try Task.checkCancellation()
            throw Failure.downloadFailed
        }
    }

    private static func sha256(of file: URL) throws -> String {
        let digest = SHA256.hash(data: try Data(contentsOf: file, options: .mappedIfSafe))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func unzip(_ archive: URL, into directory: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        process.arguments = ["-x", "-k", archive.path, directory.path]
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Failure.cannotReplace }
    }

    private static func verify(_ app: URL, version: String) throws {
        let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist"))
        guard info?["CFBundleIdentifier"] as? String == AppMetadata.bundleIdentifier,
              info?["CFBundleShortVersionString"] as? String == version else {
            throw Failure.notGenuine
        }
        try verifySignature(of: app)
        if let minimum = info?["LSMinimumSystemVersion"] as? String,
           UpdateChecker.isNewer(minimum, than: currentSystemVersion) {
            throw Failure.needsNewerSystem
        }
    }

    /// The seal must be intact. Once DayFocus ships with a Developer ID, updates must also come from that same team.
    private static func verifySignature(of app: URL) throws {
        var requirement: SecRequirement?
        if let team = runningTeamID() {
            let rule = "anchor apple generic and certificate leaf[subject.OU] = \"\(team)\""
            guard SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess else {
                throw Failure.notGenuine
            }
        }
        var code: SecStaticCode?
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode)
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess else {
            throw Failure.notGenuine
        }
    }

    private static func runningTeamID() -> String? {
        var code: SecCode?
        var staticCode: SecStaticCode?
        var info: CFDictionary?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode,
              SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess else {
            return nil
        }
        return (info as? [String: Any])?[kSecCodeInfoTeamIdentifier as String] as? String
    }

    private static var currentSystemVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }
}

/// `download(from:delegate:)` never calls the byte-count delegate methods, so this follows the task's own progress.
private final class DownloadProgress: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let report: @Sendable (Double) -> Void
    private var observation: NSKeyValueObservation?

    init(_ report: @escaping @Sendable (Double) -> Void) {
        self.report = report
    }

    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
        observation = task.progress.observe(\.fractionCompleted) { [report] progress, _ in
            report(progress.fractionCompleted)
        }
    }
}
