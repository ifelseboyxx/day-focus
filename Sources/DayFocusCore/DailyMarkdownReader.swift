import Foundation

/// Walks a Daily Markdown file line by line, binding managed items to their lines and keeping the rest verbatim.
struct DailyMarkdownReader {
    enum Document {
        case day
        case routines
    }

    private struct Fence {
        /// The whole run, because only one at least as long ends the block.
        let marker: String
        /// The block is indented under an item and therefore travels with it.
        let belongsToItem: Bool
    }

    let document: Document
    let dateKey: String
    let referenceDate: Date
    let timeZone: TimeZone

    private var blocks: [DailyMarkdownLayout.Block] = []
    private var big3Items: [Big3Item] = []
    private var tasks: [InboxItem] = []
    private var notes: [InboxItem] = []
    private var section: DailySection?
    private var fence: Fence?
    private var blankLines: [String] = []
    private var outline: [(id: UUID?, width: Int)] = []

    init(_ document: Document, dateKey: String, referenceDate: Date, timeZone: TimeZone) {
        self.document = document
        section = document == .routines ? .routines : nil
        self.dateKey = dateKey
        self.referenceDate = referenceDate
        self.timeZone = timeZone
    }

    mutating func keep(_ lines: ArraySlice<String>) {
        blocks += lines.map { .line($0) }
    }

    mutating func finish() -> ParsedMarkdownDay {
        flushBlankLines()
        return ParsedMarkdownDay(
            dateKey: dateKey,
            big3Items: big3Items,
            inbox: tasks + notes,
            layout: DailyMarkdownLayout(blocks: blocks)
        )
    }

