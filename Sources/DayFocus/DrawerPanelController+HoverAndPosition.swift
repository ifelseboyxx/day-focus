import AppKit
import DayFocusCore

@MainActor
extension DrawerPanelController {
    func refreshVisibilityAndPosition() {
        if uiState.isExpanded && uiState.isMenuBarCard {
            // The card belongs to the icon it was opened from, so it stays put until that display changes or goes away.
            // The strip replacing it then needs a display that is still there.
            if !NSScreen.screens.contains(where: { $0.frame == currentMetrics?.screenFrame }) {
                applyPreferredScreenMetrics()
                collapse()
            }
            rebuildCachedScreenHoverZones()
            syncMouseMoveMonitorState()
            return
        }
        applyPreferredScreenMetrics()
        if uiState.isExpanded {
            guard let metrics = currentMetrics else { return }
            let expandedFrame = metrics.expandedFrame(
                drawerWidth: drawerWidth,
                canvasHeight: expandedCanvasHeight,
                earWidth: earWidth
            )
            if uiState.collapsedHorizontalOffset != 0 {
                uiState.collapsedHorizontalOffset = 0
            }
            panel.pinnedTargetFrame = expandedFrame
            panel.setFrame(expandedFrame, display: true, animate: false)
            panel.orderFrontRegardless()
        } else if uiState.isReminderPopped {
            guard let metrics = currentMetrics else { return }
            let compactFrame = metrics.compactFrame(widths: currentCollapsedSideWidths())
            let popCanvas = metrics.reminderPopCanvasFrame(
                compactFrame: compactFrame,
                extraWidth: DrawerTheme.Metrics.reminderPopExtraWidth,
                extraHeight: DrawerTheme.Metrics.reminderPopExtraHeight
            )
            if uiState.collapsedHorizontalOffset != 0 {
                uiState.collapsedHorizontalOffset = 0
            }
            panel.pinnedTargetFrame = popCanvas
            panel.setFrame(popCanvas, display: true, animate: false)
            panel.orderFrontRegardless()
        } else {
            settleCollapsedFrame()
        }
        rebuildCachedScreenHoverZones()
        syncMouseMoveMonitorState()
    }

    func collapsedFocusMaxChars(for metrics: DisplayBezelMetrics?) -> Int {
        let configured = store.settings.focusPreviewMaxChars
        return (metrics?.hasCameraHousing ?? false) ? configured : max(configured, 18)
    }

    func currentCollapsedSideWidths(for metrics: DisplayBezelMetrics? = nil) -> CollapsedSideWidths {
        let activeMetrics = metrics ?? currentMetrics
        let maxChars = collapsedFocusMaxChars(for: activeMetrics)
        if let active = store.primaryActiveReminder {
            let leadingText = store.collapsedReminderLabel(maxChars: maxChars) ?? active.text
            let leadingFont = NSFont.systemFont(ofSize: DrawerTheme.Typography.stripSize, weight: .semibold)
            let leadingW = (leadingText as NSString).size(withAttributes: [.font: leadingFont]).width

            let trailingText = active.reminderTime.formatted
            let trailingFont = NSFont.monospacedDigitSystemFont(ofSize: DrawerTheme.Typography.stripSize, weight: .semibold)
            let trailingW = (trailingText as NSString).size(withAttributes: [.font: trailingFont]).width
            return CollapsedSideWidths(reminderLabelWidth: leadingW, reminderTimeWidth: trailingW)
        }

        if let focus = store.collapsedFocusLabel(maxChars: maxChars) {
            let font = NSFont.systemFont(ofSize: DrawerTheme.Typography.stripSize, weight: .medium)
            let width = (focus as NSString).size(withAttributes: [.font: font]).width
            return CollapsedSideWidths(focusLabelWidth: width)
        }

        if activeMetrics?.hasCameraHousing == false {
            let font = NSFont.systemFont(ofSize: DrawerTheme.Typography.stripSize, weight: .medium)
            let todayW = (store.l10n.todayBadge as NSString).size(withAttributes: [.font: font]).width
            return CollapsedSideWidths(focusLabelWidth: todayW)
        }
        return CollapsedSideWidths()
    }

