import Foundation
import Testing
@testable import DayFocusCore

@Suite("BezelStripMetrics")
struct BezelStripMetricsTests {
    private static let notchedMetrics = BezelStripMetrics(
        screenFrame: BezelRect(x: 0, y: 0, width: 1512, height: 982),
        visibleFrame: BezelRect(x: 0, y: 0, width: 1512, height: 944),
        cameraHousingSize: BezelSize(width: 184, height: 37),
        hasCameraHousing: true,
        auxiliaryLeftWidth: 664,
        auxiliaryRightWidth: 664
    )

    private static let externalMetrics = BezelStripMetrics(
        screenFrame: BezelRect(x: 0, y: 0, width: 1920, height: 1080),
        visibleFrame: BezelRect(x: 0, y: 0, width: 1920, height: 1055),
        cameraHousingSize: BezelSize(width: 0, height: 0),
        hasCameraHousing: false
    )

    @Test("notched idle strip sits strictly inside physical notch with zero horizontal wings")
    func notchedIdleKeepsZeroHorizontalWings() {
        let notchLeft = Self.notchedMetrics.screenFrame.midX - Self.notchedMetrics.cameraHousingSize.width / 2
        let notchRight = Self.notchedMetrics.screenFrame.midX + Self.notchedMetrics.cameraHousingSize.width / 2
        let frame = Self.notchedMetrics.compactFrame()
        let ears = Self.notchedMetrics.collapsedEarWidths()

        #expect(ears.leading == 0)
        #expect(ears.trailing == 0)
        #expect(frame.x == notchLeft)
        #expect(frame.maxX == notchRight)
        #expect(frame.width == Self.notchedMetrics.cameraHousingSize.width)
        #expect(frame.height == Self.notchedMetrics.compactHeight)
    }

    @Test("notched focus and reminder labels expand downward under the notch without horizontal protrusion")
    func notchedFocusExpandsDownwardOnly() {
        let notchLeft = Self.notchedMetrics.screenFrame.midX - Self.notchedMetrics.cameraHousingSize.width / 2
        let notchRight = Self.notchedMetrics.screenFrame.midX + Self.notchedMetrics.cameraHousingSize.width / 2

        let focusedFrame = Self.notchedMetrics.compactFrame(focusLabelWidth: 92)
        let focusedEars = Self.notchedMetrics.collapsedEarWidths(focusLabelWidth: 92)
        #expect(focusedEars.leading == 0)
        #expect(focusedEars.trailing == 0)
        #expect(focusedFrame.x == notchLeft)
        #expect(focusedFrame.maxX == notchRight)
        #expect(focusedFrame.height == Self.notchedMetrics.compactHeight + BezelStripMetrics.notchUnderBayHeight)

        let reminderFrame = Self.notchedMetrics.compactFrame(reminderLabelWidth: 80, reminderTimeWidth: 34)
        let reminderEars = Self.notchedMetrics.collapsedEarWidths(reminderLabelWidth: 80, reminderTimeWidth: 34)
        #expect(reminderEars.leading == 0)
        #expect(reminderEars.trailing == 0)
        #expect(reminderFrame.x == notchLeft)
        #expect(reminderFrame.maxX == notchRight)
        #expect(reminderFrame.height == Self.notchedMetrics.compactHeight + BezelStripMetrics.notchUnderBayHeight)
    }

    @Test("notched metrics anchor to explicit notchMinX even when auxiliary areas are asymmetric")
    func notchedAnchorsToExplicitNotchMinX() {
        let asymmetric = BezelStripMetrics(
            screenFrame: BezelRect(x: 0, y: 0, width: 1512, height: 982),
            visibleFrame: BezelRect(x: 0, y: 0, width: 1512, height: 944),
            cameraHousingSize: BezelSize(width: 186, height: 37),
            hasCameraHousing: true,
            auxiliaryLeftWidth: 660,
            auxiliaryRightWidth: 666,
            notchMinX: 660
        )
        let frame = asymmetric.compactFrame(focusLabelWidth: 84)
        #expect(frame.x == 660)
        #expect(frame.maxX == 846)
        #expect(frame.height == asymmetric.compactHeight + BezelStripMetrics.notchUnderBayHeight)
    }

    @Test("notched pop canvas expands downward only so alerts never cover app menus or status items")
    func reminderPopCanvasExpandsDownwardOnlyOnNotchDisplay() {
        let compact = Self.notchedMetrics.compactFrame(reminderLabelWidth: 80, reminderTimeWidth: 34)
        let popped = Self.notchedMetrics.reminderPopCanvasFrame(compactFrame: compact, extraWidth: 28, extraHeight: 12)

        #expect(popped.x == compact.x)
        #expect(popped.maxX == compact.maxX)
        #expect(popped.width == compact.width)
        #expect(popped.height == compact.height + 12)
    }

    @Test("hover trigger rect strictly matches physical notch horizontal bounds")
    func hoverTriggerStaysInsidePhysicalNotchBounds() {
        let compact = Self.notchedMetrics.compactFrame()
        let trigger = Self.notchedMetrics.hoverTriggerRect()

        #expect(trigger.maxX == compact.maxX)
        #expect(trigger.x == compact.x)
        #expect(trigger.height == Self.notchedMetrics.compactHeight + 4)
    }

    @Test("external display without camera housing stays compact and centered")
    func externalDisplayStaysCenteredAndCompact() {
        let compact = Self.externalMetrics.compactFrame()
        let popped = Self.externalMetrics.reminderPopCanvasFrame(compactFrame: compact, extraWidth: 28, extraHeight: 14)

        #expect(compact.midX == Self.externalMetrics.screenFrame.midX)
        #expect(compact.width == 136)
        #expect(popped.midX == Self.externalMetrics.screenFrame.midX)
        #expect(popped.width == compact.width + 28)
    }

    private func menuBarCard(iconX: Double, screenHeight: Double = 900) -> MenuBarCardPlacement {
        let menuBar: Double = 30
        let metrics = BezelStripMetrics(
            screenFrame: BezelRect(x: 100, y: 50, width: 1440, height: screenHeight),
            visibleFrame: BezelRect(x: 100, y: 50, width: 1440, height: screenHeight - menuBar),
            cameraHousingSize: BezelSize(width: 0, height: 0),
            hasCameraHousing: false
        )
        return metrics.menuBarCard(
            under: BezelRect(x: iconX, y: 50 + screenHeight - menuBar, width: 24, height: menuBar),
            width: 440,
            maxHeight: 720,
            gap: 6,
            screenInset: 8
        )
    }

    @Test("Card opens centered right below the menu bar icon")
    func menuBarCardCentersUnderIcon() {
        let placement = menuBarCard(iconX: 900)
        #expect(placement.card.midX == 912)
        #expect(placement.card.maxY == 914)
        #expect(placement.iconX == 0.5)
    }

    @Test("Card stays on the display when the icon is near an edge and still points at the icon")
    func menuBarCardStaysOnDisplay() {
        let right = menuBarCard(iconX: 1500)
        #expect(right.card.maxX == 1532)
        #expect(right.card.x + right.iconX * right.card.width == 1512)

        let left = menuBarCard(iconX: 110)
        #expect(left.card.x == 108)
        #expect(left.card.x + left.iconX * left.card.width == 122)
    }

    @Test("Card is no taller than the space below the menu bar")
    func menuBarCardFitsShortDisplay() {
        #expect(menuBarCard(iconX: 900).card.height == 720)
        let short = menuBarCard(iconX: 900, screenHeight: 600)
        #expect(short.card.y == 58)
        #expect(short.card.maxY == 614)
    }
}
