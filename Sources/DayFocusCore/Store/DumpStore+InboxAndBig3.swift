import Foundation

@MainActor
extension DumpStore {
    // MARK: - Capture & Inbox Actions

    @discardableResult
    public func capture(
        _ rawText: String,
        forceTodo: Bool = true,
        lockedKind: InboxKind? = nil,
        reminderTime: ReminderTime? = nil
    ) -> InboxItem? {
        checkMidnightRollover()
        guard let parsed = CaptureParser.parse(rawText, forceTodo: forceTodo, lockedKind: lockedKind) else { return nil }
        let now = nowProvider()
        let resolvedReminder = parsed.kind == .todo
            ? (parsed.reminderTime ?? reminderTime)?.normalized(relativeTo: document.activeDateKey)
            : nil
        let item = InboxItem(
            kind: parsed.kind,
            text: parsed.text,
            isDone: parsed.isDone,
            reminderTime: resolvedReminder,
            createdAt: now,
            completedAt: parsed.isDone ? now : nil
        )
        document.inbox.append(item)
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: true)
        return item
    }

    public func toggleInboxTodo(_ id: UUID) {
        guard let index = document.inbox.firstIndex(where: { $0.id == id }) else { return }
        guard document.inbox[index].kind == .todo else { return }
        document.inbox[index].isDone.toggle()
        document.inbox[index].completedAt = document.inbox[index].isDone ? nowProvider() : nil
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
    }

    public func convertNoteToTodo(_ id: UUID) {
        guard let index = document.inbox.firstIndex(where: { $0.id == id }) else { return }
        document.inbox[index].kind = .todo
        document.inbox[index].isDone = false
        document.inbox[index].completedAt = nil
        writeActiveMarkdown()
        showMessage(l10n.msgConvertedToTodo)
    }

    public func convertTodoToNote(_ id: UUID) {
        guard let index = document.inbox.firstIndex(where: { $0.id == id }) else { return }
        document.inbox[index].kind = .note
        document.inbox[index].isDone = false
        document.inbox[index].reminderTime = nil
        document.inbox[index].completedAt = nil
        dismissedRemindersByID.removeValue(forKey: id)
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        showMessage(l10n.msgConvertedToNote)
    }

    public func updateInboxText(_ id: UUID, text: String) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty,
              let index = document.inbox.firstIndex(where: { $0.id == id }) else { return }
        let oldText = document.inbox[index].text
        let oldTime = document.inbox[index].reminderTime
        if document.inbox[index].kind == .todo {
            let extracted = ReminderTime.extractAtToken(from: cleaned)
            guard !extracted.text.isEmpty else { return }
            document.inbox[index].text = extracted.text
            if let newReminder = extracted.reminder?.normalized(relativeTo: document.activeDateKey) {
                clearDismissedAndTriggered(itemID: id, text: extracted.text, time: newReminder)
                document.inbox[index].reminderTime = newReminder
            } else if let oldTime, oldText != extracted.text {
                migrateDismissedReminderSignature(from: oldText, to: extracted.text, time: oldTime)
            }
        } else {
            document.inbox[index].text = cleaned
        }
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: true)
        showMessage(l10n.msgSaved)
    }

    public func setInboxReminder(id: UUID, time: ReminderTime?) {
        guard let index = document.inbox.firstIndex(where: { $0.id == id }),
              document.inbox[index].kind == .todo else { return }
        let oldTime = document.inbox[index].reminderTime
        let text = document.inbox[index].text
        let normalized = time?.normalized(relativeTo: document.activeDateKey)
        if let oldTime {
            clearDismissedAndTriggered(itemID: id, text: text, time: oldTime)
        }
        if let normalized {
            clearDismissedAndTriggered(itemID: id, text: text, time: normalized)
        }
        document.inbox[index].reminderTime = normalized
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: true)
        if let normalized {
            let label = normalized.displayLabel(relativeTo: document.activeDateKey, timeZone: activeTimeZone, l10n: l10n)
            showMessage(l10n.msgReminderSet(label))
        } else {
            showMessage(l10n.msgReminderCleared)
        }
    }

    public func moveInboxItem(fromID sourceID: UUID, toID destinationID: UUID, persist: Bool = true) {
        guard sourceID != destinationID,
              let fromIndex = document.inbox.firstIndex(where: { $0.id == sourceID }),
              let toIndex = document.inbox.firstIndex(where: { $0.id == destinationID }) else {
            return
        }
        let moved = document.inbox.remove(at: fromIndex)
        document.inbox.insert(moved, at: toIndex)
        if persist {
            writeActiveMarkdown()
        }
    }

    public func commitInboxReorder() {
        writeActiveMarkdown()
    }

    public func moveInboxItem(id: UUID, by offset: Int, within filter: InboxFilter = .all) {
        guard offset != 0,
              let currentIndex = document.inbox.firstIndex(where: { $0.id == id }) else { return }
        let matchingIndices = document.inbox.indices.filter { idx in
            switch filter {
            case .all: return true
            case .todo: return document.inbox[idx].kind == .todo
            case .note: return document.inbox[idx].kind == .note
            }
        }
        guard let visiblePos = matchingIndices.firstIndex(of: currentIndex) else { return }
        let targetVisiblePos = visiblePos + offset
        guard matchingIndices.indices.contains(targetVisiblePos) else { return }
        let targetIndex = matchingIndices[targetVisiblePos]
        document.inbox.swapAt(currentIndex, targetIndex)
        writeActiveMarkdown()
    }

    public func deleteInboxItem(_ id: UUID) {
        guard let index = document.inbox.firstIndex(where: { $0.id == id }) else { return }
        let removed = document.inbox.remove(at: index)
        let dismissedTime = dismissedRemindersByID.removeValue(forKey: id)
        recordUndo(.restoreInbox(item: removed, index: index, dismissedTime: dismissedTime))
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        showUndoableMessage(l10n.msgDeletedUndoable(removed.text))
    }

    // MARK: - Big 3 Crown Actions (Dynamic 1...3, Draggable, Pinnable)

    @discardableResult
    public func addBig3(text: String, sourceKind: InboxKind = .todo, reminderTime: ReminderTime? = nil) -> Bool {
        checkMidnightRollover()
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, document.big3Items.count < 3 else {
            if document.big3Items.count >= 3 {
                showMessage(l10n.msgBig3Full)
            }
            return false
        }
        let extracted = ReminderTime.extractAtToken(from: cleaned)
        guard !extracted.text.isEmpty else { return false }
        let resolvedReminder = (extracted.reminder ?? reminderTime)?.normalized(relativeTo: document.activeDateKey)
        document.big3Items.append(
            Big3Item(
                text: extracted.text,
                isDone: false,
                sourceKind: sourceKind,
                reminderTime: resolvedReminder,
                createdAt: nowProvider()
            )
        )
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: true)
        onBig3DidChange?()
        return true
    }

    public func updateBig3(id: UUID, text: String) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty,
              let index = document.big3Items.firstIndex(where: { $0.id == id }) else { return }
        let extracted = ReminderTime.extractAtToken(from: cleaned)
        guard !extracted.text.isEmpty else { return }
        let oldText = document.big3Items[index].text
        let oldTime = document.big3Items[index].reminderTime
        document.big3Items[index].text = extracted.text
        if let newReminder = extracted.reminder?.normalized(relativeTo: document.activeDateKey) {
            clearDismissedAndTriggered(itemID: id, text: extracted.text, time: newReminder)
            document.big3Items[index].reminderTime = newReminder
        } else if let oldTime, oldText != extracted.text {
            migrateDismissedReminderSignature(from: oldText, to: extracted.text, time: oldTime)
        }
        let wasFocused = document.big3Items[index].isFocused
        if wasFocused {
            settings.focusedBig3DateKey = document.activeDateKey
            settings.focusedBig3Text = extracted.text
        }
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: true)
        if wasFocused {
            onBig3DidChange?()
        }
        showMessage(l10n.msgSaved)
    }

    public func setBig3Reminder(id: UUID, time: ReminderTime?) {
        guard let index = document.big3Items.firstIndex(where: { $0.id == id }) else { return }
        let oldTime = document.big3Items[index].reminderTime
        let text = document.big3Items[index].text
        let normalized = time?.normalized(relativeTo: document.activeDateKey)
        if let oldTime {
            clearDismissedAndTriggered(itemID: id, text: text, time: oldTime)
        }
        if let normalized {
            clearDismissedAndTriggered(itemID: id, text: text, time: normalized)
        }
        document.big3Items[index].reminderTime = normalized
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: true)
        if let normalized {
            let label = normalized.displayLabel(relativeTo: document.activeDateKey, timeZone: activeTimeZone, l10n: l10n)
            showMessage(l10n.msgReminderSet(label))
        } else {
            showMessage(l10n.msgReminderCleared)
        }
    }

    @discardableResult
    public func toggleBig3Focus(id: UUID) -> Bool {
        guard let targetIndex = document.big3Items.firstIndex(where: { $0.id == id }) else { return false }
        guard !document.big3Items[targetIndex].isDone else { return false }

        let willFocus = !document.big3Items[targetIndex].isFocused
        for i in document.big3Items.indices {
            document.big3Items[i].isFocused = (i == targetIndex) ? willFocus : false
        }

        if willFocus {
            settings.focusedBig3DateKey = document.activeDateKey
            settings.focusedBig3Text = document.big3Items[targetIndex].text
            showMessage(l10n.msgFocusStarted)
        } else {
            settings.focusedBig3DateKey = nil
            settings.focusedBig3Text = nil
            showMessage(l10n.msgFocusCleared)
        }

        onBig3DidChange?()
        return willFocus
    }

    @discardableResult
    public func toggleBig3(id: UUID) -> Bool {
        guard let index = document.big3Items.firstIndex(where: { $0.id == id }) else { return false }
        document.big3Items[index].isDone.toggle()
        document.big3Items[index].completedAt = document.big3Items[index].isDone ? nowProvider() : nil
        if document.big3Items[index].isDone && document.big3Items[index].isFocused {
            document.big3Items[index].isFocused = false
            settings.focusedBig3DateKey = nil
            settings.focusedBig3Text = nil
        }
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        onBig3DidChange?()
        return document.big3Items[index].isDone
    }

    @discardableResult
    public func toggleBig3(at index: Int) -> Bool {
        guard document.big3Items.indices.contains(index) else { return false }
        return toggleBig3(id: document.big3Items[index].id)
    }

    public func moveBig3(fromID sourceID: UUID, toID destinationID: UUID, persist: Bool = true) {
        guard sourceID != destinationID,
              let fromIndex = document.big3Items.firstIndex(where: { $0.id == sourceID }),
              let toIndex = document.big3Items.firstIndex(where: { $0.id == destinationID }) else {
            return
        }
        let moved = document.big3Items.remove(at: fromIndex)
        document.big3Items.insert(moved, at: toIndex)
        if persist {
            writeActiveMarkdown()
            onBig3DidChange?()
        }
    }

    public func commitBig3Reorder() {
        writeActiveMarkdown()
        onBig3DidChange?()
    }

    public func moveBig3(id: UUID, by offset: Int) {
        guard offset != 0,
              let fromIndex = document.big3Items.firstIndex(where: { $0.id == id }) else { return }
        let toIndex = fromIndex + offset
        guard document.big3Items.indices.contains(toIndex) else { return }
        let moved = document.big3Items.remove(at: fromIndex)
        document.big3Items.insert(moved, at: toIndex)
        writeActiveMarkdown()
        onBig3DidChange?()
    }

    public func unpinBig3ToInbox(id: UUID) {
        guard let index = document.big3Items.firstIndex(where: { $0.id == id }) else { return }
        let item = document.big3Items.remove(at: index)
        if item.isFocused {
            settings.focusedBig3DateKey = nil
            settings.focusedBig3Text = nil
        }
        let returned = InboxItem(
            kind: item.sourceKind,
            text: item.text,
            isDone: item.sourceKind == .todo ? item.isDone : false,
            reminderTime: item.sourceKind == .todo ? item.reminderTime : nil,
            createdAt: item.createdAt,
            completedAt: item.sourceKind == .todo ? item.completedAt : nil
        )
        if let dismissed = dismissedRemindersByID.removeValue(forKey: item.id) {
            dismissedRemindersByID[returned.id] = dismissed
        }
        document.inbox.insert(returned, at: 0)
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        onBig3DidChange?()
        showMessage(l10n.msgUnpinned)
    }

    public func removeBig3(id: UUID) {
        guard let index = document.big3Items.firstIndex(where: { $0.id == id }) else { return }
        let removed = document.big3Items.remove(at: index)
        let wasFocused = removed.isFocused
        let dismissedTime = dismissedRemindersByID.removeValue(forKey: id)
        if wasFocused {
            settings.focusedBig3DateKey = nil
            settings.focusedBig3Text = nil
        }
        recordUndo(.restoreBig3(item: removed, index: index, wasFocused: wasFocused, dismissedTime: dismissedTime))
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        onBig3DidChange?()
        showUndoableMessage(l10n.msgDeletedUndoable(removed.text))
    }

    /// Pins any Todo or Note from Inbox directly into Big 3 (max 3).
    @discardableResult
    public func pinInboxItemToBig3(_ id: UUID) -> Big3PinResult {
        guard let inboxIndex = document.inbox.firstIndex(where: { $0.id == id }) else {
            return .notFound
        }
        guard document.big3Items.count < 3 else {
            showMessage(l10n.msgBig3Full)
            return .full
        }

        let item = document.inbox.remove(at: inboxIndex)
        let pinned = Big3Item(
            text: item.text,
            isDone: item.kind == .todo ? item.isDone : false,
            sourceKind: item.kind,
            reminderTime: item.kind == .todo ? item.reminderTime : nil,
            createdAt: item.createdAt,
            completedAt: item.completedAt
        )
        if let dismissed = dismissedRemindersByID.removeValue(forKey: item.id) {
            dismissedRemindersByID[pinned.id] = dismissed
        }
        document.big3Items.append(pinned)
        let newIndex = document.big3Items.count - 1
        writeActiveMarkdown()
        evaluateReminders(emitTrigger: false)
        onBig3DidChange?()
        showMessage(l10n.msgPinnedToBig3(newIndex + 1))
        return .pinned(index: newIndex)
    }

    /// Fills today's empty Big 3 from the most recent previous day's Big 3 items.
    @discardableResult
    public func fillBig3FromPreviousDay() -> Int {
        let candidates = previousDayBig3Candidates
        guard !candidates.isEmpty else { return 0 }

        var added = 0
        for item in candidates where document.big3Items.count < 3 {
            document.big3Items.append(
                Big3Item(
                    text: item.text,
                    isDone: false,
                    sourceKind: item.sourceKind,
                    createdAt: nowProvider()
                )
            )
            added += 1
        }

        if added > 0 {
            if let carryover = document.pendingCarryover {
                if carryover.unfinishedTodos.isEmpty {
                    settings.handledCarryoverDateKey = document.activeDateKey
                    document.pendingCarryover = nil
                } else {
                    document.pendingCarryover = MorningCarryover(
                        fromDateKey: carryover.fromDateKey,
                        unfinishedBig3: [],
                        unfinishedTodos: carryover.unfinishedTodos
                    )
                }
            }
            writeActiveMarkdown()
            onBig3DidChange?()
            showMessage(l10n.msgReusedYesterday(added))
        }
        return added
    }
}
