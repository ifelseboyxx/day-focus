import AppKit
import SwiftUI
import DayFocusCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let reopenNotificationName = Notification.Name("com.ifelseboyxx.dayfocus.reopen")

    private var store: DumpStore!
    private var panelController: DrawerPanelController!
    private var hotKeyManager: GlobalHotKeyManager!
    private var statusItem: NSStatusItem!
    private var clickedIconFrame: NSRect?
    private var settingsWindowController: SettingsWindowController?
    private var updateController: UpdateController!
    private let settingsWindowState = SettingsWindowState()
    private let themeWindowSync = ThemeWindowSync()
    private var dayChangeObserver: Any?
    private var wakeObserver: Any?
    private var reopenObserver: Any?
    private var reminderTimer: Timer?
    private var lastIconHasDueReminder: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isAutomatedRun = ProcessInfo.processInfo.environment["APP_SNAPSHOT"] != nil
            || CommandLine.arguments.contains("--selftest")
        if !isAutomatedRun && terminateIfAnotherInstanceIsRunning() {
            return
        }

        NSApp.setActivationPolicy(.accessory)
        setupMainMenu()

        store = DumpStore()
        SeedData.seedIfRequested(store: store)
        applyAppAppearance()
        applyTheme()
        panelController = DrawerPanelController(store: store) { [weak self] in
            self?.openSettingsWindow()
        }

        hotKeyManager = GlobalHotKeyManager { [weak self] in
            self?.panelController.toggleFromShortcut()
        }
        settingsWindowState.hotKeyConflict = !hotKeyManager.register(preset: store.settings.hotKeyPreset)

        setupStatusItem()
        panelController.menuBarIconFrames = { [weak self] in
            [self?.clickedIconFrame, self?.statusItem.button?.window?.frame].compactMap { $0 }
        }
        store.onBig3DidChange = { [weak self] in
            self?.updateStatusItemIcon()
            self?.panelController.refreshVisibilityAndPosition()
        }
        store.onReminderTriggered = { [weak self] reminder in
            self?.panelController.triggerReminderPopOut(for: reminder)
            self?.updateStatusItemIcon()
        }
        store.onScheduleStateDidChange = { [weak self] in
            self?.scheduleNextReminderTick()
        }
        updateStatusItemIcon()
        installDayRolloverObservers()
        if !isAutomatedRun {
            installReopenObserver()
        }
        startReminderTicker()

        updateController = UpdateController(store: store) { [weak self] in
            self?.panelController.uiState.hasActiveDraftText == true || NSApp.windows.contains { window in
                let editor = window.firstResponder as? NSTextView
                return window.isVisible && editor?.isEditable == true && editor?.string.isEmpty == false
            }
        }

        if ProcessInfo.processInfo.environment["APP_SNAPSHOT"] != nil {
            Snapshot.runIfRequested(
                store: store,
                panelController: panelController,
                openSettings: { [weak self] tab in
                    self?.openSettingsWindow(tab: tab)
                },
                openAbout: { [weak self] in
                    self?.openAboutPanel()
                },
                openUpdate: { [weak self] release in
                    self?.updateController.presentAvailable(release, takingFocus: true)
                },
                syncTheme: { [weak self] in
                    self?.applyTheme()
                }
            )
            return
        }

        if CommandLine.arguments.contains("--selftest") {
            AppSelfCheck.run(
                store: store,
                panelController: panelController,
                openSettings: { [weak self] tab in
                    self?.openSettingsWindow(tab: tab)
                },
                openAbout: { [weak self] in
                    self?.openAboutPanel()
                },
                openUpdate: { [weak self] release in
                    self?.updateController.presentAvailable(release, takingFocus: true)
                },
                syncTheme: { [weak self] in
                    self?.applyTheme()
                }
            )
            return
        }

        updateController.startAutomaticChecks()

        if store.document.big3Items.isEmpty && store.document.inbox.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                self?.panelController.expand(source: .menuBar)
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        updateController?.cancelInstallation()
        reminderTimer?.invalidate()
        reminderTimer = nil
        if let observer = dayChangeObserver {
            NotificationCenter.default.removeObserver(observer)
            dayChangeObserver = nil
        }
        if let observer = wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            wakeObserver = nil
        }
        if let observer = reopenObserver {
            DistributedNotificationCenter.default().removeObserver(observer)
            reopenObserver = nil
        }
        if let code = AppSelfCheck.pendingExitCode, code != 0 {
            Foundation.exit(code)
        }
    }

    private func terminateIfAnotherInstanceIsRunning() -> Bool {
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication
            .runningApplications(withBundleIdentifier: AppMetadata.bundleIdentifier)
            .filter { $0.processIdentifier != currentPID && !$0.isTerminated }
        guard let existing = others.first else { return false }
        DistributedNotificationCenter.default().postNotificationName(
            Self.reopenNotificationName,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
        existing.activate()
        NSApp.terminate(nil)
        return true
    }

    private func installReopenObserver() {
        reopenObserver = DistributedNotificationCenter.default().addObserver(
            forName: Self.reopenNotificationName,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.panelController.expand(source: .menuBar)
            }
        }
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: AppMetadata.appName)
        appMenu.addItem(withTitle: "About \(AppMetadata.appName)", action: #selector(menuOpenAbout), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit \(AppMetadata.appName)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(handleStatusBarClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = AppMetadata.appName
        }
    }

    /// Renders a compact monochrome template menu bar icon echoing DayFocus's folded checkmark,
    /// with a subtle top-right dot when a reminder is actively due.
    private func updateStatusItemIcon(force: Bool = false) {
        guard let button = statusItem.button else { return }

        let items = store.document.big3Items
        let hasDueReminder = store.primaryActiveReminder != nil
        if force || lastIconHasDueReminder != hasDueReminder {
            lastIconHasDueReminder = hasDueReminder
            button.image = MenuBarIcon.templateImage(hasDueReminder: hasDueReminder)
        }

        let appName = AppMetadata.appName
        let doneCount = store.completedBig3Count
        let total = store.activeBig3Count
        let t = store.l10n
        let tip: String
        if let activeReminder = store.primaryActiveReminder {
            tip = "\(appName) · @\(activeReminder.reminderTime.formatted) \(activeReminder.text)"
        } else if let focused = items.first(where: { $0.isFocused && !$0.isDone }) {
            tip = "\(appName) · \(focused.text)"
        } else {
            tip = total > 0 ? "\(appName) · \(t.menuBarTooltipSummary(done: doneCount, total: total))" : appName
        }
        button.toolTip = tip
        button.setAccessibilityLabel(tip)
        // Pressing the icon opens the card, and VoiceOver has no right click to reach the menu.
        button.setAccessibilityCustomActions([
            NSAccessibilityCustomAction(name: t.menuShowAction) { [weak self] in
                Task { @MainActor in self?.showStatusMenu() }
                return true
            }
        ])
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        // VoiceOver presses the icon without any event.
        let event = NSApp.currentEvent
        let icon = statusItem.button?.window?.frame
        clickedIconFrame = event.flatMap { TopBezelGeometry.clickedIconFrame(icon, event: $0) } ?? icon
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showStatusMenu()
        } else {
            panelController.toggleFromMenuBar(under: clickedIconFrame)
        }
    }

    private func showStatusMenu() {
        panelController.makeRoomForStatusMenu()
        let t = store.l10n
        let menu = NSMenu()

        let toggleItem = NSMenuItem(
            title: t.menuToggleTitle(store.settings.hotKeyPreset.displayTitle),
            action: #selector(menuToggleDrawer),
            keyEquivalent: ""
        )
        toggleItem.target = self
        menu.addItem(toggleItem)

        let settingsItem = NSMenuItem(
            title: t.menuSettings,
            action: #selector(menuOpenSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        let routineItem = NSMenuItem(
            title: t.menuRoutineSettings,
            action: #selector(menuOpenRoutines),
            keyEquivalent: ""
        )
        routineItem.target = self
        menu.addItem(routineItem)

        let openFolderItem = NSMenuItem(
            title: t.menuRevealMarkdown,
            action: #selector(menuRevealMarkdown),
            keyEquivalent: ""
        )
        openFolderItem.target = self
        menu.addItem(openFolderItem)

        if UpdateChecker.isConfigured {
            menu.addItem(.separator())

            if let release = updateController.availableRelease {
                let updateItem = NSMenuItem(
                    title: t.menuUpdateAvailable(release.version),
                    action: #selector(menuShowAvailableUpdate),
                    keyEquivalent: ""
                )
                updateItem.target = self
                menu.addItem(updateItem)
            } else {
                let checkItem = NSMenuItem(
                    title: t.menuCheckForUpdates,
                    action: #selector(menuCheckForUpdates),
                    keyEquivalent: ""
                )
                checkItem.target = self
                menu.addItem(checkItem)
            }
        }

        menu.addItem(.separator())

        let aboutItem = NSMenuItem(
            title: t.menuAbout,
            action: #selector(menuOpenAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        menu.addItem(aboutItem)

        let quitItem = NSMenuItem(
            title: t.menuQuit,
            action: #selector(menuQuit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuToggleDrawer() {
        panelController.toggleFromMenuBar(under: clickedIconFrame)
    }

    @objc private func menuOpenSettings() {
        openSettingsWindow(tab: .general)
    }

    @objc private func menuOpenRoutines() {
        openSettingsWindow(tab: .routine)
    }

    @objc private func menuRevealMarkdown() {
        RevealInFinderHelper.reveal(
            fileURL: store.activeMarkdownFileURL,
            fallbackDirectory: store.activeStorageDirectoryURL
        )
    }

    @objc private func menuCheckForUpdates() {
        updateController.checkNow()
    }

    @objc private func menuShowAvailableUpdate() {
        guard let release = updateController.availableRelease else { return }
        updateController.presentAvailable(release, takingFocus: true)
    }

    @objc private func menuOpenAbout() {
        openAboutPanel()
    }

    @discardableResult
    private func openAboutPanel() -> NSWindow? {
        AboutPanel.show(l10n: store.l10n, theme: store.settings.theme)
    }

    private func applyAppAppearance() {
        switch store.settings.appearance {
        case .system:
            NSApp.appearance = nil
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
        themeWindowSync.apply(theme: store.settings.theme)
    }

    private func applyTheme() {
        themeWindowSync.apply(theme: store.settings.theme)
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    @discardableResult
    private func openSettingsWindow(tab: SettingsTab? = nil) -> NSWindow? {
        if let controller = settingsWindowController {
            return controller.show(tab: tab)
        }

        let controller = SettingsWindowController(
            store: store,
            windowState: settingsWindowState,
            updates: updateController,
            onHotKeyChanged: { [weak self] preset in
                guard let self else { return }
                self.settingsWindowState.hotKeyConflict = !self.hotKeyManager.register(preset: preset)
            },
            onTriggerModeChanged: { [weak self] in
                self?.panelController.refreshVisibilityAndPosition()
            },
            onLanguageChanged: { [weak self] in
                guard let self else { return }
                self.settingsWindowController?.refreshLocalizedTitles()
                self.updateController.refreshLocalizedTitle()
                self.updateStatusItemIcon()
            },
            onAppearanceChanged: { [weak self] in
                self?.applyAppAppearance()
            },
            onThemeChanged: { [weak self] in
                self?.applyTheme()
            },
            onOpenAbout: { [weak self] in
                self?.openAboutPanel()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )
        settingsWindowController = controller
        return controller.show(tab: tab)
    }

    private func installDayRolloverObservers() {
        dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.store.checkMidnightRollover()
                self?.store.evaluateReminders(emitTrigger: true)
                self?.scheduleNextReminderTick()
            }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.store.checkMidnightRollover()
                self?.store.evaluateReminders(emitTrigger: true)
                self?.panelController.refreshVisibilityAndPosition()
                self?.scheduleNextReminderTick()
            }
        }
    }

    private func startReminderTicker() {
        scheduleNextReminderTick()
    }

    /// Event-driven wakeup timer firing at the next upcoming reminder or local midnight instead of 1 Hz polling.
    private func scheduleNextReminderTick() {
        reminderTimer?.invalidate()
        reminderTimer = nil

        guard let wakeDate = store.nextScheduledWakeDate() else { return }
        let delay = max(0.05, wakeDate.timeIntervalSinceNow)
        let timer = Timer(fire: wakeDate, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.store.checkMidnightRollover()
                self.store.evaluateReminders(emitTrigger: true)
                self.scheduleNextReminderTick()
            }
        }
        timer.tolerance = delay > 30 ? 0.5 : 0.05
        RunLoop.main.add(timer, forMode: .common)
        reminderTimer = timer
    }
}
