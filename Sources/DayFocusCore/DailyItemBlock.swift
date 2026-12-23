import Foundation

/// A managed item together with the lines it occupies in the file.
struct DailyItemBlock: Equatable, Sendable {
    /// Where a promoted subtask sat, so it can return when its parent does.
    struct Home: Equatable, Sendable {
        let parentID: UUID
        let indent: String
    }

    var id: UUID
    var parentID: UUID?
    var home: Home?
    /// The item's own line first, then any indented details that travel with it.
    var lines: [String]
    var value: DailyItemValue
    /// Obsidian's `^id`, which stays with a line wherever it moves.
    var blockID: String?
    /// The line was written without a time, so DayFocus never adds one to it.
    var omitsStamp: Bool

    var indent: String {
        MarkdownItemLine.leadingWhitespace(of: lines[0])
    }

    mutating func reindent(from old: String, to new: String) {
        guard old != new else { return }
        // A Note's further lines count as part of it only while indented, so they stay where they are.
        let moving = value.section == .notes ? 1 : lines.count
        for index in 0..<moving where lines[index].hasPrefix(old) {
            lines[index] = new + lines[index].dropFirst(old.count)
        }
    }
}

/// Turns item changes into line changes for one day file.
struct DailyItemWriter {
    private static let detailIndent = "  "

    let dateKey: String
    let timeZone: TimeZone
    let lineEnding: String

    func block(for entry: DailyItemEntry, reusing previous: DailyItemBlock?) -> DailyItemBlock {
        if var item = previous {
            update(&item, to: entry)
            if item.parentID == nil || entry.value.section == .notes {
                item.reindent(from: item.indent, to: "")
            }
            return item
        }
        let section = entry.value.section
        var line = MarkdownItemLine(text: "")
        if section != .notes {
            line.mark = entry.value.isDone ? MarkdownItemLine.doneMark : MarkdownItemLine.openMark
        }
        line.reminder = entry.value.reminder
        line.stamp = section.isStamped ? stamp(for: entry) : nil
        return DailyItemBlock(
            id: entry.id,
            lines: compose(line, text: entry.value.text, section: section),
            value: entry.value,
            omitsStamp: false
        )
    }

    func update(_ item: inout DailyItemBlock, to entry: DailyItemEntry) {
        let old = item.value
        let new = entry.value
        guard old != new else { return }
        item.value = new

        var completionOnly = old
        completionOnly.isDone = new.isDone
        let mark = new.isDone ? MarkdownItemLine.doneMark : MarkdownItemLine.openMark
        if completionOnly == new, let line = MarkdownItemLine.settingMark(mark, in: item.lines[0]) {
            item.lines[0] = line
            return
        }

        let details = Array(item.lines.dropFirst())
        let parsed = old.section == .notes
            ? MarkdownItemLine.note(item.lines[0])
            : MarkdownItemLine.task(item.lines[0], dateKey: dateKey)
        var line = parsed ?? MarkdownItemLine(text: "")
        line.reminder = new.reminder
        if new.section == .notes {
            line.mark = nil
        } else if new.section != .routines, line.isDone != new.isDone || old.section == .notes {
            line.mark = mark
        }
        if !new.section.isStamped {
            line.stamp = old.section == new.section ? line.stamp : nil
        } else if line.stamp == nil, !item.omitsStamp {
            line.stamp = stamp(for: entry)
        }

        let composed = compose(line, text: new.text, section: new.section)
        switch (old.section, new.section) {
        case (.notes, .notes) where detailText(old.text) == detailText(new.text):
            item.lines = [composed[0]] + details
        case (.notes, _):
            // A Note's further lines are part of its text and were just composed.
            item.lines = composed
        case (_, .notes):
            item.lines = composed + details.map { detail in
                detail.hasPrefix(" ") && !detail.hasPrefix(Self.detailIndent) ? " " + detail : detail
            }
        default:
            item.lines = composed + details
        }
    }

    private func detailText(_ text: String) -> [String] {
        Array(text.components(separatedBy: .newlines).dropFirst())
    }

    private func compose(_ line: MarkdownItemLine, text: String, section: DailySection) -> [String] {
        var line = line
        guard section == .notes else {
            line.text = text.replacingOccurrences(of: "\n", with: " ")
            return [line.rendered(in: section, dateKey: dateKey) + lineEnding]
        }
        let textLines = text.components(separatedBy: .newlines)
        line.text = textLines[0]
        return [line.rendered(in: section, dateKey: dateKey) + lineEnding]
            + textLines.dropFirst().map { Self.detailIndent + $0 + lineEnding }
    }

    private func stamp(for entry: DailyItemEntry) -> String {
        DateKeyFormatter.timeString(for: entry.createdAt, timeZone: timeZone)
    }
}
