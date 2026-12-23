import SwiftUI

/// Centralized design tokens for the drawer, ambient top bezel, and settings views.
/// Keep this file pure SwiftUI so themes can be forked without AppKit or core dependencies.
enum DrawerTheme {
    enum Colors {
        static let obsidianBlack = Color(red: 0.024, green: 0.022, blue: 0.036)
        static let accentViolet = Color(red: 0.72, green: 0.58, blue: 0.98)
        static let accentVioletSolid = Color(red: 0.49, green: 0.30, blue: 0.93)
        static let settingsAccentLight = Color(red: 0.486, green: 0.227, blue: 0.929)
        static let doneViolet = Color(red: 0.533, green: 0.486, blue: 0.690)
        static let deleteRed = Color(red: 0.94, green: 0.32, blue: 0.30)
        static let alertRed = Color(red: 1.0, green: 0.34, blue: 0.34)
        static let settingsAlertRed = Color(red: 0.96, green: 0.32, blue: 0.32)

        static func settingsAccent(for colorScheme: ColorScheme) -> Color {
            colorScheme == .dark ? accentViolet : settingsAccentLight
        }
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

    static let darkPalette = DrawerPalette(
        isLight: false,
        shellBackground: Colors.obsidianBlack,
        shellBorderTop: Color.white.opacity(Colors.borderShellTopExpandedOpacity),
        shellBorderMid: Color.white.opacity(Colors.borderShellMidExpandedOpacity),
        shellBorderBottom: Color.white.opacity(Colors.borderShellBottomExpandedOpacity),
        shellBorderCollapsed: Color.white.opacity(Colors.borderShellCollapsedOpacity),
        shellBorderHover: Color.white.opacity(Colors.borderShellHoverOpacity),
        shellShadow: .clear,
        accent: Colors.accentViolet,
        accentSolid: Colors.accentVioletSolid,
        onAccent: .white,
        doneAccent: Colors.doneViolet,
        checkmarkForeground: .black,
        alertRed: Colors.alertRed,
        deleteRed: Colors.deleteRed,
        noteSlate: Colors.noteSlate,
        todoBadgeTint: Colors.todoBadgeTint,
        todoBadgeFill: Colors.todoBadgeFill,
        syncWarning: Colors.syncWarning,
        textPrimary: Color.white.opacity(Colors.textPrimaryOpacity),
        textStrong: Color.white.opacity(0.95),
        textBody: Color.white.opacity(Colors.textBodyOpacity),
        textSecondary: Color.white.opacity(Colors.textSecondaryOpacity),
        textMuted: Color.white.opacity(Colors.textMutedOpacity),
        textDim: Color.white.opacity(Colors.textDimOpacity),
        textPlaceholder: Color.white.opacity(Colors.textPlaceholderOpacity),
        textFaint: Color.white.opacity(Colors.textFaintOpacity),
        pastDayText: Color.white.opacity(0.22),
        strikethrough: Color.white.opacity(0.28),
        divider: Color.white.opacity(Colors.surfaceDividerOpacity),
        surfaceSubtle: Color.white.opacity(Colors.surfaceSubtleOpacity),
        surfaceSubtleHover: Color.white.opacity(Colors.surfaceSubtleHoverOpacity),
        surfaceCard: Color.white.opacity(Colors.surfaceCardOpacity),
        surfaceCardHover: Color.white.opacity(Colors.surfaceCardHoverOpacity),
        surfaceInput: Color.white.opacity(Colors.surfaceInputOpacity),
        surfaceInputFocused: Color.white.opacity(Colors.surfaceInputFocusedOpacity),
        surfaceChip: Color.white.opacity(Colors.surfaceChipOpacity),
        surfacePill: Color.white.opacity(Colors.surfacePillOpacity),
        surfaceFilterSelected: Color.white.opacity(Colors.surfaceFilterSelectedOpacity),
        surfaceQuickButton: Color.white.opacity(0.065),
        surfaceDisabledButton: Color.white.opacity(0.07),
        dragCardFill: Colors.dragCardFill,
        toastSurface: Colors.toastSurface,
        mentionPopupSurface: Colors.mentionPopupSurface,
        inlineEditorSurface: Colors.inlineEditorSurface,
        borderSubtle: Color.white.opacity(Colors.borderSubtleOpacity),
        borderCard: Color.white.opacity(Colors.borderCardOpacity),
        borderHover: Color.white.opacity(Colors.borderHoverOpacity),
        borderFocus: Color.white.opacity(Colors.borderFocusOpacity),
        borderDrag: Color.white.opacity(Colors.borderDragOpacity),
        borderInput: Color.white.opacity(0.12),
        checkboxStroke: Color.white.opacity(0.40),
        ambientDotActive: Color.white.opacity(0.28),
        ambientDotEmpty: Color.white.opacity(0.14)
    )

