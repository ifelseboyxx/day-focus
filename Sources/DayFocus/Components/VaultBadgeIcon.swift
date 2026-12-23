import SwiftUI

/// Shown only when a Vault was detected, so people without Obsidian never see it.
struct VaultBadgeIcon: View {
    let size: CGFloat

    var body: some View {
        Image(nsImage: ObsidianLogo.image)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityLabel("Obsidian Vault")
    }
}
