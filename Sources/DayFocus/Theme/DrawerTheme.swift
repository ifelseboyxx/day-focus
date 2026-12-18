import SwiftUI

/// Centralized design tokens for the drawer, ambient top bezel, and settings views.
/// Keep this file pure SwiftUI so themes can be forked without AppKit or core dependencies.
enum DrawerTheme {
    enum Colors {
        static let obsidianBlack = Color(red: 0.024, green: 0.022, blue: 0.036)
        static let accentViolet = Color(red: 0.72, green: 0.58, blue: 0.98)
        static let doneViolet = Color(red: 0.533, green: 0.486, blue: 0.690)
        static let deleteRed = Color(red: 0.94, green: 0.32, blue: 0.30)
        static let alertRed = Color(red: 1.0, green: 0.34, blue: 0.34)
        static let settingsAlertRed = Color(red: 0.96, green: 0.32, blue: 0.32)
        static let dueWarmGlow = Color(red: 0.99, green: 0.65, blue: 0.65)
        static let noteSlate = Color(red: 0.54, green: 0.53, blue: 0.64)
        static let vaultAccent = Color(red: 0.67, green: 0.61, blue: 0.98)

        static let todoBadgeTint = Color(red: 0.73, green: 0.66, blue: 0.99)
        static let todoBadgeFill = Color(red: 0.49, green: 0.30, blue: 0.93).opacity(0.24)
        static let syncWarning = Color.orange
        static let checkmarkForeground = Color.black

        static let dragCardFill = Color(red: 0.115, green: 0.108, blue: 0.165)
        static let toastSurface = Color(red: 0.12, green: 0.115, blue: 0.175)
        static let mentionPopupSurface = Color(red: 0.075, green: 0.072, blue: 0.11)
        static let inlineEditorSurface = Color(red: 0.082, green: 0.078, blue: 0.12)

        // Surface & border opacities
        static let surfaceDividerOpacity: Double = 0.08
        static let surfaceSubtleOpacity: Double = 0.04
        static let surfaceSubtleHoverOpacity: Double = 0.065
        static let surfaceCardOpacity: Double = 0.045
        static let surfaceCardHoverOpacity: Double = 0.075
        static let surfaceInputOpacity: Double = 0.048
        static let surfaceInputFocusedOpacity: Double = 0.075
        static let surfaceChipOpacity: Double = 0.08
        static let surfacePillOpacity: Double = 0.09
        static let surfaceFilterSelectedOpacity: Double = 0.10

        static let borderShellTopExpandedOpacity: Double = 0.05
        static let borderShellMidExpandedOpacity: Double = 0.10
        static let borderShellBottomExpandedOpacity: Double = 0.06
        static let borderShellCollapsedOpacity: Double = 0.04
        static let borderShellHoverOpacity: Double = 0.14
        static let borderSubtleOpacity: Double = 0.045
        static let borderCardOpacity: Double = 0.08
        static let borderHoverOpacity: Double = 0.10
        static let borderFocusOpacity: Double = 0.22
        static let borderDragOpacity: Double = 0.26

        // Text opacities on dark obsidian surface
        static let textPrimaryOpacity: Double = 0.94
        static let textBodyOpacity: Double = 0.88
        static let textSecondaryOpacity: Double = 0.68
        static let textMutedOpacity: Double = 0.52
        static let textDimOpacity: Double = 0.42
        static let textPlaceholderOpacity: Double = 0.38
        static let textFaintOpacity: Double = 0.34

        static var divider: Color { Color.white.opacity(surfaceDividerOpacity) }
        static var textPrimary: Color { Color.white.opacity(textPrimaryOpacity) }
        static var textBody: Color { Color.white.opacity(textBodyOpacity) }
        static var textSecondary: Color { Color.white.opacity(textSecondaryOpacity) }
        static var textMuted: Color { Color.white.opacity(textMutedOpacity) }
        static var textDim: Color { Color.white.opacity(textDimOpacity) }
        static var textPlaceholder: Color { Color.white.opacity(textPlaceholderOpacity) }
        static var textFaint: Color { Color.white.opacity(textFaintOpacity) }
    }

