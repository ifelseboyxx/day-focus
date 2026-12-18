import AppKit
import DayFocusCore
import SwiftUI

/// Reactive macOS `.preference`-style toolbar tab item that dynamically adopts `AppTheme`.
struct SettingsToolbarTabView: View {
    let tab: SettingsTab
    @Bindable var store: DumpStore
    @Bindable var windowState: SettingsWindowState
    let onSelect: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.controlActiveState) private var controlActiveState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    var body: some View {
        let isSelected = windowState.selectedTab == tab
        let title = tab.title(store.l10n)
        let accent = DrawerTheme.settingsAccentText(for: store.settings.theme, colorScheme: colorScheme)
        let foreground: Color = if isSelected {
            controlActiveState == .inactive ? Color.primary.opacity(0.65) : accent
        } else {
            Color.secondary
        }
        let backgroundFill: Color = if isSelected {
            Color.primary.opacity(colorScheme == .dark ? 0.13 : 0.08)
        } else if isHovered {
            Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.045)
        } else {
            .clear
        }

        Button(action: onSelect) {
            VStack(spacing: 2) {
                Image(systemName: tab.symbolName)
                    .font(.system(size: 17, weight: isSelected ? .medium : .regular))
                    .frame(height: 20)
                Text(title)
                    .font(.system(size: DrawerTheme.Typography.settingsCaptionSize, weight: isSelected ? .medium : .regular))
                    .lineLimit(1)
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.xs)
            .frame(minWidth: 56)
            .background(
                RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                    .fill(backgroundFill)
            )
            .contentShape(RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        }
        .buttonStyle(.plain)
        .fixedSize()
        .onHover { hovering in
            if reduceMotion {
                isHovered = hovering
            } else {
                withAnimation(DrawerTheme.Motion.quickEase) {
                    isHovered = hovering
                }
            }
        }
        .help(title)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Native-proportioned checkbox that reads `@Environment(\.drawerPalette)` so theme changes apply live.
struct ThemedCheckboxToggleStyle: ToggleStyle {
    @Environment(\.drawerPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.controlActiveState) private var controlActiveState
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let isActiveWindow = controlActiveState != .inactive
        let boxFill: Color = if configuration.isOn {
            isActiveWindow ? palette.accentSolid : Color.primary.opacity(colorScheme == .dark ? 0.34 : 0.42)
        } else {
            Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04)
        }
        let checkColor: Color = isActiveWindow ? palette.onAccent : Color.white

        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .center, spacing: Space.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(boxFill)
                        .frame(width: 16, height: 16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(
                                    configuration.isOn
                                        ? Color.clear
                                        : Color.primary.opacity(colorScheme == .dark ? 0.24 : 0.22),
                                    lineWidth: 1
                                )
                        )

                    if configuration.isOn {
                        Image(systemName: "checkmark")
                            .font(.system(size: DrawerTheme.Typography.microSize, weight: .bold))
                            .foregroundStyle(checkColor)
                    }
                }

                configuration.label
                    .font(.system(size: DrawerTheme.Typography.bodySize))
                    .foregroundStyle(.primary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1.0 : 0.45)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) {
                configuration.label
            }
        }
    }
}

/// Continuous slider whose active track color follows `@Environment(\.drawerPalette)` across all themes.
struct ThemedSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let accessibilityLabel: String
    let accessibilityValueText: String

    @Environment(\.drawerPalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.controlActiveState) private var controlActiveState
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        GeometryReader { geo in
            let knobSize: CGFloat = 16
            let trackHeight: CGFloat = 4
            let span = max(0.0001, range.upperBound - range.lowerBound)
            let fraction = CGFloat(min(max((value - range.lowerBound) / span, 0), 1))
            let usableWidth = max(1, geo.size.width - knobSize)
            let knobX = usableWidth * fraction
            let fillWidth = knobSize * 0.5 + knobX
            let activeTrack: Color = (!isEnabled || controlActiveState == .inactive)
                ? Color.primary.opacity(0.28)
                : palette.accent

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(colorScheme == .dark ? 0.18 : 0.13))
                    .frame(height: trackHeight)

                Capsule()
                    .fill(activeTrack)
                    .frame(width: fillWidth, height: trackHeight)

                Circle()
                    .fill(Color.white)
                    .frame(width: knobSize, height: knobSize)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.black.opacity(0.14), lineWidth: 0.75)
                    )
                    .shadow(color: Color.black.opacity(0.18), radius: 2, x: 0, y: 1)
                    .offset(x: knobX) // grid: ok continuous slider thumb position
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        guard isEnabled else { return }
                        let rawFraction = min(max((drag.location.x - knobSize * 0.5) / usableWidth, 0), 1)
                        let rawValue = range.lowerBound + Double(rawFraction) * span
                        let snapped = (rawValue / step).rounded() * step
                        value = min(max(snapped, range.lowerBound), range.upperBound)
                    }
            )
        }
        .frame(height: 20)
        .opacity(isEnabled ? 1.0 : 0.45)
        .focusable(isEnabled)
        .onKeyPress(keys: [.leftArrow, .downArrow, .rightArrow, .upArrow]) { press in
            guard isEnabled else { return .ignored }
            switch press.key {
            case .leftArrow, .downArrow:
                value = max(value - step, range.lowerBound)
                return .handled
            case .rightArrow, .upArrow:
                value = min(value + step, range.upperBound)
                return .handled
            default:
                return .ignored
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValueText)
        .accessibilityAdjustableAction { direction in
            guard isEnabled else { return }
            switch direction {
            case .increment:
                value = min(value + step, range.upperBound)
            case .decrement:
                value = max(value - step, range.lowerBound)
            @unknown default:
                break
            }
        }
    }
}

