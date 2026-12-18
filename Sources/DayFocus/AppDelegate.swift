import AppKit
import SwiftUI
import DayFocusCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var store: DumpStore!
    private var panelController: DrawerPanelController!
    private var hotKeyManager: GlobalHotKeyManager!
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var updateController: UpdateController!
    private let settingsWindowState = SettingsWindowState()
    private var dayChangeObserver: Any?
    private var wakeObserver: Any?
    private var reminderTimer: Timer?
    private enum StatusDotState: Equatable {
        case done
        case focused
        case pending
        case empty
    }
    private var lastIconSignature: [StatusDotState]?
    private var themeChangeObserver: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupMainMenu()

        store = DumpStore()
        SeedData.seedIfRequested(store: store)
        panelController = DrawerPanelController(store: store) { [weak self] in
            self?.openSettingsWindow()
        }

        hotKeyManager = GlobalHotKeyManager { [weak self] in
            self?.panelController.toggleFromShortcut()
        }
        settingsWindowState.hotKeyConflict = !hotKeyManager.register(preset: store.settings.hotKeyPreset)

        setupStatusItem()
        store.onBig3DidChange = { [weak self] in
            self?.updateStatusItemIcon()
            self?.panelController.refreshVisibilityAndPosition(animated: false)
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
        startReminderTicker()

        updateController = UpdateController { [weak self] in
            self?.store.l10n ?? L10n(resolved: .en)
        }

        if ProcessInfo.processInfo.environment["APP_SNAPSHOT"] != nil {
            Snapshot.runIfRequested(store: store, panelController: panelController) { [weak self] tab in
                self?.openSettingsWindow(tab: tab)
                return self?.settingsWindow
            }
            return
        }

        if CommandLine.arguments.contains("--selftest") {
            AppSelfCheck.run(store: store, panelController: panelController) { [weak self] tab in
                self?.openSettingsWindow(tab: tab)
                return self?.settingsWindow
            }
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
        if let code = AppSelfCheck.pendingExitCode, code != 0 {
            Foundation.exit(code)
        }
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: AppMetadata.appName)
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
        statusItem = NSStatusBar.system.statusItem(withLength: 30)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(handleStatusBarClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = AppMetadata.appName
        }

        // Observe system light/dark theme switches instead of KVO on the status button itself
        // (KVO on NSStatusBarButton.effectiveAppearance re-triggers on setImage and causes a 100% CPU loop).
        themeChangeObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateStatusItemIcon(force: true)
            }
        }
    }

    /// Renders a crisp dot menu bar icon reflecting Big 3 states:
    /// Muted Lavender = completed, Iris Violet = in focus, Ring = pending, Dim = empty.
    /// Reads live NSAppearance.currentDrawing() inside drawingHandler for zero-CPU wallpaper adaptation.
    private func updateStatusItemIcon(force: Bool = false) {
        guard let button = statusItem.button else { return }

        let items = store.document.big3Items
        let totalDots = items.isEmpty ? 3 : items.count
        let dotStates: [StatusDotState] = (0..<totalDots).map { idx in
            guard idx < items.count else { return .empty }
            let item = items[idx]
            if item.isDone { return .done }
            if item.isFocused { return .focused }
            return .pending
        }

        if force || dotStates != lastIconSignature {
            lastIconSignature = dotStates

            let dotDiameter: CGFloat = 4.6
            let spacing: CGFloat = 3.4
            let totalContentWidth = CGFloat(totalDots) * dotDiameter + CGFloat(max(0, totalDots - 1)) * spacing
            let width: CGFloat = 28
            let height: CGFloat = 18
            let startX = (width - totalContentWidth) / 2

            let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
                let isDarkBar = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                let centerY = rect.midY

                for i in 0..<totalDots {
                    let x = startX + CGFloat(i) * (dotDiameter + spacing)
                    let dotRect = NSRect(x: x, y: centerY - dotDiameter / 2, width: dotDiameter, height: dotDiameter)

                    switch dotStates[i] {
                    case .done:
                        let glowRect = dotRect.insetBy(dx: -1.0, dy: -1.0)
                        StatusDotPalette.doneGlow(isDarkBar: isDarkBar).setFill()
                        NSBezierPath(ovalIn: glowRect).fill()

                        StatusDotPalette.doneFill(isDarkBar: isDarkBar).setFill()
                        NSBezierPath(ovalIn: dotRect).fill()

                    case .focused:
                        let glowRect = dotRect.insetBy(dx: -1.2, dy: -1.2)
                        StatusDotPalette.focusedGlow(isDarkBar: isDarkBar).setFill()
                        NSBezierPath(ovalIn: glowRect).fill()

                        StatusDotPalette.focusedFill(isDarkBar: isDarkBar).setFill()
                        NSBezierPath(ovalIn: dotRect).fill()

                    case .pending:
                        StatusDotPalette.pendingRing(isDarkBar: isDarkBar).setStroke()
                        let path = NSBezierPath(ovalIn: dotRect.insetBy(dx: 0.55, dy: 0.55))
                        path.lineWidth = 1.15
                        path.stroke()

                    case .empty:
                        StatusDotPalette.emptyFill(isDarkBar: isDarkBar).setFill()
                        NSBezierPath(ovalIn: dotRect).fill()
                    }
                }
                return true
            }
            image.isTemplate = false
            button.image = image
        }

        let appName = AppMetadata.appName
        let doneCount = store.completedBig3Count
        let total = store.activeBig3Count
        let tip: String
        if let activeReminder = store.primaryActiveReminder {
            tip = "\(appName) · @\(activeReminder.reminderTime.formatted) \(activeReminder.text)"
        } else if let focused = items.first(where: { $0.isFocused && !$0.isDone }) {
            tip = "\(appName) · \(focused.text)"
        } else {
            tip = total > 0 ? "\(appName) · Big 3 (\(doneCount)/\(total))" : appName
        }
        button.toolTip = tip
        button.setAccessibilityLabel(tip)
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            showStatusMenu()
            return
        }

        if event.type == .rightMouseUp {
            showStatusMenu()
        } else if store.settings.triggerMode == .menuBarAndShortcut {
            panelController.toggleFromMenuBar()
        } else {
            showStatusMenu()
        }
    }

    private func showStatusMenu() {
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
        panelController.toggleFromMenuBar()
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
        updateController.presentAvailable(release)
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }

    @discardableResult
    private func openSettingsWindow(tab: SettingsTab? = nil) -> NSWindow? {
        if let tab {
            settingsWindowState.selectedTab = tab
        }

        if let existing = settingsWindow {
            existing.title = store.l10n.settingsWindowTitle
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return existing
        }

        let settingsView = SettingsView(
            store: store,
            windowState: settingsWindowState,
            updates: updateController,
            onHotKeyChanged: { [weak self] preset in
                guard let self else { return }
                self.settingsWindowState.hotKeyConflict = !self.hotKeyManager.register(preset: preset)
            },
            onTriggerModeChanged: { [weak self] in
                self?.panelController.refreshVisibilityAndPosition(animated: false)
            },
            onLanguageChanged: { [weak self] in
                guard let self else { return }
                self.settingsWindow?.title = self.store.l10n.settingsWindowTitle
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )

        let hostingController = NSHostingController(rootView: settingsView)
        hostingController.sizingOptions = [.preferredContentSize]

        let window = NSWindow(contentViewController: hostingController)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.title = store.l10n.settingsWindowTitle
        window.isReleasedWhenClosed = false
        window.setContentSize(hostingController.sizeThatFits(in: NSSize(width: DrawerTheme.Metrics.settingsWidth, height: 900)))
        window.layoutIfNeeded()
        window.center()
        window.makeKeyAndOrderFront(nil)

        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
        return window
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
                self?.panelController.refreshVisibilityAndPosition(animated: false)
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
