import AppKit

/// Renders DayFocus's compact monochrome menu bar template icon echoing the two-layer
/// folded checkmark in Icon/AppIcon.icon, with a subtle top-right micro-dot when a reminder is due.
enum MenuBarIcon {
    static func templateImage(hasDueReminder: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            // Geometry mirrors check-spark.svg (short arm) + check-sweep.svg (long arm)
            // mapped cleanly into an 18x18 macOS menu bar glyph box (origin bottom-left).
            let shortArm = NSBezierPath()
            shortArm.move(to: NSPoint(x: 3.6, y: 8.6))
            shortArm.line(to: NSPoint(x: 7.4, y: 4.8))
            shortArm.lineWidth = 2.05
            shortArm.lineCapStyle = .round
            shortArm.lineJoinStyle = .round
            NSColor.black.withAlphaComponent(0.64).setStroke()
            shortArm.stroke()

            let longArm = NSBezierPath()
            longArm.move(to: NSPoint(x: 7.4, y: 4.8))
            longArm.line(to: NSPoint(x: 14.3, y: 11.7))
            longArm.lineWidth = 2.15
            longArm.lineCapStyle = .round
            longArm.lineJoinStyle = .round
            NSColor.black.setStroke()
            longArm.stroke()

            if hasDueReminder {
                let dotSize: CGFloat = 3.6
                let dotRect = NSRect(x: 13.4, y: 12.6, width: dotSize, height: dotSize)
                NSColor.black.setFill()
                NSBezierPath(ovalIn: dotRect).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
