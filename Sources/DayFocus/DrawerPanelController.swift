import AppKit
import SwiftUI
import DayFocusCore

@MainActor
final class DrawerPanelController: NSObject, NSWindowDelegate {
    let store: DumpStore
    let uiState = DrawerUIState()

    var panel: BezelDrawerPanel!
    struct CachedScreenHoverZone {
        let screen: NSScreen
        let triggerRect: NSRect
    }

    var currentScreen: NSScreen?
    var currentMetrics: DisplayBezelMetrics?
    var cachedScreenHoverZones: [CachedScreenHoverZone] = []
    var openSource: DrawerOpenSource = .shortcut
    var menuBarIconFrames: () -> [NSRect] = { [] }

    nonisolated(unsafe) var globalMouseMoveMonitor: Any?
    nonisolated(unsafe) var localMouseMoveMonitor: Any?
    nonisolated(unsafe) var globalClickMonitor: Any?
    nonisolated(unsafe) var screenParametersObserver: Any?

    var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    var hoverDwellTask: Task<Void, Never>?
    var hoverExitTask: Task<Void, Never>?
    var collapseShrinkTask: Task<Void, Never>?
    var reminderPopTask: Task<Void, Never>?
    var expandSpringTask: Task<Void, Never>?
    var expandFocusTask: Task<Void, Never>?
    var expandReloadTask: Task<Void, Never>?
    var resignCollapseTask: Task<Void, Never>?

    let onOpenSettings: @MainActor () -> Void
    let drawerWidth: CGFloat = DrawerTheme.Metrics.drawerWidth
    let earWidth: CGFloat = DrawerTheme.Metrics.earWidth
    let expandedCanvasHeight: CGFloat = DrawerTheme.Metrics.expandedCanvasHeight

    init(store: DumpStore, onOpenSettings: @escaping @MainActor () -> Void) {
        self.store = store
        self.onOpenSettings = onOpenSettings
        super.init()
        setupPanel()
        installMonitors()
        refreshVisibilityAndPosition()
    }

    deinit {
        if let m = globalMouseMoveMonitor { NSEvent.removeMonitor(m) }
        if let m = localMouseMoveMonitor { NSEvent.removeMonitor(m) }
        if let m = globalClickMonitor { NSEvent.removeMonitor(m) }
        if let obs = screenParametersObserver { NotificationCenter.default.removeObserver(obs) }
    }

    // MARK: - Public Controls

    func toggleFromShortcut() {
        if uiState.isExpanded {
            collapse()
        } else {
            expand(source: .shortcut)
        }
    }

    private func cancelTransitionTasks() {
        hoverDwellTask?.cancel()
        hoverDwellTask = nil
        hoverExitTask?.cancel()
        hoverExitTask = nil
        collapseShrinkTask?.cancel()
        collapseShrinkTask = nil
        reminderPopTask?.cancel()
        reminderPopTask = nil
        expandSpringTask?.cancel()
        expandSpringTask = nil
        expandFocusTask?.cancel()
        expandFocusTask = nil
        expandReloadTask?.cancel()
        expandReloadTask = nil
        resignCollapseTask?.cancel()
        resignCollapseTask = nil
    }