    private func applyCollapsedMetrics(_ metrics: DisplayBezelMetrics, widths: CollapsedSideWidths) {
        let ears = metrics.collapsedEars(widths: widths)
        let leading = CGFloat(ears.leading)
        let trailing = CGFloat(ears.trailing)
        let width = metrics.compactWidth(widths: widths)
        let cameraHeight = metrics.baseCompactHeight
        let bayHeight = metrics.underNotchBayHeight(widths: widths)
        let height = metrics.compactHeight(widths: widths)
        let cameraWidth = metrics.hasCameraHousing ? metrics.cameraHousingSize.width : 0

        if uiState.compactLeadingEar != leading { uiState.compactLeadingEar = leading }
        if uiState.compactTrailingEar != trailing { uiState.compactTrailingEar = trailing }
        if uiState.compactWidth != width { uiState.compactWidth = width }
        if uiState.cameraHousingHeight != cameraHeight { uiState.cameraHousingHeight = cameraHeight }
        if uiState.underNotchBayHeight != bayHeight { uiState.underNotchBayHeight = bayHeight }
        if uiState.compactHeight != height { uiState.compactHeight = height }
        if uiState.hasCameraHousing != metrics.hasCameraHousing { uiState.hasCameraHousing = metrics.hasCameraHousing }
        if uiState.cameraHousingWidth != cameraWidth { uiState.cameraHousingWidth = cameraWidth }
    }

    private func applyPreferredScreenMetrics() {
        if let screen = TopBezelGeometry.targetScreen() ?? NSScreen.main ?? NSScreen.screens.first {
            applyScreenMetrics(screen)
        }
    }

    func applyScreenMetrics(_ screen: NSScreen) {
        currentScreen = screen
        let metrics = screen.bezelMetrics
        currentMetrics = metrics
        applyCollapsedMetrics(metrics, widths: currentCollapsedSideWidths(for: metrics))
    }

    func settleCollapsedFrame(forScreen screen: NSScreen? = nil) {
        if let screen {
            currentScreen = screen
            currentMetrics = screen.bezelMetrics
        }
        let replacesCard = uiState.isMenuBarCard
        setPosture(.bezel)
        if store.settings.triggerMode == .menuBarAndShortcut && store.primaryActiveReminder == nil {
            panel.orderOut(nil)
            syncMouseMoveMonitorState()
            return
        }

        guard let metrics = currentMetrics else { return }
        let widths = currentCollapsedSideWidths(for: metrics)
        applyCollapsedMetrics(metrics, widths: widths)
        if uiState.collapsedHorizontalOffset != 0 {
            uiState.collapsedHorizontalOffset = 0
        }
        let frame = metrics.compactFrame(widths: widths)
        panel.pinnedTargetFrame = frame
        panel.setFrame(frame, display: true, animate: false)
        panel.allowsKeyActivation = false
        panel.ignoresMouseEvents = false
        panel.acceptsMouseMovedEvents = false
        if replacesCard {
            fadeStripBackIn()
        }
        panel.orderFrontRegardless()
        syncMouseMoveMonitorState()
    }

    func rebuildCachedScreenHoverZones() {
        cachedScreenHoverZones = NSScreen.screens.map { screen in
            let metrics = screen.bezelMetrics
            let widths = currentCollapsedSideWidths(for: metrics)
            return CachedScreenHoverZone(
                screen: screen,
                triggerRect: metrics.hoverTriggerRect(widths: widths)
            )
        }
    }

