import DayFocusCore
import SwiftUI

/// Multi-theme palette presets (Light & Dark variants) layered cleanly on top of `DrawerTheme`.
extension DrawerTheme {
    struct SwatchPreview: Sendable {
        let surface: Color
        let accent: Color
    }

    static func palette(
        for theme: AppTheme,
        isLight: Bool,
        forceObsidianShell: Bool = false
    ) -> DrawerPalette {
        var resolved: DrawerPalette = switch (theme, isLight) {
        case (.violet, true): lightPalette
        case (.violet, false): darkPalette
        case (.warmPaper, true): warmPaperLight
        case (.warmPaper, false): warmPaperDark
        case (.slateOcean, true): slateOceanLight
        case (.slateOcean, false): slateOceanDark
        case (.forestSage, true): forestSageLight
        case (.forestSage, false): forestSageDark
        case (.monochrome, true): monochromeLight
        case (.monochrome, false): monochromeDark
        }
        if forceObsidianShell {
            resolved.shellBackground = Colors.obsidianBlack
        }
        return resolved
    }

    /// Tint color for native macOS controls (checkboxes, sliders) where macOS draws white glyphs on fill.
    static func settingsTint(for theme: AppTheme, colorScheme: ColorScheme) -> Color {
        if theme == .monochrome && colorScheme == .dark {
            return Color(red: 0.34, green: 0.34, blue: 0.38)
        }
        return settingsAccentText(for: theme, colorScheme: colorScheme)
    }

    /// High-contrast accent color for text links, badges, and chips inside Settings & About views.
    static func settingsAccentText(for theme: AppTheme, colorScheme: ColorScheme) -> Color {
        let rgb = accentSRGB(for: theme, isDark: colorScheme == .dark)
        return Color(red: rgb.r, green: rgb.g, blue: rgb.b)
    }

    static func accentSRGB(for theme: AppTheme, isDark: Bool) -> (r: Double, g: Double, b: Double) {
        switch (theme, isDark) {
        case (.violet, false): return (0.486, 0.227, 0.929)
        case (.violet, true): return (0.720, 0.580, 0.980)
        case (.warmPaper, false): return (0.761, 0.369, 0.094)
        case (.warmPaper, true): return (0.941, 0.643, 0.365)
        case (.slateOcean, false): return (0.145, 0.388, 0.922)
        case (.slateOcean, true): return (0.376, 0.647, 0.980)
        case (.forestSage, false): return (0.082, 0.502, 0.239)
        case (.forestSage, true): return (0.361, 0.839, 0.553)
        case (.monochrome, false): return (0.153, 0.153, 0.165)
        case (.monochrome, true): return (0.894, 0.894, 0.906)
        }
    }

    static func swatchPreview(for theme: AppTheme, colorScheme: ColorScheme) -> SwatchPreview {
        let isDark = colorScheme == .dark
        let accent = settingsAccentText(for: theme, colorScheme: colorScheme)
        let surface: Color = switch (theme, isDark) {
        case (.violet, false): Color(red: 0.953, green: 0.945, blue: 0.980)
        case (.violet, true): Color(red: 0.090, green: 0.075, blue: 0.141)
        case (.warmPaper, false): Color(red: 0.961, green: 0.925, blue: 0.878)
        case (.warmPaper, true): Color(red: 0.129, green: 0.098, blue: 0.071)
        case (.slateOcean, false): Color(red: 0.918, green: 0.945, blue: 0.980)
        case (.slateOcean, true): Color(red: 0.051, green: 0.086, blue: 0.141)
        case (.forestSage, false): Color(red: 0.918, green: 0.957, blue: 0.925)
        case (.forestSage, true): Color(red: 0.047, green: 0.106, blue: 0.071)
        case (.monochrome, false): Color(red: 0.925, green: 0.925, blue: 0.937)
        case (.monochrome, true): Color(red: 0.094, green: 0.094, blue: 0.106)
        }
        return SwatchPreview(surface: surface, accent: accent)
    }

    // MARK: - Preset Palettes

    private static let warmPaperLight = makeLight(
        shell: Color(red: 0.973, green: 0.957, blue: 0.925),
        card: Color(red: 1.0, green: 0.992, blue: 0.976),
        inkBase: Color(red: 0.15, green: 0.11, blue: 0.07),
        borderBase: Color(red: 0.24, green: 0.16, blue: 0.08),
        accent: Color(red: 0.761, green: 0.369, blue: 0.094),
        doneAccent: Color(red: 0.639, green: 0.494, blue: 0.365),
        noteSlate: Color(red: 0.549, green: 0.471, blue: 0.396),
        todoBadgeTint: Color(red: 0.651, green: 0.294, blue: 0.059)
    )

