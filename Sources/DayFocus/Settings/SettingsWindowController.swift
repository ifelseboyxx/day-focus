import AppKit
import DayFocusCore
import QuartzCore
import SwiftUI

@MainActor
private final class SettingsHeightBridge {
    var latestHeight: CGFloat = 0
    var onHeightChange: ((CGFloat) -> Void)?

    func report(_ height: CGFloat) {
        guard height > 40 else { return }
        latestHeight = height
        onHeightChange?(height)
    }
}

@MainActor
final class SettingsWindowController: NSObject, NSToolbarDelegate, NSWindowDelegate {
    let window: NSWindow
    private let toolbar: NSToolbar
    private let store: DumpStore
    private let windowState: SettingsWindowState
    private let hostingController: NSHostingController<SettingsView>
    private let heightBridge = SettingsHeightBridge()
    private var hasPositioned = false
    private var animateNextResize = false
    private var lastMeasuredHeight: CGFloat = 0

    init(
        store: DumpStore,
        windowState: SettingsWindowState,
        updates: UpdateController,
        onHotKeyChanged: @escaping (HotKeyPreset) -> Void,
        onTriggerModeChanged: @escaping () -> Void,
        onLanguageChanged: @escaping () -> Void,
        onAppearanceChanged: @escaping () -> Void,
        onThemeChanged: @escaping () -> Void,
        onOpenAbout: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.store = store
        self.windowState = windowState

        let toolbar = NSToolbar(identifier: NSToolbar.Identifier("DayFocusSettingsToolbar"))
        toolbar.allowsUserCustomization = false
        toolbar.displayMode = .iconOnly
        toolbar.showsBaselineSeparator = true
        self.toolbar = toolbar

        let heightBridge = self.heightBridge
        let rootView = SettingsView(
            store: store,
            windowState: windowState,
            updates: updates,
            onHotKeyChanged: onHotKeyChanged,
            onTriggerModeChanged: onTriggerModeChanged,
            onLanguageChanged: onLanguageChanged,
            onAppearanceChanged: onAppearanceChanged,
            onThemeChanged: onThemeChanged,
            onOpenAbout: onOpenAbout,
            onQuit: onQuit,
            onMeasuredHeightChange: { height in
                heightBridge.report(height)
            }
        )

        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = []
        self.hostingController = hostingController

        let window = NSWindow(contentViewController: hostingController)
        window.styleMask = [.titled, .closable]
        window.titleVisibility = .visible
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.title = windowState.selectedTab.title(store.l10n)
        self.window = window

        super.init()

        heightBridge.onHeightChange = { [weak self] height in
            self?.handleMeasuredHeight(height)
        }

        toolbar.delegate = self
        window.delegate = self
        window.toolbar = toolbar

        hostingController.view.frame = NSRect(
            origin: .zero,
            size: NSSize(width: DrawerTheme.Metrics.settingsWidth, height: 320)
        )
        hostingController.view.layoutSubtreeIfNeeded()
        if heightBridge.latestHeight > 40 {
            handleMeasuredHeight(heightBridge.latestHeight)
        } else if lastMeasuredHeight == 0 {
            let fallbackHeight = clampContentHeight(400)
            lastMeasuredHeight = fallbackHeight
            window.setContentSize(NSSize(width: DrawerTheme.Metrics.settingsWidth, height: fallbackHeight))
        }
    }

    @discardableResult
    func show(tab: SettingsTab? = nil) -> NSWindow {
        let targetTab = tab ?? windowState.selectedTab
        let isAlreadyVisible = window.isVisible
        select(tab: targetTab, animated: isAlreadyVisible && !isSnapshotMode)

        if !hasPositioned {
            hostingController.view.layoutSubtreeIfNeeded()
            if heightBridge.latestHeight > 40 {
                handleMeasuredHeight(heightBridge.latestHeight)
            }
            window.center()
            hasPositioned = true
        }

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return window
    }

    func select(tab: SettingsTab, animated: Bool) {
        let changed = windowState.selectedTab != tab
        animateNextResize = animated && changed && !isSnapshotMode
        if changed {
            windowState.selectedTab = tab
        }
        window.title = tab.title(store.l10n)
        if changed && tab == .routine {
            store.reloadRoutinesFromDisk()
        }
    }

    func refreshLocalizedTitles() {
        let t = store.l10n
        for item in toolbar.items {
            if let tab = SettingsTab(toolbarItemIdentifier: item.itemIdentifier) {
                let title = tab.title(t)
                item.paletteLabel = title
                item.toolTip = title
                item.view?.invalidateIntrinsicContentSize()
            }
        }
        window.title = windowState.selectedTab.title(t)
    }

    private var isSnapshotMode: Bool {
        ProcessInfo.processInfo.environment["APP_SNAPSHOT"] != nil
    }

    private func clampContentHeight(_ height: CGFloat) -> CGFloat {
        min(max(ceil(height), 144), DrawerTheme.Metrics.settingsHeight)
    }

    private func handleMeasuredHeight(_ rawHeight: CGFloat) {
        guard rawHeight > 40 else { return }
        let targetHeight = clampContentHeight(rawHeight)
        let delta = abs(targetHeight - lastMeasuredHeight)
        guard delta >= 1 else {
            animateNextResize = false
            return
        }
        lastMeasuredHeight = targetHeight

        let shouldAnimate = animateNextResize
            && window.isVisible
            && !isSnapshotMode
            && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        animateNextResize = false

        let targetContentSize = NSSize(width: DrawerTheme.Metrics.settingsWidth, height: targetHeight)
        let currentFrame = window.frame
        var nextFrame = window.frameRect(forContentRect: NSRect(origin: .zero, size: targetContentSize))
        nextFrame.origin.x = currentFrame.origin.x
        nextFrame.origin.y = currentFrame.maxY - nextFrame.height
        if shouldAnimate {
            // Non-blocking animator avoids AppKit's synchronous modal resize loop that stalls rapid tab clicks.
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.14
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                window.animator().setFrame(nextFrame, display: true)
            }
        } else {
            window.setFrame(nextFrame, display: true, animate: false)
        }
    }

    // MARK: - NSToolbarDelegate

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        SettingsTab.allCases.map(\.toolbarItemIdentifier)
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        SettingsTab.allCases.map(\.toolbarItemIdentifier)
    }

    func toolbarSelectableItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        []
    }

    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        guard let tab = SettingsTab(toolbarItemIdentifier: itemIdentifier) else { return nil }
        let item = NSToolbarItem(itemIdentifier: itemIdentifier)
        let title = tab.title(store.l10n)
        item.paletteLabel = title
        item.toolTip = title
        let tabView = SettingsToolbarTabView(
            tab: tab,
            store: store,
            windowState: windowState,
            onSelect: { [weak self] in
                self?.select(tab: tab, animated: true)
            }
        )
        let host = NSHostingView(rootView: tabView)
        host.frame = NSRect(origin: .zero, size: host.fittingSize)
        item.view = host
        return item
    }
}
