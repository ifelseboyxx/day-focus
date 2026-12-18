import Foundation

public struct BezelSize: Sendable, Equatable {
    public let width: Double
    public let height: Double

    public init(width: Double, height: Double) {
        self.width = width
        self.height = height
    }
}

public struct BezelRect: Sendable, Equatable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var midX: Double { x + width / 2 }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
}

public struct BezelCollapsedEars: Sendable, Equatable {
    public let leading: Double
    public let trailing: Double

    public init(leading: Double, trailing: Double) {
        self.leading = leading
        self.trailing = trailing
    }
}

/// Pure geometry calculator for collapsed, popped, and expanded top-bezel frames.
public struct BezelStripMetrics: Sendable, Equatable {
    public static let collapsedEarInset: Double = 8
    public static let notchTrailingEarWidth: Double = 8
    public static let dotsWidth: Double = 26
    public static let minNotchLeadingEar: Double = 44
    public static let maxNotchLeadingEar: Double = 168
    public static let defaultExpandedDrawerWidth: Double = 440
    public static let defaultExpandedEarWidth: Double = 14
    public static let defaultExpandedCanvasHeight: Double = 580

    public let screenFrame: BezelRect
    public let visibleFrame: BezelRect
    public let cameraHousingSize: BezelSize
    public let hasCameraHousing: Bool
    public let auxiliaryLeftWidth: Double
    public let auxiliaryRightWidth: Double

    public init(
        screenFrame: BezelRect,
        visibleFrame: BezelRect,
        cameraHousingSize: BezelSize,
        hasCameraHousing: Bool,
        auxiliaryLeftWidth: Double? = nil,
        auxiliaryRightWidth: Double? = nil
    ) {
        self.screenFrame = screenFrame
        self.visibleFrame = visibleFrame
        self.cameraHousingSize = cameraHousingSize
        self.hasCameraHousing = hasCameraHousing
        let fallbackSide = hasCameraHousing
            ? max(0, (screenFrame.width - cameraHousingSize.width) / 2)
            : screenFrame.width / 2
        self.auxiliaryLeftWidth = auxiliaryLeftWidth ?? fallbackSide
        self.auxiliaryRightWidth = auxiliaryRightWidth ?? fallbackSide
    }

    public var menuBarHeight: Double {
        let inferred = screenFrame.maxY - visibleFrame.maxY
        if inferred >= 22 && inferred <= 48 {
            return inferred
        }
        return hasCameraHousing ? 34 : 26
    }

    public var compactHeight: Double {
        if hasCameraHousing {
            return max(cameraHousingSize.height, menuBarHeight)
        }
        return menuBarHeight
    }

    /// Computes asymmetric collapsed side widths on notched Macs so the right wing stays flush
    /// with the physical camera housing and never blocks right-side status bar icons.
    public func collapsedEarWidths(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> BezelCollapsedEars {
        if hasCameraHousing {
            let maxSafeLeftEar = max(Self.minNotchLeadingEar, min(Self.maxNotchLeadingEar, auxiliaryLeftWidth - 88))
            let neededLeftEar: Double
            if reminderTimeWidth > 0 || reminderLabelWidth > 0 {
                let timePart = reminderTimeWidth > 0 ? ceil(reminderTimeWidth) + 5 : 0
                let labelPart = reminderLabelWidth > 0 ? ceil(reminderLabelWidth) : 0
                // Collapsed ear inset (8) + left inner pad (4) + red dot (5) + dot gap (5) + notch gap (4)
                neededLeftEar = max(Self.minNotchLeadingEar, 26 + timePart + labelPart)
            } else if focusLabelWidth > 0 {
                // Collapsed ear inset (8) + left inner pad (6) + dots (26) + gap (6) + focus text + notch gap (6)
                neededLeftEar = max(Self.minNotchLeadingEar, ceil(focusLabelWidth) + 52)
            } else {
                neededLeftEar = Self.minNotchLeadingEar
            }
            return BezelCollapsedEars(
                leading: min(neededLeftEar, maxSafeLeftEar),
                trailing: Self.notchTrailingEarWidth
            )
        }

        let contentSide = ceil(max(focusLabelWidth, max(reminderLabelWidth, 0)))
        let rightContent = reminderTimeWidth > 0 ? max(40, ceil(reminderTimeWidth) + 18) : 34
        let total = min(max(136, contentSide + rightContent + 34), 256)
        let half = (total / 2).rounded()
        return BezelCollapsedEars(leading: half, trailing: total - half)
    }

    public func compactWidth(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> Double {
        let ears = collapsedEarWidths(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
        if hasCameraHousing {
            return ears.leading + cameraHousingSize.width + ears.trailing
        }
        return ears.leading + ears.trailing
    }

    public func compactFrame(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> BezelRect {
        let ears = collapsedEarWidths(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
        let width = hasCameraHousing
            ? (ears.leading + cameraHousingSize.width + ears.trailing)
            : (ears.leading + ears.trailing)
        let height = compactHeight
        let originX: Double = if hasCameraHousing {
            screenFrame.midX - cameraHousingSize.width / 2 - ears.leading
        } else {
            screenFrame.midX - width / 2
        }
        let originY = screenFrame.maxY - height
        return BezelRect(
            x: originX.rounded(),
            y: originY.rounded(),
            width: width.rounded(),
            height: height.rounded()
        )
    }

    public func reminderPopCanvasFrame(
        compactFrame: BezelRect,
        extraWidth: Double = 28,
        extraHeight: Double = 14
    ) -> BezelRect {
        let maxAvailableWidth = screenFrame.width - 40
        let width = min(compactFrame.width + extraWidth, maxAvailableWidth)
        let height = compactHeight + extraHeight
        let originX: Double = if hasCameraHousing {
            // Keep right edge flush against the hardware notch; grow leftward only
            max(screenFrame.x + 20, compactFrame.maxX - width)
        } else {
            screenFrame.midX - width / 2
        }
        let originY = screenFrame.maxY - height
        return BezelRect(
            x: originX.rounded(),
            y: originY.rounded(),
            width: width.rounded(),
            height: height.rounded()
        )
    }

    public func expandedFrame(
        drawerWidth: Double = defaultExpandedDrawerWidth,
        canvasHeight: Double = defaultExpandedCanvasHeight,
        earWidth: Double = defaultExpandedEarWidth
    ) -> BezelRect {
        let totalWidth = drawerWidth + earWidth * 2
        let clampedHeight = min(canvasHeight, screenFrame.height - 40)
        let originX = screenFrame.midX - totalWidth / 2
        let originY = screenFrame.maxY - clampedHeight
        return BezelRect(
            x: originX.rounded(),
            y: originY.rounded(),
            width: totalWidth.rounded(),
            height: clampedHeight.rounded()
        )
    }

    public func hoverTriggerRect(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> BezelRect {
        let compact = compactFrame(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
        let triggerHeight = max(compactHeight + 4, 30)
        let originY = screenFrame.maxY - triggerHeight
        if hasCameraHousing {
            // Trigger across left wing and hardware camera notch; keep right edge strict so status icons do not open it
            return BezelRect(
                x: compact.x,
                y: originY,
                width: compact.width,
                height: triggerHeight
            )
        }
        let triggerWidth = max(compact.width, 160)
        return BezelRect(
            x: screenFrame.midX - triggerWidth / 2,
            y: originY,
            width: triggerWidth,
            height: triggerHeight
        )
    }
}
