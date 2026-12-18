import AppKit
import DayFocusCore
import SwiftUI

enum RevealInFinderHelper {
    @MainActor
    static func reveal(fileURL: URL, fallbackDirectory: URL) {
        if FileManager.default.fileExists(atPath: fileURL.path) {
            NSWorkspace.shared.activateFileViewerSelecting([fileURL])
        } else {
            NSWorkspace.shared.open(fallbackDirectory)
        }
    }
}

enum ReminderMentionHelper {
    static func nextIndex(current: Int, count: Int, direction: MentionNavDirection) -> Int {
        guard count > 0 else { return 0 }
        let safeCurrent = min(max(0, current), count - 1)
        let cols = min(2, count)
        let step: Int = switch direction {
        case .left: -1
        case .right: 1
        case .up: -cols
        case .down: cols
        }
        return (safeCurrent + step + count) % count
    }

    static func removingMentionToken(from text: String) -> String {
        guard let match = ReminderTime.activeMention(in: text) else { return text }
        var updated = text
        updated.removeSubrange(match.tokenRange)
        return updated
            .replacingOccurrences(of: "[ \\t]{2,}$", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }
}

/// Isolates pointer hover state inside a single row and tracks reliably inside `.nonactivatingPanel`
/// windows even while `NSRunningApplication.current.isActive == false`.
struct HoverScope<Content: View>: View {
    @State private var isHovered = false
    @ViewBuilder let content: (Bool) -> Content

    var body: some View {
        content(isHovered)
            .contentShape(Rectangle())
            .background(
                HoverTrackingBridge { hovering in
                    if isHovered != hovering {
                        isHovered = hovering
                    }
                }
            )
    }
}

@MainActor
final class HoverTrackingNSView: NSView {
    var onHoverChange: ((Bool) -> Void)?
    private var trackingArea: NSTrackingArea?
    private(set) var isCurrentlyHovered = false
    nonisolated(unsafe) private var menuEndObserver: Any?

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingArea {
            removeTrackingArea(existing)
            trackingArea = nil
        }
        guard window != nil else { return }
        var options: NSTrackingArea.Options = [
            .mouseEnteredAndExited,
            .activeAlways,
            .inVisibleRect
        ]
        if isCurrentlyHovered {
            options.insert(.assumeInside)
        }
        let area = NSTrackingArea(rect: .zero, options: options, owner: self, userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            updateTrackingAreas()
        }
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil {
            if let existing = trackingArea {
                removeTrackingArea(existing)
                trackingArea = nil
            }
            removeMenuObserver()
            isCurrentlyHovered = false
        }
        super.viewWillMove(toWindow: newWindow)
    }

    override func mouseEntered(with event: NSEvent) {
        reportHover(true)
    }

    override func mouseExited(with event: NSEvent) {
        reportHover(false)
    }

    private func reportHover(_ hovering: Bool) {
        guard isCurrentlyHovered != hovering else { return }
        isCurrentlyHovered = hovering
        if hovering {
            installMenuObserver()
        } else {
            removeMenuObserver()
        }
        onHoverChange?(hovering)
    }

    private func installMenuObserver() {
        guard menuEndObserver == nil else { return }
        menuEndObserver = NotificationCenter.default.addObserver(
            forName: NSMenu.didEndTrackingNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.syncHoverAfterMenuClosed()
            }
        }
    }

    private func removeMenuObserver() {
        if let observer = menuEndObserver {
            NotificationCenter.default.removeObserver(observer)
            menuEndObserver = nil
        }
    }

    private func syncHoverAfterMenuClosed() {
        guard isCurrentlyHovered else { return }
        if !isPointerInsideVisibleBounds() {
            reportHover(false)
        }
    }

    private func isPointerInsideVisibleBounds() -> Bool {
        guard let window, window.isVisible, !window.ignoresMouseEvents else { return false }
        let screenPoint = NSEvent.mouseLocation
        guard NSWindow.windowNumber(at: screenPoint, belowWindowWithWindowNumber: 0) == window.windowNumber else {
            return false
        }
        let windowPoint = window.convertPoint(fromScreen: screenPoint)
        let localPoint = convert(windowPoint, from: nil)
        return visibleRect.contains(localPoint)
    }

    deinit {
        if let observer = menuEndObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}

private struct HoverTrackingBridge: NSViewRepresentable {
    let onHoverChange: (Bool) -> Void

    func makeNSView(context: Context) -> HoverTrackingNSView {
        let view = HoverTrackingNSView()
        view.onHoverChange = onHoverChange
        return view
    }

