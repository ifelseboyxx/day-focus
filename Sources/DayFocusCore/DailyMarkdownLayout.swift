import Foundation

public enum DailySection: Int, CaseIterable, Sendable {
    case big3
    case tasks
    case notes
    /// The single list in `Routines/routines.md`, which follows the same line rules as a day file.
    case routines

    static let daily: [DailySection] = [.big3, .tasks, .notes]

    /// Captured items carry the time they were written down; Big 3 and routines do not.
    var isStamped: Bool {
        self == .tasks || self == .notes
    }

    var heading: String {
        switch self {
        case .big3: "## Big 3"
        case .tasks: "## Tasks"
        case .notes: "## Notes"
        case .routines: "# Daily Routines"
        }
    }
}

/// What a managed item says, independent of how its line is written.
struct DailyItemValue: Equatable, Sendable {
    var section: DailySection
    var text: String
    var isDone: Bool
    var reminder: ReminderTime?
}

struct DailyItemEntry: Sendable {
    let id: UUID
    let value: DailyItemValue
    let createdAt: Date

    /// Grouped by section, the order items take in the file.
    static func entries(big3Items: [Big3Item], inbox: [InboxItem]) -> [DailyItemEntry] {
        let big3 = big3Items.map { item in
            DailyItemEntry(
                id: item.id,
                value: DailyItemValue(section: .big3, text: item.text, isDone: item.isDone, reminder: item.reminderTime),
                createdAt: item.createdAt
            )
        }
        let captured = inbox.map { item in
            DailyItemEntry(
                id: item.id,
                value: DailyItemValue(
                    section: item.kind == .todo ? .tasks : .notes,
                    text: item.text,
                    isDone: item.isDone,
                    reminder: item.reminderTime
                ),
                createdAt: item.createdAt
            )
        }
        return big3 + captured.filter { $0.value.section == .tasks } + captured.filter { $0.value.section == .notes }
    }

    static func entries(routines: [RoutineItem]) -> [DailyItemEntry] {
        routines.map { item in
            DailyItemEntry(
                id: item.id,
                value: DailyItemValue(section: .routines, text: item.text, isDone: false, reminder: item.reminderTime),
                createdAt: .distantPast
            )
        }
    }
}

/// A Daily Markdown file exactly as written, with every managed item bound to the lines it came from.
///
/// Lines DayFocus does not manage are carried through untouched, so saving can only change items the user changed.
public struct DailyMarkdownLayout: Equatable, Sendable {
    enum Block: Equatable, Sendable {
        case line(String)
        /// A heading DayFocus does not manage closes the section above it and carries no section of its own.
        case heading(DailySection?, String)
        case item(DailyItemBlock)

        var isBlank: Bool {
            guard case .line(let line) = self else { return false }
            return line.allSatisfy(\.isWhitespace)
        }

        var item: DailyItemBlock? {
            guard case .item(let item) = self else { return nil }
            return item
        }

        var lines: [String] {
            switch self {
            case .line(let line), .heading(_, let line): [line]
            case .item(let item): item.lines
            }
        }
    }

    var blocks: [Block] = []
    /// Lines of items removed since the last read, so undo puts back what was written instead of a reconstruction.
    var retired: [UUID: DailyItemBlock] = [:]

    public init() {}

    init(blocks: [Block]) {
        self.blocks = blocks
    }

    var items: [DailyItemBlock] {
        blocks.compactMap(\.item)
    }

    var sectionsByID: [UUID: DailySection] {
        Dictionary(items.map { ($0.id, $0.value.section) }) { first, _ in first }
    }

    var isBlank: Bool {
        blocks.allSatisfy(\.isBlank)
    }

    /// Leaves an item's lines in the file but stops treating them as an item.
    mutating func release(_ id: UUID) {
        blocks = blocks.flatMap { block in
            block.item?.id == id ? block.lines.map { .line($0) } : [block]
        }
    }

    public var text: String {
        blocks.flatMap(\.lines).joined(separator: "\n")
    }

    // MARK: - Applying items

    func applying(_ entries: [DailyItemEntry], dateKey: String, timeZone: TimeZone) -> DailyMarkdownLayout {
        var next = self
        if blocks.isEmpty || (!entries.isEmpty && isBlank) {
            next.blocks = Self.template(dateKey: dateKey)
        }

        let known = retired.merging(items.map { ($0.id, $0) }) { _, current in current }
        let wanted = Dictionary(grouping: entries, by: \.value.section)
        var settled = Set<UUID>()
        for section in DailySection.allCases {
            let current = items.filter { $0.value.section == section }.map(\.id)
            settled.formUnion(Self.idsKeepingPlace(from: current, to: (wanted[section] ?? []).map(\.id)))
        }
        next.blocks.removeAll { block in block.item.map { !settled.contains($0.id) } ?? false }

        let wantedIDs = Set(entries.map(\.id))
        next.retired = known.filter { !wantedIDs.contains($0.key) }

        let writer = DailyItemWriter(dateKey: dateKey, timeZone: timeZone, lineEnding: lineEnding)
        for section in DailySection.allCases {
            next.place(wanted[section] ?? [], in: section, known: known, writer: writer)
        }
        next.repairNesting(known: known)
        return next
    }

    /// Items outside this set are the fewest that have to move to reach the new order.
    private static func idsKeepingPlace(from current: [UUID], to wanted: [UUID]) -> Set<UUID> {
        var kept = Set(current)
        for case .remove(_, let id, _) in wanted.difference(from: current) {
            kept.remove(id)
        }
        return kept
    }

