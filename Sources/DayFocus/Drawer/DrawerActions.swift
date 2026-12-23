import AppKit
import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    // MARK: - Capture & Mention Computed State

    var lockedCaptureKind: InboxKind? {
        switch activeFilter {
        case .all: return nil
        case .todo: return .todo
        case .note: return .note
        }
    }

    var effectiveTodoMode: Bool {
        if let locked = lockedCaptureKind {
            return locked == .todo
        }
        if !isTodoMode && CaptureParser.detectsTodoPrefix(captureText) {
            return true
        }
        return isTodoMode
    }

    var capturePlaceholderText: String {
        switch activeFilter {
        case .all:
            return effectiveTodoMode ? t.captureTodoPlaceholder : t.captureNotePlaceholder
        case .todo:
            return t.captureTodoLockedPlaceholder
        case .note:
            return t.captureNoteLockedPlaceholder
        }
    }

    var activeCaptureMentionMatch: ReminderMentionMatch? {
        guard effectiveTodoMode, dismissedCaptureMentionText != captureText else { return nil }
        return ReminderTime.activeMention(in: captureText)
    }

    var activeBig3MentionMatch: ReminderMentionMatch? {
        guard dismissedBig3MentionText != newBig3Text else { return nil }
        return ReminderTime.activeMention(in: newBig3Text)
    }

    var activeEditMention: (context: MentionContext, match: ReminderMentionMatch)? {
        switch focusTarget {
        case let .editBig3(id) where editingBig3ID == id:
            guard dismissedEditMentionText != editingBig3Text,
                  let match = ReminderTime.activeMention(in: editingBig3Text) else { return nil }
            return (.editBig3(id), match)
        case let .editInbox(id) where editingInboxID == id:
            guard store.document.inbox.first(where: { $0.id == id })?.kind == .todo,
                  dismissedEditMentionText != editingInboxText,
                  let match = ReminderTime.activeMention(in: editingInboxText) else { return nil }
            return (.editInbox(id), match)
        default:
            return nil
        }
    }

    var activeMentionContext: MentionContext? {
        if focusTarget == .capture, effectiveTodoMode, activeCaptureMentionMatch != nil {
            return .capture
        }
        if focusTarget == .newBig3, activeBig3MentionMatch != nil {
            return .big3
        }
        return activeEditMention?.context
    }

    var activeMentionMatch: ReminderMentionMatch? {
        switch activeMentionContext {
        case .capture: return activeCaptureMentionMatch
        case .big3: return activeBig3MentionMatch
        case .editBig3, .editInbox: return activeEditMention?.match
        case nil: return nil
        }
    }

    var activeMentionSuggestions: [ReminderSuggestion] {
        guard activeMentionContext != nil else { return [] }
        return ReminderTime.suggestions(
            forQuery: activeMentionMatch?.query ?? "",
            now: store.currentNow(),
            timeZone: store.activeTimeZone,
            limit: 4
        )
    }

    var isMentionPopupVisible: Bool {
        activeMentionContext != nil && !activeMentionSuggestions.isEmpty
    }

    // MARK: - View Change Handlers

    func handleCaptureTextChange(_ newValue: String) {
        uiState.hasActiveDraftText = !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || pendingCaptureReminder != nil
        if dismissedCaptureMentionText != nil && dismissedCaptureMentionText != newValue {
            dismissedCaptureMentionText = nil
        }
        if editingReminder == .capture && ReminderTime.activeMention(in: newValue) != nil {
            editingReminder = nil
        }
        resetMentionSelectionAndSync()
    }

    func handleNewBig3TextChange(_ newValue: String) {
        if dismissedBig3MentionText != nil && dismissedBig3MentionText != newValue {
            dismissedBig3MentionText = nil
        }
        if editingReminder == .newBig3 && ReminderTime.activeMention(in: newValue) != nil {
            editingReminder = nil
        }
        resetMentionSelectionAndSync()
    }

    func resetMentionSelectionAndSync() {
        mentionSelectedIndex = 0
        mentionUserNavigated = false
        syncMentionUIState()
    }

    func syncEditingInlineFlag() {
        uiState.isEditingInline = isAddingBig3Inline || editingBig3ID != nil || editingInboxID != nil || editingReminder != nil
    }

    func handleEditedItemChange(from old: UUID?, to new: UUID?) {
        if let old { store.releaseItem(old) }
        if let new { store.holdItem(new) }
        syncEditingInlineFlag()
    }

    func cancelInlineEditing() {
        if editingReminder != nil {
            closeReminderEditor()
            return
        }
        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
            isAddingBig3Inline = false
            editingBig3ID = nil
            editingInboxID = nil
            newBig3Text = ""
        }
        focusTarget = .capture
    }

    func handleActiveFilterChange() {
        disarmDelete()
        if !effectiveTodoMode {
            pendingCaptureReminder = nil
            if editingReminder == .capture {
                editingReminder = nil
            }
        }
        syncMentionUIState()
    }

    func toggleCaptureModeFromShortcut() {
        guard lockedCaptureKind == nil else {
            focusTarget = .capture
            return
        }
        isTodoMode.toggle()
        focusTarget = .capture
    }

    func handleBig3ShortcutTrigger() {
        let idx = uiState.focusBig3IndexTrigger.index
        if store.document.big3Items.indices.contains(idx) {
            let completed = store.toggleBig3(at: idx)
            if completed { performCompletionFeedback() }
        } else if store.canAddBig3 {
            isAddingBig3Inline = true
            focusTarget = .newBig3
        }
    }

    func handleFocusChange(from oldValue: FocusTarget?, to newValue: FocusTarget?) {
        // Auto-save inline edits when clicking elsewhere / losing focus (Esc clears editingID first to cancel)
        if case let .editInbox(id) = oldValue, newValue != .editInbox(id), editingInboxID == id {
            store.updateInboxText(id, text: editingInboxText)
            editingInboxID = nil
        }
        if case let .editBig3(id) = oldValue, newValue != .editBig3(id), editingBig3ID == id {
            store.updateBig3(id: id, text: editingBig3Text)
            editingBig3ID = nil
        }
        syncMentionUIState()
    }

    func handleScrollToReminderTrigger() {
        if let inboxID = uiState.scrollToReminderTrigger.id {
            if activeFilter == .note {
                activeFilter = .all
            }
            lastAppendedInboxID = inboxID
        }
    }

    func handleExpandedChange(_ expanded: Bool) {
        guard !expanded else { return }
        if let id = editingInboxID {
            store.updateInboxText(id, text: editingInboxText)
        }
        if let id = editingBig3ID {
            store.updateBig3(id: id, text: editingBig3Text)
        }
        focusTarget = nil
        editingBig3ID = nil
        editingInboxID = nil
        reminderFocusTask?.cancel()
        reminderFocusTask = nil
        editingReminder = nil
        dismissedCaptureMentionText = nil
        dismissedBig3MentionText = nil
        mentionUserNavigated = false
        uiState.isReminderMentionOpen = false
        uiState.shouldInterceptReturnForMention = false
        isAddingBig3Inline = false
        resetAllDragStates()
        syncedArchiveItemIDs.removeAll()
        lingeringHideTasks.values.forEach { $0.cancel() }
        lingeringHideTasks.removeAll()
        lingeringDoneInboxIDs.removeAll()
        disarmDelete()
        uiState.isDraggingItem = false
        uiState.isEditingInline = false
    }

    // MARK: - Delete Confirmation

    /// Cancel occupies the right-edge click target to prevent accidental double-click deletions.
    func inlineDeleteConfirmation(
        confirmLabel: String,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) -> some View {
        HStack(spacing: Space.xs) {
                    Button(action: onConfirm) {
                        Text(confirmLabel)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.96))
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: Space.xl)
                            .background(
                                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                    .fill(palette.deleteRed.opacity(0.88))
                            )
                    }
                    .buttonStyle(.plain)

                    Button(action: onCancel) {
                        Text(t.cancelButton)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                            .foregroundStyle(palette.textSecondary)
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: Space.xl)
                            .background(
                                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                    .fill(palette.surfacePill)
                            )
                    }
                    .buttonStyle(.plain)
        }
    }

    func armDelete(_ target: PendingDeleteTarget) {
        pendingDeleteResetTask?.cancel()
        withAnimation(motion(DrawerTheme.Motion.chipSpring)) {
            pendingDelete = target
        }
        pendingDeleteResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            if pendingDelete == target {
                withAnimation(motion(.easeOut(duration: 0.16))) {
                    pendingDelete = nil
                }
            }
        }
    }

    func disarmDelete() {
        pendingDeleteResetTask?.cancel()
        pendingDeleteResetTask = nil
        guard pendingDelete != nil else { return }
        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
            pendingDelete = nil
        }
    }

    // MARK: - Mention Menu Actions

    func syncMentionUIState() {
        let visible = isMentionPopupVisible
        uiState.isReminderMentionOpen = visible
        uiState.shouldInterceptReturnForMention = visible && (mentionUserNavigated || activeMentionMatch?.isCompleteClockTime != true)
    }

    func moveMentionSelection(direction: MentionNavDirection) {
        let suggestions = activeMentionSuggestions
        guard !suggestions.isEmpty else { return }
        mentionSelectedIndex = ReminderMentionHelper.nextIndex(
            current: mentionSelectedIndex,
            count: suggestions.count,
            direction: direction
        )
        mentionUserNavigated = true
        syncMentionUIState()
    }

    func confirmActiveMention() {
        guard let ctx = activeMentionContext else { return }
        let suggestions = activeMentionSuggestions
        guard !suggestions.isEmpty else { return }
        let clamped = min(max(0, mentionSelectedIndex), suggestions.count - 1)
        applyMentionSuggestion(suggestions[clamped], context: ctx)
    }

    func applyMentionSuggestion(_ suggestion: ReminderSuggestion, context: MentionContext) {
        switch context {
        case .capture:
            captureText = ReminderMentionHelper.removingMentionToken(from: captureText)
            withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                pendingCaptureReminder = suggestion.time
                dismissedCaptureMentionText = nil
            }
            uiState.hasActiveDraftText = !captureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || pendingCaptureReminder != nil
            focusTarget = .capture

        case .big3:
            newBig3Text = ReminderMentionHelper.removingMentionToken(from: newBig3Text)
            withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                pendingBig3Reminder = suggestion.time
                dismissedBig3MentionText = nil
            }
            focusTarget = .newBig3

        case let .editBig3(id):
            editingBig3Text = ReminderMentionHelper.removingMentionToken(from: editingBig3Text)
            withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                store.setBig3Reminder(id: id, time: suggestion.time)
            }
            dismissedEditMentionText = nil
            focusTarget = .editBig3(id)

        case let .editInbox(id):
            editingInboxText = ReminderMentionHelper.removingMentionToken(from: editingInboxText)
            withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                store.setInboxReminder(id: id, time: suggestion.time)
            }
            dismissedEditMentionText = nil
            focusTarget = .editInbox(id)
        }
        mentionSelectedIndex = 0
        mentionUserNavigated = false
        syncMentionUIState()
    }

    func handleEditMentionTextChange(_ newValue: String) {
        if dismissedEditMentionText != nil && dismissedEditMentionText != newValue {
            dismissedEditMentionText = nil
        }
        resetMentionSelectionAndSync()
    }

    func dismissActiveMention() {
        switch activeMentionContext {
        case .capture:
            if ReminderTime.activeMention(in: captureText) != nil {
                dismissedCaptureMentionText = captureText
            }
        case .big3:
            if ReminderTime.activeMention(in: newBig3Text) != nil {
                dismissedBig3MentionText = newBig3Text
            }
        case .editBig3:
            dismissedEditMentionText = editingBig3Text
        case .editInbox:
            dismissedEditMentionText = editingInboxText
        case nil:
            break
        }
        mentionUserNavigated = false
        syncMentionUIState()
    }

    // MARK: - Capture & Feedback

    func submitCapture() {
        let reminder = effectiveTodoMode ? pendingCaptureReminder : nil
        guard let item = store.capture(
            captureText,
            forceTodo: isTodoMode,
            lockedKind: lockedCaptureKind,
            reminderTime: reminder
        ) else { return }
        captureText = ""
        pendingCaptureReminder = nil
        if editingReminder == .capture {
            editingReminder = nil
        }
        dismissedCaptureMentionText = nil
        uiState.hasActiveDraftText = false
        syncMentionUIState()
        lastAppendedInboxID = item.id
    }

    func lingerThenHideCompleted(_ id: UUID) {
        lingeringHideTasks[id]?.cancel()
        lingeringDoneInboxIDs.insert(id)
        lingeringHideTasks[id] = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            lingeringHideTasks.removeValue(forKey: id)
            withAnimation(motion(DrawerTheme.Motion.fadeEase)) {
                _ = lingeringDoneInboxIDs.remove(id)
            }
        }
    }

    func cancelLingerHide(for id: UUID) {
        lingeringHideTasks[id]?.cancel()
        lingeringHideTasks.removeValue(forKey: id)
        lingeringDoneInboxIDs.remove(id)
    }

    func performCompletionFeedback() {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        if store.settings.playSubtleSound {
            FeedbackPlayer.play(.completion)
        }
    }
}
