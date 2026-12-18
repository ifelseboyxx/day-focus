import AppKit

/// AppKit color palette for the menu bar status dots, synchronized with DrawerTheme.Colors.
enum StatusDotPalette {
    static func doneGlow(isDarkBar: Bool) -> NSColor {
        isDarkBar
            ? NSColor(calibratedRed: 0.533, green: 0.486, blue: 0.690, alpha: 0.20)
            : NSColor(calibratedRed: 0.431, green: 0.384, blue: 0.569, alpha: 0.14)
    }

    static func doneFill(isDarkBar: Bool) -> NSColor {
        isDarkBar
            ? NSColor(calibratedRed: 0.533, green: 0.486, blue: 0.690, alpha: 1.0)
            : NSColor(calibratedRed: 0.431, green: 0.384, blue: 0.569, alpha: 1.0)
    }

    static func focusedGlow(isDarkBar: Bool) -> NSColor {
        isDarkBar
            ? NSColor(calibratedRed: 0.65, green: 0.47, blue: 0.98, alpha: 0.42)
            : NSColor(calibratedRed: 0.49, green: 0.23, blue: 0.93, alpha: 0.28)
    }

    static func focusedFill(isDarkBar: Bool) -> NSColor {
        isDarkBar
            ? NSColor(calibratedRed: 0.72, green: 0.58, blue: 0.98, alpha: 1.0)
            : NSColor(calibratedRed: 0.49, green: 0.23, blue: 0.93, alpha: 1.0)
    }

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
