import AppKit
import DayFocusCore
import Observation
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
    case general
    case storage
    case appearance
    case routine
    case shortcuts

    var id: String { rawValue }

    var toolbarItemIdentifier: NSToolbarItem.Identifier {
        NSToolbarItem.Identifier("dayfocus.settings.\(rawValue)")
    }

    init?(toolbarItemIdentifier: NSToolbarItem.Identifier) {
        let prefix = "dayfocus.settings."
        guard toolbarItemIdentifier.rawValue.hasPrefix(prefix) else { return nil }
        let suffix = String(toolbarItemIdentifier.rawValue.dropFirst(prefix.count))
        self.init(rawValue: suffix)
    }

    func title(_ t: L10n) -> String {
        switch self {
        case .general: return t.settingsTabGeneral
        case .storage: return t.settingsTabStorage
        case .appearance: return t.settingsTabAppearance
        case .routine: return t.settingsTabRoutine
        case .shortcuts: return t.shortcutsTabTitle
        }
    }

    var symbolName: String {
        switch self {
        case .general: return "gearshape"
        case .storage: return "externaldrive"
        case .appearance: return "paintpalette"
        case .routine: return "checklist"
        case .shortcuts: return "keyboard"
        }
    }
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
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Bindable var store: DumpStore
    @Bindable var windowState: SettingsWindowState
    let updates: UpdateController
    let onHotKeyChanged: (HotKeyPreset) -> Void
    let onTriggerModeChanged: () -> Void
    let onLanguageChanged: () -> Void
    let onAppearanceChanged: () -> Void
    let onThemeChanged: () -> Void
    let onOpenAbout: () -> Void
    let onQuit: () -> Void
    let onMeasuredHeightChange: (CGFloat) -> Void

    @State var launchAtLogin: Bool
    @State var launchAtLoginRequiresApproval: Bool
    @State var newRoutineText: String = ""
    @State var editingRoutineID: UUID? = nil
    @State var editingRoutineText: String = ""
    @State var editingReminderRoutineID: UUID? = nil
    @State var routineReminderDraft: Date = Date()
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
        onAppearanceChanged: @escaping () -> Void = {},
        onThemeChanged: @escaping () -> Void = {},
        onOpenAbout: @escaping () -> Void,
        onQuit: @escaping () -> Void,
        onMeasuredHeightChange: @escaping (CGFloat) -> Void = { _ in }
    ) {
        let initialLoginStatus = LaunchAtLogin.status
        self._launchAtLogin = State(initialValue: initialLoginStatus == .enabled)
        self._launchAtLoginRequiresApproval = State(initialValue: initialLoginStatus == .requiresApproval)
        self._store = Bindable(wrappedValue: store)
        self._windowState = Bindable(wrappedValue: windowState)
        self.updates = updates
        self.onHotKeyChanged = onHotKeyChanged
        self.onTriggerModeChanged = onTriggerModeChanged
        self.onLanguageChanged = onLanguageChanged
        self.onAppearanceChanged = onAppearanceChanged
        self.onThemeChanged = onThemeChanged
        self.onOpenAbout = onOpenAbout
        self.onQuit = onQuit
        self.onMeasuredHeightChange = onMeasuredHeightChange
    }

    var t: L10n { store.l10n }

    var settingsPalette: DrawerPalette {
        DrawerTheme.palette(for: store.settings.theme, isLight: colorScheme == .light)
    }

    var appVersionShort: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2.0"
        return "v\(version)"
    }

    var body: some View {
        Group {
            switch windowState.selectedTab {
            case .general:
                generalTabView
            case .storage:
                storageTabView
            case .appearance:
                appearanceTabView
            case .routine:
                routineTabView
            case .shortcuts:
                shortcutsTabView
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        onMeasuredHeightChange(proxy.size.height)
                    }
                    .onChange(of: proxy.size.height) { _, newHeight in
                        onMeasuredHeightChange(newHeight)
                    }
            }
        }
        .frame(width: DrawerTheme.Metrics.settingsWidth, alignment: .topLeading)
        .frame(maxHeight: .infinity, alignment: .top)
        .tint(DrawerTheme.settingsTint(for: store.settings.theme, colorScheme: colorScheme))
        .environment(\.drawerPalette, settingsPalette)
        .noInitialFocus()
        .onChange(of: windowState.selectedTab) { _, tab in
            if tab == .routine {
                routineApplyFeedback = nil
            }
        }
        .onAppear {
            if windowState.selectedTab == .routine {
                store.reloadRoutinesFromDisk()
            }
            refreshLaunchAtLoginStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refreshLaunchAtLoginStatus()
        }
    }

    func refreshLaunchAtLoginStatus() {
        let status = LaunchAtLogin.status
        launchAtLogin = status == .enabled
        launchAtLoginRequiresApproval = status == .requiresApproval
    }

    func abbreviateHome(_ path: String) -> String {
        let home = NSHomeDirectory()
        if path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}