    /// Opens under `icon` when given one, otherwise out of the top bezel.
    func expand(source: DrawerOpenSource, under icon: NSRect? = nil) {
        if uiState.isExpanded && uiState.isMenuBarCard {
            panel.makeKeyAndOrderFront(nil)
            return
        }
        cancelTransitionTasks()
        panel.alphaValue = 1
        uiState.isReminderPopped = false
        panel.ignoresMouseEvents = false
        panel.acceptsMouseMovedEvents = true

        store.checkMidnightRollover()
        store.evaluateReminders(emitTrigger: false)
        openSource = source

        if let activeReminder = store.primaryActiveReminder {
            uiState.showArchiveView = false
            uiState.selectedArchiveDateKey = nil
            uiState.scrollToReminderTrigger = (
                activeReminder.isBig3 ? nil : activeReminder.itemID,
                uiState.scrollToReminderTrigger.token + 1
            )
        }

        let card = icon.flatMap(menuBarCard(under:))
        let screen = card?.screen ?? TopBezelGeometry.targetScreen() ?? NSScreen.main ?? NSScreen.screens.first
        if let screen {
            applyScreenMetrics(screen)
        }

        guard let metrics = currentMetrics else { return }
        setPosture(card?.posture ?? .bezel)
        let widths = currentCollapsedSideWidths()
        let compactFrame = metrics.compactFrame(widths: widths)
        let expandedFrame = card?.panelFrame ?? metrics.expandedFrame(
            drawerWidth: drawerWidth,
            canvasHeight: expandedCanvasHeight,
            earWidth: earWidth
        )

        let needsFrameResize = panel.frame != expandedFrame
        if needsFrameResize {
            uiState.collapsedHorizontalOffset = reduceMotion || card != nil ? 0 : (compactFrame.midX - expandedFrame.midX)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            panel.pinnedTargetFrame = expandedFrame
            panel.setFrame(expandedFrame, display: false)
            CATransaction.commit()
        }

        panel.allowsKeyActivation = true
        panel.orderFrontRegardless()
        if source != .hover {
            panel.makeKeyAndOrderFront(nil)
        }

        let triggerSpring: @MainActor () -> Void = { [weak self] in
            guard let self else { return }
            let expandAnim = self.reduceMotion ? DrawerTheme.Motion.reduceMotionEase : DrawerTheme.Motion.expandSpring
            withAnimation(expandAnim) {
                self.uiState.isExpanded = true
                self.uiState.collapsedHorizontalOffset = 0
            }

            let triggerFocus: @MainActor () -> Void = { [weak self] in
                guard let self, self.uiState.isExpanded else { return }
                self.panel.makeKey()
                self.uiState.focusCaptureTrigger += 1
            }
            if source == .hover && !self.reduceMotion {
                self.expandFocusTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(260))
                    guard self != nil, !Task.isCancelled else { return }
                    triggerFocus()
                }
            } else {
                triggerFocus()
            }
            self.syncMouseMoveMonitorState()

