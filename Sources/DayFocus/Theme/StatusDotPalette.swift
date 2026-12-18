import AppKit

/// AppKit color palette for the menu bar status dots, synchronized with DrawerTheme.Colors.
enum StatusDotPalette {
    static let doneGlow = NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 0.34)
    static let doneFill = NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 1.0)

    static let focusedGlow = NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.42, alpha: 0.38)
    static let focusedFill = NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.42, alpha: 1.0)

    static func pendingRing(isDarkBar: Bool) -> NSColor {
        isDarkBar
            ? NSColor.white.withAlphaComponent(0.62)
            : NSColor.black.withAlphaComponent(0.58)
    }

    static func emptyFill(isDarkBar: Bool) -> NSColor {
        isDarkBar
            ? NSColor.white.withAlphaComponent(0.32)
            : NSColor.black.withAlphaComponent(0.28)
    }
}
