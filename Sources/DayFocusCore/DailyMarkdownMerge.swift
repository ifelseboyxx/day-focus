import Foundation

/// Three-way merge between the last synced file, the items in memory, and what another editor just saved.
///
/// Each field follows whichever side changed it; when both did, the change made here wins because it is the newer action.
enum DailyMarkdownMerge {
    private struct Outcome {
        var order: [UUID]
        var values: [UUID: DailyItemValue]
        var layout: DailyMarkdownLayout
    }

    /// `held` items are being edited right now and stay even when the other editor deleted them.
    static func merge(
        synced: DailyMarkdownLayout?,
        big3Items: [Big3Item],
        inbox: [InboxItem],
        incoming: ParsedMarkdownDay,
        held: Set<UUID>
    ) -> ParsedMarkdownDay {
        let outcome = merge(
            synced: synced,
            ours: DailyItemEntry.entries(big3Items: big3Items, inbox: inbox),
            shown: big3Items.map(\.id) + inbox.map(\.id),
            incoming: incoming.layout,
            held: held
        )
        return assemble(outcome, big3Items: big3Items, inbox: inbox, incoming: incoming)
    }

    static func merge(
        synced: DailyMarkdownLayout?,
        routines: [RoutineItem],
        incoming: DailyMarkdownLayout,
        held: Set<UUID>
    ) -> (routines: [RoutineItem], layout: DailyMarkdownLayout) {
        let outcome = merge(
            synced: synced,
            ours: DailyItemEntry.entries(routines: routines),
            shown: routines.map(\.id),
            incoming: incoming,
            held: held
        )
        let merged = outcome.order.compactMap { id in
            outcome.values[id].map { RoutineItem(id: id, text: $0.text, reminderTime: $0.reminder) }
        }
        return (merged, outcome.layout)
    }

    private static func merge(
        synced: DailyMarkdownLayout?,
        ours: [DailyItemEntry],
        shown: [UUID],
        incoming: DailyMarkdownLayout,
        held: Set<UUID>
    ) -> Outcome {
        let ourValues = Dictionary(ours.map { ($0.id, $0.value) }) { first, _ in first }
        let base = synced?.items ?? []
        let baseBlocks = Dictionary(base.map { ($0.id, $0) }) { first, _ in first }
        let baseValues = baseBlocks.mapValues(\.value)

        // Items created on both sides with the same words count as one.
        let matches = DailyItemMatching.matches(
            incoming.items,
            known: base.map { DailyItemMatching.Known(block: $0, current: ourValues[$0.id]) },
            created: ours.filter { baseValues[$0.id] == nil }
        )

        var layout = incoming
        var theirValues: [UUID: DailyItemValue] = [:]
        var theirOrder: [UUID] = []
        var renamed: [UUID: UUID] = [:]
        for item in incoming.items {
            var id = matches[item.id] ?? item.id
            if ourValues[id] == nil, let old = baseValues[id] {
                // Deleted here: honour that unless the other editor reworked the item in the meantime.
                if old == item.value { renamed[item.id] = id; continue }
                id = item.id
            }
            renamed[item.id] = id
            theirValues[id] = item.value
            if let known = baseValues[id] ?? ourValues[id], known.isWritten(like: item.value) {
                theirValues[id]?.text = known.text
            }
            theirOrder.append(id)
        }
        layout.identify(renamed, as: theirValues)
        layout.retired = synced?.retired ?? [:]

        var merged: [UUID: DailyItemValue] = theirValues
        for entry in ours {
            let old = baseValues[entry.id]
            if let theirs = theirValues[entry.id] {
                // Created on both sides: whatever either one filled in counts as a change.
                let blank = DailyItemValue(section: theirs.section, text: theirs.text, isDone: false, reminder: nil)
                merged[entry.id] = resolve(ours: entry.value, base: old ?? blank, theirs: theirs)
            } else if old != entry.value || held.contains(entry.id) {
                merged[entry.id] = entry.value
                layout.retired[entry.id] = baseBlocks[entry.id] ?? layout.retired[entry.id]
            }
        }

        let order = mergedOrder(
            ours: ours.map(\.id),
            shown: shown,
            theirs: grouped(theirOrder, by: theirValues),
            base: grouped(base.map(\.id), by: baseValues),
            values: merged
        )
        return Outcome(order: order, values: merged, layout: layout)
    }

