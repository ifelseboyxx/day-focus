import Foundation

/// A published GitHub release of DayFocus.
public struct AppRelease: Equatable, Sendable {
    /// Version without the leading "v", e.g. "0.1.3".
    public let version: String
    public let pageURL: URL
    /// Direct download of the macOS DMG, when the release has one.
    public let dmgURL: URL?
    /// What DayFocus installs by itself. Nil when GitHub lists no checksum to verify the file against.
    public let package: ReleasePackage?
    public let notes: String

    public init(version: String, pageURL: URL, dmgURL: URL?, package: ReleasePackage? = nil, notes: String) {
        self.version = version
        self.pageURL = pageURL
        self.dmgURL = dmgURL
        self.package = package
        self.notes = notes
    }

    /// Release notes are written Chinese first, then English, split by a standalone `---` line.
    public func localizedNotes(for lang: ResolvedLanguage) -> String {
        let normalized = notes
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        if let separatorIndex = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) {
            let firstHalf = lines[..<separatorIndex].joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let secondHalf = lines[(separatorIndex + 1)...].joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !firstHalf.isEmpty && !secondHalf.isEmpty {
                return lang == .en ? secondHalf : firstHalf
            }
            return firstHalf.isEmpty ? secondHalf : firstHalf
        }
        return normalized.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func localizedSections(for lang: ResolvedLanguage) -> [ReleaseNoteSection] {
        ReleaseNotesParser.parse(localizedNotes(for: lang))
    }

    /// Leaves out the first-launch help the release workflow appends, which only applies to installing by hand.
    public func localizedChanges(for lang: ResolvedLanguage) -> [ReleaseNoteSection] {
        localizedSections(for: lang).filter { section in
            !section.items.contains { $0.contains("xattr -cr") }
        }
    }
}

public struct ReleaseNoteSection: Equatable, Sendable {
    public let title: String?
    public let items: [String]

    public init(title: String?, items: [String]) {
        self.title = title
        self.items = items
    }
}

public enum ReleaseNotesParser {
    public static func parse(_ markdown: String) -> [ReleaseNoteSection] {
        let normalized = markdown
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        var sections: [ReleaseNoteSection] = []
        var currentTitle: String?
        var currentItems: [String] = []
        var inCodeFence = false

        func flushSection() {
            if !currentItems.isEmpty {
                sections.append(ReleaseNoteSection(title: currentTitle, items: currentItems))
                currentItems = []
            }
        }

        for rawLine in normalized.components(separatedBy: "\n") {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") {
                inCodeFence.toggle()
                continue
            }
            if trimmed.isEmpty {
                continue
            }
            if inCodeFence {
                currentItems.append(trimmed)
                continue
            }
            if trimmed == "---" || trimmed == "***" {
                continue
            }
            if let heading = parseHeading(trimmed) {
                flushSection()
                currentTitle = cleanInlineMarkdown(heading)
                continue
            }
            if let bullet = parseBullet(trimmed) {
                let cleaned = cleanInlineMarkdown(bullet)
                if !cleaned.isEmpty {
                    currentItems.append(cleaned)
                }
                continue
            }

            let isContinuation = (rawLine.hasPrefix("  ") || rawLine.hasPrefix("\t")) && !currentItems.isEmpty
            let paragraph = stripBlockquotePrefix(trimmed)
            let cleaned = cleanInlineMarkdown(paragraph)
            guard !cleaned.isEmpty else { continue }
            if isContinuation {
                currentItems[currentItems.count - 1] += " " + cleaned
            } else {
                currentItems.append(cleaned)
            }
        }

