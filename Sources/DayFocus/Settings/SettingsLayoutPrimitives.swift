import DayFocusCore
import SwiftUI

struct SettingsPaneContainer<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            content
        }
        .padding(.horizontal, Space.xxl)
        .padding(.vertical, Space.xl)
        .frame(width: DrawerTheme.Metrics.settingsWidth, alignment: .topLeading)
        .gridArea("settings", inset: Space.xxl)
    }
}

struct SettingsPaneRow<Content: View>: View {
    private let label: String
    private let colon: String
    private let alignment: VerticalAlignment
    private let probeID: String?
    private let content: Content

    init(
        _ label: String = "",
        colon: String = "",
        alignment: VerticalAlignment = .firstTextBaseline,
        probeID: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.label = label
        self.colon = colon
        self.alignment = alignment
        self.probeID = probeID
        self.content = content()
    }

    var body: some View {
        HStack(alignment: alignment, spacing: Space.md) {
            Text(label.isEmpty ? "" : "\(label)\(colon)")
                .font(.system(size: DrawerTheme.Typography.bodySize))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .frame(width: DrawerTheme.Metrics.settingsLabelWidth, alignment: .trailing)

            controlColumn
        }
    }

    @ViewBuilder
    private var controlColumn: some View {
        let stack = VStack(alignment: .leading, spacing: Space.sm) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        if let probeID {
            stack.gridProbe(probeID, area: "", edge: "=settingsSpine<")
        } else {
            stack
        }
    }
}

struct SettingsPaneDivider: View {
    var body: some View {
        Divider()
            .padding(.vertical, Space.xs)
    }
}

struct SettingsCaptionText: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct SettingsAccentLinkButton: View {
    let title: String
    let fontSize: CGFloat
    let weight: Font.Weight
    let action: () -> Void
    @Environment(\.drawerPalette) private var palette
    @State private var isHovered = false

    init(
        _ title: String,
        fontSize: CGFloat = DrawerTheme.Typography.bodySize,
        weight: Font.Weight = .regular,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.fontSize = fontSize
        self.weight = weight
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: fontSize, weight: weight))
                .foregroundStyle(palette.accent)
                .underline(isHovered)
                .lineLimit(1)
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: true, vertical: false)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

struct ThemeSwatchPickerView: View {
    @Binding var selection: AppTheme
    let t: L10n

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hoveredTheme: AppTheme? = nil

    var body: some View {
        HStack(spacing: Space.md) {
            HStack(spacing: Space.sm) {
                ForEach(AppTheme.allCases) { theme in
                    swatchButton(for: theme)
                }
            }

            Text(t.themeOptionTitle(hoveredTheme ?? selection))
                .font(.system(size: DrawerTheme.Typography.settingsFooterSize))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func swatchButton(for theme: AppTheme) -> some View {
        let preview = DrawerTheme.swatchPreview(for: theme, colorScheme: colorScheme)
        let isSelected = selection == theme
        let isHovered = hoveredTheme == theme
        let title = t.themeOptionTitle(theme)

        return Button {
            selection = theme
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(
                        isSelected
                            ? preview.accent
                            : (isHovered ? Color.primary.opacity(0.22) : .clear),
                        lineWidth: isSelected ? 2 : 1.5
                    )
                    .frame(width: 28, height: 28)

                ZStack {
                    Circle()
                        .fill(preview.surface)
                    DiagonalHalfShape()
                        .fill(preview.accent)
                }
                .frame(width: 20, height: 20)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .strokeBorder(Color.primary.opacity(0.16), lineWidth: 0.75)
                )
            }
            .scaleEffect(reduceMotion ? 1.0 : (isHovered && !isSelected ? 1.06 : 1.0))
            .animation(
                DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion),
                value: isHovered
            )
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveredTheme = hovering ? theme : (hoveredTheme == theme ? nil : hoveredTheme)
        }
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

private struct DiagonalHalfShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