    private static func resolve(ours: DailyItemValue, base: DailyItemValue, theirs: DailyItemValue) -> DailyItemValue {
        let section = ours.section != base.section ? ours.section : theirs.section
        // A Note has neither a checkbox nor a reminder to carry them.
        let isTask = section != .notes
        return DailyItemValue(
            section: section,
            text: ours.text != base.text ? ours.text : theirs.text,
            isDone: isTask && (ours.isDone != base.isDone ? ours.isDone : theirs.isDone),
            reminder: isTask ? (ours.reminder != base.reminder ? ours.reminder : theirs.reminder) : nil
        )
    }

    // MARK: - Order

    /// A file may list its sections in any order; comparing orders only makes sense within the same section.
    private static func grouped(_ ids: [UUID], by values: [UUID: DailyItemValue]) -> [UUID] {
        DailySection.allCases.flatMap { section in ids.filter { values[$0]?.section == section } }
    }

    /// Keeps the order on screen unless only the other editor rearranged items, so rows never jump for unrelated edits.
    private static func mergedOrder(
        ours: [UUID],
        shown: [UUID],
        theirs: [UUID],
        base: [UUID],
        values: [UUID: DailyItemValue]
    ) -> [UUID] {
        let shared = Set(ours).intersection(theirs).intersection(base)
        let baseOrder = base.filter(shared.contains)
        let onlyTheyMoved = ours.filter(shared.contains) == baseOrder && theirs.filter(shared.contains) != baseOrder
        let (primary, secondary) = onlyTheyMoved ? (theirs, shown) : (shown, theirs)

        var order = primary.filter { values[$0] != nil }
        let placed = Set(order)
        for (index, id) in secondary.enumerated() where values[id] != nil && !placed.contains(id) {
            let section = values[id]?.section
            let before = secondary[..<index].last { values[$0]?.section == section && order.contains($0) }
            if let before, let position = order.firstIndex(of: before) {
                order.insert(id, at: position + 1)
            } else if let next = order.firstIndex(where: { values[$0]?.section == section }) {
                order.insert(id, at: next)
            } else {
                order.append(id)
            }
        }
        return order
    }

    // MARK: - Assembly

    private static func assemble(
        _ outcome: Outcome,
        big3Items: [Big3Item],
        inbox: [InboxItem],
        incoming: ParsedMarkdownDay
    ) -> ParsedMarkdownDay {
        let bigs = Dictionary((big3Items + incoming.big3Items).map { ($0.id, $0) }) { first, _ in first }
        let captured = Dictionary((inbox + incoming.inbox).map { ($0.id, $0) }) { first, _ in first }

        var mergedBig3: [Big3Item] = []
        var overflow: [InboxItem] = []
        var mergedInbox: [InboxItem] = []
        for id in outcome.order {
            guard let value = outcome.values[id] else { continue }
            if value.section == .big3, var item = bigs[id] ?? captured[id].map(Big3Item.init(pinning:)) {
                item.adopt(value)
                item.isFocused = item.isFocused && !item.isDone
                if mergedBig3.count < DumpDocument.big3Limit {
                    mergedBig3.append(item)
                } else {
                    overflow.append(InboxItem(unpinning: item))
                }
            } else if value.section != .big3, var item = captured[id] ?? bigs[id].map(InboxItem.init(unpinning:)) {
                item.adopt(value)
                item.kind = value.section == .notes ? .note : .todo
                mergedInbox.append(item)
            }
        }
        return ParsedMarkdownDay(
            dateKey: incoming.dateKey,
            big3Items: mergedBig3,
            inbox: overflow + mergedInbox,
            layout: outcome.layout
        )
    }
}

private protocol DailyItem {
    var text: String { get set }
    var isDone: Bool { get set }
    var reminderTime: ReminderTime? { get set }
    var createdAt: Date { get }
    var completedAt: Date? { get set }
}

extension Big3Item: DailyItem {}
extension InboxItem: DailyItem {}

private extension DailyItem {
    mutating func adopt(_ value: DailyItemValue) {
        if isDone != value.isDone {
            completedAt = value.isDone ? createdAt : nil
        }
        text = value.text
        isDone = value.isDone
        reminderTime = value.reminder
    }
}

private extension DailyMarkdownLayout {
    mutating func identify(_ ids: [UUID: UUID], as values: [UUID: DailyItemValue]) {
        blocks = blocks.map { block in
            guard var item = block.item else { return block }
            item.id = ids[item.id] ?? item.id
            item.value = values[item.id] ?? item.value
            item.parentID = item.parentID.map { ids[$0] ?? $0 }
            return .item(item)
        }
    }
}
