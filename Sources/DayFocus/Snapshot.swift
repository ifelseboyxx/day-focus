import AppKit
import DayFocusCore
import Foundation
import IOKit.pwr_mgt
import SwiftUI

@MainActor
enum Snapshot {
    static func runIfRequested(
        store: DumpStore,
        panelController: DrawerPanelController,
        openSettings: @escaping @MainActor (SettingsTab) -> NSWindow?,
        openAbout: @escaping @MainActor () -> NSWindow?,
        openUpdate: @escaping @MainActor (AppRelease) -> NSWindow? = { _ in nil },
        syncTheme: @escaping @MainActor () -> Void = {}
    ) {
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["APP_SNAPSHOT"], !dir.isEmpty else { return }

        guard DumpStore.isStoreOverridden else {
            print("SNAPSHOT refused: set APP_STORE to an isolated /tmp path")
            NSApp.terminate(nil)
            return
        }

        let pages = env["APP_SNAPSHOT_PAGES"].map { Set($0.split(separator: ",").map(String.init)) }

        Task { @MainActor in
            var activity: IOPMAssertionID = 0
            IOPMAssertionDeclareUserActivity("DayFocusSnapshots" as CFString, kIOPMUserActiveLocal, &activity)
            var awake: IOPMAssertionID = 0
            IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "DayFocusSnapshots" as CFString,
                &awake
            )
            defer {
                if awake != 0 { IOPMAssertionRelease(awake) }
            }

            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? await Task.sleep(for: .seconds(0.8))

            let panel = panelController.panel!

            if pages == nil || pages?.contains("bezel") == true {
                panelController.collapse()
                try? await Task.sleep(for: .seconds(0.5))
                NSApp.appearance = NSAppearance(named: .aqua)
                try? await Task.sleep(for: .seconds(0.2))
                capture(to: "\(dir)/bezel-collapsed-light.png", window: panel)

                NSApp.appearance = NSAppearance(named: .darkAqua)
                try? await Task.sleep(for: .seconds(0.2))
                capture(to: "\(dir)/bezel-collapsed-dark.png", window: panel)

                panelController.uiState.isPinned = true
                panelController.expand(source: .shortcut)
                try? await Task.sleep(for: .seconds(0.7))

                NSApp.appearance = NSAppearance(named: .aqua)
                try? await Task.sleep(for: .seconds(0.35))
                capture(to: "\(dir)/bezel-expanded-light.png", window: panel)

                panelController.uiState.openReminderEditorTrigger += 1
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-calendar-light.png", window: panel)
                panelController.uiState.cancelInlineEditTrigger += 1
                try? await Task.sleep(for: .seconds(0.25))

                panelController.uiState.showArchiveView = true
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-archive-light.png", window: panel)
                panelController.uiState.showArchiveView = false
                try? await Task.sleep(for: .seconds(0.25))

                NSApp.appearance = NSAppearance(named: .darkAqua)
                try? await Task.sleep(for: .seconds(0.35))
                capture(to: "\(dir)/bezel-expanded-dark.png", window: panel)

                panelController.uiState.openReminderEditorTrigger += 1
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-calendar-dark.png", window: panel)
                panelController.uiState.cancelInlineEditTrigger += 1
                try? await Task.sleep(for: .seconds(0.25))

                if let targetItem = store.document.inbox.last {
                    store.deleteInboxItem(targetItem.id)
                    try? await Task.sleep(for: .seconds(0.35))
                    capture(to: "\(dir)/bezel-undo-dark.png", window: panel)
                    _ = store.undoLastAction()
                    try? await Task.sleep(for: .seconds(0.25))
                }

                panelController.uiState.showArchiveView = true
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-archive-dark.png", window: panel)

                panelController.uiState.showArchiveView = false
                try? await Task.sleep(for: .seconds(0.25))

                // Multi-theme verification captures across contrasting Light and Dark presets,
                // keeping composer focused so active cursor & tint colors are verified visually.
                store.settings.theme = .warmPaper
                NSApp.appearance = NSAppearance(named: .aqua)
                syncTheme()
                panelController.uiState.focusCaptureTrigger += 1
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-theme-warmpaper-light.png", window: panel)

                NSApp.appearance = NSAppearance(named: .darkAqua)
                syncTheme()
                try? await Task.sleep(for: .seconds(0.35))
                capture(to: "\(dir)/bezel-theme-warmpaper-dark.png", window: panel)

                store.settings.theme = .slateOcean
                NSApp.appearance = NSAppearance(named: .aqua)
                syncTheme()
                panelController.uiState.focusCaptureTrigger += 1
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-theme-slateocean-light.png", window: panel)

                store.settings.theme = .forestSage
                NSApp.appearance = NSAppearance(named: .darkAqua)
                syncTheme()
                try? await Task.sleep(for: .seconds(0.35))
                capture(to: "\(dir)/bezel-theme-forestsage-dark.png", window: panel)

                store.settings.theme = .monochrome
                NSApp.appearance = NSAppearance(named: .darkAqua)
                syncTheme()
                panelController.uiState.openReminderEditorTrigger += 1
                try? await Task.sleep(for: .seconds(0.4))
                capture(to: "\(dir)/bezel-theme-monochrome-dark.png", window: panel)
                panelController.uiState.cancelInlineEditTrigger += 1
                try? await Task.sleep(for: .seconds(0.25))

                store.settings.theme = .violet
                syncTheme()
                panelController.uiState.isPinned = false
                panelController.collapse()
                try? await Task.sleep(for: .seconds(0.4))
            }

            if pages == nil || pages?.contains("menubar") == true, let screen = NSScreen.main {
                let icon = NSRect(x: screen.frame.maxX - 300, y: screen.visibleFrame.maxY, width: 24, height: 24)
                panelController.uiState.isPinned = true
                panelController.expand(source: .menuBar, under: icon)
                for (appearance, name) in [(NSAppearance.Name.aqua, "light"), (.darkAqua, "dark")] {
                    NSApp.appearance = NSAppearance(named: appearance)
                    try? await Task.sleep(for: .seconds(0.6))
                    capture(to: "\(dir)/menubar-card-\(name).png", window: panel)
                }
                panelController.uiState.isPinned = false
                panelController.collapse()
                try? await Task.sleep(for: .seconds(0.6))
            }

            if pages == nil || pages?.contains("settings") == true {
                for mode in ["light", "dark"] {
                    NSApp.appearance = NSAppearance(named: mode == "light" ? .aqua : .darkAqua)
                    syncTheme()
                    for tab in SettingsTab.allCases {
                        GridProbes.shared.reset()
                        NSApp.activate(ignoringOtherApps: true)
                        let win = openSettings(tab)
                        win?.makeKeyAndOrderFront(nil)
                        try? await Task.sleep(for: .seconds(0.55))
                        capture(to: "\(dir)/settings-\(tab.rawValue)-\(mode).png", window: win)
                    }
                }

                // Non-violet Settings regression captures proving toolbar, checkboxes, slider, and pickers recolor.
                let themedSettingsChecks: [(AppTheme, NSAppearance.Name, SettingsTab, String)] = [
                    (.warmPaper, .aqua, .appearance, "settings-appearance-warmpaper-light"),
                    (.forestSage, .darkAqua, .appearance, "settings-appearance-forestsage-dark"),
                    (.monochrome, .darkAqua, .general, "settings-general-monochrome-dark")
                ]
                for (theme, appearanceName, tab, filename) in themedSettingsChecks {
                    GridProbes.shared.reset()
                    store.settings.theme = theme
                    NSApp.appearance = NSAppearance(named: appearanceName)
                    syncTheme()
                    NSApp.activate(ignoringOtherApps: true)
                    let win = openSettings(tab)
                    win?.makeKeyAndOrderFront(nil)
                    try? await Task.sleep(for: .seconds(0.55))
                    capture(to: "\(dir)/\(filename).png", window: win)
                }
                store.settings.theme = .violet
                syncTheme()
            }

            if pages == nil || pages?.contains("about") == true {
                for mode in ["light", "dark"] {
                    NSApp.appearance = NSAppearance(named: mode == "light" ? .aqua : .darkAqua)
                    GridProbes.shared.reset()
                    let win = openAbout()
                    NSApp.activate(ignoringOtherApps: true)
                    win?.makeKeyAndOrderFront(nil)
                    try? await Task.sleep(for: .seconds(0.5))
                    capture(to: "\(dir)/about-\(mode).png", window: win)
                    win?.close()
                }
            }

            if pages == nil || pages?.contains("update") == true {
                let sampleRelease = AppRelease(
                    version: "1.1.1",
                    pageURL: AppMetadata.releasesURL,
                    dmgURL: nil,
                    notes: """
                    ### 新增
                    - 升级软件更新提示为原生可滚动窗口，完整排版分类与条目并同步当前主题配色。
                    - 新增多实例启动保护，避免系统重复拉起多个 DayFocus 进程。

                    ### 优化
                    - 修复设置面板切换顶部标签时的同步缩放卡顿，切换过程不再阻塞点击。

                    ### 首次安装说明
                    - 若拖入「应用程序」后首次打开被系统拦截，请在「系统设置 -> 隐私与安全性」点击「仍要打开」，或执行 `xattr -cr /Applications/DayFocus.app`。

                    ---

                    ### Added
                    - Upgrade software update prompts to a native scrollable window with structured release notes synced to your active theme.
                    - Add single-instance launch protection so DayFocus activates the existing window instead of spawning duplicates.

                    ### Changed
                    - Replace blocking window resize animations in Settings so switching top toolbar tabs stays immediate and responsive.

                    ### First-Launch Note
                    - If macOS blocks the first launch after dragging to Applications, click **Open Anyway** in **System Settings -> Privacy & Security**, or run `xattr -cr /Applications/DayFocus.app`.
                    """
                )
                let previousLang = store.settings.language
                let updateChecks: [(AppLanguage, NSAppearance.Name, String)] = [
                    (.zhHans, .aqua, "update-zh-light"),
                    (.zhHans, .darkAqua, "update-zh-dark"),
                    (.en, .aqua, "update-en-light")
                ]
                for (lang, appearanceName, filename) in updateChecks {
                    GridProbes.shared.reset()
                    store.settings.language = lang
                    NSApp.appearance = NSAppearance(named: appearanceName)
                    syncTheme()
                    let win = openUpdate(sampleRelease)
                    NSApp.activate(ignoringOtherApps: true)
                    win?.makeKeyAndOrderFront(nil)
                    try? await Task.sleep(for: .seconds(0.45))
                    capture(to: "\(dir)/\(filename).png", window: win)
                    win?.close()
                }
                store.settings.language = previousLang
            }

            if pages == nil || pages?.contains("alert") == true {
                let previousTheme = store.settings.theme
                let previousLang = store.settings.language
                store.settings.language = .zhHans
                let alertChecks: [(AppTheme, NSAppearance.Name, Bool, String)] = [
                    (.violet, .darkAqua, false, "alert-uptodate-violet-dark"),
                    (.violet, .aqua, false, "alert-uptodate-violet-light"),
                    (.forestSage, .darkAqua, false, "alert-uptodate-forestsage-dark"),
                    (.warmPaper, .aqua, true, "alert-migrate-warmpaper-light")
                ]
                for (theme, appearanceName, isMigrate, filename) in alertChecks {
                    GridProbes.shared.reset()
                    store.settings.theme = theme
                    NSApp.appearance = NSAppearance(named: appearanceName)
                    syncTheme()
                    let t = store.l10n
                    let win = isMigrate
                        ? ThemedAlertController.shared.show(
                            store: store,
                            title: t.migrateAlertTitle(5),
                            message: t.migrateAlertBody,
                            style: .informational,
                            buttons: [t.migrateConfirmButton, t.switchOnlyButton, t.cancelButton]
                        )
                        : ThemedAlertController.shared.show(
                            store: store,
                            title: t.updateUpToDateTitle,
                            message: t.updateUpToDateBody("1.1.1"),
                            style: .informational,
                            buttons: [t.okButton]
                        )
                    try? await Task.sleep(for: .seconds(0.35))
                    capture(to: "\(dir)/\(filename).png", window: win)
                    ThemedAlertController.shared.dismiss(with: nil)
                }
                store.settings.theme = previousTheme
                store.settings.language = previousLang
                syncTheme()
            }

            NSApp.appearance = nil
            print("SNAPSHOT done \(dir)")
            NSApp.terminate(nil)
        }
    }

    private static func capture(to path: String, window: NSWindow?) {
        guard let window else {
            print("SNAPSHOT missing window for \(path)")
            return
        }
        if NSApp.isHidden { NSApp.unhideWithoutActivation() }
        window.orderFrontRegardless()
        window.displayIfNeeded()

        let size = window.contentView?.bounds.size ?? .zero
        GridProbes.shared.write(
            to: path.replacingOccurrences(of: ".png", with: "-layout.json"),
            window: size
        )

        try? FileManager.default.removeItem(atPath: path)
        for _ in 1...2 {
            let shot = Process()
            shot.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            shot.arguments = ["-x", "-o", "-l", String(window.windowNumber), path]
            try? shot.run()
            shot.waitUntilExit()
            if FileManager.default.fileExists(atPath: path) {
                print("SNAPSHOT \(path)")
                return
            }
            Thread.sleep(forTimeInterval: 0.25)
        }

        guard let view = window.contentView?.superview ?? window.contentView else {
            return
        }
        view.layoutSubtreeIfNeeded()
        let bounds = view.bounds
        let scale = max(1, window.backingScaleFactor)
        let pxW = max(1, Int((bounds.width * scale).rounded()))
        let pxH = max(1, Int((bounds.height * scale).rounded()))
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pxW,
            pixelsHigh: pxH,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            return
        }
        rep.size = bounds.size
        if let ctx = NSGraphicsContext(bitmapImageRep: rep) {
            ctx.cgContext.clear(CGRect(x: 0, y: 0, width: bounds.width, height: bounds.height))
        }
        view.cacheDisplay(in: bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
            print("SNAPSHOT \(path) (alpha bitmap)")
        }
    }
}
