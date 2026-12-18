import AppKit
import SwiftUI
import DayFocusCore

struct InboxDrawerView: View {
    @Bindable var store: DumpStore
    @Bindable var uiState: DrawerUIState
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    let drawerWidth: CGFloat
    let earWidth: CGFloat
    let onRequestExpand: () -> Void
    let onRequestCollapse: () -> Void
    let onOpenSettings: () -> Void

    @State var captureText: String = ""
    /// Default capture mode is Todo; press Tab to toggle Todo <-> Note.
    @State var isTodoMode: Bool = true
    @State var activeFilter: InboxFilter = .all

    @State var newBig3Text: String = ""
    @State var isAddingBig3Inline: Bool = false
    @State var editingBig3ID: UUID? = nil
    @State var editingBig3Text: String = ""
    @State var draggingBig3ID: UUID? = nil
    @State var big3DragTranslationY: CGFloat = 0
    @State var big3DragAccumulatedStepY: CGFloat = 0
    @State var big3DidReorderDuringDrag: Bool = false

    @State var editingInboxID: UUID? = nil
    @State var editingInboxText: String = ""
    @State var draggingInboxID: UUID? = nil
    @State var inboxDragTranslationY: CGFloat = 0
    @State var inboxDragAccumulatedStepY: CGFloat = 0
    @State var inboxDidReorderDuringDrag: Bool = false

    @State var hoveringInboxID: UUID? = nil
    @State var hoveringBig3ID: UUID? = nil
    @State var hoveringArchiveItemID: UUID? = nil
    @State var hoveringArchiveDayKey: String? = nil
    @State var syncedArchiveItemIDs: Set<UUID> = []

    enum PendingDeleteTarget: Equatable {
        case big3(UUID)
        case inbox(UUID)
    }
    @State var pendingDelete: PendingDeleteTarget? = nil
    /// Completed todos stay hidden until the eye toggle is switched on.
    @State var showCompletedInbox: Bool = false
    /// Just-checked todos that stay on screen briefly so the check is seen before they hide.
    @State var lingeringDoneInboxIDs: Set<UUID> = []
    @State var pendingDeleteResetTask: Task<Void, Never>? = nil
    @State var lastAppendedInboxID: UUID? = nil

    enum ReminderEditTarget: Equatable {
        case big3(UUID)
        case inbox(UUID)
    }
    @State var editingReminder: ReminderEditTarget? = nil
    @State var reminderInputText: String = ""
    @State var reminderInputInvalid: Bool = false

    enum MentionContext: Equatable {
        case capture
        case big3
        case editBig3(UUID)
        case editInbox(UUID)
    }
    @State var pendingCaptureReminder: ReminderTime? = nil
    @State var pendingBig3Reminder: ReminderTime? = nil
    @State var manualCaptureMentionOpen: Bool = false
    @State var manualBig3MentionOpen: Bool = false
    @State var dismissedCaptureMentionText: String? = nil
    @State var dismissedBig3MentionText: String? = nil
    @State var dismissedEditMentionText: String? = nil
    @State var mentionSelectedIndex: Int = 0
    @State var mentionUserNavigated: Bool = false

    enum FocusTarget: Hashable {
        case capture
        case newBig3
        case editBig3(UUID)
        case editInbox(UUID)
        case reminderInput
    }
    @FocusState var focusTarget: FocusTarget?

    init(
        store: DumpStore,
        uiState: DrawerUIState,
        drawerWidth: CGFloat,
        earWidth: CGFloat,
        onRequestExpand: @escaping () -> Void,
        onRequestCollapse: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void
    ) {
        self._store = Bindable(wrappedValue: store)
        self._uiState = Bindable(wrappedValue: uiState)
        self.drawerWidth = drawerWidth
        self.earWidth = earWidth
        self.onRequestExpand = onRequestExpand
        self.onRequestCollapse = onRequestCollapse
        self.onOpenSettings = onOpenSettings
    }

    var t: L10n { store.l10n }

    func motion(_ animation: Animation) -> Animation {
        DrawerTheme.Motion.resolved(animation, reduceMotion: reduceMotion)
    }