    func updateNSView(_ nsView: HoverTrackingNSView, context: Context) {
        nsView.onHoverChange = onHoverChange
    }
}

struct TactilePressButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.96
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? pressedScale : 1.0))
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
    }
}

/// Primary action button synced to `@Environment(\.drawerPalette)` so alerts, updates, and popovers echo Settings themes.
struct ThemedPrimaryButton: View {
    let title: String
    var fillWidth: Bool = false
    var isCapsule: Bool = false
    var compact: Bool = false
    let action: () -> Void

    @Environment(\.drawerPalette) private var palette
    @State private var isHovered = false

    var body: some View {
        let height: CGFloat = compact ? Space.xxl : (isCapsule ? Space.section : 28)
        let horizontalPadding: CGFloat = compact ? Space.sm : Space.md
        Button(action: action) {
            Text(title)
                .font(.system(
                    size: compact ? DrawerTheme.Typography.settingsFooterSize : DrawerTheme.Typography.bodySize,
                    weight: .semibold
                ))
                .foregroundStyle(palette.onAccent)
                .lineLimit(1)
                .padding(.horizontal, horizontalPadding)
                .frame(maxWidth: fillWidth ? .infinity : nil)
                .frame(height: height)
                .background(buttonBackground)
                .contentShape(Rectangle())
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: fillWidth ? 0.98 : 0.96))
        .onHover { hovering in
            isHovered = hovering
        }
    }

    @ViewBuilder
    private var buttonBackground: some View {
        if isCapsule {
            Capsule()
                .fill(palette.accentSolid)
                .overlay(Capsule().fill(Color.white.opacity(isHovered ? 0.10 : 0)))
        } else {
            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                .fill(palette.accentSolid)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                        .fill(Color.white.opacity(isHovered ? 0.10 : 0))
                )
        }
    }
}

/// Neutral secondary button matching `ThemedPrimaryButton` height and shape across alerts, updates, and popovers.
struct ThemedSecondaryButton: View {
    let title: String
    var fillWidth: Bool = false
    var isCapsule: Bool = false
    var compact: Bool = false
    var isDestructive: Bool = false
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false

    var body: some View {
        let height: CGFloat = compact ? Space.xxl : (isCapsule ? Space.section : 28)
        let horizontalPadding: CGFloat = compact ? Space.sm : Space.md
        let baseOpacity = colorScheme == .dark ? 0.13 : 0.08
        let hoverOpacity = colorScheme == .dark ? 0.19 : 0.13
        let foreground: Color = isDestructive ? DrawerTheme.Colors.settingsAlertRed : .primary

        Button(action: action) {
            Text(title)
                .font(.system(
                    size: compact ? DrawerTheme.Typography.settingsFooterSize : DrawerTheme.Typography.bodySize,
                    weight: .medium
                ))
                .foregroundStyle(foreground)
                .lineLimit(1)
                .padding(.horizontal, horizontalPadding)
                .frame(maxWidth: fillWidth ? .infinity : nil)
                .frame(height: height)
                .background(buttonBackground(opacity: isHovered ? hoverOpacity : baseOpacity))
                .contentShape(Rectangle())
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: fillWidth ? 0.98 : 0.96))
        .onHover { hovering in
            isHovered = hovering
        }
    }

    @ViewBuilder
    private func buttonBackground(opacity: Double) -> some View {
        if isCapsule {
            Capsule()
                .fill(Color.primary.opacity(opacity))
        } else {
            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                .fill(Color.primary.opacity(opacity))
        }
    }
}

struct CompletionCheckboxView: View {
    let isDone: Bool
    let isFocused: Bool
    let isDue: Bool
    let size: CGFloat
    let accessibilityLabel: String
    let action: () -> Void
    @Environment(\.drawerPalette) private var palette

    private var strokeColor: Color {
        if isDue { return palette.alertRed }
        if isFocused { return palette.accent }
        return palette.checkboxStroke
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                if isDone {
                    Circle()
                        .fill(palette.doneAccent)
                        .frame(width: size, height: size)
                    Image(systemName: "checkmark")
                        .font(.system(size: max(9, size * 0.56), weight: .bold))
                        .foregroundStyle(palette.checkmarkForeground)
                } else {
                    Circle()
                        .strokeBorder(strokeColor, lineWidth: (isFocused || isDue) ? 1.5 : 1.2)
                        .frame(width: size, height: size)
                    if isDue {
                        Circle()
                            .fill(palette.alertRed.opacity(0.20))
                            .frame(width: size, height: size)
                    } else if isFocused {
                        Circle()
                            .fill(palette.accent.opacity(0.18))
                            .frame(width: size, height: size)
                    }
                }
            }
            .frame(width: size + 8, height: size + 8)
            .contentShape(Circle())
        }
        .buttonStyle(TactilePressButtonStyle(pressedScale: 0.88))
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }
}