    mutating func read(_ line: String, followedBy rest: ArraySlice<String>) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            // Whether a blank line belongs to the item above depends on what follows it.
            blankLines.append(line)
            return
        }
        if let fence {
            if fence.belongsToItem { attach(line) } else { keepVerbatim(line) }
            if Self.closes(trimmed, marker: fence.marker) { self.fence = nil }
            return
        }
        if section == .notes, line.hasPrefix("  ") || line.hasPrefix("\t"), previousItem != nil {
            extendNote(with: line)
            return
        }
        // An unclosed fence is usually one still being typed; honouring it would hide every item below.
        if let marker = Self.fenceMarker(opening: trimmed),
           rest.contains(where: { Self.closes($0.trimmingCharacters(in: .whitespacesAndNewlines), marker: marker) }) {
            let belongs = isDetail(line)
            fence = Fence(marker: marker, belongsToItem: belongs)
            if belongs { attach(line) } else { keepVerbatim(line) }
            return
        }
        if line.hasPrefix("## ") || line.hasPrefix("# ") {
            openSection(line)
            return
        }
        switch section {
        case .notes?:
            readNote(line)
        case .big3?, .tasks?, .routines?:
            readTask(line)
        case nil:
            keepVerbatim(line)
        }
    }

    // MARK: - Lines

    private var previousItem: DailyItemBlock? {
        blocks.last?.item
    }

    private mutating func flushBlankLines() {
        keep(blankLines[...])
        blankLines = []
    }

    private mutating func keepVerbatim(_ line: String) {
        flushBlankLines()
        blocks.append(.line(line))
        nest(nil, width: MarkdownItemLine.indentWidth(of: line))
    }

    private func isDetail(_ line: String) -> Bool {
        guard let previousItem else { return false }
        return MarkdownItemLine.indentWidth(of: line) > MarkdownItemLine.indentWidth(of: previousItem.lines[0])
    }

    private mutating func attach(_ line: String) {
        guard var item = previousItem else { return keepVerbatim(line) }
        item.lines += blankLines + [line]
        blankLines = []
        blocks[blocks.count - 1] = .item(item)
    }

    /// Records list depth and returns the managed task this line sits under, if any.
    @discardableResult
    private mutating func nest(_ id: UUID?, width: Int) -> UUID? {
        outline.removeAll { $0.width >= width }
        defer { outline.append((id, width)) }
        return outline.last?.id
    }

    private static func fenceMarker(opening trimmed: String) -> String? {
        guard trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") else { return nil }
        let marker = trimmed.prefix { $0 == trimmed.first }
        // Backticks again later in the line make it inline code.
        let isInlineCode = marker.first == "`" && trimmed.dropFirst(marker.count).contains("`")
        return isInlineCode ? nil : String(marker)
    }

    private static func closes(_ trimmed: String, marker: String) -> Bool {
        trimmed.hasPrefix(marker) && trimmed.allSatisfy { $0 == marker.first }
    }

    // MARK: - Sections

    private mutating func openSection(_ line: String) {
        flushBlankLines()
        section = switch document {
        case .routines: .routines
        case .day: line.hasPrefix("## ") ? Self.managedSection(String(line.dropFirst(3))) : nil
        }
        outline = []
        blocks.append(.heading(section, line))
    }

    /// `Notes` has to match exactly: prose lives under headings like `Meeting Notes`, and it is not an Inbox.
    private static func managedSection(_ heading: String) -> DailySection? {
        let name = heading.trimmingCharacters(in: .alphanumerics.inverted).lowercased()
        if name == "big3" || name.hasPrefix("big 3") { return .big3 }
        if name == "todo" || name == "todos" || name.contains("tasks") { return .tasks }
        return name == "notes" || name == "quick notes" ? .notes : nil
    }

    // MARK: - Items

    private mutating func readTask(_ line: String) {
        guard let section, let task = MarkdownItemLine.task(line, dateKey: dateKey) else {
            if isDetail(line) { attach(line) } else { keepVerbatim(line) }
            return
        }
        guard section != .big3 || big3Items.count < DumpDocument.big3Limit else {
            return keepVerbatim(line)
        }
        let createdAt = date(at: task.stamp)
        let completedAt = task.isDone ? createdAt : nil
        let id = UUID()
        if section == .big3 {
            big3Items.append(Big3Item(
                id: id, text: task.text, isDone: task.isDone, reminderTime: task.reminder,
                createdAt: createdAt, completedAt: completedAt
            ))
        } else if section == .tasks {
            tasks.append(InboxItem(
                id: id, kind: .todo, text: task.text, isDone: task.isDone, reminderTime: task.reminder,
                createdAt: createdAt, completedAt: completedAt
            ))
        }
        // A routine is a template, so a checked box in the file means nothing to DayFocus.
        let isDone = task.isDone && section != .routines
        append(id, line, DailyItemValue(section: section, text: task.text, isDone: isDone, reminder: task.reminder), stamp: task.stamp, blockID: task.blockID)
    }

    private mutating func readNote(_ line: String) {
        guard let note = MarkdownItemLine.note(line) else { return keepVerbatim(line) }
        let id = UUID()
        notes.append(InboxItem(id: id, kind: .note, text: note.text, createdAt: date(at: note.stamp)))
        append(id, line, DailyItemValue(section: .notes, text: note.text, isDone: false, reminder: nil), stamp: note.stamp, blockID: nil)
    }

    private mutating func append(_ id: UUID, _ line: String, _ value: DailyItemValue, stamp: String?, blockID: String?) {
        flushBlankLines()
        blocks.append(.item(DailyItemBlock(
            id: id,
            parentID: nest(id, width: MarkdownItemLine.indentWidth(of: line)),
            lines: [line],
            value: value,
            blockID: blockID,
            omitsStamp: value.section.isStamped && stamp == nil
        )))
    }

    private mutating func extendNote(with line: String) {
        let added = (blankLines + [line]).map { detail in
            detail.trimmingCharacters(in: .newlines).replacingOccurrences(of: "^(  |\t)", with: "", options: .regularExpression)
        }
        attach(line)
        guard var item = previousItem, !notes.isEmpty else { return }
        item.value.text = ([item.value.text] + added).joined(separator: "\n")
        blocks[blocks.count - 1] = .item(item)
        notes[notes.count - 1].text = item.value.text
    }

    private func date(at stamp: String?) -> Date {
        guard let stamp else { return referenceDate }
        let numbers = (dateKey.split(separator: "-") + stamp.split(separator: ":")).compactMap { Int($0) }
        guard numbers.count == 5 else { return referenceDate }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(
            year: numbers[0], month: numbers[1], day: numbers[2], hour: numbers[3], minute: numbers[4]
        )) ?? referenceDate
    }
}