    enum Metrics {
        static let drawerWidth: CGFloat = 440
        static let earWidth: CGFloat = 14
        static let expandedCanvasHeight: CGFloat = 580
        static let expandedHitHeight: CGFloat = 540
        static let settingsWidth: CGFloat = 520
        static let settingsHeight: CGFloat = 620
        static let settingsSegmentedWidth: CGFloat = 280

        static let collapsedEarInset: CGFloat = 8
        static let collapsedTopEarRadius: CGFloat = 8
        static let collapsedBottomRadius: CGFloat = 11
        static let poppedBottomRadius: CGFloat = 15
        static let expandedBottomRadius: CGFloat = 22
        static let minHeaderHeight: CGFloat = 34
        static let horizontalInset: CGFloat = 16

        static let cardCornerRadius: CGFloat = 10
        static let rowCornerRadius: CGFloat = 8
        static let mentionCellRadius: CGFloat = 7
        static let smallCornerRadius: CGFloat = 6
        static let chipCornerRadius: CGFloat = 5

        static let inboxScrollMaxHeight: CGFloat = 210
        static let archiveListMaxHeight: CGFloat = 340
        static let archiveDetailMaxHeight: CGFloat = 310

        static let mentionInnerPadding: CGFloat = 10
        static let mentionCellSpacing: CGFloat = 8
        static let mentionCellHeight: CGFloat = 32
        static let mentionSectionSpacing: CGFloat = 10

        static let reminderPopExtraWidth: CGFloat = 28
        static let reminderPopExtraHeight: CGFloat = 14
        static let reminderPopoverWidth: CGFloat = 200

        static let ambientDotSize: CGFloat = 5.5
        static let footerDotSize: CGFloat = 5
        static let vaultBadgeDrawerSize: CGFloat = 11
        static let vaultBadgeSettingsSize: CGFloat = 14
    }

    enum Typography {
        static let sectionLabelSize: CGFloat = 10
        static let sectionTracking: CGFloat = 1.1
        static let bodySize: CGFloat = 13
        static let compactBodySize: CGFloat = 12.5
        static let captionSize: CGFloat = 11.5
        static let stripSize: CGFloat = 11
        static let pillSize: CGFloat = 10
        static let microSize: CGFloat = 10
        static let headerDateSize: CGFloat = 11.5
        static let settingsFooterSize: CGFloat = 11.5
        static let settingsCaptionSize: CGFloat = 11

        static let body = Font.system(size: bodySize)
        static let compactBody = Font.system(size: compactBodySize)
        static let caption = Font.system(size: captionSize)
        static let stripMedium = Font.system(size: stripSize, weight: .medium)
        static let sectionLabel = Font.system(size: sectionLabelSize, weight: .semibold)
    }

    enum Motion {
        static let expandSpring = Animation.spring(response: 0.44, dampingFraction: 0.82, blendDuration: 0.12)
        static let collapseSpring = Animation.spring(response: 0.34, dampingFraction: 0.88, blendDuration: 0.10)
        static let reminderPopSpring = Animation.spring(response: 0.40, dampingFraction: 0.66, blendDuration: 0.10)
        static let reminderSettleSpring = Animation.spring(response: 0.38, dampingFraction: 0.84, blendDuration: 0.10)

        static let interactiveSpring = Animation.spring(response: 0.26, dampingFraction: 0.88)
        static let panelSpring = Animation.spring(response: 0.28, dampingFraction: 0.85)
        static let reorderSpring = Animation.spring(response: 0.26, dampingFraction: 0.86)
        static let snappySpring = Animation.spring(response: 0.24, dampingFraction: 0.78)
        static let dotPulseSpring = Animation.spring(response: 0.28, dampingFraction: 0.72)
        static let chipSpring = Animation.spring(response: 0.22, dampingFraction: 0.86)

        static let quickEase = Animation.easeOut(duration: 0.14)
        static let mediumEase = Animation.easeOut(duration: 0.18)
        static let slowEase = Animation.easeOut(duration: 0.22)
        static let fadeEase = Animation.easeOut(duration: 0.25)
        static let collapseFadeEase = Animation.easeIn(duration: 0.14)
        static let reduceMotionEase = Animation.linear(duration: 0.14)

        static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation {
            reduceMotion ? reduceMotionEase : animation
        }
    }
}