    private static let warmPaperDark = makeDark(
        shell: Color(red: 0.071, green: 0.059, blue: 0.047),
        inkBase: Color(red: 0.99, green: 0.96, blue: 0.92),
        accent: Color(red: 0.941, green: 0.643, blue: 0.365),
        accentSolid: Color(red: 0.788, green: 0.408, blue: 0.125),
        onAccent: .white,
        doneAccent: Color(red: 0.620, green: 0.510, blue: 0.408),
        checkmarkForeground: Color(red: 0.071, green: 0.059, blue: 0.047),
        noteSlate: Color(red: 0.612, green: 0.541, blue: 0.471),
        todoBadgeTint: Color(red: 0.949, green: 0.706, blue: 0.471),
        dragCard: Color(red: 0.114, green: 0.094, blue: 0.078),
        toast: Color(red: 0.125, green: 0.102, blue: 0.082),
        mention: Color(red: 0.094, green: 0.075, blue: 0.059),
        inlineEditor: Color(red: 0.102, green: 0.082, blue: 0.067)
    )

    private static let slateOceanLight = makeLight(
        shell: Color(red: 0.953, green: 0.965, blue: 0.980),
        card: .white,
        inkBase: Color(red: 0.07, green: 0.11, blue: 0.19),
        borderBase: Color(red: 0.06, green: 0.12, blue: 0.24),
        accent: Color(red: 0.145, green: 0.388, blue: 0.922),
        doneAccent: Color(red: 0.392, green: 0.518, blue: 0.722),
        noteSlate: Color(red: 0.392, green: 0.455, blue: 0.545),
        todoBadgeTint: Color(red: 0.114, green: 0.306, blue: 0.847)
    )

    private static let slateOceanDark = makeDark(
        shell: Color(red: 0.027, green: 0.043, blue: 0.071),
        inkBase: Color(red: 0.95, green: 0.97, blue: 1.0),
        accent: Color(red: 0.376, green: 0.647, blue: 0.980),
        accentSolid: Color(red: 0.145, green: 0.388, blue: 0.922),
        onAccent: .white,
        doneAccent: Color(red: 0.416, green: 0.522, blue: 0.678),
        checkmarkForeground: Color(red: 0.027, green: 0.043, blue: 0.071),
        noteSlate: Color(red: 0.482, green: 0.561, blue: 0.659),
        todoBadgeTint: Color(red: 0.486, green: 0.722, blue: 0.988),
        dragCard: Color(red: 0.067, green: 0.098, blue: 0.153),
        toast: Color(red: 0.075, green: 0.110, blue: 0.169),
        mention: Color(red: 0.055, green: 0.086, blue: 0.133),
        inlineEditor: Color(red: 0.063, green: 0.094, blue: 0.149)
    )

    private static let forestSageLight = makeLight(
        shell: Color(red: 0.953, green: 0.969, blue: 0.957),
        card: Color(red: 0.988, green: 0.996, blue: 0.988),
        inkBase: Color(red: 0.07, green: 0.14, blue: 0.10),
        borderBase: Color(red: 0.06, green: 0.18, blue: 0.10),
        accent: Color(red: 0.082, green: 0.502, blue: 0.239),
        doneAccent: Color(red: 0.376, green: 0.569, blue: 0.455),
        noteSlate: Color(red: 0.376, green: 0.471, blue: 0.416),
        todoBadgeTint: Color(red: 0.086, green: 0.396, blue: 0.204)
    )

    private static let forestSageDark = makeDark(
        shell: Color(red: 0.027, green: 0.055, blue: 0.039),
        inkBase: Color(red: 0.95, green: 0.99, blue: 0.96),
        accent: Color(red: 0.361, green: 0.839, blue: 0.553),
        accentSolid: Color(red: 0.086, green: 0.502, blue: 0.235),
        onAccent: .white,
        doneAccent: Color(red: 0.404, green: 0.580, blue: 0.478),
        checkmarkForeground: Color(red: 0.027, green: 0.055, blue: 0.039),
        noteSlate: Color(red: 0.455, green: 0.565, blue: 0.502),
        todoBadgeTint: Color(red: 0.455, green: 0.878, blue: 0.627),
        dragCard: Color(red: 0.067, green: 0.118, blue: 0.090),
        toast: Color(red: 0.075, green: 0.133, blue: 0.098),
        mention: Color(red: 0.055, green: 0.102, blue: 0.075),
        inlineEditor: Color(red: 0.063, green: 0.114, blue: 0.082)
    )

