import DayFocusCore
import SwiftUI

extension SettingsView {
    var shortcutsTabView: some View {
        Form {
            Section(t.sectionDrawerShortcuts) {
                shortcutRow(t.shortcutToggleLabel, keys: [store.settings.hotKeyPreset.displayTitle])
                shortcutRow(t.shortcutFocusBig3Items, keys: ["⌘1", "⌘2", "⌘3"])
                shortcutRow(t.shortcutUndoLabel, keys: ["⌘Z"])
                shortcutRow(t.shortcutSwitchFilter, keys: ["⌘←", "⌘→"])
                shortcutRow(t.shortcutToggleArchive, keys: ["⌘B"])
                shortcutRow(t.shortcutPinDrawer, keys: ["⌘P"])
                shortcutRow(t.shortcutToggleDone, keys: ["⌘H"])
                shortcutRow(t.shortcutSettingsLabel, keys: ["⌘,"])
            }

            Section {
                shortcutRow(t.shortcutTabModeLabel, keys: ["Tab", "⌘T"])
                shortcutRow(t.shortcutAtReminderLabel, keys: ["@"])
                shortcutRow(t.shortcutEscLabel, keys: ["Esc", "⌘W"])
            } header: {
                Text(t.sectionEditorShortcuts)
            } footer: {
                Text(t.shortcutsFooter)
                    .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                    .foregroundStyle(.secondary)
                    .padding(.top, Space.xs)
            }
        }
        .formStyle(.grouped)
    }

    private func shortcutRow(_ label: String, keys: [String]) -> some View {
        HStack(spacing: Space.sm) {
            Text(label)
                .font(DrawerTheme.Typography.body)
                .foregroundStyle(.primary)
            Spacer(minLength: Space.md)
            HStack(spacing: Space.xs) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(.system(size: DrawerTheme.Typography.captionSize, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.primary)
                        .fixedSize()
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, Space.xs)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                .fill(Color.primary.opacity(0.07))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.6)
                                )
                        )
                }
            }
        }
        .padding(.vertical, 2)
    }
}
