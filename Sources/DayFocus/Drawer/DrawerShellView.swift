import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    var morphingShell: some View {
        let hasActiveReminder = store.primaryActiveReminder != nil
        let isPopped = !uiState.isExpanded && uiState.isReminderPopped && hasActiveReminder
        let topEarRadius: CGFloat = uiState.isExpanded ? earWidth : DrawerTheme.Metrics.collapsedTopEarRadius
        let bottomRadius: CGFloat = uiState.isExpanded
            ? DrawerTheme.Metrics.expandedBottomRadius
            : (isPopped ? DrawerTheme.Metrics.poppedBottomRadius : DrawerTheme.Metrics.collapsedBottomRadius)
        let shape = DrawerSilhouetteShape(
            topCornerRadius: topEarRadius,
            bottomCornerRadius: bottomRadius
        )
        let collapsedDisplayWidth = uiState.compactWidth + (isPopped ? uiState.reminderPopExtraWidth : 0)
        let collapsedDisplayHeight = uiState.compactHeight + (isPopped ? uiState.reminderPopExtraHeight : 0)
        let targetWidth = uiState.isExpanded ? (drawerWidth + earWidth * 2) : collapsedDisplayWidth
        let headerHeight = uiState.isExpanded ? max(uiState.compactHeight, DrawerTheme.Metrics.minHeaderHeight) : collapsedDisplayHeight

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
                                ? .easeOut(duration: 0.26).delay(reduceMotion ? 0 : 0.08)
                                : .easeIn(duration: 0.12)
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
                                .animation(.easeOut(duration: 0.28).delay(0.07)),
                            removal: .opacity
                                .animation(DrawerTheme.Motion.collapseFadeEase)
                        )
                )
            }
        }
        .frame(width: targetWidth, alignment: .top)
        .background(DrawerTheme.Colors.obsidianBlack)
        .clipShape(shape)
        .overlay(
            shape
                .strokeBorder(
                    LinearGradient(
                        colors: (!uiState.isExpanded && hasActiveReminder)
                            ? [
                                DrawerTheme.Colors.alertRed.opacity(isPopped ? 0.56 : 0.24),
                                DrawerTheme.Colors.alertRed.opacity(isPopped ? 0.42 : 0.20),
                                DrawerTheme.Colors.alertRed.opacity(isPopped ? 0.34 : 0.14)
                            ]
                            : [
                                Color.white.opacity(
                                    uiState.isExpanded
                                        ? DrawerTheme.Colors.borderShellTopExpandedOpacity
                                        : (uiState.isHoveringTrigger
                                            ? DrawerTheme.Colors.borderShellHoverOpacity
                                            : DrawerTheme.Colors.borderShellCollapsedOpacity)
                                ),
                                Color.white.opacity(
                                    uiState.isExpanded
                                        ? DrawerTheme.Colors.borderShellMidExpandedOpacity
                                        : DrawerTheme.Colors.borderShellCollapsedOpacity
                                ),
                                Color.white.opacity(
                                    uiState.isExpanded
                                        ? DrawerTheme.Colors.borderShellBottomExpandedOpacity
                                        : DrawerTheme.Colors.borderShellCollapsedOpacity
                                )
                            ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: (!uiState.isExpanded && hasActiveReminder) ? (isPopped ? 1.0 : 0.7) : 0.6
                )
        )
        .shadow(
            color: isPopped ? DrawerTheme.Colors.alertRed.opacity(0.28) : .clear,
            radius: isPopped ? 10 : 0,
            x: 0,
            y: isPopped ? 3 : 0
        )
        .animation(motion(DrawerTheme.Motion.mediumEase), value: store.transientMessage)
        .animation(motion(DrawerTheme.Motion.interactiveSpring), value: uiState.showArchiveView)
        .offset(x: uiState.collapsedHorizontalOffset) // grid: ok optical top bezel alignment
    }

    func collapsedTopStrip(earInset: CGFloat, isPopped: Bool) -> some View {
        let maxFocusChars = uiState.hasCameraHousing
            ? store.settings.focusPreviewMaxChars
            : max(store.settings.focusPreviewMaxChars, 18)
        let activeReminder = store.primaryActiveReminder
        let focusLabel = store.collapsedFocusLabel(maxChars: maxFocusChars)
        let showDots = store.settings.showAmbientDots

        return HStack(spacing: 0) {
            if uiState.hasCameraHousing {
                let leftBayWidth = uiState.compactLeadingEar + (isPopped ? uiState.reminderPopExtraWidth : 0)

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
                        collapsedReminderTime(timeLabel, fontSize: stripFontSize)
                    } else if let focusLabel {
                        if showDots {
                            ambientBig3Dots
                        }
                        Text(focusLabel)
                            .font(DrawerTheme.Typography.stripMedium)
                            .foregroundStyle(DrawerTheme.Colors.accentViolet)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    } else if showDots {
                        ambientBig3Dots
                            .brightness(uiState.isHoveringTrigger ? 0.14 : 0)
                    }
                }
                .frame(width: max(0, leftBayWidth - earInset - Space.sm), alignment: .trailing)
                .padding(.leading, earInset + Space.xs)
                .padding(.trailing, Space.xs)

                Spacer(minLength: 0)
                    .frame(width: max(uiState.cameraHousingWidth, 140))

                // Right fillet stays empty and flush with the physical notch edge so menu bar apps stay unobstructed.
                Spacer(minLength: 0)
                    .frame(width: uiState.compactTrailingEar)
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
                                .foregroundStyle(DrawerTheme.Colors.accentViolet)
                                .lineLimit(1)
                                .truncationMode(.tail)
                        } else {
                            Text(t.todayBadge)
                                .font(DrawerTheme.Typography.stripMedium)
                                .foregroundStyle(DrawerTheme.Colors.textSecondary)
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
                .fill(DrawerTheme.Colors.alertRed)
                .frame(width: dotSize, height: dotSize)
                .shadow(color: DrawerTheme.Colors.alertRed.opacity(0.9), radius: isPopped ? 4.5 : 2.5)
            Text(label)
                .font(.system(size: fontSize, weight: .semibold))
                .foregroundStyle(DrawerTheme.Colors.alertRed)
                .lineLimit(1)
                .truncationMode(.tail)
                .fixedSize(horizontal: !truncatesToFit, vertical: false)
        }
    }

    private func collapsedReminderTime(_ timeLabel: String, fontSize: CGFloat) -> some View {
        Text(timeLabel)
            .font(.system(size: fontSize, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(DrawerTheme.Colors.alertRed)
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
                            ? DrawerTheme.Colors.doneViolet
                            : (isFocused
                                ? DrawerTheme.Colors.accentViolet
                                : (isActive ? Color.white.opacity(0.28) : Color.white.opacity(0.14)))
                    )
                    .frame(width: DrawerTheme.Metrics.ambientDotSize, height: DrawerTheme.Metrics.ambientDotSize)
                    .shadow(
                        color: isDone
                            ? DrawerTheme.Colors.doneViolet.opacity(0.30)
                            : (isFocused ? DrawerTheme.Colors.accentViolet.opacity(0.85) : .clear),
                        radius: isFocused ? 3.5 : 2.0
                    )
                    .scaleEffect(reduceMotion ? 1.0 : (isFocused ? 1.12 : 1.0))
                    .animation(motion(DrawerTheme.Motion.dotPulseSpring), value: isDone)
                    .animation(motion(DrawerTheme.Motion.dotPulseSpring), value: isFocused)
            }
        }
    }
}