enum MentionMenuStyle {
    case darkObsidian
    case nativeAdaptive
}

struct ReminderMentionMenuView: View {
    let suggestions: [ReminderSuggestion]
    let selectedIndex: Int
    let style: MentionMenuStyle
    let t: L10n
    let onPick: (ReminderSuggestion) -> Void
    var onDismiss: (() -> Void)? = nil

    @Environment(\.drawerPalette) private var palette

    private var accentColor: Color {
        palette.accent
    }

    var body: some View {
        let clampedSelected = min(max(0, selectedIndex), max(0, suggestions.count - 1))
        let columns = [
            GridItem(.flexible(), spacing: Space.sm),
            GridItem(.flexible(), spacing: Space.sm)
        ]

        VStack(alignment: .leading, spacing: Space.sm) {
            headerRow

            LazyVGrid(columns: columns, alignment: .leading, spacing: Space.sm) {
                ForEach(Array(suggestions.enumerated()), id: \.element.id) { idx, suggestion in
                    suggestionButton(suggestion, isSelected: idx == clampedSelected)
                }
            }
        }
        .modifier(MentionContainerStyle(style: style, palette: palette))
    }

    private var headerRow: some View {
        let accent = accentColor.opacity(style == .darkObsidian ? 0.92 : 1.0)
        return HStack(spacing: Space.xs) {
            Image(systemName: "alarm.fill")
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .foregroundStyle(accent)
            Text(t.reminderMentionHeader)
                .font(.system(size: DrawerTheme.Typography.stripSize, weight: .semibold))
                .foregroundStyle(style == .darkObsidian ? palette.textBody : .primary)
            Spacer(minLength: Space.md)
            Text(t.reminderMentionNavHint)
                .font(.system(size: DrawerTheme.Typography.pillSize))
                .foregroundStyle(style == .darkObsidian ? palette.textDim : .secondary)
                .lineLimit(1)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.a11yDismissPopoverButton)
            }
        }
    }

    private func suggestionButton(_ suggestion: ReminderSuggestion, isSelected: Bool) -> some View {
        let tagText: String? = switch suggestion.kind {
        case .relative: suggestion.subtitle
        case .nextHour: t.reminderNextHourTag
        case .exact: nil
        }
        let accent = accentColor
        let defaultText = style == .darkObsidian ? palette.textPrimary : Color.primary
        let unselectedFill = style == .darkObsidian ? palette.surfaceQuickButton : Color.primary.opacity(0.05)
        let unselectedBorder = style == .darkObsidian ? palette.borderCard : Color.primary.opacity(0.07)

        return Button {
            onPick(suggestion)
        } label: {
            HStack(spacing: Space.sm) {
                Text(suggestion.time.formatted)
                    .font(.system(size: DrawerTheme.Typography.bodySize, weight: isSelected ? .semibold : .medium))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? accent : defaultText)
                Spacer(minLength: 0)
                if let tagText {
                    Text(tagText)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? accent.opacity(0.85) : (style == .darkObsidian ? palette.textMuted : .secondary))
                }
            }
            .padding(.horizontal, Space.sm)
            .frame(maxWidth: .infinity, minHeight: DrawerTheme.Metrics.mentionCellHeight, maxHeight: DrawerTheme.Metrics.mentionCellHeight)
            .background(
                RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                    .fill(isSelected ? accent.opacity(0.16) : unselectedFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                            .strokeBorder(isSelected ? accent.opacity(0.50) : unselectedBorder, lineWidth: isSelected ? 0.8 : 0.5)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct MentionContainerStyle: ViewModifier {
    let style: MentionMenuStyle
    let palette: DrawerPalette

    func body(content: Content) -> some View {
        switch style {
        case .darkObsidian:
            content
                .padding(Space.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .fill(palette.mentionPopupSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                                .strokeBorder(palette.accent.opacity(0.28), lineWidth: 0.7)
                        )
                )
        case .nativeAdaptive:
            content
                .padding(.leading, Space.xxl)
                .padding(.bottom, Space.xs)
        }
    }
}