/// Neutral macOS popup button hosting a native `NSMenu` dropdown without static purple/blue chevron bleed.
struct ThemedPopupPicker<Option: Hashable & Identifiable>: View {
    @Binding var selection: Option
    let options: [Option]
    let titleForOption: (Option) -> String
    let accessibilityLabel: String

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovered = false
    @State private var anchorView: NSView? = nil

    var body: some View {
        let fill: Color = colorScheme == .dark
            ? Color.white.opacity(isHovered ? 0.14 : 0.10)
            : Color.white.opacity(isHovered ? 0.98 : 0.90)
        let border: Color = colorScheme == .dark
            ? Color.white.opacity(0.16)
            : Color.black.opacity(0.15)
        let chevronColor: Color = colorScheme == .dark
            ? Color.white.opacity(0.68)
            : Color.black.opacity(0.55)

        Button {
            showNativeMenu()
        } label: {
            HStack(spacing: Space.sm) {
                Text(titleForOption(selection))
                    .font(.system(size: DrawerTheme.Typography.bodySize))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: Space.xs)

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                    .foregroundStyle(chevronColor)
            }
            .padding(.horizontal, Space.sm)
            .frame(maxWidth: .infinity, minHeight: 24, maxHeight: 24, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                    .fill(fill)
                    .shadow(color: colorScheme == .light ? Color.black.opacity(0.06) : .clear, radius: 1, x: 0, y: 1)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                            .strokeBorder(border, lineWidth: 0.75)
                    )
            )
            .background(PopupAnchorReader(anchorView: $anchorView))
            .contentShape(RoundedRectangle(cornerRadius: Radius.xs, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(titleForOption(selection))
    }

    private func showNativeMenu() {
        guard let anchorView else { return }
        let menu = NSMenu()
        menu.minimumWidth = anchorView.bounds.width
        let handler = PopupMenuHandler { index in
            guard options.indices.contains(index) else { return }
            selection = options[index]
        }
        var selectedMenuItem: NSMenuItem?
        for (index, option) in options.enumerated() {
            let item = NSMenuItem(
                title: titleForOption(option),
                action: #selector(PopupMenuHandler.didSelect(_:)),
                keyEquivalent: ""
            )
            item.tag = index
            item.target = handler
            if option == selection {
                item.state = .on
                selectedMenuItem = item
            }
            menu.addItem(item)
        }
        let origin = NSPoint(x: 0, y: anchorView.isFlipped ? 0 : anchorView.bounds.height)
        withExtendedLifetime(handler) {
            _ = menu.popUp(positioning: selectedMenuItem, at: origin, in: anchorView)
        }
    }
}

@MainActor
private final class PopupMenuHandler: NSObject {
    private let onSelect: (Int) -> Void

    init(onSelect: @escaping (Int) -> Void) {
        self.onSelect = onSelect
    }

    @objc func didSelect(_ sender: NSMenuItem) {
        onSelect(sender.tag)
    }
}

private struct PopupAnchorReader: NSViewRepresentable {
    @Binding var anchorView: NSView?

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            anchorView = view
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if anchorView !== nsView {
            DispatchQueue.main.async {
                anchorView = nsView
            }
        }
    }
}