    private static let monochromeLight = makeLight(
        shell: Color(red: 0.961, green: 0.961, blue: 0.965),
        card: .white,
        inkBase: Color(red: 0.09, green: 0.09, blue: 0.10),
        borderBase: .black,
        accent: Color(red: 0.153, green: 0.153, blue: 0.165),
        doneAccent: Color(red: 0.443, green: 0.443, blue: 0.478),
        noteSlate: Color(red: 0.443, green: 0.443, blue: 0.478),
        todoBadgeTint: Color(red: 0.153, green: 0.153, blue: 0.165)
    )

    private static let monochromeDark = makeDark(
        shell: Color(red: 0.020, green: 0.020, blue: 0.024),
        inkBase: .white,
        accent: Color(red: 0.894, green: 0.894, blue: 0.906),
        accentSolid: Color(red: 0.894, green: 0.894, blue: 0.906),
        onAccent: Color(red: 0.07, green: 0.07, blue: 0.08),
        doneAccent: Color(red: 0.443, green: 0.443, blue: 0.478),
        checkmarkForeground: Color(red: 0.035, green: 0.035, blue: 0.043),
        noteSlate: Color(red: 0.541, green: 0.541, blue: 0.576),
        todoBadgeTint: Color(red: 0.894, green: 0.894, blue: 0.906),
        dragCard: Color(red: 0.082, green: 0.082, blue: 0.090),
        toast: Color(red: 0.094, green: 0.094, blue: 0.106),
        mention: Color(red: 0.071, green: 0.071, blue: 0.078),
        inlineEditor: Color(red: 0.086, green: 0.086, blue: 0.098)
    )

    // MARK: - Palette Builders

    private static func makeLight(
        shell: Color,
        card: Color,
        inkBase: Color,
        borderBase: Color,
        accent: Color,
        doneAccent: Color,
        noteSlate: Color,
        todoBadgeTint: Color
    ) -> DrawerPalette {
        DrawerPalette(
            isLight: true,
            shellBackground: shell,
            shellBorderTop: borderBase.opacity(0.08),
            shellBorderMid: borderBase.opacity(0.12),
            shellBorderBottom: borderBase.opacity(0.15),
            shellBorderCollapsed: borderBase.opacity(0.10),
            shellBorderHover: borderBase.opacity(0.18),
            shellShadow: Color.black.opacity(0.16),
            accent: accent,
            accentSolid: accent,
            onAccent: .white,
            doneAccent: doneAccent,
            checkmarkForeground: .white,
            alertRed: Color(red: 0.86, green: 0.15, blue: 0.15),
            deleteRed: Color(red: 0.86, green: 0.15, blue: 0.15),
            noteSlate: noteSlate,
            todoBadgeTint: todoBadgeTint,
            todoBadgeFill: accent.opacity(0.12),
            syncWarning: Color(red: 0.82, green: 0.45, blue: 0.04),
            textPrimary: inkBase.opacity(0.95),
            textStrong: inkBase,
            textBody: inkBase.opacity(0.90),
            textSecondary: inkBase.opacity(0.76),
            textMuted: inkBase.opacity(0.66),
            textDim: inkBase.opacity(0.58),
            textPlaceholder: inkBase.opacity(0.56),
            textFaint: inkBase.opacity(0.50),
            pastDayText: inkBase.opacity(0.58),
            strikethrough: borderBase.opacity(0.28),
            divider: borderBase.opacity(0.09),
            surfaceSubtle: borderBase.opacity(0.032),
            surfaceSubtleHover: borderBase.opacity(0.058),
            surfaceCard: card.opacity(0.94),
            surfaceCardHover: card,
            surfaceInput: card.opacity(0.96),
            surfaceInputFocused: card,
            surfaceChip: borderBase.opacity(0.062),
            surfacePill: borderBase.opacity(0.068),
            surfaceFilterSelected: borderBase.opacity(0.090),
            surfaceQuickButton: borderBase.opacity(0.058),
            surfaceDisabledButton: borderBase.opacity(0.062),
            dragCardFill: card,
            toastSurface: card,
            mentionPopupSurface: card,
            inlineEditorSurface: card,
            borderSubtle: borderBase.opacity(0.085),
            borderCard: borderBase.opacity(0.105),
            borderHover: borderBase.opacity(0.155),
            borderFocus: accent.opacity(0.46),
            borderDrag: borderBase.opacity(0.20),
            borderInput: borderBase.opacity(0.135),
            checkboxStroke: borderBase.opacity(0.32),
            ambientDotActive: borderBase.opacity(0.28),
            ambientDotEmpty: borderBase.opacity(0.14)
        )
    }

