import AppKit
import DayFocusCore
import Foundation
import ServiceManagement

@MainActor
enum LaunchAtLogin {
    static var status: SMAppService.Status {
        SMAppService.mainApp.status
    }

    static var isEnabled: Bool {
        status == .enabled
    }

    static var requiresApproval: Bool {
        status == .requiresApproval
    }

    static func statusDescription(_ l10n: L10n) -> String {
        switch status {
        case .enabled:
            return l10n.loginItemEnabled
        case .requiresApproval:
            return l10n.loginItemRequiresApproval
        case .notRegistered:
            return l10n.loginItemNotRegistered
        case .notFound:
            return l10n.loginItemNotFound
        @unknown default:
            return l10n.loginItemNotRegistered
        }
    }

    static func openSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            return false
        }
    }
}
