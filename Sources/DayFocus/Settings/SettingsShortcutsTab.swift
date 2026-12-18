import DayFocusCore
import SwiftUI

extension SettingsView {
    var shortcutsTabView: some View {
        SettingsPaneContainer {
            VStack(alignment: .leading, spacing: Space.sm) {
                Text(t.sectionDrawerShortcuts)
                    .font(.system(size: DrawerTheme.Typography.settingsFooterSize, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .gridProbe("shortcutsGlobalHeader", area: "", edge: "=shortcutsLead<")

                VStack(spacing: Space.sm) {
                    shortcutRow(t.shortcutToggleLabel, keys: [store.settings.hotKeyPreset.displayTitle])
                    shortcutRow(t.shortcutFocusBig3Items, keys: ["⌘1", "⌘2", "⌘3"])
                    shortcutRow(t.shortcutUndoLabel, keys: ["⌘Z"])
                    shortcutRow(t.shortcutSwitchFilter, keys: ["⌘←", "⌘→"])
                    shortcutRow(t.shortcutToggleArchive, keys: ["⌘B"])
                    shortcutRow(t.shortcutPinDrawer, keys: ["⌘P"])
                    shortcutRow(t.shortcutToggleDone, keys: ["⌘H"])
                    shortcutRow(t.shortcutSettingsLabel, keys: ["⌘,"])
                }
            }

            SettingsPaneDivider()

            VStack(alignment: .leading, spacing: Space.sm) {
                Text(t.sectionEditorShortcuts)
                    .font(.system(size: DrawerTheme.Typography.settingsFooterSize, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .gridProbe("shortcutsEditorHeader", area: "", edge: "=shortcutsLead<")

                VStack(spacing: Space.sm) {
                    shortcutRow(t.shortcutTabModeLabel, keys: ["Tab", "⌘T"])
                    shortcutRow(t.shortcutAtReminderLabel, keys: ["@"])
                    shortcutRow(t.shortcutEscLabel, keys: ["Esc", "⌘W"])
                }
            }

            SettingsCaptionText(t.shortcutsFooter)
                .padding(.top, Space.xs)
        }
    }

    private func shortcutRow(_ label: String, keys: [String]) -> some View {
        HStack(spacing: Space.sm) {
            Text(label)
                .font(DrawerTheme.Typography.body)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: Space.md)

            HStack(spacing: Space.xs) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(.system(size: DrawerTheme.Typography.captionSize, weight: .medium, design: .monospaced))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                .fill(Color(nsColor: .controlBackgroundColor))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.7)
                                )
                        )
                }
            }
        }
        .frame(minHeight: Space.xl)
    }
}
