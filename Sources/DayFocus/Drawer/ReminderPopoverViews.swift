import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    func reminderDisplayLabel(_ time: ReminderTime) -> String {
        time.displayLabel(relativeTo: store.document.activeDateKey, timeZone: store.activeTimeZone, l10n: t)
    }

    func reminderSyntaxPreviewPill(_ time: ReminderTime) -> some View {
        let label = reminderDisplayLabel(time)
        return HStack(spacing: Space.xs) {
            Image(systemName: "alarm.fill")
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
            Text(label)
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
        }
        .foregroundStyle(palette.accent.opacity(0.94))
        .padding(.horizontal, Space.sm)
        .frame(minHeight: Space.xl)
        .background(Capsule().fill(palette.accent.opacity(palette.isLight ? 0.12 : 0.16)))
        .fixedSize()
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.92)))
    }

    func scheduledReminderPill(
        time: ReminderTime,
        isDismissed: Bool,
        onTap: @escaping () -> Void
    ) -> some View {
        let label = reminderDisplayLabel(time)
        return Button(action: onTap) {
            HStack(spacing: Space.xs) {
                Image(systemName: isDismissed ? "bell.slash" : "clock")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                Text(label)
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                    .monospacedDigit()
                    .lineLimit(1)
            }
            .foregroundStyle(isDismissed ? palette.textDim : palette.accent.opacity(0.92))
            .padding(.horizontal, Space.sm)
            .frame(minHeight: Space.xl)
            .background(
                Capsule()
                    .fill(isDismissed ? palette.surfaceSubtle : palette.accent.opacity(palette.isLight ? 0.11 : 0.13))
            )
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(TactilePressButtonStyle())
        .help(t.editReminderHelp)
        .accessibilityLabel("\(t.editReminderHelp): \(label)")
    }

    func dueReminderBadge(
        time: ReminderTime,
        onEdit: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) -> some View {
        let dotSize: CGFloat = 6 // grid: ok optical indicator dot
        let label = reminderDisplayLabel(time)
        return HStack(spacing: Space.xs) {
            Button(action: onEdit) {
                HStack(spacing: Space.xs) {
                    Circle()
                        .fill(palette.alertRed)
                        .frame(width: dotSize, height: dotSize)
                        .shadow(color: palette.alertRed.opacity(palette.isLight ? 0.35 : 0.9), radius: 3)
                    Text(label)
                        .font(.system(size: 10.5, weight: .semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .foregroundStyle(palette.alertRed)
                }
                .padding(.horizontal, Space.sm)
                .frame(minHeight: Space.xl)
                .background(
                    Capsule()
                        .fill(palette.alertRed.opacity(palette.isLight ? 0.12 : 0.18))
                        .overlay(Capsule().strokeBorder(palette.alertRed.opacity(0.35), lineWidth: 0.5))
                )
                .fixedSize(horizontal: true, vertical: false)
            }
            .buttonStyle(TactilePressButtonStyle())
            .help(t.editReminderHelp)
            .accessibilityLabel("\(t.editReminderHelp): \(label)")

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .bold))
                    .foregroundStyle(palette.alertRed.opacity(0.9))
                    .frame(width: Space.xl, height: Space.xl)
                    .background(Circle().fill(palette.alertRed.opacity(palette.isLight ? 0.12 : 0.16)))
            }
            .buttonStyle(TactilePressButtonStyle())
            .help(t.dismissReminderHelp)
            .accessibilityLabel(t.dismissReminderHelp)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    func inlineReminderEditor(
        currentTime: ReminderTime?,
        onSave: @escaping (ReminderTime) -> Void,
        onClear: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) -> some View {
        ReminderCalendarEditorView(
            activeDateKey: store.document.activeDateKey,
            timeZone: store.activeTimeZone,
            nowProvider: { store.currentNow() },
            currentTime: currentTime,
            t: t,
            focusBinding: $focusTarget,
            onSave: onSave,
            onClear: onClear,
            onCancel: onCancel,
            onInvalidInput: { message in
                store.showMessage(message)
            }
        )
        .id(editingReminder)
    }

    func toggleReminderEditor(for target: ReminderEditTarget, currentTime: ReminderTime?) {
        disarmDelete()
        if editingReminder == target {
            closeReminderEditor()
            return
        }
        editingBig3ID = nil
        editingInboxID = nil
        withAnimation(motion(DrawerTheme.Motion.snappySpring)) {
            editingReminder = target
        }
        reminderFocusTask?.cancel()
        reminderFocusTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(40))
            guard !Task.isCancelled, editingReminder == target, uiState.isExpanded else { return }
            focusTarget = .reminderInput
        }
    }

    func closeReminderEditor() {
        reminderFocusTask?.cancel()
        reminderFocusTask = nil
        let restoreFocus: FocusTarget = editingReminder == .newBig3 ? .newBig3 : .capture
        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
            editingReminder = nil
        }
        focusTarget = restoreFocus
    }

    func pendingReminderChip(
        _ time: ReminderTime,
        onTap: (() -> Void)? = nil,
        onClear: @escaping () -> Void
    ) -> some View {
        let label = reminderDisplayLabel(time)
        return HStack(spacing: Space.xs) {
            Group {
                if let onTap {
                    Button(action: onTap) {
                        HStack(spacing: Space.xs) {
                            Image(systemName: "alarm.fill")
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                                .foregroundStyle(palette.accent)
                            Text(label)
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                                .monospacedDigit()
                                .lineLimit(1)
                                .foregroundStyle(palette.accent)
                        }
                    }
                    .buttonStyle(.plain)
                    .help(t.editReminderHelp)
                    .accessibilityLabel("\(t.editReminderHelp): \(label)")
                } else {
                    HStack(spacing: Space.xs) {
                        Image(systemName: "alarm.fill")
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            .foregroundStyle(palette.accent)
                        Text(label)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .foregroundStyle(palette.accent)
                    }
                }
            }
            Button(action: onClear) {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .bold))
                    .foregroundStyle(palette.accent.opacity(0.78))
                    .frame(width: Space.lg, height: Space.lg)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(t.clearReminderButton)
            .accessibilityLabel(t.a11yClearReminderButton)
        }
        .padding(.leading, Space.sm)
        .padding(.trailing, Space.xs)
        .frame(minHeight: Space.xl)
        .background(
            Capsule()
                .fill(palette.accent.opacity(palette.isLight ? 0.12 : 0.16))
                .overlay(Capsule().strokeBorder(palette.accent.opacity(0.32), lineWidth: 0.5))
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

enum ReminderCalendarMath {
    struct DayCell: Identifiable {
        let id: Int
        let dayNumber: Int?
        let dateKey: String?
    }

    static func monthDayCells(year: Int, month: Int, timeZone: TimeZone) -> [DayCell] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        guard let firstDay = cal.date(from: DateComponents(timeZone: timeZone, year: year, month: month, day: 1)),
              let dayRange = cal.range(of: .day, in: .month, for: firstDay) else {
            return []
        }
        let weekday = cal.component(.weekday, from: firstDay)
        let leadingBlanks = (weekday + 5) % 7
        var cells: [DayCell] = []
        cells.reserveCapacity(leadingBlanks + dayRange.count)
        for idx in 0..<leadingBlanks {
            cells.append(DayCell(id: -(idx + 1), dayNumber: nil, dateKey: nil))
        }
        for day in dayRange {
            let key = String(format: "%04d-%02d-%02d", year, month, day)
            cells.append(DayCell(id: day, dayNumber: day, dateKey: key))
        }
        return cells
    }

    static func yearMonth(from dateKey: String) -> (year: Int, month: Int)? {
        let parts = dateKey.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]) else { return nil }
        return (year, month)
    }

    static func addingDays(_ days: Int, to dateKey: String, timeZone: TimeZone) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        guard let start = ReminderTime.startOfDay(for: dateKey, calendar: cal),
              let shifted = cal.date(byAdding: .day, value: days, to: start) else {
            return dateKey
        }
        return DateKeyFormatter.dateKey(for: shifted, calendar: cal)
    }
}
