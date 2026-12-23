import Foundation

public struct ParsedMarkdownDay: Equatable, Sendable {
    public var dateKey: String
    public var big3Items: [Big3Item]
    public var inbox: [InboxItem]
    /// The file these items were read from; empty for a day that has no file yet.
    public var layout: DailyMarkdownLayout

    public init(
        dateKey: String,
        big3Items: [Big3Item] = [],
        inbox: [InboxItem] = [],
        layout: DailyMarkdownLayout = DailyMarkdownLayout()
    ) {
        self.dateKey = dateKey
        self.big3Items = Array(big3Items.prefix(DumpDocument.big3Limit))
        self.inbox = inbox
        self.layout = layout
    }
}

public enum MarkdownDocumentCodec {
    public static func parse(
        _ markdown: String,
        fallbackDateKey: String,
        referenceDate: Date = Date(),
        timeZone: TimeZone = .current
    ) -> ParsedMarkdownDay {
        read(markdown, as: .day, fallbackDateKey: fallbackDateKey, referenceDate: referenceDate, timeZone: timeZone)
    }

    fileprivate static func read(
        _ markdown: String,
        as document: DailyMarkdownReader.Document,
        fallbackDateKey: String,
        referenceDate: Date,
        timeZone: TimeZone
    ) -> ParsedMarkdownDay {
        // Splitting on the scalar keeps `\r\n` files byte-identical: Swift treats that pair as one Character.
        let lines = markdown.unicodeScalars
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { String(Substring($0)) }

        let frontmatterEnd = frontmatterEndIndex(in: lines)
        let dateKey = lines[..<frontmatterEnd].lazy.compactMap(frontmatterDate).last ?? fallbackDateKey

        var reader = DailyMarkdownReader(document, dateKey: dateKey, referenceDate: referenceDate, timeZone: timeZone)
        reader.keep(lines[..<frontmatterEnd])
        for index in frontmatterEnd..<lines.count {
            reader.read(lines[index], followedBy: lines[(index + 1)...])
        }
        return reader.finish()
    }

    public static func render(_ day: ParsedMarkdownDay, timeZone: TimeZone = .current) -> String {
        day.layout.applying(
            DailyItemEntry.entries(big3Items: day.big3Items, inbox: day.inbox),
            dateKey: day.dateKey,
            timeZone: timeZone
        ).text
    }

    /// Index of the first line after the YAML frontmatter, or 0 when there is none.
    private static func frontmatterEndIndex(in lines: [String]) -> Int {
        func isFence(_ line: String) -> Bool { line == "---" || line == "---\r" }
        guard let first = lines.first, isFence(first),
              let end = lines.dropFirst().firstIndex(where: isFence) else { return 0 }
        return end + 1
    }

    private static func frontmatterDate(_ line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.lowercased().hasPrefix("date:") else { return nil }
        let raw = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.range(of: "^\\d{4}-\\d{2}-\\d{2}$", options: .regularExpression) != nil else {
            return nil
        }
        return raw
    }
}

/// `Routines/routines.md` holds one list under any headings and shares the day file's line-preserving layout.
public enum RoutineDocumentCodec {
    static let template = layout(of: """
    ---
    type: \(AppMetadata.routineDocumentType)
    ---

    \(DailySection.routines.heading)

    """)

    public static func parse(_ markdown: String) -> [RoutineItem] {
        layout(of: markdown).items.map { block in
            RoutineItem(id: block.id, text: block.value.text, reminderTime: block.value.reminder)
        }
    }

    public static func render(_ items: [RoutineItem]) -> String {
        apply(DailyItemEntry.entries(routines: items), to: template).text
    }

    static func layout(of markdown: String) -> DailyMarkdownLayout {
        MarkdownDocumentCodec.read(
            markdown, as: .routines, fallbackDateKey: "", referenceDate: .distantPast, timeZone: .current
        ).layout
    }

    static func apply(_ entries: [DailyItemEntry], to layout: DailyMarkdownLayout) -> DailyMarkdownLayout {
        (layout.isBlank ? template : layout).applying(entries, dateKey: "", timeZone: .current)
    }
}
