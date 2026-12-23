import AppKit
import DayFocusCore
import Observation
import SwiftUI

@MainActor
@Observable
final class UpdateWindowPresentation {
    var release: AppRelease

    init(release: AppRelease) {
        self.release = release
    }
}

@MainActor
final class UpdateWindowController: NSObject, NSWindowDelegate {
    static let windowIdentifier = NSUserInterfaceItemIdentifier("dayfocus.updateWindow")

    let window: NSWindow
    private let store: DumpStore
    private unowned let updates: UpdateController
    private let presentation: UpdateWindowPresentation
    private var hasPositioned = false

    init(store: DumpStore, updates: UpdateController, release: AppRelease) {
        self.store = store
        self.updates = updates
        self.presentation = UpdateWindowPresentation(release: release)

        var closeWindow: (() -> Void)?
        let rootView = UpdateAvailableView(
            store: store,
            updates: updates,
            presentation: presentation,
            onDismiss: { closeWindow?() }
        )
        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = [.preferredContentSize]

        let window = NSWindow(contentViewController: hostingController)
        window.identifier = Self.windowIdentifier
        window.styleMask = [.titled, .closable]
        window.titleVisibility = .visible
        window.isReleasedWhenClosed = false
        window.title = store.l10n.updateWindowTitle
        self.window = window

        super.init()

        closeWindow = { [weak self] in
            self?.window.close()
        }
        window.delegate = self
    }

    /// Keeps the release already on screen when none is given.
    @discardableResult
    func show(_ release: AppRelease? = nil, takingFocus: Bool) -> NSWindow {
        if let release {
            presentation.release = release
        }
        refreshLocalizedTitle()

        if !hasPositioned {
            window.layoutIfNeeded()
            window.center()
            hasPositioned = true
        }

        if takingFocus {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        } else {
            window.orderFrontRegardless()
        }
        return window
    }

    func windowWillClose(_ notification: Notification) {
        updates.updateWindowDidClose()
    }

    func refreshLocalizedTitle() {
        window.title = store.l10n.updateWindowTitle
    }
}

