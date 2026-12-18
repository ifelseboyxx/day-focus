import AppKit
import DayFocusCore
import Observation
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case routine
    case shortcuts

    var id: String { rawValue }
}

@MainActor
@Observable
final class SettingsWindowState {
    private static let selectedTabDefaultsKey = "settingsLastSelectedTab"

    var selectedTab: SettingsTab {
        didSet {
            UserDefaults.standard.set(selectedTab.rawValue, forKey: Self.selectedTabDefaultsKey)
        }
    }
    var hotKeyConflict: Bool = false

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.selectedTabDefaultsKey)
        self.selectedTab = saved.flatMap(SettingsTab.init(rawValue:)) ?? .general
    }
}

struct SettingsView: View {
    @Bindable var store: DumpStore
    @Bindable var windowState: SettingsWindowState
    let updates: UpdateController
    let onHotKeyChanged: (HotKeyPreset) -> Void
    let onTriggerModeChanged: () -> Void
    let onLanguageChanged: () -> Void
    let onQuit: () -> Void

    @State var launchAtLogin: Bool = LaunchAtLogin.isEnabled
    @State var newRoutineText: String = ""
    @State var editingRoutineID: UUID? = nil
    @State var editingRoutineText: String = ""
    @State var editingReminderRoutineID: UUID? = nil
    @State var routineReminderDraft: Date = Date()
    @State var hoveredRoutineID: UUID? = nil
    @State var routineApplyFeedback: String? = nil
    @State var pendingRoutineReminder: ReminderTime? = nil
    @State var routineMentionIndex: Int = 0
    @State var routineMentionNavigated: Bool = false
    @State var routineMentionDismissedText: String? = nil
    @State var routineKeyMonitor: Any? = nil
    @FocusState var isRoutineAddFocused: Bool
    @FocusState var focusedRoutineEditID: UUID?

    init(
        store: DumpStore,
        windowState: SettingsWindowState,
        updates: UpdateController,
        onHotKeyChanged: @escaping (HotKeyPreset) -> Void,
        onTriggerModeChanged: @escaping () -> Void,
        onLanguageChanged: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self._store = Bindable(wrappedValue: store)
        self._windowState = Bindable(wrappedValue: windowState)
        self.updates = updates
        self.onHotKeyChanged = onHotKeyChanged
        self.onTriggerModeChanged = onTriggerModeChanged
        self.onLanguageChanged = onLanguageChanged
        self.onQuit = onQuit
    }

    var t: L10n { store.l10n }

    private var appVersionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.1"
        return "\(AppMetadata.appName) v\(version)"
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("", selection: $windowState.selectedTab) {
                Text(t.settingsTabGeneral).tag(SettingsTab.general)
                Text(t.settingsTabRoutine).tag(SettingsTab.routine)
                Text(t.shortcutsTabTitle).tag(SettingsTab.shortcuts)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: DrawerTheme.Metrics.settingsSegmentedWidth)
            .padding(.vertical, Space.md)

            Divider()

            Group {
                switch windowState.selectedTab {
                case .general:
                    generalTabView
                case .routine:
                    routineTabView
                case .shortcuts:
                    shortcutsTabView
                }
            }
            .id(windowState.selectedTab)
            .fitsContent(max: DrawerTheme.Metrics.settingsHeight)

            Divider()

            HStack {
                Text(appVersionText)
                    .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)

                if UpdateChecker.isConfigured {
                    updateStatusView
                }

                Spacer()

                Button(role: .destructive) {
                    onQuit()
                } label: {
                    Text(t.menuQuit)
                }
                .controlSize(.regular)
            }
            .padding(.horizontal, Space.xl)
            .padding(.vertical, Space.md)
        }
        .frame(width: DrawerTheme.Metrics.settingsWidth)
        .noInitialFocus()
        .onChange(of: windowState.selectedTab) { _, tab in
            if tab == .routine {
                store.reloadRoutinesFromDisk()
                routineApplyFeedback = nil
            }
        }
        .onAppear {
            if windowState.selectedTab == .routine {
                store.reloadRoutinesFromDisk()
            }
            launchAtLogin = LaunchAtLogin.isEnabled
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            launchAtLogin = LaunchAtLogin.isEnabled
        }
    }

    @ViewBuilder
    private var updateStatusView: some View {
        switch updates.state {
        case .checking:
            HStack(spacing: Space.xs) {
                ProgressView().controlSize(.mini)
                Text(t.updateChecking)
            }
            .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
            .foregroundStyle(.secondary)
        case let .available(release):
            Button {
                updates.presentAvailable(release)
            } label: {
                Text(t.updateAvailableShort(release.version))
                    .font(.system(size: DrawerTheme.Typography.settingsFooterSize, weight: .medium))
            }
            .buttonStyle(.link)
        case .upToDate:
            Button(t.updateUpToDateShort) { updates.checkNow() }
                .buttonStyle(.link)
                .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                .foregroundStyle(.secondary)
                .help(t.checkForUpdatesButton)
        case .failed:
            Button(t.updateFailedShort) { updates.checkNow() }
                .buttonStyle(.link)
                .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                .help(t.checkForUpdatesButton)
        case .idle:
            Button(t.checkForUpdatesButton) { updates.checkNow() }
                .buttonStyle(.link)
                .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
        }
    }

    func abbreviateHome(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}
