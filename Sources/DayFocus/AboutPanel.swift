import AppKit
import DayFocusCore

@MainActor
enum AboutPanel {
    static let windowIdentifier = NSUserInterfaceItemIdentifier("dayfocus.aboutPanel")

    @discardableResult
    static func show(l10n t: L10n, theme: AppTheme = .violet) -> NSWindow? {
        let existingWindows = Set(NSApp.windows.map(ObjectIdentifier.init))

        NSApp.activate(ignoringOtherApps: true)
        var options: [NSApplication.AboutPanelOptionKey: Any] = [
            .applicationName: AppMetadata.appName,
            .credits: buildCredits(l10n: t),
            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): AppMetadata.copyrightText
        ]
        if let shortVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
            options[.applicationVersion] = shortVersion
        }
        if let buildVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String {
            options[.version] = buildVersion
        }
        NSApp.orderFrontStandardAboutPanel(options: options)

        let aboutWindow = NSApp.windows.first(where: { !existingWindows.contains(ObjectIdentifier($0)) })
            ?? NSApp.windows.first(where: { $0.identifier == windowIdentifier && $0.isVisible })
        aboutWindow?.identifier = windowIdentifier
        if let contentView = aboutWindow?.contentView {
            applyBrandLinkColor(in: contentView, theme: theme)
        }
        return aboutWindow
    }

    private static func applyBrandLinkColor(in view: NSView, theme: AppTheme) {
        if let textView = view as? NSTextView {
            let linkColor = ThemeWindowSync.accentNSColor(for: theme)
            textView.linkTextAttributes = [
                .foregroundColor: linkColor,
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .cursor: NSCursor.pointingHand
            ]
        }
        for child in view.subviews {
            applyBrandLinkColor(in: child, theme: theme)
        }
    }

    private static func buildCredits(l10n t: L10n) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineSpacing = 3

        let credits = NSMutableAttributedString()
        let linkFont = NSFont.systemFont(ofSize: 12)
        let separatorAttrs: [NSAttributedString.Key: Any] = [
            .font: linkFont,
            .foregroundColor: NSColor.tertiaryLabelColor,
            .paragraphStyle: paragraph
        ]

        let links: [(String, URL)] = [
            (t.aboutGitHubLink, AppMetadata.repositoryURL),
            (t.aboutReleasesLink, AppMetadata.releasesURL),
            (t.aboutIssuesLink, AppMetadata.issuesURL)
        ]

        for (index, item) in links.enumerated() {
            if index > 0 {
                credits.append(NSAttributedString(string: "  |  ", attributes: separatorAttrs))
            }
            credits.append(
                NSAttributedString(
                    string: item.0,
                    attributes: [
                        .font: linkFont,
                        .link: item.1,
                        .paragraphStyle: paragraph
                    ]
                )
            )
        }

        credits.append(NSAttributedString(string: "\n\n", attributes: [.paragraphStyle: paragraph]))
        credits.append(
            NSAttributedString(
                string: t.aboutTagline,
                attributes: [
                    .font: NSFont.systemFont(ofSize: 11.5),
                    .foregroundColor: NSColor.secondaryLabelColor,
                    .paragraphStyle: paragraph
                ]
            )
        )

        return credits
    }
}
