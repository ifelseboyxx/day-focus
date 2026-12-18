import AppKit
import SwiftUI

extension View {
    /// Opens a Settings or utility window with no initial focus ring until the user interacts.
    func noInitialFocus() -> some View {
        background(WindowInitialFocusClearer())
    }

    /// Sizes a grouped Form or ScrollView to its natural content height up to `max` points.
    func fitsContent(max: CGFloat = 640) -> some View {
        modifier(FitsContentModifier(max: max))
    }
}

private struct FitsContentModifier: ViewModifier {
    var max: CGFloat
    @State private var height: CGFloat?

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.contentSize.height.rounded(.up)
                } action: { _, newHeight in
                    if abs(newHeight - (height ?? 0)) >= 1 {
                        height = newHeight
                    }
                }
                .frame(height: height.map { min($0, max) })
                .scrollBounceBehavior(.basedOnSize)
        } else {
            content
                .frame(height: min(DrawerTheme.Metrics.settingsHeight - 104, max))
        }
    }
}

private struct WindowInitialFocusClearer: NSViewRepresentable {
    func makeNSView(context: Context) -> Probe {
        Probe()
    }

    func updateNSView(_ probe: Probe, context: Context) {}

    final class Probe: NSView {
        private var reopened = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            NotificationCenter.default.removeObserver(self)
            clearFirstResponder(in: window)
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleWillClose),
                name: NSWindow.willCloseNotification,
                object: window
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleDidBecomeKey),
                name: NSWindow.didBecomeKeyNotification,
                object: window
            )
        }

        deinit {
            NotificationCenter.default.removeObserver(self)
        }

        @objc private func handleWillClose(_ notification: Notification) {
            reopened = true
        }

        @objc private func handleDidBecomeKey(_ notification: Notification) {
            guard reopened, let window else { return }
            reopened = false
            clearFirstResponder(in: window)
        }

        private func clearFirstResponder(in window: NSWindow) {
            DispatchQueue.main.async {
                window.makeFirstResponder(nil)
            }
        }
    }
}