    private static func makeDark(
        shell: Color,
        inkBase: Color,
        accent: Color,
        accentSolid: Color,
        onAccent: Color,
        doneAccent: Color,
        checkmarkForeground: Color,
        noteSlate: Color,
        todoBadgeTint: Color,
        dragCard: Color,
        toast: Color,
        mention: Color,
        inlineEditor: Color
    ) -> DrawerPalette {
        DrawerPalette(
            isLight: false,
            shellBackground: shell,
            shellBorderTop: inkBase.opacity(Colors.borderShellTopExpandedOpacity),
            shellBorderMid: inkBase.opacity(Colors.borderShellMidExpandedOpacity),
            shellBorderBottom: inkBase.opacity(Colors.borderShellBottomExpandedOpacity),
            shellBorderCollapsed: inkBase.opacity(Colors.borderShellCollapsedOpacity),
            shellBorderHover: inkBase.opacity(Colors.borderShellHoverOpacity),
            shellShadow: .clear,
            accent: accent,
            accentSolid: accentSolid,
            onAccent: onAccent,
            doneAccent: doneAccent,
            checkmarkForeground: checkmarkForeground,
            alertRed: Colors.alertRed,
            deleteRed: Colors.deleteRed,
            noteSlate: noteSlate,
            todoBadgeTint: todoBadgeTint,
            todoBadgeFill: accentSolid.opacity(0.22),
            syncWarning: Colors.syncWarning,
            textPrimary: inkBase.opacity(Colors.textPrimaryOpacity),
            textStrong: inkBase.opacity(0.95),
            textBody: inkBase.opacity(Colors.textBodyOpacity),
            textSecondary: inkBase.opacity(Colors.textSecondaryOpacity),
            textMuted: inkBase.opacity(Colors.textMutedOpacity),
            textDim: inkBase.opacity(Colors.textDimOpacity),
            textPlaceholder: inkBase.opacity(Colors.textPlaceholderOpacity),
            textFaint: inkBase.opacity(Colors.textFaintOpacity),
            pastDayText: inkBase.opacity(0.22),
            strikethrough: inkBase.opacity(0.28),
            divider: inkBase.opacity(Colors.surfaceDividerOpacity),
            surfaceSubtle: inkBase.opacity(Colors.surfaceSubtleOpacity),
            surfaceSubtleHover: inkBase.opacity(Colors.surfaceSubtleHoverOpacity),
            surfaceCard: inkBase.opacity(Colors.surfaceCardOpacity),
            surfaceCardHover: inkBase.opacity(Colors.surfaceCardHoverOpacity),
            surfaceInput: inkBase.opacity(Colors.surfaceInputOpacity),
            surfaceInputFocused: inkBase.opacity(Colors.surfaceInputFocusedOpacity),
            surfaceChip: inkBase.opacity(Colors.surfaceChipOpacity),
            surfacePill: inkBase.opacity(Colors.surfacePillOpacity),
            surfaceFilterSelected: inkBase.opacity(Colors.surfaceFilterSelectedOpacity),
            surfaceQuickButton: inkBase.opacity(0.065),
            surfaceDisabledButton: inkBase.opacity(0.07),
            dragCardFill: dragCard,
            toastSurface: toast,
            mentionPopupSurface: mention,
            inlineEditorSurface: inlineEditor,
            borderSubtle: inkBase.opacity(Colors.borderSubtleOpacity),
            borderCard: inkBase.opacity(Colors.borderCardOpacity),
            borderHover: inkBase.opacity(Colors.borderHoverOpacity),
            borderFocus: inkBase.opacity(Colors.borderFocusOpacity),
            borderDrag: inkBase.opacity(Colors.borderDragOpacity),
            borderInput: inkBase.opacity(0.12),
            checkboxStroke: inkBase.opacity(0.40),
            ambientDotActive: inkBase.opacity(0.28),
            ambientDotEmpty: inkBase.opacity(0.14)
        )
    }
}
