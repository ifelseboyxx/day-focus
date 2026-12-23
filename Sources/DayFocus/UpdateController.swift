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

    enum Installation: Equatable {
        case idle
        case downloading(Double)
        /// Checked and waiting, because reopening now would throw away text the user is typing.
        /// `isConfirming` once they asked to reopen with that text still there.
        case ready(StagedUpdate, isConfirming: Bool)
        case reopening
        case failed(UpdateInstaller.Failure)

        var isActive: Bool {
            switch self {
            case .idle, .failed: false
            case .downloading, .ready, .reopening: true
            }
        }
    }

    private(set) var state: State = .idle
    private(set) var installation: Installation = .idle

    var availableRelease: AppRelease? {
        if case let .available(release) = state { return release }
        return nil
    }

    let currentVersion: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"

    @ObservationIgnored private let store: DumpStore
    @ObservationIgnored private var updateWindowController: UpdateWindowController?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var installTask: Task<Void, Never>?
    @ObservationIgnored private let hasUnsavedText: @MainActor () -> Bool
    @ObservationIgnored private let appURL = Bundle.main.bundleURL
    @ObservationIgnored private let defaults = UserDefaults.standard
    private static let lastCheckKey = "update.lastCheckAt"
    private static let announcedVersionKey = "update.announcedVersion"
    private static let autoCheckInterval: TimeInterval = 24 * 60 * 60

    init(store: DumpStore, hasUnsavedText: @escaping @MainActor () -> Bool) {
        self.store = store
        self.hasUnsavedText = hasUnsavedText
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
        if installation.isActive {
            if userInitiated { updateWindowController?.show(takingFocus: true) }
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
                    presentAvailable(release, takingFocus: userInitiated)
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

    // MARK: - Installing

    func installsInApp(_ release: AppRelease) -> Bool {
        release.package != nil && UpdateInstaller.canReplace(appURL)
    }

    func install(_ release: AppRelease) {
        guard !installation.isActive, let package = release.package else { return }
        installation = .downloading(0)
        installTask = Task { [weak self, appURL] in
            do {
                let update = try await UpdateInstaller.stage(package, version: release.version, replacing: appURL) { fraction in
                    Task { @MainActor in self?.showProgress(fraction) }
                }
                guard let self, !Task.isCancelled else { return UpdateInstaller.discard(update) }
                if self.hasUnsavedText() {
                    self.installation = .ready(update, isConfirming: false)
                } else {
                    self.finishInstallation(update)
                }
            } catch {
                guard let self, !Task.isCancelled else { return }
                self.installation = .failed(error as? UpdateInstaller.Failure ?? .cannotReplace)
            }
        }
    }

    private func showProgress(_ fraction: Double) {
        guard case let .downloading(shown) = installation, fraction > shown else { return }
        installation = .downloading(fraction)
    }

    func cancelInstallation() {
        guard installation != .reopening else { return }
        installTask?.cancel()
        installTask = nil
        if case let .ready(update, _) = installation {
            UpdateInstaller.discard(update)
        }
        installation = .idle
    }

    /// A download without its window would end in a restart out of nowhere, so closing stops it.
    /// A finished one is kept for the next time the window opens.
    func updateWindowDidClose() {
        if case let .ready(update, _) = installation {
            installation = .ready(update, isConfirming: false)
        } else {
            cancelInstallation()
        }
    }

    /// Text still being typed gets one warning before it is thrown away.
    func reopen() {
        guard case let .ready(update, isConfirming) = installation else { return }
        if hasUnsavedText(), !isConfirming {
            installation = .ready(update, isConfirming: true)
        } else {
            finishInstallation(update)
        }
    }

    /// Puts the new version in place, then opens it as soon as this process is gone.
    private func finishInstallation(_ update: StagedUpdate) {
        installation = .reopening
        do {
            try UpdateInstaller.install(update, over: appURL)
        } catch {
            installation = .failed(.cannotReplace)
            return
        }
        let reopen = Process()
        reopen.executableURL = URL(fileURLWithPath: "/bin/sh")
        reopen.arguments = [
            "-c", "while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.1; done; /usr/bin/open \"$2\"",
            "reopen", String(ProcessInfo.processInfo.processIdentifier), appURL.path
        ]
        try? reopen.run()
        NSApp.terminate(nil)
    }

    func openDownload(_ release: AppRelease) {
        NSWorkspace.shared.open(release.dmgURL ?? release.pageURL)
    }

    // MARK: - Windows & Alerts

    /// An announcement nobody asked for must not take the keyboard away from what the user is doing.
    @discardableResult
    func presentAvailable(_ release: AppRelease, takingFocus: Bool) -> NSWindow? {
        if let controller = updateWindowController {
            return controller.show(installation.isActive ? nil : release, takingFocus: takingFocus)
        }
        let controller = UpdateWindowController(store: store, updates: self, release: release)
        updateWindowController = controller
        return controller.show(takingFocus: takingFocus)
    }

    func refreshLocalizedTitle() {
        updateWindowController?.refreshLocalizedTitle()
    }

    @discardableResult
    func presentUpToDate() -> NSWindow {
        let t = l10n
        return ThemedAlertController.shared.show(
            store: store,
            title: t.updateUpToDateTitle,
            message: t.updateUpToDateBody(currentVersion),
            style: .informational,
            buttons: [t.okButton]
        )
    }

    @discardableResult
    func presentFailed() -> NSWindow {
        let t = l10n
        return ThemedAlertController.shared.show(
            store: store,
            title: t.updateFailedTitle,
            message: t.updateFailedBody,
            style: .warning,
            buttons: [t.okButton]
        )
    }
}