            self.expandReloadTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(380))
                guard let self, !Task.isCancelled, self.uiState.isExpanded else { return }
                self.store.reloadFromDisk(force: false)
            }
        }

        if needsFrameResize {
            expandSpringTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(16))
                guard self != nil, !Task.isCancelled else { return }
                triggerSpring()
            }
        } else {
            triggerSpring()
        }
    }

    func collapse() {
        let hadPendingExpand = expandSpringTask != nil
        cancelTransitionTasks()

        guard uiState.isExpanded || hadPendingExpand else { return }

        let targetOffset: CGFloat = if !reduceMotion, !uiState.isMenuBarCard, let metrics = currentMetrics {
            metrics.compactFrame(widths: currentCollapsedSideWidths()).midX - metrics.expandedFrame(
                drawerWidth: drawerWidth,
                canvasHeight: expandedCanvasHeight,
                earWidth: earWidth
            ).midX
        } else {
            0
        }

        let collapseAnim = reduceMotion ? DrawerTheme.Motion.reduceMotionEase : DrawerTheme.Motion.collapseSpring
        withAnimation(collapseAnim) {
            uiState.isExpanded = false
            uiState.collapsedHorizontalOffset = targetOffset
            uiState.showArchiveView = false
            uiState.selectedArchiveDateKey = nil
        }

        panel.allowsKeyActivation = false
        panel.ignoresMouseEvents = true
        panel.acceptsMouseMovedEvents = false
        panel.resignKey()
        syncMouseMoveMonitorState()

        let shrinkDelay = reduceMotion ? 140 : 300
        collapseShrinkTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(shrinkDelay))
            guard let self, !Task.isCancelled, !self.uiState.isExpanded else { return }
            self.settleCollapsedFrame()
        }
    }

    /// Organic Dynamic Island pop-out pulse when a scheduled reminder reaches its time.
    /// Gently widens and dips the top pill, holds briefly, then glides back flush while keeping the red alert active.
    func triggerReminderPopOut(for reminder: ActiveReminder) {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        if store.settings.playSubtleSound {
            FeedbackPlayer.play(.reminder)
        }

        if uiState.isExpanded {
            uiState.showArchiveView = false
            uiState.selectedArchiveDateKey = nil
            uiState.scrollToReminderTrigger = (
                reminder.isBig3 ? nil : reminder.itemID,
                uiState.scrollToReminderTrigger.token + 1
            )
            return
        }

        cancelTransitionTasks()
        setPosture(.bezel)
        panel.alphaValue = 1
        panel.ignoresMouseEvents = false

        if let screen = currentScreen ?? TopBezelGeometry.targetScreen() ?? NSScreen.main ?? NSScreen.screens.first {
            applyScreenMetrics(screen)
        }
        guard let metrics = currentMetrics else { return }

        let compactFrame = metrics.compactFrame(widths: currentCollapsedSideWidths())
        let popCanvas = metrics.reminderPopCanvasFrame(
            compactFrame: compactFrame,
            extraWidth: DrawerTheme.Metrics.reminderPopExtraWidth,
            extraHeight: DrawerTheme.Metrics.reminderPopExtraHeight
        )

        let shrinkOffset = reduceMotion ? 0 : (compactFrame.midX - popCanvas.midX)
        uiState.collapsedHorizontalOffset = shrinkOffset

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        panel.pinnedTargetFrame = popCanvas
        panel.setFrame(popCanvas, display: false)
        CATransaction.commit()

        panel.allowsKeyActivation = false
        panel.orderFrontRegardless()

        reminderPopTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(16))
            guard let self, !Task.isCancelled, !self.uiState.isExpanded else { return }

            let popAnim = self.reduceMotion ? DrawerTheme.Motion.reduceMotionEase : DrawerTheme.Motion.reminderPopSpring
            withAnimation(popAnim) {
                self.uiState.isReminderPopped = true
                self.uiState.collapsedHorizontalOffset = 0
            }

            try? await Task.sleep(for: .milliseconds(2400))
            guard !Task.isCancelled, !self.uiState.isExpanded else { return }

            let latestOffset: CGFloat = if !self.reduceMotion, let m = self.currentMetrics {
                m.compactFrame(widths: self.currentCollapsedSideWidths()).midX - popCanvas.midX
            } else {
                0
            }

            let settleAnim = self.reduceMotion ? DrawerTheme.Motion.reduceMotionEase : DrawerTheme.Motion.reminderSettleSpring
            withAnimation(settleAnim) {
                self.uiState.isReminderPopped = false
                self.uiState.collapsedHorizontalOffset = latestOffset
            }

            try? await Task.sleep(for: .milliseconds(self.reduceMotion ? 150 : 420))
            guard !Task.isCancelled, !self.uiState.isExpanded else { return }
            self.settleCollapsedFrame()
        }
    }

    // MARK: - Panel Setup

    private func setupPanel() {
        let initialScreen = TopBezelGeometry.targetScreen() ?? NSScreen.main ?? NSScreen.screens.first
        let widths = currentCollapsedSideWidths()
        let initialFrame = initialScreen?.bezelMetrics.compactFrame(widths: widths)
            ?? NSRect(x: 500, y: 800, width: 232, height: 32)

        let panel = BezelDrawerPanel(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
        panel.isMovable = false
        panel.hidesOnDeactivate = false
        panel.delegate = self

        configurePanelHandlers(panel)

        let rootView = InboxDrawerView(
            store: store,
            uiState: uiState,
            drawerWidth: drawerWidth,
            earWidth: earWidth,
            onRequestExpand: { [weak self] in
                self?.expand(source: .click)
            },
            onRequestCollapse: { [weak self] in
                self?.collapse()
            },
            onOpenSettings: onOpenSettings
        )

        let hostingView = DrawerHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = hostingView

        self.panel = panel
    }

    private func configurePanelHandlers(_ panel: BezelDrawerPanel) {
        panel.onEscapeKey = { [weak self] in
            guard let self, self.uiState.isExpanded else { return false }
            if self.uiState.isReminderMentionOpen {
                self.uiState.reminderMentionDismissTrigger += 1
                return true
            }
            if self.uiState.hasPendingDeleteConfirmation {
                self.uiState.cancelDeleteConfirmationTrigger += 1
                return true
            }
            if self.uiState.isEditingInline {
                self.uiState.cancelInlineEditTrigger += 1
                return true
            }
            if self.uiState.selectedArchiveDateKey != nil {
                self.uiState.selectedArchiveDateKey = nil
                return true
            }
            if self.uiState.showArchiveView {
                self.uiState.showArchiveView = false
                return true
            }
            self.collapse()
            return true
        }

        panel.onTabKey = { [weak self] in
            guard let self, self.uiState.isExpanded, !self.uiState.showArchiveView else { return false }
            if self.uiState.isReminderMentionOpen {
                self.uiState.reminderMentionConfirmTrigger += 1
                return true
            }
            guard !self.uiState.isEditingInline else { return false }
            self.uiState.toggleCaptureModeTrigger += 1
            return true
        }

        panel.onArrowKey = { [weak self] direction in
            guard let self, self.uiState.isExpanded, self.uiState.isReminderMentionOpen else { return false }
            self.uiState.reminderMentionMoveTrigger = (direction, self.uiState.reminderMentionMoveTrigger.token + 1)
            return true
        }

        panel.shouldPreserveFocusOnClick = { [weak self] in
            self?.uiState.isReminderMentionOpen == true
        }

        panel.onReturnKey = { [weak self] in
            guard let self,
                  self.uiState.isExpanded,
                  self.uiState.isReminderMentionOpen,
                  self.uiState.shouldInterceptReturnForMention else {
                return false
            }
            self.uiState.reminderMentionConfirmTrigger += 1
            return true
        }

        panel.onCommandShortcut = { [weak self] event in
            guard let self, self.uiState.isExpanded else { return false }
            let cleanMods = event.modifierFlags.intersection([.command, .option, .control, .shift])
            guard cleanMods == [.command] else { return false }
            if event.keyCode == 123 || event.keyCode == 124 {
                guard !self.uiState.showArchiveView,
                      !self.uiState.isEditingInline,
                      !self.uiState.hasActiveDraftText else {
                    return false
                }
                let delta = event.keyCode == 123 ? -1 : 1
                self.uiState.cycleInboxFilterTrigger = (delta, self.uiState.cycleInboxFilterTrigger.token + 1)
                return true
            }
            let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
            switch chars {
            case "q":
                NSApp.terminate(nil)
                return true
            case "w":
                self.collapse()
                return true
            case ",":
                self.onOpenSettings()
                return true
            case "z":
                if let editor = self.panel.firstResponder as? NSTextView, editor.undoManager?.canUndo == true {
                    return false
                }
                return self.store.undoLastAction()
            case "b":
                self.uiState.showArchiveView.toggle()
                if !self.uiState.showArchiveView {
                    self.uiState.selectedArchiveDateKey = nil
                }
                return true
            case "p":
                self.uiState.isPinned.toggle()
                return true
            case "h":
                guard !self.uiState.showArchiveView else { return false }
                self.uiState.toggleShowCompletedTrigger += 1
                return true
            case "t":
                guard !self.uiState.showArchiveView, !self.uiState.isEditingInline else { return false }
                self.uiState.toggleCaptureModeTrigger += 1
                return true
            case "1":
                guard !self.uiState.showArchiveView, !self.uiState.isEditingInline else { return false }
                self.uiState.focusBig3IndexTrigger = (0, self.uiState.focusBig3IndexTrigger.token + 1)
                return true
            case "2":
                guard !self.uiState.showArchiveView, !self.uiState.isEditingInline else { return false }
                self.uiState.focusBig3IndexTrigger = (1, self.uiState.focusBig3IndexTrigger.token + 1)
                return true
            case "3":
                guard !self.uiState.showArchiveView, !self.uiState.isEditingInline else { return false }
                self.uiState.focusBig3IndexTrigger = (2, self.uiState.focusBig3IndexTrigger.token + 1)
                return true
            default:
                return false
            }
        }
    }
}
