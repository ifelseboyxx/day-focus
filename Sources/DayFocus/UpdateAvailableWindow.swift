import AppKit
import DayFocusCore
import Observation
import SwiftUI

@MainActor
@Observable
final class UpdateWindowPresentation {
    var release: AppRelease
    var currentVersion: String

    init(release: AppRelease, currentVersion: String) {
        self.release = release
        self.currentVersion = currentVersion
    }
}

@MainActor
final class UpdateWindowController: NSObject, NSWindowDelegate {
    static let windowIdentifier = NSUserInterfaceItemIdentifier("dayfocus.updateWindow")

    let window: NSWindow
    private let store: DumpStore
    private let presentation: UpdateWindowPresentation
    private var onDownloadAction: () -> Void
    private var onViewReleaseAction: () -> Void
    private var hasPositioned = false

    init(
        store: DumpStore,
        release: AppRelease,
        currentVersion: String,
        onDownload: @escaping () -> Void,
        onViewRelease: @escaping () -> Void
    ) {
        self.store = store
        self.presentation = UpdateWindowPresentation(release: release, currentVersion: currentVersion)
        self.onDownloadAction = onDownload
        self.onViewReleaseAction = onViewRelease

        var closeWindow: (() -> Void)?
        var triggerDownload: (() -> Void)?
        var triggerViewRelease: (() -> Void)?

        let rootView = UpdateAvailableView(
            store: store,
            presentation: presentation,
            onDownload: { triggerDownload?() },
            onViewRelease: { triggerViewRelease?() },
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
        triggerDownload = { [weak self] in
            guard let self else { return }
            self.onDownloadAction()
            self.window.close()
        }
        triggerViewRelease = { [weak self] in
            guard let self else { return }
            self.onViewReleaseAction()
            self.window.close()
        }

        window.delegate = self
    }

    @discardableResult
    func show(
        release: AppRelease,
        currentVersion: String,
        onDownload: @escaping () -> Void,
        onViewRelease: @escaping () -> Void
    ) -> NSWindow {
        presentation.release = release
        presentation.currentVersion = currentVersion
        onDownloadAction = onDownload
        onViewReleaseAction = onViewRelease
        refreshLocalizedTitle()

        if !hasPositioned {
            window.layoutIfNeeded()
            window.center()
            hasPositioned = true
        }

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return window
    }

    func refreshLocalizedTitle() {
        window.title = store.l10n.updateWindowTitle
    }
}

struct UpdateAvailableView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var store: DumpStore
    @Bindable var presentation: UpdateWindowPresentation
    let onDownload: () -> Void
    let onViewRelease: () -> Void
    let onDismiss: () -> Void

    private var t: L10n { store.l10n }

    private var palette: DrawerPalette {
        DrawerTheme.palette(for: store.settings.theme, isLight: colorScheme == .light)
    }

    private var sections: [ReleaseNoteSection] {
        presentation.release.localizedSections(for: t.lang)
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

                Text(t.updateVersionTransition(current: presentation.currentVersion, latest: presentation.release.version))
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

    private var footerSection: some View {
        HStack(spacing: Space.sm) {
            SettingsAccentLinkButton(t.updateViewReleaseButton, action: onViewRelease)

            Spacer(minLength: Space.md)

            Button(t.updateLaterButton, action: onDismiss)
                .keyboardShortcut(.cancelAction)

            Button(action: onDownload) {
                Text(t.updateDownloadButton)
                    .font(.system(size: DrawerTheme.Typography.bodySize, weight: .medium))
                    .foregroundStyle(palette.onAccent)
                    .padding(.horizontal, Space.md)
                    .padding(.vertical, Space.xs)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                            .fill(palette.accentSolid)
                    )
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
        }
        .gridProbe("updateFooter", area: "update", edge: "lead")
    }
}
