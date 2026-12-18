import AppKit
import DayFocusCore
import SwiftUI

extension SettingsView {
    // MARK: - Storage Tab

    var storageTabView: some View {
        SettingsPaneContainer {
            SettingsPaneRow(t.storageLocationLabel, colon: t.settingsLabelColon, alignment: .top, probeID: "storagePath") {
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
                        .font(.system(size: DrawerTheme.Typography.settingsFooterSize, design: .monospaced))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                        .help(store.settings.storagePath)

                    Spacer(minLength: Space.sm)

                    Button {
                        RevealInFinderHelper.reveal(
                            fileURL: store.activeMarkdownFileURL,
                            fallbackDirectory: store.activeStorageDirectoryURL
                        )
                    } label: {
                        Image(systemName: "arrow.up.forward.square")
                            .font(.system(size: DrawerTheme.Typography.bodySize))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .help(t.revealInFinderHelp)
                    .accessibilityLabel(t.revealInFinderHelp)
                }
                .padding(.horizontal, Space.sm)
                .padding(.vertical, Space.sm)
                .background(
                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                        .fill(Color.primary.opacity(0.045))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.6)
                        )
                )

                HStack(spacing: Space.sm) {
                    Button(t.chooseFolder) {
                        chooseFolder()
                    }

                    if isCustomLocation {
                        Button(t.resetDefault) {
                            confirmAndSwitchFolder(to: AppSettings.defaultDocumentsFolderPath())
                        }
                    }
                }

                SettingsCaptionText(t.storageDescription)
            }
        }
    }

    // MARK: - Appearance Tab

    var appearanceTabView: some View {
        SettingsPaneContainer {
            SettingsPaneRow(t.appearanceModeLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "appearanceMode") {
                ThemedPopupPicker(
                    selection: $store.settings.appearance,
                    options: AppAppearance.allCases,
                    titleForOption: { t.appearanceOptionTitle($0) },
                    accessibilityLabel: t.appearanceModeLabel
                )
                .frame(width: DrawerTheme.Metrics.settingsControlWidth, alignment: .leading)
                .onChange(of: store.settings.appearance) { _, _ in
                    onAppearanceChanged()
                }
            }

            SettingsPaneRow(t.themeLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "appearanceTheme") {
                ThemeSwatchPickerView(selection: $store.settings.theme, t: t)
                    .onChange(of: store.settings.theme) { _, _ in
                        onThemeChanged()
                    }
            }

            SettingsPaneDivider()

            SettingsPaneRow(t.appearanceTopBarLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "appearanceDots") {
                Toggle(t.showAmbientDotsToggle, isOn: $store.settings.showAmbientDots)
                    .toggleStyle(ThemedCheckboxToggleStyle())
            }

            SettingsPaneRow(t.hoverDwellTitle, colon: t.settingsLabelColon, alignment: .top, probeID: "appearanceDwell") {
                HStack(spacing: Space.sm) {
                    ThemedSlider(
                        value: Binding(
                            get: { Double(store.settings.hoverDwellMilliseconds) },
                            set: { store.settings.hoverDwellMilliseconds = Int(($0 / 15.0).rounded()) * 15 }
                        ),
                        range: 0...300,
                        step: 15,
                        accessibilityLabel: t.hoverDwellTitle,
                        accessibilityValueText: t.hoverDwellUnitMs(store.settings.hoverDwellMilliseconds)
                    )
                    .frame(width: DrawerTheme.Metrics.settingsControlWidth)
                    .disabled(store.settings.triggerMode != .hoverAndShortcut)

                    Text(t.hoverDwellUnitMs(store.settings.hoverDwellMilliseconds))
                        .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                SettingsCaptionText(t.hoverDwellFooter)
            }

            SettingsPaneDivider()

            SettingsPaneRow(t.focusMaxCharsLabel, colon: t.settingsLabelColon, alignment: .center, probeID: "appearanceFocusChars") {
                HStack(spacing: Space.sm) {
                    Text(t.focusCharCountValue(store.settings.focusPreviewMaxChars))
                        .font(.system(size: DrawerTheme.Typography.bodySize))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .frame(minWidth: 52, alignment: .center)
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, Space.xs)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                .fill(Color.primary.opacity(0.045))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.6)
                                )
                        )

                    Stepper("", value: $store.settings.focusPreviewMaxChars, in: 2...24)
                        .labelsHidden()
                        .accessibilityLabel(t.focusMaxCharsLabel)
                }
            }

            SettingsPaneRow(alignment: .center, probeID: "appearanceEllipsis") {
                Toggle(t.focusEllipsisLabel, isOn: $store.settings.focusPreviewEllipsis)
                    .toggleStyle(ThemedCheckboxToggleStyle())
            }
        }
    }

    // MARK: - Storage Folder Actions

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
