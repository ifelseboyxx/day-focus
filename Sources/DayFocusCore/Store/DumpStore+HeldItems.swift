import Foundation

/// An item whose text is being typed right now.
struct HeldItem {
    let originalText: String
    /// Set once the file no longer has the item: what it said then. It is not written back unless the user changes it.
    var removedValue: DailyItemValue?
}

@MainActor
extension DumpStore {
    /// Keeps a Big 3, Inbox, or routine item in place until `releaseItem`, even if another editor deletes it meanwhile.
    public func holdItem(_ id: UUID) {
        guard heldItems[id] == nil, let value = heldEntries.first(where: { $0.id == id })?.value else { return }
        heldItems[id] = HeldItem(originalText: value.text)
    }

    /// Ends the hold. An item deleted elsewhere goes away now, unless the user changed it in the meantime.
    public func releaseItem(_ id: UUID) {
        guard let removed = heldItems[id]?.removedValue else {
            heldItems[id] = nil
            return
        }
        let isUnchanged = heldEntries.first { $0.id == id }?.value == removed
        heldItems[id] = nil
        guard isUnchanged else { return }
        document.big3Items.removeAll { $0.id == id }
        document.inbox.removeAll { $0.id == id }
        routines.removeAll { $0.id == id }
        evaluateReminders(emitTrigger: false)
        onBig3DidChange?()
    }

    /// Nothing was typed, so saving would only undo a rewording made elsewhere during the edit.
    func isUntouchedDraft(_ text: String, of id: UUID) -> Bool {
        heldItems[id]?.originalText.trimmingCharacters(in: .whitespacesAndNewlines) == text
    }

    /// Leaves out held items the file no longer has, unless they were changed here since.
    func writable(_ entries: [DailyItemEntry]) -> [DailyItemEntry] {
        entries.filter { heldItems[$0.id]?.removedValue != $0.value }
    }

    func noteHeldRemovals(from old: DailyMarkdownLayout?, to new: DailyMarkdownLayout) {
        guard !heldItems.isEmpty else { return }
        for item in old?.items ?? [] where heldItems[item.id] != nil {
            heldItems[item.id]?.removedValue = item.value
        }
        for item in new.items where heldItems[item.id] != nil {
            heldItems[item.id]?.removedValue = nil
        }
    }

    /// The day's file is gone or a new day began; only a row being typed in stays.
    func clearDayItems() {
        noteHeldRemovals(from: syncedLayout, to: DailyMarkdownLayout())
        document.big3Items.removeAll { heldItems[$0.id] == nil }
        document.inbox.removeAll { heldItems[$0.id] == nil }
        syncedLayout = nil
    }

    func clearRoutines() {
        noteHeldRemovals(from: syncedRoutines, to: DailyMarkdownLayout())
        routines.removeAll { heldItems[$0.id] == nil }
        syncedRoutines = nil
    }

    private var heldEntries: [DailyItemEntry] {
        DailyItemEntry.entries(big3Items: document.big3Items, inbox: document.inbox)
            + DailyItemEntry.entries(routines: routines)
    }
}
