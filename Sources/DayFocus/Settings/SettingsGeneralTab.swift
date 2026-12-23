import AppKit
import DayFocusCore
import SwiftUI

extension SettingsView {
    var generalTabView: some View {
        SettingsPaneContainer {
            SettingsPaneRow(alignment: .firstTextBaseline, probeID: "generalStartup") {
                Toggle(
                    t.launchAtLoginLabel,
                    isOn: Binding(
                        get: { launchAtLogin },
                        set: { enabled in
                            _ = LaunchAtLogin.setEnabled(enabled)
                            refreshLaunchAtLoginStatus()
                        }
                    )
                )
                    .toggleStyle(ThemedCheckboxToggleStyle())

                if launchAtLoginRequiresApproval {
                    HStack(spacing: Space.sm) {
                        Text(t.loginItemRequiresApproval)
                            .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                            .foregroundStyle(.orange)
                        SettingsAccentLinkButton(t.loginItemOpenSettings, fontSize: DrawerTheme.Typography.settingsCaptionSize) {
                            LaunchAtLogin.openSystemSettings()
                        }
                    }
                }

                if UpdateChecker.isConfigured {
                    HStack(spacing: Space.sm) {
                        Button(t.checkForUpdatesButton) {
                            updates.checkNow()
                        }
                        .disabled(updates.state == .checking)

                        generalUpdateStatusView
                    }
                }
            }

            SettingsPaneDivider()

            SettingsPaneRow(t.triggerModeLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "generalTrigger") {
                ThemedPopupPicker(
                    selection: $store.settings.triggerMode,
                    options: TriggerMode.allCases,
                    titleForOption: { t.triggerModeTitle($0) },
                    accessibilityLabel: t.triggerModeLabel
                )
                .frame(width: DrawerTheme.Metrics.settingsControlWidth, alignment: .leading)
                .onChange(of: store.settings.triggerMode) { _, _ in
                    onTriggerModeChanged()
                }
            }

            SettingsPaneRow(t.hotKeyLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "generalHotKey") {
                ThemedPopupPicker(
                    selection: $store.settings.hotKeyPreset,
                    options: HotKeyPreset.allCases,
                    titleForOption: { $0.displayTitle },
                    accessibilityLabel: t.hotKeyLabel
                )
                .frame(width: DrawerTheme.Metrics.settingsControlWidth, alignment: .leading)
                .onChange(of: store.settings.hotKeyPreset) { _, newValue in
                    onHotKeyChanged(newValue)
                }

                if windowState.hotKeyConflict {
                    Label(
                        t.msgHotKeyUnavailable(store.settings.hotKeyPreset.displayTitle),
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                    .foregroundStyle(DrawerTheme.Colors.settingsAlertRed)
                }
            }

            SettingsPaneDivider()

            SettingsPaneRow(t.languageLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "generalLanguage") {
                ThemedPopupPicker(
                    selection: $store.settings.language,
                    options: AppLanguage.allCases,
                    titleForOption: { t.languageOptionTitle($0) },
                    accessibilityLabel: t.languageLabel
                )
                .frame(width: DrawerTheme.Metrics.settingsControlWidth, alignment: .leading)
                .onChange(of: store.settings.language) { _, _ in
                    onLanguageChanged()
                }
            }

            SettingsPaneRow(t.timeZoneLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "generalTimeZone") {
                ThemedPopupPicker(
                    selection: Binding(
                        get: {
                            TimeZonePreset(rawValue: store.settings.timeZoneIdentifier ?? "") ?? .system
                        },
                        set: { preset in
                            store.settings.timeZoneIdentifier = preset.identifier
                        }
                    ),
                    options: TimeZonePreset.allCases,
                    titleForOption: { t.timeZonePresetTitle($0) },
                    accessibilityLabel: t.timeZoneLabel
                )
                .frame(width: DrawerTheme.Metrics.settingsControlWidth, alignment: .leading)
            }

            SettingsPaneDivider()

            SettingsPaneRow(t.behaviorRowLabel, colon: t.settingsLabelColon, probeID: "generalBehavior") {
                Toggle(t.playSubtleSoundLabel, isOn: $store.settings.playSubtleSound)
                    .toggleStyle(ThemedCheckboxToggleStyle())

                Toggle(t.midnightResetToggle, isOn: $store.settings.midnightResetEnabled)
                    .toggleStyle(ThemedCheckboxToggleStyle())
            }

            SettingsPaneDivider()

            SettingsPaneRow(alignment: .center, probeID: "generalFooter") {
                HStack(spacing: Space.md) {
                    SettingsAccentLinkButton(t.menuAbout) {
                        onOpenAbout()
                    }

                    Spacer()

                    Button(role: .destructive) {
                        onQuit()
                    } label: {
                        Text(t.menuQuit)
                    }
                    .controlSize(.small)
                }
            }
        }
    }

    @ViewBuilder
    private var generalUpdateStatusView: some View {
        switch updates.state {
        case .checking:
            HStack(spacing: Space.xs) {
                ProgressView().controlSize(.mini)
                Text(t.updateChecking)
            }
            .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
            .foregroundStyle(.secondary)
        case let .available(release):
            SettingsAccentLinkButton(
                t.updateAvailableShort(release.version),
                fontSize: DrawerTheme.Typography.settingsCaptionSize,
                weight: .medium
            ) {
                updates.presentAvailable(release, takingFocus: true)
            }
        case .upToDate:
            Text("\(appVersionShort) · \(t.updateUpToDateShort)")
                .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
        case .failed:
            Text(t.updateFailedShort)
                .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                .foregroundStyle(DrawerTheme.Colors.settingsAlertRed)
                .lineLimit(1)
        case .idle:
            Text(appVersionShort)
                .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