    /// Lines are split on `\n` alone, so a Windows file keeps its `\r` at the end of every line.
    private var lineEnding: String {
        blocks.first?.lines.first?.hasSuffix("\r") == true ? "\r" : ""
    }

    private mutating func place(
        _ entries: [DailyItemEntry],
        in section: DailySection,
        known: [UUID: DailyItemBlock],
        writer: DailyItemWriter
    ) {
        guard !entries.isEmpty else { return }
        var positions = itemPositions()
        let firstSettled = entries.lazy.compactMap { positions[$0.id] }.first
        var slot: Int
        if let firstSettled {
            slot = firstSettled
        } else {
            slot = openSection(section, lineEnding: writer.lineEnding)
            positions = [:]
        }

        var insertions: [Int: [Block]] = [:]
        for entry in entries {
            if let index = positions[entry.id], var item = blocks[index].item {
                writer.update(&item, to: entry)
                blocks[index] = .item(item)
                slot = index + 1
            } else {
                insertions[slot, default: []].append(.item(writer.block(for: entry, reusing: known[entry.id])))
            }
        }
        guard !insertions.isEmpty else { return }
        blocks = (0...blocks.count).flatMap { index in
            (insertions[index] ?? []) + (index < blocks.count ? [blocks[index]] : [])
        }
    }

    private func itemPositions() -> [UUID: Int] {
        var positions: [UUID: Int] = [:]
        for (index, block) in blocks.enumerated() {
            if let id = block.item?.id { positions[id] = index }
        }
        return positions
    }

    // MARK: - Sections

    /// Returns where the first item of `section` goes, adding the heading when the note has none.
    private mutating func openSection(_ section: DailySection, lineEnding: String) -> Int {
        if let heading = headingIndex(where: { $0 == section }) {
            return endOfContent(from: heading)
        }
        let title = Block.heading(section, section.heading + lineEnding)
        let blank = Block.line(lineEnding)
        if let following = headingIndex(where: { $0.rawValue > section.rawValue }) {
            blocks.insert(contentsOf: [title, blank], at: following)
            return following + 1
        }
        let preceding = blocks.lastIndex { block in
            if case .heading(let other?, _) = block { return other.rawValue < section.rawValue }
            return false
        }
        let end = preceding.map(endOfContent(from:)) ?? (blocks.lastIndex { !$0.isBlank }.map { $0 + 1 } ?? 0)
        blocks.insert(contentsOf: [blank, title], at: end)
        return end + 2
    }

    private func headingIndex(where matches: (DailySection) -> Bool) -> Int? {
        blocks.firstIndex { block in
            if case .heading(let section?, _) = block { return matches(section) }
            return false
        }
    }

    private func endOfContent(from heading: Int) -> Int {
        let rest = blocks[(heading + 1)...]
        let sectionEnd = rest.firstIndex { if case .heading = $0 { true } else { false } } ?? blocks.count
        let lastContent = blocks[heading..<sectionEnd].lastIndex { !$0.isBlank } ?? heading
        return lastContent + 1
    }

    private static func template(dateKey: String) -> [Block] {
        [
            .line("---"),
            .line("date: \(dateKey)"),
            .line("type: \(AppMetadata.markdownDocumentType)"),
            .line("---"),
            .line(""),
            .line("# \(AppMetadata.appName) · \(dateKey)"),
            .line("")
        ] + DailySection.daily.flatMap { [.heading($0, $0.heading), .line("")] }
    }

    // MARK: - Nesting

    /// When a parent task leaves, its subtasks step up to the level it held instead of attaching to a stranger.
    private mutating func repairNesting(known: [UUID: DailyItemBlock]) {
        var chain: [(id: UUID, old: String, new: String)] = []
        var previousItemWidth: Int?
        for index in blocks.indices {
            if case .heading = blocks[index] { chain = [] }
            guard var item = blocks[index].item else {
                if !blocks[index].isBlank { previousItemWidth = nil }
                continue
            }

            let written = item.indent
            if item.value.section == .notes {
                // Notes have no hierarchy: indentation there means "more of the Note above".
                item.parentID = nil
                item.home = nil
            }
            var old = written
            if let home = item.home, chain.contains(where: { $0.id == home.parentID }) {
                item.parentID = home.parentID
                old = home.indent
                item.home = nil
            }

            var new = old
            var ancestor = item.parentID
            while let id = ancestor, !chain.contains(where: { $0.id == id }) {
                item.home = item.home ?? DailyItemBlock.Home(parentID: id, indent: old)
                new = known[id]?.indent ?? ""
                ancestor = known[id]?.parentID
            }
            item.parentID = ancestor
            if let position = chain.lastIndex(where: { $0.id == ancestor }) {
                chain.removeSubrange((position + 1)...)
                if new.hasPrefix(chain[position].old) {
                    new = chain[position].new + new.dropFirst(chain[position].old.count)
                }
            } else {
                chain = []
                // Indented under a line DayFocus does not manage, and now something else sits in between.
                if let previousItemWidth, previousItemWidth < MarkdownItemLine.indentWidth(of: new) { new = "" }
            }

            item.reindent(from: written, to: new)
            blocks[index] = .item(item)
            previousItemWidth = MarkdownItemLine.indentWidth(of: new)
            chain.append((item.id, written, new))
        }
    }
}
