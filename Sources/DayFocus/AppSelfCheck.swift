import AppKit
import Darwin
import DayFocusCore
import Foundation

@MainActor
enum AppSelfCheck {
    private(set) static var pendingExitCode: Int32?

    private static let requiredSymbols: [String] = [
        "checkmark",
        "alarm.fill",
        "alarm",
        "xmark",
        "tray",
        "chevron.right",
        "chevron.left",
        "chevron.up",
        "chevron.down",
        "arrow.up.forward.square",
        "checkmark.circle.fill",
        "circle",
        "bell.slash.fill",
        "bell.slash",
        "clock",
        "scope",
        "pin.slash",
        "pin.fill",
        "pin",
        "arrow.uturn.backward",
        "minus",
        "plus",
        "sparkle",
        "calendar",
        "archivebox.fill",
        "archivebox",
        "gearshape",
        "sun.horizon",
        "pencil",
        "eye",
        "eye.slash",
        "folder",
        "externaldrive",
        "paintpalette",
        "checklist",
        "keyboard",
        "exclamationmark.triangle.fill",
        "trash"
    ]

    static func run(
        store: DumpStore,
        panelController: DrawerPanelController,
        openSettings: @escaping @MainActor (SettingsTab) -> NSWindow?,
        openAbout: @escaping @MainActor () -> NSWindow?,
        openUpdate: @escaping @MainActor (AppRelease) -> NSWindow? = { _ in nil },
        syncTheme: @escaping @MainActor () -> Void
    ) {
        setvbuf(stdout, nil, _IOLBF, 0)

        guard DumpStore.isStoreOverridden else {
            print("FAIL guard: set APP_STORE to an isolated /tmp path")
            pendingExitCode = 1
            NSApp.terminate(nil)
            return
        }

        Task { @MainActor in
            var failures = 0

            func record(_ name: String, _ condition: Bool, detail: String = "") {
                if condition {
                    print("PASS \(name)")
                } else {
                    failures += 1
                    let suffix = detail.isEmpty ? "" : " (\(detail))"
                    print("FAIL \(name)\(suffix)")
                }
            }

            let missingSymbols = requiredSymbols.filter {
                NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil
            }
            record("sf-symbols", missingSymbols.isEmpty, detail: missingSymbols.joined(separator: ", "))

            let menuKeys = collectMenuKeyEquivalents()
            let expectedKeys: Set<String> = [",", "q", "z", "Z", "x", "c", "v", "a", "w"]
            let missingMenuKeys = expectedKeys.subtracting(menuKeys).sorted()
            record("main-menu", missingMenuKeys.isEmpty, detail: "missing: \(missingMenuKeys.joined(separator: ","))")

            let metadataOK = AppMetadata.bundleIdentifier == "com.ifelseboyxx.dayfocus"
                && UpdateChecker.isConfigured
                && UpdateChecker.latestReleaseURL?.host == "api.github.com"
                && AppSettings().hoverDwellMilliseconds == 60
            record("metadata-and-updates", metadataOK)

            panelController.expand(source: .shortcut)
            try? await Task.sleep(for: .milliseconds(300))
            record("drawer-expand", panelController.uiState.isExpanded && panelController.panel.allowsKeyActivation)

            let panel = panelController.panel!
            let wasPinned = panelController.uiState.isPinned
            sendKey(to: panel, keyCode: 35, chars: "p", modifiers: [.command])
            let pinToggled = panelController.uiState.isPinned == !wasPinned
            sendKey(to: panel, keyCode: 35, chars: "P", modifiers: [.command, .shift])
            let shiftChordIgnored = panelController.uiState.isPinned == !wasPinned
            sendKey(to: panel, keyCode: 35, chars: "p", modifiers: [.command])
            let pinRestored = panelController.uiState.isPinned == wasPinned
            record("shortcut-pin-and-chord-guard", pinToggled && shiftChordIgnored && pinRestored)

            sendKey(to: panel, keyCode: 11, chars: "b", modifiers: [.command])
            let archiveOpened = panelController.uiState.showArchiveView
            sendKey(to: panel, keyCode: 53, chars: "\u{1B}", modifiers: [])
            let escapeClosedArchive = !panelController.uiState.showArchiveView && panelController.uiState.isExpanded
            let isComposing = (panel.firstResponder as? NSTextView)?.hasMarkedText() == true
            record(
                "shortcut-archive-and-escape",
                archiveOpened && escapeClosedArchive,
                detail: "opened=\(archiveOpened) closed=\(escapeClosedArchive) archive=\(panelController.uiState.showArchiveView) expanded=\(panelController.uiState.isExpanded) editing=\(panelController.uiState.isEditingInline) composing=\(isComposing)"
            )

            let prevFilterToken = panelController.uiState.cycleInboxFilterTrigger.token
            sendKey(to: panel, keyCode: 124, chars: "", modifiers: [.command, .numericPad, .function])
            let filterCycled = panelController.uiState.cycleInboxFilterTrigger.token == prevFilterToken + 1
                && panelController.uiState.cycleInboxFilterTrigger.delta == 1
            let prevDoneToken = panelController.uiState.toggleShowCompletedTrigger
            sendKey(to: panel, keyCode: 4, chars: "h", modifiers: [.command])
            let doneToggled = panelController.uiState.toggleShowCompletedTrigger == prevDoneToken + 1
            let prevModeToken = panelController.uiState.toggleCaptureModeTrigger
            sendKey(to: panel, keyCode: 48, chars: "\t", modifiers: [])
            let tabToggled = panelController.uiState.toggleCaptureModeTrigger == prevModeToken + 1
            record("shortcut-filter-completed-tab", filterCycled && doneToggled && tabToggled)

            let marker = "SelfCheck capture item"
            let captured = store.capture("\(marker) @16:30", forceTodo: true)
            let capturedOK = captured != nil
                && captured?.text == marker
                && captured?.reminderTime == ReminderTime(hour: 16, minute: 30)
            var undoOK = false
            var markdownOK = false
            if let item = captured {
                store.deleteInboxItem(item.id)
                let deletedOK = !store.document.inbox.contains(where: { $0.id == item.id })
                sendKey(to: panel, keyCode: 6, chars: "z", modifiers: [.command])
                let restoredOK = store.document.inbox.contains(where: { $0.id == item.id })
                undoOK = deletedOK && restoredOK
                if let diskText = try? String(contentsOf: store.activeMarkdownFileURL, encoding: .utf8) {
                    markdownOK = diskText.contains(marker)
                }
            }
            record("capture-undo-markdown", capturedOK && undoOK && markdownOK)

            try? await Task.sleep(for: .milliseconds(120))
            let hoverViews = panel.contentView.map(collectHoverTrackingViews(in:)) ?? []
            let activeAreaCount = hoverViews.filter { view in
                view.hitTest(NSPoint(x: 4, y: 4)) == nil && view.trackingAreas.contains { area in
                    area.options.contains(.mouseEnteredAndExited)
                        && area.options.contains(.activeAlways)
                        && area.options.contains(.inVisibleRect)
                }
            }.count
            let trackingOptionsOK = !hoverViews.isEmpty && activeAreaCount == hoverViews.count
            var hoverTransitionOK = false
            if let sampleView = hoverViews.first,
               let enterEvent = NSEvent.enterExitEvent(
                   with: .mouseEntered,
                   location: .zero,
                   modifierFlags: [],
                   timestamp: ProcessInfo.processInfo.systemUptime,
                   windowNumber: panel.windowNumber,
                   context: nil,
                   eventNumber: 1,
                   trackingNumber: 1,
                   userData: nil
               ),
               let exitEvent = NSEvent.enterExitEvent(
                   with: .mouseExited,
                   location: .zero,
                   modifierFlags: [],
                   timestamp: ProcessInfo.processInfo.systemUptime,
                   windowNumber: panel.windowNumber,
                   context: nil,
                   eventNumber: 2,
                   trackingNumber: 1,
                   userData: nil
               ) {
                sampleView.mouseEntered(with: enterEvent)
                let entered = sampleView.isCurrentlyHovered
                sampleView.mouseExited(with: exitEvent)
                let exited = !sampleView.isCurrentlyHovered
                hoverTransitionOK = entered && exited
            }
            record(
                "drawer-hover-tracking",
                panel.acceptsMouseMovedEvents && trackingOptionsOK && hoverTransitionOK,
                detail: "moved=\(panel.acceptsMouseMovedEvents) count=\(hoverViews.count) active=\(activeAreaCount) transition=\(hoverTransitionOK)"
            )

            var settingsWindow: NSWindow?
            var tabsOK = true
            var maxSwitchMs = 0.0
            for (idx, tab) in SettingsTab.allCases.enumerated() {
                let started = ProcessInfo.processInfo.systemUptime
                let win = openSettings(tab)
                if idx > 0 {
                    let elapsedMs = (ProcessInfo.processInfo.systemUptime - started) * 1000.0
                    maxSwitchMs = max(maxSwitchMs, elapsedMs)
                }
                settingsWindow = win
                try? await Task.sleep(for: .milliseconds(180))
                let frame = win?.frame ?? .zero
                let heightBoundOK = tab == .general ? (frame.height >= 260 && frame.height < 560) : (frame.height >= 180)
                if win == nil || frame.width < 400 || !heightBoundOK {
                    tabsOK = false
                }
            }
            settingsWindow?.close()
            record(
                "settings-tabs",
                tabsOK && maxSwitchMs < 80,
                detail: String(format: "ok=%@ maxSwitch=%.1fms", tabsOK ? "true" : "false", maxSwitchMs)
            )

            let sampleRelease = AppRelease(
                version: "9.9.9",
                pageURL: AppMetadata.releasesURL,
                dmgURL: nil,
                notes: "### 新增\n- 支持可滚动双语更新窗口。\n\n---\n\n### Added\n- Scrollable bilingual update window."
            )
            let updateWindow = openUpdate(sampleRelease)
            try? await Task.sleep(for: .milliseconds(160))
            let updateFrame = updateWindow?.frame ?? .zero
            let updateWindowOK = updateWindow?.identifier == UpdateWindowController.windowIdentifier
                && updateWindow?.isVisible == true
                && updateFrame.width >= 440
                && updateFrame.height >= 260
            updateWindow?.close()
            record(
                "update-window",
                updateWindowOK,
                detail: String(format: "w=%.0f h=%.0f", updateFrame.width, updateFrame.height)
            )

            let alertFirst = ThemedAlertController.shared.show(
                store: store,
                title: store.l10n.updateUpToDateTitle,
                message: store.l10n.updateUpToDateBody("1.1.1"),
                style: .informational,
                buttons: [store.l10n.okButton]
            )
            try? await Task.sleep(for: .milliseconds(120))
            let alertSecond = ThemedAlertController.shared.show(
                store: store,
                title: store.l10n.migrateAlertTitle(3),
                message: store.l10n.migrateAlertBody,
                style: .informational,
                buttons: [store.l10n.migrateConfirmButton, store.l10n.switchOnlyButton, store.l10n.cancelButton]
            )
            try? await Task.sleep(for: .milliseconds(120))
            let visibleAlerts = NSApp.windows.filter {
                $0.identifier == ThemedAlertController.windowIdentifier && $0.isVisible
            }.count
            let alertFrame = alertSecond.frame
            let alertOK = alertFirst !== alertSecond
                && alertSecond.identifier == ThemedAlertController.windowIdentifier
                && visibleAlerts == 1
                && alertFrame.width >= 260
                && alertFrame.height >= 200
            ThemedAlertController.shared.dismiss(with: nil)
            record(
                "themed-alert-dialog",
                alertOK,
                detail: String(format: "visible=%d w=%.0f h=%.0f", visibleAlerts, alertFrame.width, alertFrame.height)
            )

            let previousTheme = store.settings.theme
            let aboutFirst = openAbout()
            try? await Task.sleep(for: .milliseconds(120))
            let aboutIDOK = aboutFirst?.identifier == AboutPanel.windowIdentifier && aboutFirst !== panel
            store.settings.theme = .forestSage
            syncTheme()
            var liveLinkGreenOK = false
            if let textView = aboutFirst?.contentView.flatMap(findFirstTextView(in:)),
               let linkColor = textView.linkTextAttributes?[.foregroundColor] as? NSColor {
                NSAppearance(named: .aqua)?.performAsCurrentDrawingAppearance {
                    if let srgb = linkColor.usingColorSpace(.sRGB) {
                        liveLinkGreenOK = srgb.greenComponent > 0.45 && srgb.redComponent < 0.15
                    }
                }
            }
            let aboutReopened = openAbout()
            try? await Task.sleep(for: .milliseconds(120))
            let visibleAboutCount = NSApp.windows.filter {
                $0.identifier == AboutPanel.windowIdentifier && $0.isVisible
            }.count
            let reopenOK = aboutReopened?.identifier == AboutPanel.windowIdentifier
                && aboutReopened?.isVisible == true
                && visibleAboutCount == 1
            aboutReopened?.close()
            store.settings.theme = previousTheme
            syncTheme()
            record(
                "about-panel-id-and-live-theme",
                aboutIDOK && liveLinkGreenOK && reopenOK,
                detail: "id=\(aboutIDOK) liveGreen=\(liveLinkGreenOK) reopen=\(reopenOK) visible=\(visibleAboutCount)"
            )

            panelController.collapse()
            try? await Task.sleep(for: .milliseconds(550))
            record("collapse-and-smoke", !panelController.uiState.isExpanded && !panel.acceptsMouseMovedEvents)

            await checkMenuBarCard(panelController, record: record)

            pendingExitCode = failures == 0 ? 0 : 1
            print(failures == 0 ? "SELFTEST PASS" : "SELFTEST FAIL (\(failures))")
            NSApp.terminate(nil)
        }
    }

