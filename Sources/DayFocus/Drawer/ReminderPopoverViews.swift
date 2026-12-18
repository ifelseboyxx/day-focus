import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    func reminderSyntaxPreviewPill(_ time: ReminderTime) -> some View {
        HStack(spacing: Space.xs) {
            Image(systemName: "alarm.fill")
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
            Text(time.formatted)
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .monospacedDigit()
        }
        .foregroundStyle(DrawerTheme.Colors.alertRed.opacity(0.92))
        .padding(.horizontal, Space.sm)
        .padding(.vertical, 2)
        .background(Capsule().fill(DrawerTheme.Colors.alertRed.opacity(0.15)))
        .fixedSize()
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92)))
    }

    func scheduledReminderPill(
        time: ReminderTime,
        isDismissed: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        Button(action: onTap) {
            HStack(spacing: Space.xs) {
                Image(systemName: isDismissed ? "bell.slash" : "clock")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                Text(time.formatted)
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                    .monospacedDigit()
            }
            .foregroundStyle(isDismissed ? DrawerTheme.Colors.textDim : DrawerTheme.Colors.alertRed.opacity(0.84))
            .padding(.horizontal, Space.sm)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(isDismissed ? Color.white.opacity(0.05) : DrawerTheme.Colors.alertRed.opacity(0.11))
            )
        }
        .buttonStyle(.plain)
        .help(t.editReminderHelp)
        .accessibilityLabel("\(t.editReminderHelp): \(time.formatted)")
    }

    func dueReminderBadge(
        time: ReminderTime,
        onEdit: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) -> some View {
        let dotSize: CGFloat = 6 // grid: ok optical indicator dot
        return HStack(spacing: Space.xs) {
            Button(action: onEdit) {
                HStack(spacing: Space.xs) {
                    Circle()
                        .fill(DrawerTheme.Colors.alertRed)
                        .frame(width: dotSize, height: dotSize)
                        .shadow(color: DrawerTheme.Colors.alertRed.opacity(0.9), radius: 3)
                    Text(time.formatted)
                        .font(.system(size: 10.5, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(DrawerTheme.Colors.alertRed)
                }
                .padding(.horizontal, Space.sm)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(DrawerTheme.Colors.alertRed.opacity(0.18))
                        .overlay(Capsule().strokeBorder(DrawerTheme.Colors.alertRed.opacity(0.35), lineWidth: 0.5))
                )
            }
            .buttonStyle(.plain)
            .help(t.editReminderHelp)
            .accessibilityLabel("\(t.editReminderHelp): \(time.formatted)")

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .bold))
                    .foregroundStyle(DrawerTheme.Colors.alertRed.opacity(0.9))
                    .frame(width: Space.xl, height: Space.xl)
                    .background(Circle().fill(DrawerTheme.Colors.alertRed.opacity(0.16)))
            }
            .buttonStyle(.plain)
            .help(t.dismissReminderHelp)
            .accessibilityLabel(t.dismissReminderHelp)
        }
    }

    func inlineReminderEditor(
        currentTime: ReminderTime?,
        onSave: @escaping (ReminderTime) -> Void,
        onClear: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) -> some View {
        let parsedCandidate = ReminderTime.parseInput(reminderInputText)
        let presets: [(label: String, minutes: Int)] = [
            ("+15m", 15),
            ("+30m", 30),
            ("+1h", 60)
        ]

        return HStack(spacing: Space.xs) {
            HStack(spacing: Space.xs) {
                Image(systemName: "alarm")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                    .foregroundStyle(DrawerTheme.Colors.alertRed.opacity(0.85))

                TextField(
                    "",
                    text: $reminderInputText,
                    prompt: Text(t.reminderInputPlaceholder).foregroundStyle(DrawerTheme.Colors.textPlaceholder)
                )
                .textFieldStyle(.plain)
                .font(.system(size: DrawerTheme.Typography.captionSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(DrawerTheme.Colors.textPrimary)
                .frame(width: 80)
                .focused($focusTarget, equals: .reminderInput)
                .onChange(of: reminderInputText) { _, _ in
                    if reminderInputInvalid { reminderInputInvalid = false }
                }
                .onSubmit {
                    if let parsed = ReminderTime.parseInput(reminderInputText) {
                        onSave(parsed)
                    } else {
                        reminderInputInvalid = true
                        store.showMessage(t.reminderInvalidInput)
                    }
                }
            }
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.xs)
            .background(
                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                            .strokeBorder(
                                reminderInputInvalid ? DrawerTheme.Colors.alertRed.opacity(0.8) : Color.white.opacity(0.14),
                                lineWidth: 0.7
                            )
                    )
            )

            HStack(spacing: Space.xs) {
                ForEach(presets, id: \.minutes) { preset in
                    Button(preset.label) {
                        let target = ReminderTime.adding(
                            minutes: preset.minutes,
                            to: store.currentNow(),
                            timeZone: store.activeTimeZone
                        )
                        onSave(target)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.72))
                    .padding(.horizontal, Space.sm)
                    .padding(.vertical, Space.xs)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    )
                }
            }

            Spacer(minLength: 2)

            Button(t.saveReminderButton) {
                if let parsed = parsedCandidate {
                    onSave(parsed)
                } else {
                    reminderInputInvalid = true
                    store.showMessage(t.reminderInvalidInput)
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(parsedCandidate != nil ? Color.white : Color.white.opacity(0.36))
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.xs)
            .background(
                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                    .fill(parsedCandidate != nil ? DrawerTheme.Colors.alertRed.opacity(0.82) : Color.white.opacity(0.07))
            )

            if currentTime != nil {
                Button(t.clearReminderButton) {
                    onClear()
                }
                .buttonStyle(.plain)
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.55))
                .padding(.horizontal, Space.xs)
                .padding(.vertical, Space.xs)
            }

            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                    .foregroundStyle(DrawerTheme.Colors.textMuted)
                    .frame(width: Space.xl, height: Space.xl)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t.cancelButton)
        }
        .padding(.horizontal, Space.sm)
        .padding(.vertical, Space.sm)
        .background(
            RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                .fill(DrawerTheme.Colors.inlineEditorSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                        .strokeBorder(DrawerTheme.Colors.alertRed.opacity(0.24), lineWidth: 0.6)
                )
        )
    }

    func toggleReminderEditor(for target: ReminderEditTarget, currentTime: ReminderTime?) {
        disarmDelete()
        if editingReminder == target {
            closeReminderEditor()
            return
        }
        editingBig3ID = nil
        editingInboxID = nil
        reminderInputInvalid = false
        reminderInputText = currentTime?.formatted
            ?? ReminderTime.adding(minutes: 15, to: store.currentNow(), timeZone: store.activeTimeZone).formatted
        withAnimation(motion(DrawerTheme.Motion.snappySpring)) {
            editingReminder = target
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            focusTarget = .reminderInput
        }
    }

    func closeReminderEditor() {
        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
            editingReminder = nil
            reminderInputText = ""
            reminderInputInvalid = false
        }
        focusTarget = .capture
    }

    func pendingReminderChip(_ time: ReminderTime, onClear: @escaping () -> Void) -> some View {
        HStack(spacing: Space.xs) {
            Image(systemName: "alarm.fill")
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .foregroundStyle(DrawerTheme.Colors.alertRed)
            Text(time.formatted)
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(DrawerTheme.Colors.alertRed)
            Button(action: onClear) {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .bold))
                    .foregroundStyle(DrawerTheme.Colors.alertRed.opacity(0.75))
                    .frame(width: Space.lg, height: Space.lg)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(t.clearReminderButton)
            .accessibilityLabel(t.a11yClearReminderButton)
        }
        .padding(.leading, Space.sm)
        .padding(.trailing, Space.xs)
        .padding(.vertical, 2)
        .background(
            Capsule()
                .fill(DrawerTheme.Colors.alertRed.opacity(0.16))
                .overlay(Capsule().strokeBorder(DrawerTheme.Colors.alertRed.opacity(0.32), lineWidth: 0.5))
        )
        .fixedSize()
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92)))
    }

    func editMentionPopup(context: MentionContext) -> some View {
        ReminderMentionMenuView(
            suggestions: activeMentionSuggestions,
            selectedIndex: mentionSelectedIndex,
            style: .darkObsidian,
            t: t,
            onPick: { suggestion in
                applyMentionSuggestion(suggestion, context: context)
            },
            onDismiss: {
                dismissActiveMention()
            }
        )
        .padding(.top, 2)
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
    }
}
