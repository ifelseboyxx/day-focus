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
        openSettings: @escaping @MainActor (SettingsTab) -> NSWindow?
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
                capture(to: "\(dir)/bezel-expanded-dark.png", window: panel)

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
                panelController.uiState.isPinned = false
                panelController.collapse()
                try? await Task.sleep(for: .seconds(0.4))
            }

            if pages == nil || pages?.contains("settings") == true {
                NSApp.activate(ignoringOtherApps: true)
                for mode in ["light", "dark"] {
                    NSApp.appearance = NSAppearance(named: mode == "light" ? .aqua : .darkAqua)
                    for tab in SettingsTab.allCases {
                        GridProbes.shared.reset()
                        let win = openSettings(tab)
                        win?.makeKeyAndOrderFront(nil)
                        try? await Task.sleep(for: .seconds(0.55))
                        capture(to: "\(dir)/settings-\(tab.rawValue)-\(mode).png", window: win)
                    }
                }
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
