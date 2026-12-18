import Foundation
import Observation

enum DrawerOpenSource {
    case hover
    case click
    case shortcut
    case menuBar
}

enum MentionNavDirection {
    case left
    case right
    case up
    case down
}

@MainActor
@Observable
final class DrawerUIState {
    var isExpanded: Bool = false
    var isPinned: Bool = false
    var isHoveringTrigger: Bool = false
    var showArchiveView: Bool = false
    var selectedArchiveDateKey: String? = nil
    var hasActiveDraftText: Bool = false
    var isDraggingItem: Bool = false
    var dragEndTrigger: Int = 0
    var isEditingInline: Bool = false
    var cancelInlineEditTrigger: Int = 0
    var hasPendingDeleteConfirmation: Bool = false
    var cancelDeleteConfirmationTrigger: Int = 0
    var focusCaptureTrigger: Int = 0
    var focusBig3IndexTrigger: (index: Int, token: Int) = (0, 0)
    var toggleCaptureModeTrigger: Int = 0
    var toggleShowCompletedTrigger: Int = 0
    var cycleInboxFilterTrigger: (delta: Int, token: Int) = (0, 0)
    var isReminderMentionOpen: Bool = false
    var shouldInterceptReturnForMention: Bool = false
    var reminderMentionMoveTrigger: (direction: MentionNavDirection, token: Int) = (.right, 0)
    var reminderMentionConfirmTrigger: Int = 0
    var reminderMentionDismissTrigger: Int = 0
    var compactLeadingEar: CGFloat = 44
    var compactTrailingEar: CGFloat = 8
    var compactWidth: CGFloat = 232
    var compactHeight: CGFloat = 32
    var collapsedHorizontalOffset: CGFloat = 0
    var hasCameraHousing: Bool = true
    var cameraHousingWidth: CGFloat = 180
    var isReminderPopped: Bool = false
    var reminderPopExtraWidth: CGFloat = 28
    var reminderPopExtraHeight: CGFloat = 14
    var scrollToReminderTrigger: (id: UUID?, token: Int) = (nil, 0)
}