    static let lightPalette = DrawerPalette(
        isLight: true,
        shellBackground: Color(red: 0.969, green: 0.969, blue: 0.980),
        shellBorderTop: Color.black.opacity(0.08),
        shellBorderMid: Color.black.opacity(0.12),
        shellBorderBottom: Color.black.opacity(0.14),
        shellBorderCollapsed: Color.black.opacity(0.10),
        shellBorderHover: Color.black.opacity(0.18),
        shellShadow: Color.black.opacity(0.16),
        accent: Colors.settingsAccentLight,
        accentSolid: Colors.settingsAccentLight,
        onAccent: .white,
        doneAccent: Color(red: 0.52, green: 0.45, blue: 0.72),
        checkmarkForeground: .white,
        alertRed: Color(red: 0.86, green: 0.15, blue: 0.15),
        deleteRed: Color(red: 0.86, green: 0.15, blue: 0.15),
        noteSlate: Color(red: 0.45, green: 0.44, blue: 0.56),
        todoBadgeTint: Color(red: 0.43, green: 0.16, blue: 0.85),
        todoBadgeFill: Colors.settingsAccentLight.opacity(0.12),
        syncWarning: Color(red: 0.82, green: 0.45, blue: 0.04),
        textPrimary: Color(red: 0.09, green: 0.09, blue: 0.12),
        textStrong: Color(red: 0.07, green: 0.07, blue: 0.10),
        textBody: Color(red: 0.13, green: 0.13, blue: 0.17),
        textSecondary: Color(red: 0.14, green: 0.14, blue: 0.20).opacity(0.76),
        textMuted: Color(red: 0.16, green: 0.16, blue: 0.22).opacity(0.66),
        textDim: Color(red: 0.16, green: 0.16, blue: 0.22).opacity(0.58),
        textPlaceholder: Color(red: 0.16, green: 0.16, blue: 0.22).opacity(0.56),
        textFaint: Color(red: 0.16, green: 0.16, blue: 0.22).opacity(0.50),
        pastDayText: Color(red: 0.18, green: 0.18, blue: 0.24).opacity(0.58),
        strikethrough: Color.black.opacity(0.28),
        divider: Color.black.opacity(0.08),
        surfaceSubtle: Color.black.opacity(0.03),
        surfaceSubtleHover: Color.black.opacity(0.055),
        surfaceCard: Color.white.opacity(0.92),
        surfaceCardHover: Color.white,
        surfaceInput: Color.white.opacity(0.96),
        surfaceInputFocused: Color.white,
        surfaceChip: Color.black.opacity(0.06),
        surfacePill: Color.black.opacity(0.065),
        surfaceFilterSelected: Color.black.opacity(0.085),
        surfaceQuickButton: Color.black.opacity(0.055),
        surfaceDisabledButton: Color.black.opacity(0.06),
        dragCardFill: Color.white,
        toastSurface: Color.white,
        mentionPopupSurface: Color.white,
        inlineEditorSurface: Color.white,
        borderSubtle: Color.black.opacity(0.08),
        borderCard: Color.black.opacity(0.10),
        borderHover: Color.black.opacity(0.15),
        borderFocus: Colors.settingsAccentLight.opacity(0.46),
        borderDrag: Color.black.opacity(0.20),
        borderInput: Color.black.opacity(0.13),
        checkboxStroke: Color.black.opacity(0.30),
        ambientDotActive: Color.black.opacity(0.28),
        ambientDotEmpty: Color.black.opacity(0.13)
    )

    enum Metrics {
        static let drawerWidth: CGFloat = 440
        static let earWidth: CGFloat = 14
        static let expandedCanvasHeight: CGFloat = 720
        static let expandedHitHeight: CGFloat = 680
        static let menuBarCardGap: CGFloat = 6
        static let menuBarCardScreenInset: CGFloat = 8
        /// Clear space around the card inside its window, so the shadow is not cut off.
        static let menuBarCardShadowMargin: CGFloat = 28
        static let menuBarCardClosedScale: CGFloat = 0.96
        static let settingsWidth: CGFloat = 500
        static let settingsHeight: CGFloat = 620
        static let settingsLabelWidth: CGFloat = 112
        static let settingsControlWidth: CGFloat = 220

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
        static let inboxScrollEditingMaxHeight: CGFloat = 296
        static let inboxScrollCompactMaxHeight: CGFloat = 128
        static let archiveListMaxHeight: CGFloat = 340
        static let archiveDetailMaxHeight: CGFloat = 310

