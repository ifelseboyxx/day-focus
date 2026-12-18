import AppKit
import Observation
import DayFocusCore

/// Checks GitHub Releases for a newer release when an update source is configured.
/// Runs quietly at launch and then about once a day; announces each new version once.
@MainActor
@Observable
final class UpdateController {
    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available(AppRelease)
        case failed
    }

    private(set) var state: State = .idle

    var availableRelease: AppRelease? {
        if case let .available(release) = state { return release }
        return nil
    }

    let currentVersion: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"

    @ObservationIgnored private let store: DumpStore
    @ObservationIgnored private var updateWindowController: UpdateWindowController?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let defaults = UserDefaults.standard
    private static let lastCheckKey = "update.lastCheckAt"
    private static let announcedVersionKey = "update.announcedVersion"
    private static let autoCheckInterval: TimeInterval = 24 * 60 * 60

    init(store: DumpStore) {
        self.store = store
    }

    private var l10n: L10n { store.l10n }

    /// Starts background checks: shortly after launch, then re-evaluated every few hours.
    func startAutomaticChecks() {
        guard UpdateChecker.isConfigured else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            self?.checkInBackgroundIfDue()
        }
        timer?.invalidate()
        let timer = Timer(timeInterval: 3 * 60 * 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkInBackgroundIfDue() }
        }
        timer.tolerance = 10 * 60
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func checkInBackgroundIfDue() {
        if let last = defaults.object(forKey: Self.lastCheckKey) as? Date,
           Date().timeIntervalSince(last) < Self.autoCheckInterval {
            return
        }
        Task { await check(userInitiated: false) }
    }

    /// Manual check from the menu or Settings: always reports the outcome.
    func checkNow() {
        guard UpdateChecker.isConfigured else { return }
        Task { await check(userInitiated: true) }
    }

    private func check(userInitiated: Bool) async {
        guard UpdateChecker.isConfigured else {
            state = .idle
            return
        }
        if state == .checking { return }
        state = .checking
        do {
            let release = try await UpdateChecker.fetchLatestRelease(currentVersion: currentVersion)
            defaults.set(Date(), forKey: Self.lastCheckKey)
            if UpdateChecker.isNewer(release.version, than: currentVersion) {
                state = .available(release)
                let alreadyAnnounced = defaults.string(forKey: Self.announcedVersionKey) == release.version
                if userInitiated || !alreadyAnnounced {
                    defaults.set(release.version, forKey: Self.announcedVersionKey)
                    presentAvailable(release)
                }
            } else {
                state = .upToDate
                if userInitiated { presentUpToDate() }
            }
        } catch UpdateChecker.CheckError.unconfigured {
            state = .idle
        } catch {
            state = .failed
            if userInitiated { presentFailed() }
        }
    }

    // MARK: - Windows & Alerts

    @discardableResult
    func presentAvailable(_ release: AppRelease) -> NSWindow? {
        let onDownload: () -> Void = {
            NSWorkspace.shared.open(release.dmgURL ?? release.pageURL)
        }
        let onViewRelease: () -> Void = {
            NSWorkspace.shared.open(release.pageURL)
        }

        if let controller = updateWindowController {
            return controller.show(
                release: release,
                currentVersion: currentVersion,
                onDownload: onDownload,
                onViewRelease: onViewRelease
            )
        }

        let controller = UpdateWindowController(
            store: store,
            release: release,
            currentVersion: currentVersion,
            onDownload: onDownload,
            onViewRelease: onViewRelease
        )
        updateWindowController = controller
        return controller.show(
            release: release,
            currentVersion: currentVersion,
            onDownload: onDownload,
            onViewRelease: onViewRelease
        )
    }

    func refreshLocalizedTitle() {
        updateWindowController?.refreshLocalizedTitle()
    }

    private func presentUpToDate() {
        let t = l10n
        let alert = NSAlert()
        alert.messageText = t.updateUpToDateTitle
        alert.informativeText = t.updateUpToDateBody(currentVersion)
        alert.addButton(withTitle: t.okButton)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    private func presentFailed() {
        let t = l10n
        let alert = NSAlert()
        alert.messageText = t.updateFailedTitle
        alert.informativeText = t.updateFailedBody
        alert.alertStyle = .warning
        alert.addButton(withTitle: t.okButton)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