struct UpdateAvailableView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable var store: DumpStore
    let updates: UpdateController
    let presentation: UpdateWindowPresentation
    let onDismiss: () -> Void

    private var t: L10n { store.l10n }

    private var palette: DrawerPalette {
        DrawerTheme.palette(for: store.settings.theme, isLight: colorScheme == .light)
    }

    private var sections: [ReleaseNoteSection] {
        installsInApp
            ? presentation.release.localizedChanges(for: t.lang)
            : presentation.release.localizedSections(for: t.lang)
    }

    private var installsInApp: Bool {
        updates.installsInApp(presentation.release)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection
                .padding(.horizontal, Space.xl)
                .padding(.vertical, Space.lg)
                .overlay(alignment: .bottom) {
                    Divider()
                }

            notesSection
                .padding(.horizontal, Space.xl)
                .padding(.vertical, Space.lg)

            footerSection
                .padding(.horizontal, Space.xl)
                .padding(.vertical, Space.md)
                .overlay(alignment: .top) {
                    Divider()
                }
        }
        .frame(width: 480, alignment: .topLeading)
        .gridArea("update", inset: Space.xl)
        .tint(DrawerTheme.settingsTint(for: store.settings.theme, colorScheme: colorScheme))
        .environment(\.drawerPalette, palette)
        .noInitialFocus()
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: Space.lg) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: 56, height: 56)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Space.xs) {
                Text(t.updateAvailableTitle(presentation.release.version))
                    .font(.system(size: DrawerTheme.Typography.modalTitleSize, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Text(t.updateVersionTransition(current: updates.currentVersion, latest: presentation.release.version))
                    .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .gridProbe("updateHeader", area: "update", edge: "lead")
    }

    private var notesSection: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: Space.md) {
                if sections.isEmpty {
                    Text(t.updateNotesEmptyFallback)
                        .font(.system(size: DrawerTheme.Typography.bodySize))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                        sectionView(section)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.md)
        }
        .frame(minHeight: 160, maxHeight: 280)
        .background(
            RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.7)
                )
        )
        .gridProbe("updateNotes", area: "update", edge: "lead")
    }

    private func sectionView(_ section: ReleaseNoteSection) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            if let title = section.title {
                HStack(spacing: Space.sm) {
                    Capsule()
                        .fill(palette.accent)
                        .frame(width: 2, height: 12)
                    Text(title)
                        .font(.system(size: DrawerTheme.Typography.settingsFooterSize, weight: .semibold))
                        .foregroundStyle(.primary)
                }
            }

            VStack(alignment: .leading, spacing: Space.xs) {
                ForEach(Array(section.items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                        Text("•")
                            .font(.system(size: DrawerTheme.Typography.bodySize, weight: .semibold))
                            .foregroundStyle(palette.accent)
                        Text(item)
                            .font(.system(size: DrawerTheme.Typography.bodySize))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
            }
        }
    }

    // MARK: - Footer

    /// One fixed-height row that turns from buttons into progress and into the result, so the window never jumps.
    private var footerSection: some View {
        HStack(spacing: Space.sm) {
            footerContent
        }
        .frame(height: Space.xxl + Space.xs)
        .animation(
            DrawerTheme.Motion.resolved(DrawerTheme.Motion.mediumEase, reduceMotion: reduceMotion),
            value: footerStep
        )
        .gridProbe("updateFooter", area: "update", edge: "lead")
    }

    @ViewBuilder
    private var footerContent: some View {
        switch updates.installation {
        case .idle:
            SettingsAccentLinkButton(t.updateViewReleaseButton) {
                NSWorkspace.shared.open(presentation.release.pageURL)
                onDismiss()
            }
            Spacer(minLength: Space.md)
            ThemedSecondaryButton(title: t.updateLaterButton, action: onDismiss)
                .keyboardShortcut(.cancelAction)
            if installsInApp {
                ThemedPrimaryButton(title: t.updateInstallButton) { updates.install(presentation.release) }
                    .keyboardShortcut(.defaultAction)
            } else {
                ThemedPrimaryButton(title: t.updateDownloadButton, action: downloadManually)
                    .keyboardShortcut(.defaultAction)
            }
        case let .downloading(fraction):
            let percent = Int(fraction * 100)
            ProgressView(value: fraction)
                .progressViewStyle(.linear)
                .accessibilityLabel(t.updateDownloading(percent))
            Text(t.updateDownloading(percent))
                .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .fixedSize()
                .accessibilityHidden(true)
            ThemedSecondaryButton(title: t.cancelButton) { updates.cancelInstallation() }
                .keyboardShortcut(.cancelAction)
        case let .ready(_, isConfirming):
            footerMessage(isConfirming ? t.updateLosesText : t.updateReady, color: isConfirming ? palette.alertRed : .secondary)
            Spacer(minLength: Space.md)
            ThemedSecondaryButton(title: t.updateLaterButton, action: onDismiss)
                .keyboardShortcut(.cancelAction)
            ThemedPrimaryButton(title: isConfirming ? t.updateReopenAnywayButton : t.updateReopenButton) { updates.reopen() }
        case .reopening:
            footerMessage(t.updateReopening, color: .secondary)
            Spacer(minLength: Space.md)
        case let .failed(failure):
            footerMessage(t.updateInstallFailure(failure), color: palette.alertRed)
            Spacer(minLength: Space.md)
            ThemedSecondaryButton(title: t.updateManualDownloadButton, action: downloadManually)
            ThemedPrimaryButton(title: t.updateRetryButton) { updates.install(presentation.release) }
                .keyboardShortcut(.defaultAction)
        }
    }

    private func footerMessage(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
            .foregroundStyle(color)
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func downloadManually() {
        updates.openDownload(presentation.release)
        onDismiss()
    }

    /// Progress ticks move the bar on their own. Only a change of step cross-fades the row.
    private var footerStep: Int {
        switch updates.installation {
        case .idle: 0
        case .downloading: 1
        case .ready(_, isConfirming: false): 2
        case .ready(_, isConfirming: true): 3
        case .reopening: 4
        case .failed: 5
        }
    }
}
