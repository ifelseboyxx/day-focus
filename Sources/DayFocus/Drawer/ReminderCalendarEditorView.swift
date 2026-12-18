import SwiftUI
import DayFocusCore

struct ReminderCalendarEditorView: View {
    let activeDateKey: String
    let timeZone: TimeZone
    let nowProvider: () -> Date
    let currentTime: ReminderTime?
    let t: L10n
    let focusBinding: FocusState<InboxDrawerView.FocusTarget?>.Binding
    let onSave: (ReminderTime) -> Void
    let onClear: () -> Void
    let onCancel: () -> Void
    let onInvalidInput: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.drawerPalette) private var palette
    @State private var selectedDateKey: String
    @State private var displayedYear: Int
    @State private var displayedMonth: Int
    @State private var timeText: String
    @State private var isInputInvalid: Bool = false
    @State private var hoveredDayKey: String? = nil

    init(
        activeDateKey: String,
        timeZone: TimeZone,
        nowProvider: @escaping () -> Date,
        currentTime: ReminderTime?,
        t: L10n,
        focusBinding: FocusState<InboxDrawerView.FocusTarget?>.Binding,
        onSave: @escaping (ReminderTime) -> Void,
        onClear: @escaping () -> Void,
        onCancel: @escaping () -> Void,
        onInvalidInput: @escaping (String) -> Void
    ) {
        self.activeDateKey = activeDateKey
        self.timeZone = timeZone
        self.nowProvider = nowProvider
        self.currentTime = currentTime
        self.t = t
        self.focusBinding = focusBinding
        self.onSave = onSave
        self.onClear = onClear
        self.onCancel = onCancel
        self.onInvalidInput = onInvalidInput

        let defaultTarget = ReminderTime.adding(minutes: 15, to: nowProvider(), timeZone: timeZone)
        let initialDateKey = currentTime?.dateKey ?? defaultTarget.dateKey ?? activeDateKey
        let parts = ReminderCalendarMath.yearMonth(from: initialDateKey)
            ?? ReminderCalendarMath.yearMonth(from: activeDateKey)
            ?? (2026, 1)
        let defaultTime = currentTime?.formatted ?? defaultTarget.formatted

        _selectedDateKey = State(initialValue: initialDateKey)
        _displayedYear = State(initialValue: parts.year)
        _displayedMonth = State(initialValue: parts.month)
        _timeText = State(initialValue: defaultTime)
    }

    var body: some View {
        VStack(spacing: Space.sm) {
            topNavigationBar
            calendarGrid
            Rectangle()
                .fill(palette.divider)
                .frame(height: 1) // grid: ok hairline divider between calendar and time controls
            bottomTimeBar
        }
        .padding(.horizontal, Space.md)
        .padding(.vertical, Space.sm)
        .background(
            RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                .fill(palette.inlineEditorSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                        .strokeBorder(palette.accent.opacity(0.30), lineWidth: 0.7)
                )
        )
    }

    private var topNavigationBar: some View {
        let todayKey = activeDateKey
        let tomorrowKey = ReminderCalendarMath.addingDays(1, to: activeDateKey, timeZone: timeZone)
        let dayAfterKey = ReminderCalendarMath.addingDays(2, to: activeDateKey, timeZone: timeZone)
        let quickDates: [(label: String, key: String)] = [
            (t.todayShort, todayKey),
            (t.tomorrowShort, tomorrowKey),
            (t.dayAfterTomorrowShort, dayAfterKey)
        ]

        return HStack(spacing: Space.xs) {
            HStack(spacing: Space.xs) {
                ForEach(quickDates, id: \.key) { item in
                    let isSelected = selectedDateKey == item.key
                    Button {
                        selectDateKey(item.key, jumpMonth: true)
                    } label: {
                        Text(item.label)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .foregroundStyle(isSelected ? palette.accent : palette.textSecondary)
                            .padding(.horizontal, Space.sm)
                            .frame(height: Space.xxl)
                            .background(
                                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                    .fill(isSelected ? palette.accent.opacity(palette.isLight ? 0.13 : 0.18) : palette.surfaceQuickButton)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                            .strokeBorder(
                                                isSelected ? palette.accent.opacity(0.45) : Color.clear,
                                                lineWidth: 0.6
                                            )
                                    )
                            )
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(TactilePressButtonStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }

            Spacer(minLength: Space.xs)

            HStack(spacing: Space.xs) {
                Button {
                    shiftMonth(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(canGoPreviousMonth ? palette.textSecondary : palette.textFaint)
                        .frame(width: Space.xl, height: Space.xl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!canGoPreviousMonth)
                .help(t.previousMonthHelp)
                .accessibilityLabel(t.previousMonthHelp)

                Text(t.calendarMonthTitle(year: displayedYear, month: displayedMonth))
                    .font(.system(size: DrawerTheme.Typography.captionSize, weight: .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .foregroundStyle(palette.textPrimary)
                    .frame(minWidth: 72)
                    .fixedSize(horizontal: true, vertical: false)

                Button {
                    shiftMonth(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: Space.xl, height: Space.xl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(t.nextMonthHelp)
                .accessibilityLabel(t.nextMonthHelp)
            }

            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                    .foregroundStyle(palette.textMuted)
                    .frame(width: Space.xl, height: Space.xl)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(t.cancelButton)
            .accessibilityLabel(t.cancelButton)
        }
    }

    private var calendarGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: Space.xs), count: 7)
        let headers = t.weekdayShortHeaders
        let cells = ReminderCalendarMath.monthDayCells(year: displayedYear, month: displayedMonth, timeZone: timeZone)

        return VStack(spacing: Space.xs) {
            LazyVGrid(columns: columns, spacing: Space.xs) {
                ForEach(Array(headers.enumerated()), id: \.offset) { _, label in
                    Text(label)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                        .foregroundStyle(palette.textDim)
                        .frame(maxWidth: .infinity)
                        .frame(height: Space.lg)
                }
            }

            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(cells) { cell in
                    if let day = cell.dayNumber, let dateKey = cell.dateKey {
                        dayCellButton(day: day, dateKey: dateKey)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: Space.xl)
                    }
                }
            }
        }
    }

    private func dayCellButton(day: Int, dateKey: String) -> some View {
        let isPast = dateKey < activeDateKey
        let isSelected = dateKey == selectedDateKey
        let isToday = dateKey == activeDateKey
        let isHovered = hoveredDayKey == dateKey && !isPast && !isSelected

        let foreground: Color = if isPast {
            palette.pastDayText
        } else if isSelected {
            palette.onAccent
        } else if isToday {
            palette.accent
        } else {
            palette.textBody
        }

        let fillColor: Color = if isSelected {
            palette.accentSolid
        } else if isToday {
            palette.surfaceQuickButton
        } else if isHovered {
            palette.surfacePill
        } else {
            Color.clear
        }

        let borderColor: Color = (isToday && !isSelected)
            ? palette.accent.opacity(0.55)
            : Color.clear

        return Button {
            selectDateKey(dateKey, jumpMonth: false)
        } label: {
            Text("\(day)")
                .font(.system(size: DrawerTheme.Typography.captionSize, weight: (isSelected || isToday) ? .semibold : .regular))
                .monospacedDigit()
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity)
                .frame(height: Space.xl)
                .background(
                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                        .fill(fillColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                                .strokeBorder(borderColor, lineWidth: 0.7)
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(isPast)
        .onHover { hovering in
            hoveredDayKey = hovering ? dateKey : (hoveredDayKey == dateKey ? nil : hoveredDayKey)
        }
        .accessibilityLabel(dateKey)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var bottomTimeBar: some View {
        let liveNow = nowProvider()
        let parsedCandidate = ReminderTime.parseInput(timeText, defaultDateKey: selectedDateKey)?
            .normalized(relativeTo: activeDateKey)
        let isCandidateValid = parsedCandidate.map {
            !$0.isPast(relativeTo: activeDateKey, now: liveNow, timeZone: timeZone)
        } ?? false
        let isTodaySelected = selectedDateKey == activeDateKey

        return HStack(spacing: Space.xs) {
            HStack(spacing: Space.xs) {
                Image(systemName: "alarm")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                    .foregroundStyle(isInputInvalid ? palette.alertRed : palette.accent.opacity(0.90))

                TextField(
                    "",
                    text: $timeText,
                    prompt: Text(t.reminderInputPlaceholder).foregroundStyle(palette.textPlaceholder)
                )
                .textFieldStyle(.plain)
                .font(.system(size: DrawerTheme.Typography.captionSize, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(palette.textPrimary)
                .frame(width: 48)
                .focused(focusBinding, equals: .reminderInput)
                .accessibilityLabel(t.reminderTimeInputLabel)
                .onChange(of: timeText) { _, _ in
                    if isInputInvalid { isInputInvalid = false }
                }
                .onSubmit {
                    commitParsedTime(parsedCandidate)
                }

                Button {
                    stepTime(byMinutes: -15)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: Space.lg, height: Space.lg)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(t.decreaseTimeHelp)
                .accessibilityLabel(t.decreaseTimeHelp)

                Button {
                    stepTime(byMinutes: 15)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: Space.lg, height: Space.lg)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(t.increaseTimeHelp)
                .accessibilityLabel(t.increaseTimeHelp)
            }
            .padding(.horizontal, Space.sm)
            .frame(height: Space.xxl)
            .background(
                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                    .fill(palette.surfaceQuickButton)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                            .strokeBorder(
                                isInputInvalid ? palette.alertRed.opacity(0.8) : palette.borderInput,
                                lineWidth: 0.7
                            )
                    )
            )

            quickTimeChips(isTodaySelected: isTodaySelected)

            Spacer(minLength: 2)

            if currentTime != nil {
                Button(t.clearReminderButton) {
                    onClear()
                }
                .buttonStyle(TactilePressButtonStyle())
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                .lineLimit(1)
                .foregroundStyle(palette.textMuted)
                .padding(.horizontal, Space.xs)
                .frame(height: Space.xxl)
                .fixedSize(horizontal: true, vertical: false)
            }

            Button(t.saveReminderButton) {
                commitParsedTime(parsedCandidate)
            }
            .buttonStyle(TactilePressButtonStyle())
            .font(.system(size: 10.5, weight: .semibold))
            .lineLimit(1)
            .foregroundStyle(isCandidateValid ? palette.onAccent : palette.textPlaceholder)
            .padding(.horizontal, Space.sm)
            .frame(height: Space.xxl)
            .background(
                RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                    .fill(isCandidateValid ? palette.accentSolid : palette.surfaceDisabledButton)
            )
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func quickTimeChips(isTodaySelected: Bool) -> some View {
        let items: [(label: String, action: () -> Void)] = if isTodaySelected {
            [("+15m", 15), ("+30m", 30), ("+1h", 60)].map { label, minutes in
                (label, {
                    let target = ReminderTime.adding(minutes: minutes, to: nowProvider(), timeZone: timeZone)
                        .normalized(relativeTo: activeDateKey)
                    onSave(target)
                })
            }
        } else {
            [("09:00", 9, 0), ("14:00", 14, 0), ("18:00", 18, 0)].map { label, hour, minute in
                (label, {
                    if let target = ReminderTime(hour: hour, minute: minute, dateKey: selectedDateKey)?
                        .normalized(relativeTo: activeDateKey) {
                        onSave(target)
                    }
                })
            }
        }

        return HStack(spacing: Space.xs) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, preset in
                Button(preset.label, action: preset.action)
                    .buttonStyle(TactilePressButtonStyle())
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                    .monospacedDigit()
                    .lineLimit(1)
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, Space.sm)
                    .frame(height: Space.xxl)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                            .fill(palette.surfaceQuickButton)
                    )
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    // MARK: - Actions & Calendar Math

    private var canGoPreviousMonth: Bool {
        guard let active = ReminderCalendarMath.yearMonth(from: activeDateKey) else { return false }
        return displayedYear > active.year || (displayedYear == active.year && displayedMonth > active.month)
    }

    private func selectDateKey(_ dateKey: String, jumpMonth: Bool) {
        let animation = DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion)
        withAnimation(animation) {
            selectedDateKey = dateKey
            if jumpMonth, let parts = ReminderCalendarMath.yearMonth(from: dateKey) {
                displayedYear = parts.year
                displayedMonth = parts.month
            }
        }
    }

    private func shiftMonth(by delta: Int) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        guard let currentFirst = cal.date(from: DateComponents(timeZone: timeZone, year: displayedYear, month: displayedMonth, day: 1)),
              let nextFirst = cal.date(byAdding: .month, value: delta, to: currentFirst) else {
            return
        }
        let comps = cal.dateComponents([.year, .month], from: nextFirst)
        guard let year = comps.year, let month = comps.month, year <= 2099 else { return }
        if delta < 0, let active = ReminderCalendarMath.yearMonth(from: activeDateKey),
           (year < active.year || (year == active.year && month < active.month)) {
            return
        }
        let animation = DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion)
        withAnimation(animation) {
            displayedYear = year
            displayedMonth = month
        }
    }

    private func stepTime(byMinutes delta: Int) {
        let currentNow = nowProvider()
        let base = ReminderTime.parseInput(timeText, defaultDateKey: selectedDateKey)
            ?? ReminderTime.adding(minutes: 15, to: currentNow, timeZone: timeZone)
        var minMinutes = 0
        if selectedDateKey == activeDateKey {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = timeZone
            let comps = cal.dateComponents([.hour, .minute], from: currentNow)
            minMinutes = min(23 * 60 + 59, (comps.hour ?? 0) * 60 + (comps.minute ?? 0) + 1)
        }
        let clamped = min(23 * 60 + 59, max(minMinutes, base.minutesSinceMidnight + delta))
        timeText = String(format: "%02d:%02d", clamped / 60, clamped % 60)
        isInputInvalid = false
    }

    private func commitParsedTime(_ parsed: ReminderTime?) {
        guard let parsed else {
            isInputInvalid = true
            onInvalidInput(t.reminderInvalidInput)
            return
        }
        if parsed.isPast(relativeTo: activeDateKey, now: nowProvider(), timeZone: timeZone) {
            isInputInvalid = true
            onInvalidInput(t.reminderPastTimeError)
            return
        }
        onSave(parsed)
    }
}
