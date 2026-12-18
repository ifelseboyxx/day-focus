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

struct CompletionCheckboxView: View {
    let isDone: Bool
    let isFocused: Bool
    let isDue: Bool
    let size: CGFloat
    let accessibilityLabel: String
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPressed = false

    private var strokeColor: Color {
        if isDue { return DrawerTheme.Colors.alertRed }
        if isFocused { return DrawerTheme.Colors.accentViolet }
        return Color.white.opacity(0.40)
    }

    var body: some View {
        Button {
            if !reduceMotion {
                withAnimation(DrawerTheme.Motion.snappySpring) { isPressed = true }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(160))
                    isPressed = false
                }
            }
            action()
        } label: {
            ZStack {
                if isDone {
                    Circle()
                        .fill(DrawerTheme.Colors.doneViolet)
                        .frame(width: size, height: size)
                    Image(systemName: "checkmark")
                        .font(.system(size: max(9, size * 0.56), weight: .bold))
                        .foregroundStyle(DrawerTheme.Colors.checkmarkForeground)
                } else {
                    Circle()
                        .strokeBorder(strokeColor, lineWidth: (isFocused || isDue) ? 1.5 : 1.2)
                        .frame(width: size, height: size)
                    if isDue {
                        Circle()
                            .fill(DrawerTheme.Colors.alertRed.opacity(0.24))
                            .frame(width: size, height: size)
                    } else if isFocused {
                        Circle()
                            .fill(DrawerTheme.Colors.accentViolet.opacity(0.20))
                            .frame(width: size, height: size)
                    }
                }
            }
            .scaleEffect(reduceMotion ? 1.0 : (isPressed ? 0.84 : 1.0))
            .frame(width: size + 8, height: size + 8)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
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
        .modifier(MentionContainerStyle(style: style))
    }

    private var headerRow: some View {
        let accent = style == .darkObsidian
            ? DrawerTheme.Colors.alertRed.opacity(0.9)
            : DrawerTheme.Colors.settingsAlertRed
        return HStack(spacing: Space.xs) {
            Image(systemName: "alarm.fill")
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .foregroundStyle(accent)
            Text(t.reminderMentionHeader)
                .font(.system(size: DrawerTheme.Typography.stripSize, weight: .semibold))
                .foregroundStyle(style == .darkObsidian ? Color.white.opacity(0.84) : .primary)
            Spacer(minLength: Space.md)
            Text(t.reminderMentionNavHint)
                .font(.system(size: DrawerTheme.Typography.pillSize))
                .foregroundStyle(style == .darkObsidian ? Color.white.opacity(0.42) : .secondary)
                .lineLimit(1)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.48))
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
        let accent = style == .darkObsidian ? DrawerTheme.Colors.alertRed : DrawerTheme.Colors.settingsAlertRed
        let defaultText = style == .darkObsidian ? Color.white.opacity(0.92) : Color.primary
        let unselectedFill = style == .darkObsidian ? Color.white.opacity(0.06) : Color.primary.opacity(0.05)
        let unselectedBorder = style == .darkObsidian ? Color.white.opacity(0.08) : Color.primary.opacity(0.07)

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
                        .foregroundStyle(isSelected ? accent.opacity(0.85) : (style == .darkObsidian ? Color.white.opacity(0.46) : .secondary))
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

    func body(content: Content) -> some View {
        switch style {
        case .darkObsidian:
            content
                .padding(Space.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .fill(DrawerTheme.Colors.mentionPopupSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                                .strokeBorder(DrawerTheme.Colors.alertRed.opacity(0.24), lineWidth: 0.7)
                        )
                )
        case .nativeAdaptive:
            content
                .padding(.leading, Space.xxl)
                .padding(.bottom, Space.xs)
        }
    }
}