    private static func checkMenuBarCard(
        _ panelController: DrawerPanelController,
        record: (String, Bool, String) -> Void
    ) async {
        guard let screen = NSScreen.screens.last else {
            record("menu-bar-card", false, "no display")
            return
        }
        let panel = panelController.panel!
        let uiState = panelController.uiState
        let icon = NSRect(x: screen.frame.maxX - 60, y: screen.visibleFrame.maxY, width: 24, height: 24)
        // Clicks made elsewhere while this runs would otherwise close the card.
        uiState.isPinned = true
        defer { uiState.isPinned = false }

        panelController.toggleFromMenuBar(under: icon)
        try? await Task.sleep(for: .milliseconds(400))
        let card = panelController.activeDrawerHitRect()
        let opened = uiState.isExpanded && uiState.isMenuBarCard && panel.isKeyWindow
        let isBelowIcon = card.maxY <= icon.minY && card.minX < icon.midX && card.maxX > icon.midX
        let isOnScreen = screen.frame.contains(card)

        panelController.toggleFromMenuBar(under: icon)
        try? await Task.sleep(for: .milliseconds(60))
        panelController.toggleFromMenuBar(under: icon)
        try? await Task.sleep(for: .milliseconds(500))
        let reopened = uiState.isExpanded && uiState.isMenuBarCard

        panelController.toggleFromMenuBar(under: icon)
        try? await Task.sleep(for: .milliseconds(650))
        let closed = !uiState.isExpanded && !uiState.isMenuBarCard && panel.alphaValue == 1

        panelController.toggleFromMenuBar(under: icon)
        try? await Task.sleep(for: .milliseconds(400))
        unplugDisplay(of: panelController)
        try? await Task.sleep(for: .milliseconds(650))
        let isOnDisplay = NSScreen.screens.contains { $0.frame.contains(NSPoint(x: panel.frame.midX, y: panel.frame.midY)) }
        let survivesUnplugging = !uiState.isExpanded && !uiState.isMenuBarCard && isOnDisplay

        panelController.toggleFromShortcut()
        try? await Task.sleep(for: .milliseconds(400))
        let shortcutUsesBezel = uiState.isExpanded && !uiState.isMenuBarCard
        panelController.collapse()
        try? await Task.sleep(for: .milliseconds(550))

        record(
            "menu-bar-card",
            opened && isBelowIcon && isOnScreen && reopened && closed && survivesUnplugging && shortcutUsesBezel,
            "opened=\(opened) below=\(isBelowIcon) onScreen=\(isOnScreen) reopened=\(reopened) closed=\(closed) unplugged=\(survivesUnplugging) shortcut=\(shortcutUsesBezel)"
        )
    }