        flushSection()
        return sections
    }

    private static func parseHeading(_ line: String) -> String? {
        guard line.first == "#" else { return nil }
        let hashes = line.prefix { $0 == "#" }
        guard hashes.count <= 6 else { return nil }
        let rest = line.dropFirst(hashes.count)
        guard rest.first == " " || rest.first == "\t" else { return nil }
        let title = rest.trimmingCharacters(in: .whitespaces)
        return title.isEmpty ? nil : title
    }

    private static func parseBullet(_ line: String) -> String? {
        for prefix in ["- ", "* ", "• ", "+ "] {
            if line.hasPrefix(prefix) {
                return String(line.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
            }
        }
        let digits = line.prefix { $0.isNumber }
        if !digits.isEmpty {
            let afterDigits = line.dropFirst(digits.count)
            if afterDigits.hasPrefix(". ") {
                return String(afterDigits.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }

    private static func stripBlockquotePrefix(_ line: String) -> String {
        var result = line
        while result.hasPrefix(">") {
            result = String(result.dropFirst()).trimmingCharacters(in: .whitespaces)
        }
        return result
    }

    static func cleanInlineMarkdown(_ text: String) -> String {
        var output = replaceMarkdownLinks(in: text)
        output = output.replacingOccurrences(of: "**", with: "")
        output = output.replacingOccurrences(of: "__", with: "")
        output = output.replacingOccurrences(of: "`", with: "")
        return output.trimmingCharacters(in: .whitespaces)
    }

    private static let markdownLinkRegex = try? NSRegularExpression(pattern: #"\[([^\]]+)\]\(([^)]+)\)"#)

    private static func replaceMarkdownLinks(in text: String) -> String {
        guard let regex = markdownLinkRegex else {
            return text
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: "$1")
    }
}

public enum UpdateChecker {
    public static var latestReleaseURL: URL? { AppMetadata.latestReleaseURL }
    public static var isConfigured: Bool { latestReleaseURL != nil }

    public enum CheckError: Error, Equatable {
        case unconfigured
        case badResponse(Int)
        case malformed
    }

    /// True when `candidate` is a strictly higher dotted version than `current` ("v" prefixes allowed).
    public static func isNewer(_ candidate: String, than current: String) -> Bool {
        let a = components(candidate)
        let b = components(current)
        guard !a.isEmpty else { return false }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    private static func components(_ version: String) -> [Int] {
        var v = version.trimmingCharacters(in: .whitespacesAndNewlines)
        if v.first == "v" || v.first == "V" { v.removeFirst() }
        // Ignore pre-release / build suffixes such as "0.2.0-beta".
        let core = v.split(whereSeparator: { $0 == "-" || $0 == "+" }).first.map(String.init) ?? v
        return core.split(separator: ".").compactMap { Int($0) }
    }

    /// Parses the GitHub `releases/latest` JSON.
    public static func parseRelease(_ data: Data) throws -> AppRelease {
        struct Payload: Decodable {
            struct Asset: Decodable {
                let name: String
                let browser_download_url: URL
                let digest: String?
            }
            let tag_name: String
            let html_url: URL
            let body: String?
            let assets: [Asset]
            let draft: Bool?
            let prerelease: Bool?
        }
        guard let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            throw CheckError.malformed
        }
        var version = payload.tag_name
        if version.first == "v" || version.first == "V" { version.removeFirst() }
        let dmg = payload.assets.first { $0.name.lowercased().hasSuffix(".dmg") }?.browser_download_url
        let zip = payload.assets.first { $0.name.lowercased().hasSuffix(".zip") }
        let digestPrefix = "sha256:"
        let package = zip.flatMap { asset -> ReleasePackage? in
            guard let digest = asset.digest, digest.hasPrefix(digestPrefix) else { return nil }
            return ReleasePackage(url: asset.browser_download_url, sha256: String(digest.dropFirst(digestPrefix.count)))
        }
        return AppRelease(
            version: version,
            pageURL: payload.html_url,
            dmgURL: dmg,
            package: package,
            notes: payload.body ?? ""
        )
    }

    public static func fetchLatestRelease(
        currentVersion: String,
        endpointURL: URL? = UpdateChecker.latestReleaseURL,
        session: URLSession = .shared
    ) async throws -> AppRelease {
        guard let url = endpointURL else {
            throw CheckError.unconfigured
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("\(AppMetadata.executableName)/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw CheckError.badResponse(http.statusCode)
        }
        return try parseRelease(data)
    }
}