    func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    var body: some View {
        let base = VStack(spacing: 0) {
            morphingShell
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

        attachLifecycleObservers(
            attachShortcutObservers(
                attachEditingObservers(
                    attachMentionObservers(base)
                )
            )
        )
    }

    private func attachMentionObservers<Content: View>(_ content: Content) -> some View {
        content
            .onChange(of: captureText) { _, newValue in
                handleCaptureTextChange(newValue)
            }
            .onChange(of: newBig3Text) { _, newValue in
                handleNewBig3TextChange(newValue)
            }
            .onChange(of: editingBig3Text) { _, newValue in
                handleEditMentionTextChange(newValue)
            }
            .onChange(of: editingInboxText) { _, newValue in
                handleEditMentionTextChange(newValue)
            }
            .onChange(of: manualCaptureMentionOpen) { _, _ in
                resetMentionSelectionAndSync()
            }
            .onChange(of: manualBig3MentionOpen) { _, _ in
                resetMentionSelectionAndSync()
            }
            .onChange(of: isTodoMode) { _, _ in
                if !effectiveTodoMode {
                    manualCaptureMentionOpen = false
                    pendingCaptureReminder = nil
                }
                syncMentionUIState()
            }
            .onChange(of: uiState.reminderMentionMoveTrigger.token) { _, _ in
                moveMentionSelection(direction: uiState.reminderMentionMoveTrigger.direction)
            }
    }

    private func attachEditingObservers<Content: View>(_ content: Content) -> some View {
        content
            .onChange(of: uiState.reminderMentionConfirmTrigger) { _, _ in
                confirmActiveMention()
            }
            .onChange(of: uiState.reminderMentionDismissTrigger) { _, _ in
                dismissActiveMention()
            }
            .onChange(of: isAddingBig3Inline) { _, _ in syncEditingInlineFlag() }
            .onChange(of: editingBig3ID) { _, _ in syncEditingInlineFlag() }
            .onChange(of: editingInboxID) { _, _ in syncEditingInlineFlag() }
            .onChange(of: editingReminder) { _, _ in syncEditingInlineFlag() }
            .onChange(of: uiState.dragEndTrigger) { _, _ in
                resetAllDragStates()
            }
            .onChange(of: uiState.cancelInlineEditTrigger) { _, _ in
                cancelInlineEditing()
            }
            .onChange(of: pendingDelete) { _, newValue in
                uiState.hasPendingDeleteConfirmation = newValue != nil
            }
    }

    private func attachShortcutObservers<Content: View>(_ content: Content) -> some View {
        content
            .onChange(of: uiState.cancelDeleteConfirmationTrigger) { _, _ in
                disarmDelete()
            }
            .onChange(of: activeFilter) { _, _ in
                handleActiveFilterChange()
            }
            .onChange(of: uiState.showArchiveView) { _, _ in
                disarmDelete()
                store.clearTransientMessage()
            }
            .onChange(of: uiState.focusCaptureTrigger) { _, _ in
                focusTarget = .capture
            }
            .onChange(of: uiState.toggleCaptureModeTrigger) { _, _ in
                toggleCaptureModeFromShortcut()
            }
            .onChange(of: uiState.toggleShowCompletedTrigger) { _, _ in
                withAnimation(motion(DrawerTheme.Motion.slowEase)) {
                    showCompletedInbox.toggle()
                }
            }
            .onChange(of: uiState.cycleInboxFilterTrigger.token) { _, _ in
                cycleInboxFilterFromShortcut()
            }
    }

    private func attachLifecycleObservers<Content: View>(_ content: Content) -> some View {
        content
            .onChange(of: uiState.focusBig3IndexTrigger.token) { _, _ in
                handleBig3ShortcutTrigger()
            }
            .onChange(of: focusTarget) { oldValue, newValue in
                handleFocusChange(from: oldValue, to: newValue)
            }
            .onChange(of: uiState.scrollToReminderTrigger.token) { _, _ in
                handleScrollToReminderTrigger()
            }
            .onChange(of: uiState.isExpanded) { _, expanded in
                handleExpandedChange(expanded)
            }
    }

    private func cycleInboxFilterFromShortcut() {
        let cases = InboxFilter.allCases
        guard let idx = cases.firstIndex(of: activeFilter) else { return }
        let delta = uiState.cycleInboxFilterTrigger.delta
        let nextIdx = (idx + delta + cases.count) % cases.count
        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
            activeFilter = cases[nextIdx]
        }
    }
}
