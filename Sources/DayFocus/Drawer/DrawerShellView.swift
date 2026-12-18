import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    var morphingShell: some View {
        let hasActiveReminder = store.primaryActiveReminder != nil
        let isPopped = !uiState.isExpanded && uiState.isReminderPopped && hasActiveReminder
        let hasUnderNotchContent = uiState.hasCameraHousing && (uiState.underNotchBayHeight > 0 || isPopped)
        let isSilentNotchIdle = !uiState.isExpanded && uiState.hasCameraHousing && !hasUnderNotchContent && !hasActiveReminder
        let topEarRadius: CGFloat = uiState.isExpanded
            ? earWidth
            : (uiState.hasCameraHousing ? 0 : DrawerTheme.Metrics.collapsedTopEarRadius)
        let bottomRadius: CGFloat = uiState.isExpanded
            ? DrawerTheme.Metrics.expandedBottomRadius
            : (isPopped ? DrawerTheme.Metrics.poppedBottomRadius : DrawerTheme.Metrics.collapsedBottomRadius)
        let shape = DrawerSilhouetteShape(
            topCornerRadius: topEarRadius,
            bottomCornerRadius: bottomRadius
        )
        let poppedExtraWidth: CGFloat = (isPopped && !uiState.hasCameraHousing) ? uiState.reminderPopExtraWidth : 0
        let collapsedDisplayWidth = uiState.compactWidth + poppedExtraWidth
        let collapsedDisplayHeight = uiState.compactHeight + (isPopped ? uiState.reminderPopExtraHeight : 0)
        let targetWidth = uiState.isExpanded ? (drawerWidth + earWidth * 2) : collapsedDisplayWidth
        let expandedHeaderHeight = max(uiState.cameraHousingHeight, DrawerTheme.Metrics.minHeaderHeight)
        let headerHeight = uiState.isExpanded ? expandedHeaderHeight : collapsedDisplayHeight

        return VStack(spacing: 0) {
            ZStack {
                collapsedTopStrip(earInset: DrawerTheme.Metrics.collapsedEarInset, isPopped: isPopped)
                    .frame(width: collapsedDisplayWidth, height: collapsedDisplayHeight)
                    .opacity(uiState.isExpanded ? 0 : 1)
                    .animation(
                        motion(
                            uiState.isExpanded
                                ? DrawerTheme.Motion.quickEase
                                : DrawerTheme.Motion.slowEase.delay(reduceMotion ? 0 : 0.10)
                        ),
                        value: uiState.isExpanded
                    )
                    .allowsHitTesting(!uiState.isExpanded)

                bezelHeader
                    .frame(width: drawerWidth)
                    .padding(.horizontal, earWidth)
                    .opacity(uiState.isExpanded ? 1 : 0)
                    .animation(
                        motion(
                            uiState.isExpanded
                                ? .easeOut(duration: 0.20).delay(reduceMotion ? 0 : 0.05)
                                : .easeOut(duration: 0.10)
                        ),
                        value: uiState.isExpanded
                    )
                    .allowsHitTesting(uiState.isExpanded)
            }
            .frame(width: targetWidth, height: headerHeight)
            .clipped()

            if uiState.isExpanded {
                VStack(spacing: 0) {
                    if uiState.showArchiveView {
                        archiveView
                            .transition(.opacity)
                    } else {
                        mainInboxView
                            .transition(.opacity)
                    }

                    footerBar
                }
                .frame(width: drawerWidth)
                .padding(.horizontal, earWidth)
                .compositingGroup()
                .transition(
                    reduceMotion
                        ? .opacity
                        : .asymmetric(
                            insertion: .opacity
                                .combined(with: .scale(scale: 0.975, anchor: .top))
                                .combined(with: .offset(y: -8)) // grid: ok drawer entrance slide
                                .animation(.easeOut(duration: 0.20).delay(0.04)),
                            removal: .opacity
                                .animation(DrawerTheme.Motion.collapseFadeEase)
                        )
                )
            }
        }
        .frame(width: targetWidth, alignment: .top)
        .background(palette.shellBackground)
        .clipShape(shape)
        .overlay(
            shape
                .strokeBorder(
                    LinearGradient(
                        colors: (!uiState.isExpanded && hasActiveReminder)
                            ? [
                                palette.alertRed.opacity(isPopped ? 0.56 : 0.28),
                                palette.alertRed.opacity(isPopped ? 0.42 : 0.22),
                                palette.alertRed.opacity(isPopped ? 0.34 : 0.16)
                            ]
                            : [
                                uiState.isExpanded
                                    ? palette.shellBorderTop
                                    : (isSilentNotchIdle
                                        ? .clear
                                        : (uiState.isHoveringTrigger ? palette.shellBorderHover : palette.shellBorderCollapsed)),
                                uiState.isExpanded
                                    ? palette.shellBorderMid
                                    : (isSilentNotchIdle ? .clear : palette.shellBorderCollapsed),
                                uiState.isExpanded
                                    ? palette.shellBorderBottom
                                    : (isSilentNotchIdle ? .clear : palette.shellBorderCollapsed)
                            ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: (!uiState.isExpanded && hasActiveReminder) ? (isPopped ? 1.0 : 0.7) : (palette.isLight ? 0.8 : 0.6)
                )
        )
        .shadow(
            color: isPopped
                ? palette.alertRed.opacity(0.28)
                : (palette.isLight ? palette.shellShadow : .clear),
            radius: isPopped ? 10 : (palette.isLight ? (uiState.isExpanded ? 10 : 6) : 0),
            x: 0,
            y: isPopped ? 3 : (palette.isLight ? (uiState.isExpanded ? 4 : 2) : 0)
        )
        .animation(motion(DrawerTheme.Motion.mediumEase), value: store.transientMessage)
        .offset(x: uiState.collapsedHorizontalOffset) // grid: ok optical top bezel alignment
    }

    func collapsedTopStrip(earInset: CGFloat, isPopped: Bool) -> some View {
        let maxFocusChars = uiState.hasCameraHousing
            ? store.settings.focusPreviewMaxChars
            : max(store.settings.focusPreviewMaxChars, 18)
        let activeReminder = store.primaryActiveReminder
        let focusLabel = store.collapsedFocusLabel(maxChars: maxFocusChars)
        let showDots = store.settings.showAmbientDots

        return Group {
            if uiState.hasCameraHousing {
                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: uiState.cameraHousingHeight)

                    if uiState.underNotchBayHeight > 0 || isPopped {
                        let bayHeight = uiState.underNotchBayHeight + (isPopped ? uiState.reminderPopExtraHeight : 0)
                        HStack(spacing: Space.xs) {
                            if let activeReminder {
                                let reminderLabel = store.collapsedReminderLabel(maxChars: maxFocusChars) ?? activeReminder.text
                                let timeLabel = activeReminder.reminderTime.formatted
                                let stripFontSize: CGFloat = isPopped
                                    ? DrawerTheme.Typography.captionSize
                                    : DrawerTheme.Typography.stripSize

                                collapsedReminderLeading(
                                    label: reminderLabel,
                                    isPopped: isPopped,
                                    fontSize: stripFontSize,
                                    truncatesToFit: true
                                )
                                Spacer(minLength: Space.xs)
                                collapsedReminderTime(timeLabel, fontSize: stripFontSize)
                            } else if let focusLabel {
                                if showDots {
                                    ambientBig3Dots
                                } else {
                                    Circle()
                                        .fill(palette.accent)
                                        .frame(width: DrawerTheme.Metrics.ambientDotSize, height: DrawerTheme.Metrics.ambientDotSize)
                                }
                                Text(focusLabel)
                                    .font(DrawerTheme.Typography.stripMedium)
                                    .foregroundStyle(palette.accent)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: activeReminder != nil ? .leading : .center)
                        .padding(.horizontal, Space.md)
                        .frame(height: bayHeight)
                    }
                }
            } else {
                HStack(spacing: 0) {
                    if let activeReminder {
                        let reminderLabel = store.collapsedReminderLabel(maxChars: maxFocusChars) ?? activeReminder.text
                        let timeLabel = activeReminder.reminderTime.formatted
                        let stripFontSize: CGFloat = isPopped
                            ? DrawerTheme.Typography.captionSize
                            : DrawerTheme.Typography.stripSize

                        collapsedReminderLeading(
                            label: reminderLabel,
                            isPopped: isPopped,
                            fontSize: stripFontSize,
                            truncatesToFit: true
                        )
                        Spacer(minLength: Space.sm)
                        collapsedReminderTime(timeLabel, fontSize: stripFontSize)
                    } else {
                        if let focusLabel {
                            Text(focusLabel)
                                .font(DrawerTheme.Typography.stripMedium)
                                .foregroundStyle(palette.accent)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        } else {
                            Text(t.todayBadge)
                                .font(DrawerTheme.Typography.stripMedium)
                                .foregroundStyle(palette.textSecondary)
                                .lineLimit(1)
                        }

                        if showDots {
                            Spacer(minLength: Space.sm)
                            ambientBig3Dots
                        }
                    }
                }
                .padding(.horizontal, earInset + Space.sm)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            onRequestExpand()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            t.a11yCollapsedStripSummary(
                focus: focusLabel,
                reminder: activeReminder?.text,
                completedBig3: store.completedBig3Count,
                totalBig3: store.activeBig3Count
            )
        )
        .accessibilityAddTraits(.isButton)
    }

    private func collapsedReminderLeading(
        label: String,
        isPopped: Bool,
        fontSize: CGFloat,
        truncatesToFit: Bool
    ) -> some View {
        let dotSize: CGFloat = isPopped ? 6 : 4.5 // grid: ok optical dot sizing
        return HStack(spacing: Space.xs) {
            Circle()
                .fill(palette.alertRed)
                .frame(width: dotSize, height: dotSize)
                .shadow(color: palette.alertRed.opacity(palette.isLight ? 0.35 : 0.9), radius: isPopped ? 4.5 : 2.5)
            Text(label)
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(palette.alertRed)
                .lineLimit(1)
                .truncationMode(.tail)
                .fixedSize(horizontal: !truncatesToFit, vertical: false)
        }
    }

    private func collapsedReminderTime(_ timeLabel: String, fontSize: CGFloat) -> some View {
        Text(timeLabel)
            .font(.system(size: fontSize, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(palette.alertRed)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    var ambientBig3Dots: some View {
        let items = store.document.big3Items
        let dotCount = items.isEmpty ? 3 : items.count

        return HStack(spacing: Space.xs) {
            ForEach(0..<dotCount, id: \.self) { idx in
                let item = idx < items.count ? items[idx] : nil
                let isDone = item?.isDone == true
                let isFocused = (item?.isFocused == true) && !isDone
                let isActive = item != nil

                Circle()
                    .fill(
                        isDone
                            ? palette.doneAccent
                            : (isFocused
                                ? palette.accent
                                : (isActive ? palette.ambientDotActive : palette.ambientDotEmpty))
                    )
                    .frame(width: DrawerTheme.Metrics.ambientDotSize, height: DrawerTheme.Metrics.ambientDotSize)
                    .shadow(
                        color: isDone
                            ? palette.doneAccent.opacity(palette.isLight ? 0.2 : 0.30)
                            : (isFocused ? palette.accent.opacity(palette.isLight ? 0.35 : 0.85) : .clear),
                        radius: isFocused ? 3.5 : 2.0
                    )
                    .scaleEffect(reduceMotion ? 1.0 : (isFocused ? 1.12 : 1.0))
                    .animation(motion(DrawerTheme.Motion.dotPulseSpring), value: isDone)
                    .animation(motion(DrawerTheme.Motion.dotPulseSpring), value: isFocused)
            }
        }
    }
}
