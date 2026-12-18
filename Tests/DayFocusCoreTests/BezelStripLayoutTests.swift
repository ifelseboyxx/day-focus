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

    @Test("notched idle strip keeps right wing flush against physical notch")
    func notchedIdleKeepsRightEdgeFlush() {
        let notchRight = Self.notchedMetrics.screenFrame.midX + Self.notchedMetrics.cameraHousingSize.width / 2
        let notchLeft = Self.notchedMetrics.screenFrame.midX - Self.notchedMetrics.cameraHousingSize.width / 2
        let frame = Self.notchedMetrics.compactFrame()
        let ears = Self.notchedMetrics.collapsedEarWidths()

        #expect(ears.trailing == BezelStripMetrics.notchTrailingEarWidth)
        #expect(ears.leading == BezelStripMetrics.minNotchLeadingEar)
        #expect(frame.maxX - BezelStripMetrics.notchTrailingEarWidth == notchRight)
        #expect(frame.x == notchLeft - BezelStripMetrics.minNotchLeadingEar)
        #expect(frame.width == 236)
    }

    @Test("notched focus and reminder labels expand leftward without widening right wing")
    func notchedFocusExpandsLeftwardOnly() {
        let notchRight = Self.notchedMetrics.screenFrame.midX + Self.notchedMetrics.cameraHousingSize.width / 2

        let focusedFrame = Self.notchedMetrics.compactFrame(focusLabelWidth: 92)
        let focusedEars = Self.notchedMetrics.collapsedEarWidths(focusLabelWidth: 92)
        #expect(focusedEars.trailing == BezelStripMetrics.notchTrailingEarWidth)
        #expect(focusedEars.leading == 144)
        #expect(focusedFrame.maxX - BezelStripMetrics.notchTrailingEarWidth == notchRight)

        let reminderFrame = Self.notchedMetrics.compactFrame(reminderLabelWidth: 80, reminderTimeWidth: 34)
        let reminderEars = Self.notchedMetrics.collapsedEarWidths(reminderLabelWidth: 80, reminderTimeWidth: 34)
        #expect(reminderEars.trailing == BezelStripMetrics.notchTrailingEarWidth)
        #expect(reminderFrame.maxX - BezelStripMetrics.notchTrailingEarWidth == notchRight)
    }

    @Test("notched pop canvas anchors right edge so alerts never slide over status bar")
    func reminderPopCanvasAnchorsRightEdgeOnNotchDisplay() {
        let compact = Self.notchedMetrics.compactFrame()
        let popped = Self.notchedMetrics.reminderPopCanvasFrame(compactFrame: compact, extraWidth: 28, extraHeight: 14)

        #expect(popped.maxX == compact.maxX)
        #expect(popped.x == compact.x - 28)
        #expect(popped.height == compact.height + 14)
    }

    @Test("hover trigger rect matches compact right boundary so adjacent tray icons stay safe")
    func hoverTriggerDoesNotExtendIntoRightTrayIcons() {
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
}
