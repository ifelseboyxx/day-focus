import SwiftUI

/// Neutral vault badge shown when storage sits inside a detected Markdown vault directory.
struct VaultBadgeIcon: View {
    @Environment(\.drawerPalette) private var palette
    var size: CGFloat = 12

    var body: some View {
        Image(systemName: "externaldrive.badge.checkmark")
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(palette.accent)
            .frame(width: size, height: size)
            .accessibilityLabel("Vault")
    }
}
