import Foundation

public struct UndoEntry: Equatable, Sendable {
    public enum Action: Equatable, Sendable {
        /// `uncoveredID` is the fourth Big 3 line in the file that moved up when this item left.
        case restoreBig3(item: Big3Item, index: Int, wasFocused: Bool, dismissedTime: ReminderTime?, uncoveredID: UUID?)
        case restoreInbox(item: InboxItem, index: Int, dismissedTime: ReminderTime?)
        case restoreCarryover(carryover: MorningCarryover, previousHandledDateKey: String?)
        case restoreRoutine(item: RoutineItem, index: Int)
    }

    public let dateKey: String
    public let action: Action

    public init(dateKey: String, action: Action) {
        self.dateKey = dateKey
        self.action = action
    }
}

@MainActor
extension DumpStore {
    private static let maxUndoStackDepth = 20

    public var canUndo: Bool {
        !undoStack.isEmpty
    }

    func recordUndo(_ action: UndoEntry.Action) {
        undoStack.append(UndoEntry(dateKey: document.activeDateKey, action: action))
        if undoStack.count > Self.maxUndoStackDepth {
            undoStack.removeFirst(undoStack.count - Self.maxUndoStackDepth)
        }
    }

    /// Reverts the most recent undoable deletion or dismissal when on the matching day.
    @discardableResult
    public func undoLastAction() -> Bool {
        guard let entry = undoStack.popLast() else { return false }
        guard entry.dateKey == document.activeDateKey else {
            undoStack.removeAll()
            return false
        }

        switch entry.action {
        case let .restoreBig3(item, index, wasFocused, dismissedTime, uncoveredID):
            var restored = item
            if !canAddBig3, let uncoveredID, document.big3Items.contains(where: { $0.id == uncoveredID }) {
                document.big3Items.removeAll { $0.id == uncoveredID }
                syncedLayout?.release(uncoveredID)
            }
            if document.big3Items.count >= 3 {
                document.inbox.insert(InboxItem(unpinning: restored), at: 0)
            } else {
                let canRestoreFocus = wasFocused && !restored.isDone && focusedBig3Item == nil
                restored.isFocused = canRestoreFocus
                let targetIndex = min(max(0, index), document.big3Items.count)
                document.big3Items.insert(restored, at: targetIndex)
                if canRestoreFocus {
                    settings.focusedBig3DateKey = document.activeDateKey
                    settings.focusedBig3Text = restored.text
                }
            }
            if let dismissedTime {
                dismissedRemindersByID[restored.id] = dismissedTime
            }
            writeActiveMarkdown()
            evaluateReminders(emitTrigger: false)
            onBig3DidChange?()
            showMessage(l10n.msgUndone)
            return true

        case let .restoreInbox(item, index, dismissedTime):
            let targetIndex = min(max(0, index), document.inbox.count)
            document.inbox.insert(item, at: targetIndex)
            if let dismissedTime {
                dismissedRemindersByID[item.id] = dismissedTime
            }
            writeActiveMarkdown()
            evaluateReminders(emitTrigger: false)
            showMessage(l10n.msgUndone)
            return true

        case let .restoreCarryover(carryover, previousHandledDateKey):
            document.pendingCarryover = carryover
            settings.handledCarryoverDateKey = previousHandledDateKey
            showMessage(l10n.msgUndone)
            return true

        case let .restoreRoutine(item, index):
            let targetIndex = min(max(0, index), routines.count)
            routines.insert(item, at: targetIndex)
            writeRoutinesMarkdown()
            showMessage(l10n.msgUndone)
            return true
        }
    }
}
