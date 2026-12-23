import AppKit
import DayFocusCore
import SwiftUI

extension SettingsView {
    var routineTabView: some View {
        SettingsPaneContainer {
            VStack(alignment: .leading, spacing: Space.sm) {
                HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                    Text(t.sectionRoutineList)
                        .font(.system(size: DrawerTheme.Typography.bodySize, weight: .semibold))
                        .foregroundStyle(.primary)

                    Spacer()

                    if let feedback = routineApplyFeedback {
                        Text(feedback)
                            .font(.system(size: DrawerTheme.Typography.settingsCaptionSize))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .transition(.opacity)
                    }

                    Button(t.routineApplyTodayButton) {
                        let count = store.applyRoutinesToToday(markApplied: true)
                        withAnimation(DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion)) {
                            routineApplyFeedback = t.msgRoutinesApplied(count)
                        }
                    }
                    .controlSize(.small)
                    .disabled(store.routines.isEmpty)
                }
                .gridProbe("routineHeader", area: "", edge: "=routineLead<")

                VStack(spacing: 0) {
                    if store.routines.count > 6 {
                        ScrollView(.vertical) {
                            routineListContent
                        }
                        .frame(maxHeight: 240)
                    } else {
                        routineListContent
                    }

                    if !store.routines.isEmpty {
                        Divider()
                            .padding(.horizontal, Space.md)
                    }

                    routineAddRow
                        .padding(.horizontal, Space.md)
                        .padding(.vertical, Space.sm)
                }
                .background(
                    RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.11), lineWidth: 0.7)
                        )
                )

                SettingsCaptionText(t.routineDescription)
            }

            SettingsPaneDivider()

            HStack(spacing: Space.sm) {
                Text("\(t.routineFileLabel)\(t.settingsLabelColon)")
                    .font(.system(size: DrawerTheme.Typography.bodySize))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                Text(routineDisplayPath)
                    .font(.system(size: DrawerTheme.Typography.settingsFooterSize, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                    .help(store.routineFileURL.path)

                Spacer(minLength: Space.sm)

                SettingsAccentLinkButton(t.routineOpenFileHelp, fontSize: DrawerTheme.Typography.settingsFooterSize) {
                    revealRoutineInFinder()
                }
            }
            .gridProbe("routineFileRow", area: "", edge: "=routineLead<")
        }
        .onAppear { installRoutineKeyMonitor() }
        .onDisappear {
            removeRoutineKeyMonitor()
            if let id = editingRoutineID { store.releaseItem(id) }
        }
        .onChange(of: editingRoutineID) { old, new in
            if let old { store.releaseItem(old) }
            if let new { store.holdItem(new) }
        }
        .onChange(of: newRoutineText) { _, newValue in
            if routineMentionDismissedText != nil && routineMentionDismissedText != newValue {
                routineMentionDismissedText = nil
            }
            routineMentionIndex = 0
            routineMentionNavigated = false
        }
    }

    private var routineListContent: some View {
        VStack(spacing: 0) {
            ForEach(Array(store.routines.enumerated()), id: \.element.id) { index, item in
                routineRow(item, index: index, total: store.routines.count)
                    .padding(.horizontal, Space.md)
                    .padding(.vertical, Space.sm)

                if index < store.routines.count - 1 {
                    Divider()
                        .padding(.horizontal, Space.md)
                }
            }
        }
    }

    // MARK: - @ time menu for the add field

    private var routineMentionMatch: ReminderMentionMatch? {
        guard isRoutineAddFocused, routineMentionDismissedText != newRoutineText else { return nil }
        return ReminderTime.activeMention(in: newRoutineText)
    }

    private var routineMentionSuggestions: [ReminderSuggestion] {
        guard let match = routineMentionMatch else { return [] }
        return ReminderTime.suggestions(
            forQuery: match.query,
            now: store.currentNow(),
            timeZone: store.activeTimeZone,
            limit: 4
        )
    }

    private func applyRoutineSuggestion(_ suggestion: ReminderSuggestion) {
        newRoutineText = ReminderMentionHelper.removingMentionToken(from: newRoutineText)
        withAnimation(DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion)) {
            pendingRoutineReminder = suggestion.time
        }
        routineMentionIndex = 0
        routineMentionNavigated = false
        isRoutineAddFocused = true
    }

    private func installRoutineKeyMonitor() {
        guard routineKeyMonitor == nil else { return }
        routineKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let suggestions = routineMentionSuggestions
            guard !suggestions.isEmpty else { return event }
            if let editor = event.window?.firstResponder as? NSTextView, editor.hasMarkedText() {
                return event
            }
            let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
            guard mods.isEmpty else { return event }

            let count = suggestions.count
            let current = min(max(0, routineMentionIndex), count - 1)
            switch event.keyCode {
            case 123:
                routineMentionIndex = ReminderMentionHelper.nextIndex(current: current, count: count, direction: .left)
                routineMentionNavigated = true
                return nil
            case 124:
                routineMentionIndex = ReminderMentionHelper.nextIndex(current: current, count: count, direction: .right)
                routineMentionNavigated = true
                return nil
            case 125:
                routineMentionIndex = ReminderMentionHelper.nextIndex(current: current, count: count, direction: .down)
                routineMentionNavigated = true
                return nil
            case 126:
                routineMentionIndex = ReminderMentionHelper.nextIndex(current: current, count: count, direction: .up)
                routineMentionNavigated = true
                return nil
            case 36, 76:
                if routineMentionMatch?.isCompleteClockTime == true && !routineMentionNavigated {
                    return event
                }
                applyRoutineSuggestion(suggestions[current])
                return nil
            case 48:
                applyRoutineSuggestion(suggestions[current])
                return nil
            case 53:
                routineMentionDismissedText = newRoutineText
                return nil
            default:
                return event
            }
        }
    }

    private func removeRoutineKeyMonitor() {
        if let monitor = routineKeyMonitor {
            NSEvent.removeMonitor(monitor)
        }
        routineKeyMonitor = nil
    }

    private var routineAddRow: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: Space.sm) {
                Image(systemName: "plus")
                    .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .frame(width: Space.lg)

                TextField("", text: $newRoutineText, prompt: Text(t.routineAddPlaceholder))
                    .textFieldStyle(.plain)
                    .labelsHidden()
                    .font(DrawerTheme.Typography.body)
                    .focused($isRoutineAddFocused)
                    .onSubmit { addNewRoutine() }

                if let preview = CaptureParser.detectReminderPreview(newRoutineText, isTodo: true) {
                    routineTimeChip(preview)
                } else if let pending = pendingRoutineReminder {
                    Button {
                        withAnimation(DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion)) {
                            pendingRoutineReminder = nil
                        }
                    } label: {
                        HStack(spacing: Space.xs) {
                            routineTimeChip(pending)
                            Image(systemName: "xmark")
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .help(t.clearReminderButton)
                    .accessibilityLabel(t.a11yClearReminderButton)
                }
            }

            if !routineMentionSuggestions.isEmpty {
                ReminderMentionMenuView(
                    suggestions: routineMentionSuggestions,
                    selectedIndex: routineMentionIndex,
                    style: .nativeAdaptive,
                    t: t,
                    onPick: applyRoutineSuggestion
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(
            DrawerTheme.Motion.resolved(DrawerTheme.Motion.quickEase, reduceMotion: reduceMotion),
            value: routineMentionSuggestions.isEmpty
        )
    }

    private func routineTimeChip(_ time: ReminderTime) -> some View {
        let accent = settingsPalette.accent
        return HStack(spacing: Space.xs) {
            Image(systemName: "alarm.fill")
                .font(.system(size: DrawerTheme.Typography.pillSize))
            Text(time.formatted)
                .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                .monospacedDigit()
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .foregroundStyle(accent)
        .padding(.horizontal, Space.sm)
        .padding(.vertical, Space.xs)
        .background(Capsule().fill(accent.opacity(0.13)))
    }

    private func routineRow(_ item: RoutineItem, index: Int, total: Int) -> some View {
        let isEditingTime = editingReminderRoutineID == item.id

        return HoverScope { isHovered in
            HStack(spacing: Space.sm) {
                Circle()
                    .strokeBorder(Color.secondary.opacity(0.55), lineWidth: 1.2)
                    .frame(width: 12, height: 12)
                    .frame(width: Space.lg)

                if editingRoutineID == item.id {
                    TextField("", text: $editingRoutineText)
                        .textFieldStyle(.plain)
                        .labelsHidden()
                        .font(DrawerTheme.Typography.body)
                        .focused($focusedRoutineEditID, equals: item.id)
                        .onSubmit {
                            commitRoutineEdit(id: item.id)
                        }
                        .onExitCommand {
                            editingRoutineID = nil
                        }
                        .onChange(of: focusedRoutineEditID) { oldVal, newVal in
                            if oldVal == item.id && newVal != item.id && editingRoutineID == item.id {
                                commitRoutineEdit(id: item.id)
                            }
                        }
                } else {
                    Text(item.text)
                        .font(DrawerTheme.Typography.body)
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .help(item.text.count > 60 ? item.text : "")
                        .contentShape(Rectangle())
                        .onTapGesture(count: 2) {
                            beginRoutineEdit(item)
                        }
                }

                if isHovered || isEditingTime {
                    HStack(spacing: Space.sm) {
                        if total > 1 {
                            Button { store.moveRoutine(id: item.id, by: -1) } label: {
                                Image(systemName: "chevron.up")
                            }
                            .disabled(index == 0)
                            .accessibilityLabel(t.moveUpAction)

                            Button { store.moveRoutine(id: item.id, by: 1) } label: {
                                Image(systemName: "chevron.down")
                            }
                            .disabled(index == total - 1)
                            .accessibilityLabel(t.moveDownAction)
                        }

                        Button {
                            if isEditingTime { editingReminderRoutineID = nil }
                            store.removeRoutine(id: item.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .help(t.deleteHelp)
                        .accessibilityLabel(t.deleteHelp)
                    }
                    .buttonStyle(.borderless)
                    .font(.system(size: DrawerTheme.Typography.stripSize))
                    .foregroundStyle(.secondary)
                }

                Button {
                    openRoutineReminderEditor(for: item)
                } label: {
                    if let time = item.reminderTime {
                        routineTimeChip(time)
                    } else {
                        Image(systemName: "alarm")
                            .font(.system(size: DrawerTheme.Typography.bodySize))
                            .foregroundStyle(isHovered ? .secondary : .tertiary)
                            .frame(width: Space.xxl, height: Space.xl)
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
                .help(item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp)
                .accessibilityLabel(item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp)
                .popover(
                    isPresented: Binding(
                        get: { editingReminderRoutineID == item.id },
                        set: { if !$0 { editingReminderRoutineID = nil } }
                    ),
                    arrowEdge: .bottom
                ) {
                    routineReminderPopover(for: item)
                }
            }
            .contentShape(Rectangle())
        }
        .contextMenu {
            Button(t.editAction) { beginRoutineEdit(item) }
            Button(item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp) {
                openRoutineReminderEditor(for: item)
            }
            if item.reminderTime != nil {
                Button(t.clearReminderAction) {
                    store.setRoutineReminder(id: item.id, time: nil)
                }
            }
            if total > 1 {
                Divider()
                Button(t.moveUpAction) { store.moveRoutine(id: item.id, by: -1) }
                    .disabled(index == 0)
                Button(t.moveDownAction) { store.moveRoutine(id: item.id, by: 1) }
                    .disabled(index == total - 1)
            }
            Divider()
            Button(t.deleteHelp, role: .destructive) {
                if isEditingTime { editingReminderRoutineID = nil }
                store.removeRoutine(id: item.id)
            }
        }
    }

    private func beginRoutineEdit(_ item: RoutineItem) {
        editingRoutineText = item.text
        editingRoutineID = item.id
        DispatchQueue.main.async {
            focusedRoutineEditID = item.id
        }
    }

    private func commitRoutineEdit(id: UUID) {
        store.updateRoutine(id: id, text: editingRoutineText)
        editingRoutineID = nil
    }

    private func routineReminderPopover(for item: RoutineItem) -> some View {
        VStack(alignment: .leading, spacing: Space.md) {
            DatePicker("", selection: $routineReminderDraft, displayedComponents: .hourAndMinute)
                .datePickerStyle(.stepperField)
                .labelsHidden()
                .font(.system(size: DrawerTheme.Typography.bodySize).monospacedDigit())
                .environment(\.timeZone, store.activeTimeZone)

            HStack(spacing: Space.sm) {
                if item.reminderTime != nil {
                    ThemedSecondaryButton(
                        title: t.clearReminderButton,
                        compact: true,
                        isDestructive: true
                    ) {
                        store.setRoutineReminder(id: item.id, time: nil)
                        editingReminderRoutineID = nil
                    }
                }
                Spacer(minLength: Space.lg)
                ThemedPrimaryButton(title: t.saveReminderButton, compact: true) {
                    saveRoutineReminder(for: item.id)
                }
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.small)
        }
        .padding(Space.lg)
        .frame(width: DrawerTheme.Metrics.reminderPopoverWidth)
        .environment(\.drawerPalette, settingsPalette)
    }

    private func addNewRoutine() {
        if store.addRoutine(text: newRoutineText, reminderTime: pendingRoutineReminder) != nil {
            newRoutineText = ""
            pendingRoutineReminder = nil
            routineApplyFeedback = nil
        }
    }

    private func openRoutineReminderEditor(for item: RoutineItem) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = store.activeTimeZone
        let time = item.reminderTime ?? ReminderTime(hour: 9, minute: 0)!
        routineReminderDraft = cal.date(bySettingHour: time.hour, minute: time.minute, second: 0, of: store.currentNow()) ?? Date()
        editingReminderRoutineID = item.id
    }

    private func saveRoutineReminder(for id: UUID) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = store.activeTimeZone
        let comps = cal.dateComponents([.hour, .minute], from: routineReminderDraft)
        if let time = ReminderTime(hour: comps.hour ?? 9, minute: comps.minute ?? 0) {
            store.setRoutineReminder(id: id, time: time)
        }
        editingReminderRoutineID = nil
    }

    private var routineDisplayPath: String {
        abbreviateHome(store.routineFileURL.path)
    }

    private func revealRoutineInFinder() {
        let fileURL = store.routineFileURL
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            store.writeRoutinesMarkdown()
        }
        RevealInFinderHelper.reveal(fileURL: fileURL, fallbackDirectory: store.routineFolderURL)
    }
}
