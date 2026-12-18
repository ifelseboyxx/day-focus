import AppKit
import DayFocusCore
import SwiftUI

extension SettingsView {
    var generalTabView: some View {
        Form {
            Section(t.sectionStorage) {
                HStack(spacing: Space.sm) {
                    if let vault = store.detectedObsidianVault {
                        VaultBadgeIcon(size: DrawerTheme.Metrics.vaultBadgeSettingsSize)
                            .help(t.detectedVaultHelp(vault.vaultName))
                    } else {
                        Image(systemName: "folder")
                            .font(.system(size: DrawerTheme.Typography.bodySize))
                            .foregroundStyle(.secondary)
                    }

                    Text(displayPath)
                        .font(.system(size: DrawerTheme.Typography.bodySize, design: .monospaced))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)

                    Spacer()

                    Button {
                        RevealInFinderHelper.reveal(
                            fileURL: store.activeMarkdownFileURL,
                            fallbackDirectory: store.activeStorageDirectoryURL
                        )
                    } label: {
                        Image(systemName: "arrow.up.forward.square")
                            .font(.system(size: DrawerTheme.Typography.bodySize))
                    }
                    .buttonStyle(.borderless)
                    .help(t.revealInFinderHelp)
                    .accessibilityLabel(t.revealInFinderHelp)
                }

                HStack(spacing: Space.sm) {
                    Button(t.chooseFolder) {
                        chooseFolder()
                    }
                    Spacer()
                    if isCustomLocation {
                        Button(t.resetDefault) {
                            confirmAndSwitchFolder(to: AppSettings.defaultDocumentsFolderPath())
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }

            Section(t.sectionGeneral) {
                Picker(t.triggerModeLabel, selection: $store.settings.triggerMode) {
                    ForEach(TriggerMode.allCases) { mode in
                        Text(t.triggerModeTitle(mode)).tag(mode)
                    }
                }
                .onChange(of: store.settings.triggerMode) { _, _ in
                    onTriggerModeChanged()
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    Picker(t.hotKeyLabel, selection: $store.settings.hotKeyPreset) {
                        ForEach(HotKeyPreset.allCases) { preset in
                            Text(preset.displayTitle).tag(preset)
                        }
                    }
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

                Picker(t.languageLabel, selection: $store.settings.language) {
                    ForEach(AppLanguage.allCases) { option in
                        Text(t.languageOptionTitle(option)).tag(option)
                    }
                }
                .onChange(of: store.settings.language) { _, _ in
                    onLanguageChanged()
                }

                Picker(
                    t.timeZoneLabel,
                    selection: Binding(
                        get: { store.settings.timeZoneIdentifier ?? "" },
                        set: { store.settings.timeZoneIdentifier = $0.isEmpty ? nil : $0 }
                    )
                ) {
                    ForEach(TimeZonePreset.allCases) { preset in
                        Text(t.timeZonePresetTitle(preset)).tag(preset.rawValue)
                    }
                }

                VStack(alignment: .leading, spacing: Space.xs) {
                    HStack(alignment: .center, spacing: Space.sm) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.launchAtLoginLabel)
                            Text(LaunchAtLogin.statusDescription(t))
                                .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                                .foregroundStyle(LaunchAtLogin.requiresApproval ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                        }
                        Spacer(minLength: Space.sm)
                        Toggle(t.launchAtLoginLabel, isOn: $launchAtLogin)
                            .labelsHidden()
                            .controlSize(.mini)
                            .onChange(of: launchAtLogin) { _, enabled in
                                if !LaunchAtLogin.setEnabled(enabled) {
                                    launchAtLogin = LaunchAtLogin.isEnabled
                                }
                            }
                    }

                    if LaunchAtLogin.requiresApproval {
                        Button(t.loginItemOpenSettings) {
                            LaunchAtLogin.openSystemSettings()
                        }
                        .buttonStyle(.link)
                        .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                    }
                }

                Toggle(t.playSubtleSoundLabel, isOn: $store.settings.playSubtleSound)
                    .controlSize(.mini)
            }

            Section {
                Toggle(t.showAmbientDotsToggle, isOn: $store.settings.showAmbientDots)
                    .controlSize(.mini)

                Toggle(t.midnightResetToggle, isOn: $store.settings.midnightResetEnabled)
                    .controlSize(.mini)

                VStack(alignment: .leading, spacing: Space.xs) {
                    HStack {
                        Text(t.hoverDwellTitle)
                        Spacer()
                        Text(t.hoverDwellUnitMs(store.settings.hoverDwellMilliseconds))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { Double(store.settings.hoverDwellMilliseconds) },
                            set: { store.settings.hoverDwellMilliseconds = Int($0.rounded()) }
                        ),
                        in: 0...300,
                        step: 15
                    )
                    .disabled(store.settings.triggerMode != .hoverAndShortcut)
                }
            } header: {
                Text(t.sectionBehavior)
            } footer: {
                Text(t.hoverDwellFooter)
                    .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                    .foregroundStyle(.secondary)
            }

            Section(t.sectionFocusBar) {
                Stepper(
                    value: $store.settings.focusPreviewMaxChars,
                    in: 2...24
                ) {
                    HStack {
                        Text(t.focusMaxCharsLabel)
                        Spacer()
                        Text(t.focusCharCountValue(store.settings.focusPreviewMaxChars))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }

                Toggle(t.focusEllipsisLabel, isOn: $store.settings.focusPreviewEllipsis)
                    .controlSize(.mini)
            }
        }
        .formStyle(.grouped)
    }

    private var displayPath: String {
        abbreviateHome(store.settings.storagePath)
    }

    private var isCustomLocation: Bool {
        store.settings.storagePath != AppSettings.defaultDocumentsFolderPath()
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = t.chooseFolderTitle
        panel.prompt = t.choosePrompt
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            confirmAndSwitchFolder(to: url.path)
        }
    }

    private func confirmAndSwitchFolder(to newPath: String) {
        let normalizedNew = URL(fileURLWithPath: newPath, isDirectory: true).standardizedFileURL.path
        let normalizedOld = store.activeStorageDirectoryURL.standardizedFileURL.path
        guard normalizedNew != normalizedOld else { return }

        let existingNotes = store.markdownFilesInCurrentFolder()
        guard !existingNotes.isEmpty else {
            store.switchDailyFolder(to: newPath, migrateFiles: false)
            return
        }

        let alert = NSAlert()
        alert.messageText = t.migrateAlertTitle(existingNotes.count)
        alert.informativeText = t.migrateAlertBody
        alert.alertStyle = .informational
        alert.addButton(withTitle: t.migrateConfirmButton)
        alert.addButton(withTitle: t.switchOnlyButton)
        alert.addButton(withTitle: t.cancelButton)

        let response = alert.runModal()
        switch response {
        case .alertFirstButtonReturn:
            store.switchDailyFolder(to: newPath, migrateFiles: true)
        case .alertSecondButtonReturn:
            store.switchDailyFolder(to: newPath, migrateFiles: false)
        default:
            break
        }
    }
}
