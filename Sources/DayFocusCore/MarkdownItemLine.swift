import Foundation

/// One Big 3, Task, or Note line taken apart, so a single field can change while the rest stays as written.
struct MarkdownItemLine: Equatable, Sendable {
    static let openMark: Character = " "
    static let doneMark: Character = "x"
    private static let tabWidth = 4

    var indent = ""
    /// `nil` for a bare paragraph under `## Notes`.
    var bullet: String? = "-"
    /// Checkbox state; `nil` for a plain bullet or paragraph.
    var mark: Character?
    var text: String
    var reminder: ReminderTime?
    var stamp: String?
    var blockID: String?

    var isDone: Bool {
        mark == "x" || mark == "X"
    }

    // MARK: - Parsing

    /// `[/]` (in progress) counts as open. Other custom statuses such as `[-]` belong to the user's own workflow.
    private static let taskRegex = try? NSRegularExpression(pattern: "^([-*])\\s*\\[([ xX/])\\]\\s*(.+)$")
    private static let plainBulletRegex = try? NSRegularExpression(pattern: "^([-*])\\s+(?!\\[.\\](?:\\s|$))(.+)$")
    private static let bulletRegex = try? NSRegularExpression(pattern: "^([-*])\\s+(.+)$")
    private static let leadingStampRegex = try? NSRegularExpression(pattern: "^`(\\d{2}:\\d{2})`\\s*(.*)$")
    private static let trailingStampRegex = try? NSRegularExpression(pattern: "^(.*?)\\s+`(\\d{2}:\\d{2})`$")
    private static let blockIDRegex = try? NSRegularExpression(pattern: "^(.*?)\\s+\\^([A-Za-z0-9-]+)$")
    private static let structuralRegex = try? NSRegularExpression(
        pattern: "^(?:#{1,6}\\s|\\||>|<|!\\[\\[|%%|\\$\\$|```|~~~|(?:[-*_]\\s*){3,}$)"
    )
    private static let checkboxRegex = try? NSRegularExpression(pattern: "^(\\s*[-*]\\s*\\[).(\\].*)$", options: [.dotMatchesLineSeparators])

    static func task(_ line: String, dateKey: String) -> MarkdownItemLine? {
        let body = line.trimmingCharacters(in: .whitespacesAndNewlines)
        var item: MarkdownItemLine
        if let parts = captures(taskRegex, in: body) {
            item = MarkdownItemLine(bullet: parts[0], mark: parts[1].first, text: parts[2])
        } else if let parts = captures(plainBulletRegex, in: body), !isPlaceholder(parts[1]) {
            item = MarkdownItemLine(bullet: parts[0], text: parts[1])
        } else {
            return nil
        }
        item.indent = leadingWhitespace(of: line)

        if let parts = captures(blockIDRegex, in: item.text) {
            item.text = parts[0]
            item.blockID = parts[1]
        }
        item.takeTrailingStamp()
        let extracted = ReminderTime.extractAtToken(from: item.text)
        item.text = extracted.text
        item.reminder = extracted.reminder?.normalized(relativeTo: dateKey)
        if item.stamp == nil {
            item.takeTrailingStamp()
        }
        return item.text.isEmpty ? nil : item
    }

    static func note(_ line: String) -> MarkdownItemLine? {
        let body = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard captures(structuralRegex, in: body) == nil else { return nil }

        var item = MarkdownItemLine(bullet: nil, text: body)
        if let parts = captures(bulletRegex, in: body) {
            item.bullet = parts[0]
            item.text = parts[1]
            if let stamped = captures(leadingStampRegex, in: item.text) {
                item.stamp = stamped[0]
                item.text = stamped[1]
            }
        }
        return item.text.isEmpty || isPlaceholder(item.text) ? nil : item
    }

    private mutating func takeTrailingStamp() {
        guard let parts = Self.captures(Self.trailingStampRegex, in: text) else { return }
        text = parts[0]
        stamp = parts[1]
    }

    // MARK: - Rendering

    func rendered(in section: DailySection, dateKey: String) -> String {
        let stampToken = stamp.map { "`\($0)`" }
        let blockToken = blockID.map { "^\($0)" }
        let parts: [String?] = switch section {
        case .notes:
            [bullet, stampToken, text, blockToken]
        case .big3, .tasks, .routines:
            [bullet ?? "-", mark.map { "[\($0)]" }, text, reminder?.markdownToken(relativeTo: dateKey), stampToken, blockToken]
        }
        return indent + parts.compactMap { $0 }.joined(separator: " ")
    }

    /// Swaps only the checkbox character, or returns nil when the line has no checkbox.
    static func settingMark(_ mark: Character, in line: String) -> String? {
        captures(checkboxRegex, in: line).map { "\($0[0])\(mark)\($0[1])" }
    }

    // MARK: - Helpers

    static func leadingWhitespace(of line: String) -> String {
        String(line.prefix { $0 == " " || $0 == "\t" })
    }

    static func indentWidth(of line: String) -> Int {
        leadingWhitespace(of: line).reduce(0) { width, character in
            character == "\t" ? width + tabWidth - width % tabWidth : width + 1
        }
    }

    private static func isPlaceholder(_ text: String) -> Bool {
        text.hasPrefix("_") && text.hasSuffix("_") && text.count >= 4
    }

    private static func captures(_ regex: NSRegularExpression?, in text: String) -> [String]? {
        guard let match = regex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (1..<max(1, match.numberOfRanges)).map { index in
            Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
        }
    }
}
