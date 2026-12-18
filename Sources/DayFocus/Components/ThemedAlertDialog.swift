import AppKit
import DayFocusCore
import Observation
import SwiftUI

enum ThemedAlertStyle: Equatable {
    case informational
    case warning
}

@MainActor
@Observable
final class ThemedAlertPresentation {
    var title: String
    var message: String
    var style: ThemedAlertStyle
    var buttons: [String]

    init(title: String, message: String, style: ThemedAlertStyle, buttons: [String]) {
        self.title = title
        self.message = message
        self.style = style
        self.buttons = buttons
    }
}

/// Native-proportioned macOS alert panel whose primary button dynamically follows `AppTheme` and appearance.
@MainActor
final class ThemedAlertController: NSObject, NSWindowDelegate {
    static let shared = ThemedAlertController()
    static let windowIdentifier = NSUserInterfaceItemIdentifier("dayfocus.themedAlert")

    private var activePanel: NSPanel?
    private var completion: ((Int?) -> Void)?

    private override init() {
        super.init()
    }

    @discardableResult
    func show(
        store: DumpStore,
        title: String,
        message: String,
        style: ThemedAlertStyle = .informational,
        buttons: [String],
        onDismiss: ((Int?) -> Void)? = nil
    ) -> NSWindow {
        dismiss(with: nil)

        let resolvedButtons = buttons.isEmpty ? [store.l10n.okButton] : buttons
        let presentation = ThemedAlertPresentation(
            title: title,
            message: message,
            style: style,
            buttons: resolvedButtons
        )

        let rootView = ThemedAlertView(
            store: store,
            presentation: presentation,
            onSelectButton: { [weak self] index in
                self?.dismiss(with: index)
            }
        )
        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = [.preferredContentSize]
        hostingController.safeAreaRegions = []

        let panel = NSPanel(contentViewController: hostingController)
        panel.identifier = Self.windowIdentifier
        panel.styleMask = [.titled, .fullSizeContentView]
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.level = .modalPanel
        panel.hidesOnDeactivate = false
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.delegate = self

        let anchorWindow = preferredAnchorWindow()
        panel.layoutIfNeeded()
        position(panel, relativeTo: anchorWindow)

        activePanel = panel
        completion = onDismiss

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        return panel
    }

    func dismiss(with index: Int?) {
        let handler = completion
        completion = nil
        if let panel = activePanel {
            activePanel = nil
            panel.delegate = nil
            panel.close()
        }
        handler?(index)
    }

    func windowWillClose(_ notification: Notification) {
        guard let closing = notification.object as? NSWindow, closing === activePanel else { return }
        let handler = completion
        completion = nil
        activePanel = nil
        handler?(nil)
    }

    private func preferredAnchorWindow() -> NSWindow? {
        if let key = NSApp.keyWindow,
           key.isVisible,
           key.identifier != Self.windowIdentifier,
           key.frame.width >= 300 {
            return key
        }
        return NSApp.windows.first {
            $0.isVisible
                && $0.identifier != Self.windowIdentifier
                && $0.frame.width >= 300
                && !$0.styleMask.contains(.nonactivatingPanel)
        }
    }

    private func position(_ panel: NSPanel, relativeTo anchor: NSWindow?) {
        if let anchor {
            let x = anchor.frame.midX - panel.frame.width / 2
            let y = anchor.frame.midY - panel.frame.height / 2
            panel.setFrameOrigin(NSPoint(x: round(x), y: round(y)))
            return
        }
        panel.center()
    }
}

private struct ThemedAlertView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: DumpStore
    @Bindable var presentation: ThemedAlertPresentation
    let onSelectButton: (Int) -> Void

    private var palette: DrawerPalette {
        DrawerTheme.palette(for: store.settings.theme, isLight: colorScheme == .light)
    }

    private var panelWidth: CGFloat {
        presentation.buttons.count > 1 ? 288 : 264
    }

    var body: some View {
        VStack(spacing: Space.lg) {
            alertIcon
                .frame(maxWidth: .infinity)
                .gridProbe("alertIcon", area: "alert", edge: "lead")

            VStack(spacing: Space.xs) {
                Text(presentation.title)
                    .font(.system(size: DrawerTheme.Typography.modalTitleSize, weight: .semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if !presentation.message.isEmpty {
                    Text(presentation.message)
                        .font(.system(size: DrawerTheme.Typography.bodySize))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
            .gridProbe("alertText", area: "alert", edge: "lead")

            VStack(spacing: Space.sm) {
                ForEach(Array(presentation.buttons.enumerated()), id: \.offset) { index, title in
                    alertButton(title: title, index: index, total: presentation.buttons.count)
                }
            }
            .frame(maxWidth: .infinity)
            .gridProbe("alertButtons", area: "alert", edge: "lead")
        }
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.xl)
        .padding(.bottom, Space.lg)
        .frame(width: panelWidth)
        .gridArea("alert", inset: Space.xl)
        .tint(DrawerTheme.settingsTint(for: store.settings.theme, colorScheme: colorScheme))
        .environment(\.drawerPalette, palette)
        .noInitialFocus()
    }

    private var alertIcon: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 56, height: 56)
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.30 : 0.14), radius: 6, x: 0, y: 2)

            if presentation.style == .warning {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DrawerTheme.Colors.settingsAlertRed)
                    .padding(Space.xs)
                    .background(
                        Circle()
                            .fill(Color(nsColor: .windowBackgroundColor))
                            .shadow(color: Color.black.opacity(0.18), radius: 2, x: 0, y: 1)
                    )
                    .offset(x: Space.xs, y: Space.xs) // grid: ok optical warning badge overhang
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func alertButton(title: String, index: Int, total: Int) -> some View {
        if index == 0 {
            if total == 1 {
                ThemedPrimaryButton(title: title, fillWidth: true, isCapsule: true) {
                    onSelectButton(0)
                }
                .keyboardShortcut(.defaultAction)
                .background(
                    Button("") { onSelectButton(0) }
                        .keyboardShortcut(.cancelAction)
                        .opacity(0)
                        .accessibilityHidden(true)
                )
            } else {
                ThemedPrimaryButton(title: title, fillWidth: true, isCapsule: true) {
                    onSelectButton(0)
                }
                .keyboardShortcut(.defaultAction)
            }
        } else {
            let button = ThemedSecondaryButton(title: title, fillWidth: true, isCapsule: true) {
                onSelectButton(index)
            }
            if index == total - 1 {
                button.keyboardShortcut(.cancelAction)
            } else {
                button
            }
        }
    }
}