        static let mentionInnerPadding: CGFloat = 10
        static let mentionCellSpacing: CGFloat = 8
        static let mentionCellHeight: CGFloat = 32
        static let mentionSectionSpacing: CGFloat = 10

        static let reminderPopExtraWidth: CGFloat = 28
        static let reminderPopExtraHeight: CGFloat = 12
        static let reminderPopoverWidth: CGFloat = 200

        static let ambientDotSize: CGFloat = 5.5
        static let footerDotSize: CGFloat = 5
        static let vaultBadgeDrawerSize: CGFloat = 11
        static let vaultBadgeSettingsSize: CGFloat = 14
    }

    enum Typography {
        static let sectionLabelSize: CGFloat = 10
        static let sectionTracking: CGFloat = 1.1
        static let modalTitleSize: CGFloat = 15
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
        static let expandSpring = Animation.spring(response: 0.34, dampingFraction: 0.88, blendDuration: 0.08)
        static let collapseSpring = Animation.spring(response: 0.26, dampingFraction: 0.94, blendDuration: 0.08)
        static let reminderPopSpring = Animation.spring(response: 0.36, dampingFraction: 0.74, blendDuration: 0.08)
        static let reminderSettleSpring = Animation.spring(response: 0.32, dampingFraction: 0.88, blendDuration: 0.08)

        static let interactiveSpring = Animation.spring(response: 0.24, dampingFraction: 0.90)
        static let panelSpring = Animation.spring(response: 0.26, dampingFraction: 0.88)
        static let reorderSpring = Animation.spring(response: 0.24, dampingFraction: 0.88)
        static let snappySpring = Animation.spring(response: 0.20, dampingFraction: 0.86)
        static let dotPulseSpring = Animation.spring(response: 0.24, dampingFraction: 0.80)
        static let chipSpring = Animation.spring(response: 0.20, dampingFraction: 0.88)

        static let quickEase = Animation.easeOut(duration: 0.14)
        static let mediumEase = Animation.easeOut(duration: 0.18)
        static let slowEase = Animation.easeOut(duration: 0.20)
        static let fadeEase = Animation.easeOut(duration: 0.22)
        static let collapseFadeEase = Animation.easeOut(duration: 0.12)
        static let reduceMotionEase = Animation.linear(duration: 0.14)
        static let stripReturnDuration: Double = 0.20

        static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation {
            reduceMotion ? reduceMotionEase : animation
        }
    }
}

struct DrawerPalette: Sendable {
    let isLight: Bool
    var shellBackground: Color
    let shellBorderTop: Color
    let shellBorderMid: Color
    let shellBorderBottom: Color
    let shellBorderCollapsed: Color
    let shellBorderHover: Color
    let shellShadow: Color
    let accent: Color
    let accentSolid: Color
    let onAccent: Color
    let doneAccent: Color
    let checkmarkForeground: Color
    let alertRed: Color
    let deleteRed: Color
    let noteSlate: Color
    let todoBadgeTint: Color
    let todoBadgeFill: Color
    let syncWarning: Color
    let textPrimary: Color
    let textStrong: Color
    let textBody: Color
    let textSecondary: Color
    let textMuted: Color
    let textDim: Color
    let textPlaceholder: Color
    let textFaint: Color
    let pastDayText: Color
    let strikethrough: Color
    let divider: Color
    let surfaceSubtle: Color
    let surfaceSubtleHover: Color
    let surfaceCard: Color
    let surfaceCardHover: Color
    let surfaceInput: Color
    let surfaceInputFocused: Color
    let surfaceChip: Color
    let surfacePill: Color
    let surfaceFilterSelected: Color
    let surfaceQuickButton: Color
    let surfaceDisabledButton: Color
    let dragCardFill: Color
    let toastSurface: Color
    let mentionPopupSurface: Color
    let inlineEditorSurface: Color
    let borderSubtle: Color
    let borderCard: Color
    let borderHover: Color
    let borderFocus: Color
    let borderDrag: Color
    let borderInput: Color
    let checkboxStroke: Color
    let ambientDotActive: Color
    let ambientDotEmpty: Color
}

private struct DrawerPaletteKey: EnvironmentKey {
    static let defaultValue = DrawerTheme.darkPalette
}

extension EnvironmentValues {
    var drawerPalette: DrawerPalette {
        get { self[DrawerPaletteKey.self] }
        set { self[DrawerPaletteKey.self] = newValue }
    }
}