    /// Leaves the panel where a display used to be, which is what AppKit reports right after one is disconnected.
    private static func unplugDisplay(of panelController: DrawerPanelController) {
        let gone = BezelRect(x: 20_000, y: 0, width: 1_440, height: 900)
        panelController.currentMetrics = DisplayBezelMetrics(stripMetrics: BezelStripMetrics(
            screenFrame: gone,
            visibleFrame: gone,
            cameraHousingSize: BezelSize(width: 0, height: 0),
            hasCameraHousing: false
        ))
        let panel = panelController.panel!
        let frame = panel.frame.offsetBy(dx: 20_000, dy: 0)
        panel.pinnedTargetFrame = frame
        panel.setFrame(frame, display: false)
        panelController.refreshVisibilityAndPosition()
    }

    private static func collectMenuKeyEquivalents() -> Set<String> {
        var keys: Set<String> = []
        func walk(_ menu: NSMenu?) {
            guard let menu else { return }
            for item in menu.items {
                if !item.keyEquivalent.isEmpty {
                    keys.insert(item.keyEquivalent)
                }
                walk(item.submenu)
            }
        }
        walk(NSApp.mainMenu)
        return keys
    }

    private static func findFirstTextView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView {
            return textView
        }
        for child in view.subviews {
            if let found = findFirstTextView(in: child) {
                return found
            }
        }
        return nil
    }

    private static func collectHoverTrackingViews(in view: NSView) -> [HoverTrackingNSView] {
        var result: [HoverTrackingNSView] = []
        if let hoverView = view as? HoverTrackingNSView {
            result.append(hoverView)
        }
        for child in view.subviews {
            result.append(contentsOf: collectHoverTrackingViews(in: child))
        }
        return result
    }

    private static func sendKey(
        to window: NSWindow,
        keyCode: UInt16,
        chars: String,
        modifiers: NSEvent.ModifierFlags
    ) {
        guard let event = NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: modifiers,
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber,
            context: nil,
            characters: chars,
            charactersIgnoringModifiers: chars,
            isARepeat: false,
            keyCode: keyCode
        ) else {
            return
        }
        window.sendEvent(event)
    }
}
