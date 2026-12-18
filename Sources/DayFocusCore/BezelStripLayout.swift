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
    public static let notchTrailingEarWidth: Double = 0
    public static let dotsWidth: Double = 26
    public static let minNotchLeadingEar: Double = 0
    public static let maxNotchLeadingEar: Double = 0
    public static let notchUnderBayHeight: Double = 24
    public static let defaultExpandedDrawerWidth: Double = 440
    public static let defaultExpandedEarWidth: Double = 14
    public static let defaultExpandedCanvasHeight: Double = 720

    public let screenFrame: BezelRect
    public let visibleFrame: BezelRect
    public let cameraHousingSize: BezelSize
    public let hasCameraHousing: Bool
    public let auxiliaryLeftWidth: Double
    public let auxiliaryRightWidth: Double
    public let notchMinX: Double

    public init(
        screenFrame: BezelRect,
        visibleFrame: BezelRect,
        cameraHousingSize: BezelSize,
        hasCameraHousing: Bool,
        auxiliaryLeftWidth: Double? = nil,
        auxiliaryRightWidth: Double? = nil,
        notchMinX: Double? = nil
    ) {
        self.screenFrame = screenFrame
        self.visibleFrame = visibleFrame
        self.cameraHousingSize = cameraHousingSize
        self.hasCameraHousing = hasCameraHousing
        let fallbackSide = hasCameraHousing
            ? max(0, (screenFrame.width - cameraHousingSize.width) / 2)
            : screenFrame.width / 2
        let resolvedLeft = auxiliaryLeftWidth ?? fallbackSide
        self.auxiliaryLeftWidth = resolvedLeft
        self.auxiliaryRightWidth = auxiliaryRightWidth ?? fallbackSide
        self.notchMinX = notchMinX ?? (hasCameraHousing
            ? (screenFrame.x + resolvedLeft)
            : (screenFrame.midX - cameraHousingSize.width / 2))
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

    public func underNotchBayHeight(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> Double {
        guard hasCameraHousing else { return 0 }
        let hasActiveContent = focusLabelWidth > 0 || reminderLabelWidth > 0 || reminderTimeWidth > 0
        return hasActiveContent ? Self.notchUnderBayHeight : 0
    }

    public func compactHeight(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> Double {
        compactHeight + underNotchBayHeight(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
    }

    /// On notched Macs, keep both side wings at 0 so the strip never overlaps left app menus
    /// or right status bar items; active focus and due reminders extend downward under the notch.
    public func collapsedEarWidths(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> BezelCollapsedEars {
        if hasCameraHousing {
            return BezelCollapsedEars(leading: 0, trailing: 0)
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
        if hasCameraHousing {
            return cameraHousingSize.width
        }
        let ears = collapsedEarWidths(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
        return ears.leading + ears.trailing
    }

    public func compactFrame(
        focusLabelWidth: Double = 0,
        reminderLabelWidth: Double = 0,
        reminderTimeWidth: Double = 0
    ) -> BezelRect {
        let width = compactWidth(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
        let height = compactHeight(
            focusLabelWidth: focusLabelWidth,
            reminderLabelWidth: reminderLabelWidth,
            reminderTimeWidth: reminderTimeWidth
        )
        let originX: Double = if hasCameraHousing {
            notchMinX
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
        let appliedExtraWidth = hasCameraHousing ? 0 : extraWidth
        let width = min(compactFrame.width + appliedExtraWidth, maxAvailableWidth)
        let height = compactFrame.height + extraHeight
        let originX: Double = if hasCameraHousing {
            compactFrame.x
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
        let triggerHeight = max(compact.height + 4, 30)
        let originY = screenFrame.maxY - triggerHeight
        if hasCameraHousing {
            // Strictly match the physical camera notch width so adjacent menu bar items never trigger it.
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
