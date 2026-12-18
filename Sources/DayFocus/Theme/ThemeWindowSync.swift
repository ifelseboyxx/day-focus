import AppKit
import DayFocusCore

/// Keeps AppKit text cursors, selection highlights, and open About links synchronized with `AppTheme`.
@MainActor
final class ThemeWindowSync: NSObject {
    private var activeTheme: AppTheme = .violet

    override init() {
        super.init()
        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            NSText.didBeginEditingNotification,
            NSControl.textDidBeginEditingNotification,
            NSWindow.didBecomeKeyNotification
        ]
        for name in names {
            center.addObserver(self, selector: #selector(handleNotification(_:)), name: name, object: nil)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleNotification(_ notification: Notification) {
        if let textView = notification.object as? NSTextView {
            applySoon(to: textView)
        } else if let control = notification.object as? NSControl,
                  let textView = control.currentEditor() as? NSTextView {
            applySoon(to: textView)
        } else if let window = notification.object as? NSWindow {
            syncWindow(window)
        }
    }

    private func applySoon(to textView: NSTextView) {
        let isAbout = textView.window?.identifier == AboutPanel.windowIdentifier
        styleTextView(textView, isAboutWindow: isAbout)
        DispatchQueue.main.async { [weak self, weak textView] in
            guard let self, let textView else { return }
            self.styleTextView(textView, isAboutWindow: textView.window?.identifier == AboutPanel.windowIdentifier)
        }
    }

    static func accentNSColor(for theme: AppTheme) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let rgb = DrawerTheme.accentSRGB(for: theme, isDark: isDark)
            return NSColor(srgbRed: rgb.r, green: rgb.g, blue: rgb.b, alpha: 1.0)
        }
    }

    func apply(theme: AppTheme) {
        activeTheme = theme
        for window in NSApp.windows {
            syncWindow(window)
        }
    }

    func syncWindow(_ window: NSWindow) {
        let isAbout = window.identifier == AboutPanel.windowIdentifier
        if let fieldEditor = window.fieldEditor(false, for: nil) as? NSTextView {
            styleTextView(fieldEditor, isAboutWindow: isAbout)
        }
        if let contentView = window.contentView {
            walkAndStyle(in: contentView, isAboutWindow: isAbout)
        }
    }

    private func walkAndStyle(in view: NSView, isAboutWindow: Bool) {
        if let textView = view as? NSTextView {
            styleTextView(textView, isAboutWindow: isAboutWindow)
        }
        for child in view.subviews {
            walkAndStyle(in: child, isAboutWindow: isAboutWindow)
        }
    }

    private func styleTextView(_ textView: NSTextView, isAboutWindow: Bool) {
        let accent = Self.accentNSColor(for: activeTheme)
        textView.insertionPointColor = accent
        var selectedAttrs = textView.selectedTextAttributes
        selectedAttrs[.backgroundColor] = accent.withAlphaComponent(0.28)
        textView.selectedTextAttributes = selectedAttrs
        if isAboutWindow {
            textView.linkTextAttributes = [
                .foregroundColor: accent,
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .cursor: NSCursor.pointingHand
            ]
        }
        textView.needsDisplay = true
    }
}
