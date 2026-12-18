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
        "externaldrive.badge.checkmark",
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
            record("shortcut-archive-and-escape", archiveOpened && escapeClosedArchive)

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

            var settingsWindow: NSWindow?
            var tabsOK = true
            for tab in SettingsTab.allCases {
                let win = openSettings(tab)
                settingsWindow = win
                try? await Task.sleep(for: .milliseconds(150))
                let frame = win?.frame ?? .zero
                if win == nil || frame.width < 400 || frame.height < 200 {
                    tabsOK = false
                }
            }
            settingsWindow?.close()
            record("settings-tabs", tabsOK)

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
            record("collapse-and-smoke", !panelController.uiState.isExpanded)

            pendingExitCode = failures == 0 ? 0 : 1
            print(failures == 0 ? "SELFTEST PASS" : "SELFTEST FAIL (\(failures))")
            NSApp.terminate(nil)
        }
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
