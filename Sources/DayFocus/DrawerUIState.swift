import Foundation
import Observation

enum DrawerOpenSource {
    case hover
    case click
    case shortcut
    case menuBar
}

enum DrawerPosture: Equatable {
    /// Flows out of the top bezel and folds back into the strip.
    case bezel
    /// Stands on its own under the menu bar icon and grows from `iconX` along its top edge.
    case menuBarCard(iconX: CGFloat)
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
    var posture: DrawerPosture = .bezel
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
    var compactLeadingEar: CGFloat = 0
    var compactTrailingEar: CGFloat = 0
    var compactWidth: CGFloat = 184
    var compactHeight: CGFloat = 34
    var cameraHousingHeight: CGFloat = 34
    var underNotchBayHeight: CGFloat = 0
    var collapsedHorizontalOffset: CGFloat = 0
    var hasCameraHousing: Bool = true
    var cameraHousingWidth: CGFloat = 184
    var isReminderPopped: Bool = false
    var reminderPopExtraWidth: CGFloat = 28
    var reminderPopExtraHeight: CGFloat = 12
    var scrollToReminderTrigger: (id: UUID?, token: Int) = (nil, 0)
    var openReminderEditorTrigger: Int = 0

    var isMenuBarCard: Bool { posture != .bezel }

    /// The card keeps the drawer's layout until it has faded out. It never turns into the strip.
    var showsDrawer: Bool { isExpanded || isMenuBarCard }
}
