import AppKit
import CoreGraphics
import DayFocusCore

struct CollapsedSideWidths: Equatable {
    var focusLabelWidth: CGFloat = 0
    var reminderLabelWidth: CGFloat = 0
    var reminderTimeWidth: CGFloat = 0
}

struct DisplayBezelMetrics: Equatable {
    let stripMetrics: BezelStripMetrics

    var screenFrame: NSRect { stripMetrics.screenFrame.cgRect }
    var visibleFrame: NSRect { stripMetrics.visibleFrame.cgRect }
    var cameraHousingSize: NSSize {
        NSSize(width: stripMetrics.cameraHousingSize.width, height: stripMetrics.cameraHousingSize.height)
    }
    var hasCameraHousing: Bool { stripMetrics.hasCameraHousing }
    var menuBarHeight: CGFloat { CGFloat(stripMetrics.menuBarHeight) }
    var baseCompactHeight: CGFloat { CGFloat(stripMetrics.compactHeight) }

    func underNotchBayHeight(widths: CollapsedSideWidths = CollapsedSideWidths()) -> CGFloat {
        CGFloat(
            stripMetrics.underNotchBayHeight(
                focusLabelWidth: Double(widths.focusLabelWidth),
                reminderLabelWidth: Double(widths.reminderLabelWidth),
                reminderTimeWidth: Double(widths.reminderTimeWidth)
            )
        )
    }

    func compactHeight(widths: CollapsedSideWidths = CollapsedSideWidths()) -> CGFloat {
        CGFloat(
            stripMetrics.compactHeight(
                focusLabelWidth: Double(widths.focusLabelWidth),
                reminderLabelWidth: Double(widths.reminderLabelWidth),
                reminderTimeWidth: Double(widths.reminderTimeWidth)
            )
        )
    }

    func collapsedEars(widths: CollapsedSideWidths = CollapsedSideWidths()) -> BezelCollapsedEars {
        stripMetrics.collapsedEarWidths(
            focusLabelWidth: Double(widths.focusLabelWidth),
            reminderLabelWidth: Double(widths.reminderLabelWidth),
            reminderTimeWidth: Double(widths.reminderTimeWidth)
        )
    }

    func compactWidth(widths: CollapsedSideWidths = CollapsedSideWidths()) -> CGFloat {
        CGFloat(
            stripMetrics.compactWidth(
                focusLabelWidth: Double(widths.focusLabelWidth),
                reminderLabelWidth: Double(widths.reminderLabelWidth),
                reminderTimeWidth: Double(widths.reminderTimeWidth)
            )
        )
    }

    func compactFrame(widths: CollapsedSideWidths = CollapsedSideWidths()) -> NSRect {
        stripMetrics.compactFrame(
            focusLabelWidth: Double(widths.focusLabelWidth),
            reminderLabelWidth: Double(widths.reminderLabelWidth),
            reminderTimeWidth: Double(widths.reminderTimeWidth)
        ).cgRect
    }

    func reminderPopCanvasFrame(
        compactFrame: NSRect,
        extraWidth: CGFloat = 28,
        extraHeight: CGFloat = 14
    ) -> NSRect {
        stripMetrics.reminderPopCanvasFrame(
            compactFrame: compactFrame.bezelRect,
            extraWidth: Double(extraWidth),
            extraHeight: Double(extraHeight)
        ).cgRect
    }

    func expandedFrame(
        drawerWidth: CGFloat = DrawerTheme.Metrics.drawerWidth,
        canvasHeight: CGFloat = DrawerTheme.Metrics.expandedCanvasHeight,
        earWidth: CGFloat = DrawerTheme.Metrics.earWidth
    ) -> NSRect {
        stripMetrics.expandedFrame(
            drawerWidth: Double(drawerWidth),
            canvasHeight: Double(canvasHeight),
            earWidth: Double(earWidth)
        ).cgRect
    }

    func hoverTriggerRect(widths: CollapsedSideWidths = CollapsedSideWidths()) -> NSRect {
        stripMetrics.hoverTriggerRect(
            focusLabelWidth: Double(widths.focusLabelWidth),
            reminderLabelWidth: Double(widths.reminderLabelWidth),
            reminderTimeWidth: Double(widths.reminderTimeWidth)
        ).cgRect
    }
}

private extension BezelRect {
    var cgRect: NSRect {
        NSRect(x: x, y: y, width: width, height: height)
    }
}

private extension NSRect {
    var bezelRect: BezelRect {
        BezelRect(x: origin.x, y: origin.y, width: size.width, height: size.height)
    }
}

extension NSScreen {
    var measuredCameraHousingSize: NSSize {
        guard safeAreaInsets.top > 0,
              let leftArea = auxiliaryTopLeftArea,
              let rightArea = auxiliaryTopRightArea else {
            return .zero
        }
        let width = rightArea.minX - leftArea.maxX
        guard width > 0, width < frame.width else { return .zero }
        return NSSize(width: width, height: safeAreaInsets.top)
    }

    var bezelMetrics: DisplayBezelMetrics {
        let measured = measuredCameraHousingSize
        let hasNotch = measured.width > 0 && measured.height > 0
        let strip = BezelStripMetrics(
            screenFrame: frame.bezelRect,
            visibleFrame: visibleFrame.bezelRect,
            cameraHousingSize: BezelSize(width: measured.width, height: measured.height),
            hasCameraHousing: hasNotch,
            auxiliaryLeftWidth: auxiliaryTopLeftArea.map { Double($0.width) },
            auxiliaryRightWidth: auxiliaryTopRightArea.map { Double($0.width) },
            notchMinX: hasNotch ? auxiliaryTopLeftArea.map { Double($0.maxX) } : nil
        )
        return DisplayBezelMetrics(stripMetrics: strip)
    }
}

@MainActor
enum TopBezelGeometry {
    static func targetScreen(forPointer pointer: NSPoint = NSEvent.mouseLocation) -> NSScreen? {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return nil }

        if let matched = screens.first(where: { $0.frame.contains(pointer) }) {
            return matched
        }
        if let edgeMatched = screens.first(where: {
            pointer.x >= $0.frame.minX && pointer.x <= $0.frame.maxX &&
            pointer.y >= $0.frame.minY && pointer.y <= $0.frame.maxY
        }) {
            return edgeMatched
        }
        return NSScreen.main ?? screens.first
    }
}