    private func runOnMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated { work() }
        } else {
            Task { @MainActor in work() }
        }
    }

    func syncMouseMoveMonitorState() {
        let needsHoverTracking = store.settings.triggerMode == .hoverAndShortcut
            || store.primaryActiveReminder != nil
            || (uiState.isExpanded && openSource == .hover)

        if needsHoverTracking && globalMouseMoveMonitor == nil {
            globalMouseMoveMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
                self?.runOnMain { self?.handlePointerMove(NSEvent.mouseLocation) }
            }
        } else if !needsHoverTracking, let monitor = globalMouseMoveMonitor {
            NSEvent.removeMonitor(monitor)
            globalMouseMoveMonitor = nil
            hoverDwellTask?.cancel()
            hoverDwellTask = nil
            if uiState.isHoveringTrigger {
                uiState.isHoveringTrigger = false
            }
        }
    }

    // MARK: - Pointer & Hover Monitoring

    func installMonitors() {
        syncMouseMoveMonitorState()

        localMouseMoveMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseUp]) { [weak self] event in
            if event.type == .leftMouseUp, let self, self.uiState.isDraggingItem {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                    guard let self, self.uiState.isDraggingItem else { return }
                    self.uiState.isDraggingItem = false
                    self.uiState.dragEndTrigger += 1
                }
            } else if self?.globalMouseMoveMonitor != nil {
                self?.handlePointerMove(NSEvent.mouseLocation)
            }
            return event
        }

        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .leftMouseUp]) { [weak self] event in
            self?.runOnMain {
                if event.type == .leftMouseUp {
                    if let self, self.uiState.isDraggingItem {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
                            guard let self, self.uiState.isDraggingItem else { return }
                            self.uiState.isDraggingItem = false
                            self.uiState.dragEndTrigger += 1
                        }
                    }
                } else {
                    self?.handleGlobalClick(NSEvent.mouseLocation)
                }
            }
        }

        screenParametersObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshVisibilityAndPosition()
            }
        }
    }

    func handleGlobalClick(_ location: NSPoint) {
        guard uiState.isExpanded, !uiState.isPinned, !uiState.isDraggingItem, !isOnMenuBarIcon(location) else { return }
        let activeDrawerRect = activeDrawerHitRect()
        if !activeDrawerRect.contains(location) {
            collapse()
        }
    }

    func handlePointerMove(_ pointer: NSPoint) {
        let mode = store.settings.triggerMode
        guard mode != .menuBarAndShortcut || store.primaryActiveReminder != nil else { return }

        if uiState.isExpanded {
            guard openSource == .hover,
                  !uiState.isPinned,
                  !uiState.hasActiveDraftText,
                  !uiState.isDraggingItem,
                  !uiState.isEditingInline else {
                hoverExitTask?.cancel()
                hoverExitTask = nil
                return
            }

            let expandedHit = activeDrawerHitRect().insetBy(dx: -20, dy: -20)
            if expandedHit.contains(pointer) {
                hoverExitTask?.cancel()
                hoverExitTask = nil
            } else if hoverExitTask == nil {
                hoverExitTask = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(240))
                    guard let self, !Task.isCancelled else { return }
                    self.hoverExitTask = nil
                    if self.uiState.isExpanded,
                       !self.uiState.isPinned,
                       !self.uiState.hasActiveDraftText,
                       !self.uiState.isDraggingItem,
                       !self.uiState.isEditingInline {
                        self.collapse()
                    }
                }
            }
            return
        }

        // Still fading out under the icon. Settling the strip now would cut the fade short.
        guard !uiState.isMenuBarCard else { return }

        let matchedZone = cachedScreenHoverZones.first { $0.triggerRect.contains(pointer) }
        if let matchedZone, currentScreen != matchedZone.screen {
            settleCollapsedFrame(forScreen: matchedZone.screen)
        } else if matchedZone == nil,
                  let hoveredScreen = cachedScreenHoverZones.first(where: { $0.screen.frame.contains(pointer) })?.screen,
                  currentScreen != hoveredScreen {
            settleCollapsedFrame(forScreen: hoveredScreen)
        }

        let inTriggerZone = matchedZone != nil
        if uiState.isHoveringTrigger != inTriggerZone {
            uiState.isHoveringTrigger = inTriggerZone
            if inTriggerZone {
                // Subtle tactile feedback only on entering the Dynamic Island; silent on exit.
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        }

        guard mode == .hoverAndShortcut else { return }

        if inTriggerZone {
            let dwellMs = max(0, min(400, store.settings.hoverDwellMilliseconds))
            if dwellMs == 0 {
                expand(source: .hover)
            } else if hoverDwellTask == nil {
                hoverDwellTask = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(dwellMs))
                    guard let self, !Task.isCancelled else { return }
                    self.hoverDwellTask = nil
                    let currentPointer = NSEvent.mouseLocation
                    guard self.cachedScreenHoverZones.contains(where: { $0.triggerRect.contains(currentPointer) }) else {
                        return
                    }
                    self.expand(source: .hover)
                }
            }
        } else {
            hoverDwellTask?.cancel()
            hoverDwellTask = nil
        }
    }

    func activeDrawerHitRect() -> NSRect {
        if uiState.isMenuBarCard {
            return panel.frame.insetBy(dx: DrawerTheme.Metrics.menuBarCardShadowMargin, dy: 0)
        }
        guard let metrics = currentMetrics else { return panel.frame }
        let width = drawerWidth + earWidth * 2
        let height = DrawerTheme.Metrics.expandedHitHeight
        return NSRect(
            x: metrics.screenFrame.midX - width / 2,
            y: metrics.screenFrame.maxY - height,
            width: width,
            height: height
        )
    }

    // MARK: - NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        if uiState.isExpanded && !uiState.isPinned && !uiState.isDraggingItem {
            resignCollapseTask?.cancel()
            resignCollapseTask = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(80))
                guard let self, !Task.isCancelled,
                      self.uiState.isExpanded, !self.uiState.isPinned, !self.uiState.isDraggingItem else { return }
                let isPressingIcon = NSEvent.pressedMouseButtons != 0 && self.isOnMenuBarIcon(NSEvent.mouseLocation)
                if !self.panel.isKeyWindow && !isPressingIcon {
                    self.collapse()
                }
            }
        }
    }
}
