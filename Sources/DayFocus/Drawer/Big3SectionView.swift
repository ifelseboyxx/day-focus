import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    var big3Section: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(spacing: Space.sm) {
                Text(t.focusSectionTitle)
                    .font(DrawerTheme.Typography.sectionLabel)
                    .tracking(DrawerTheme.Typography.sectionTracking)
                    .foregroundStyle(palette.accent.opacity(0.92))

                if !store.document.big3Items.isEmpty {
                    Text("\(store.completedBig3Count) / \(store.activeBig3Count)")
                        .font(.system(size: 10.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(palette.textDim)
                }

                Spacer()

                if store.document.big3Items.isEmpty, !store.previousDayBig3Candidates.isEmpty {
                    Button {
                        withAnimation(motion(DrawerTheme.Motion.panelSpring)) {
                            _ = store.fillBig3FromPreviousDay()
                        }
                    } label: {
                        HStack(spacing: Space.xs) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            Text(t.useYesterdayBig3(store.previousDayBig3Candidates.count))
                                .font(.system(size: 10.5, weight: .medium))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(palette.accent.opacity(0.94))
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, Space.xs)
                        .background(Capsule().fill(palette.accent.opacity(0.13)))
                    }
                    .buttonStyle(.plain)
                    .help(t.useYesterdayHelp)
                    .accessibilityLabel(t.useYesterdayHelp)
                }

                if !store.document.big3Items.isEmpty && store.canAddBig3 {
                    Button {
                        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                            isAddingBig3Inline.toggle()
                            if !isAddingBig3Inline && editingReminder == .newBig3 {
                                editingReminder = nil
                            }
                        }
                        if isAddingBig3Inline {
                            focusTarget = .newBig3
                        } else if focusTarget == .newBig3 || focusTarget == .reminderInput {
                            focusTarget = .capture
                        }
                    } label: {
                        Image(systemName: isAddingBig3Inline ? "minus" : "plus")
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            .foregroundStyle(palette.textMuted)
                            .frame(width: Space.xl, height: Space.xl)
                            .background(Circle().fill(palette.surfaceQuickButton))
                    }
                    .buttonStyle(.plain)
                    .help(t.addBig3Help)
                    .accessibilityLabel(t.a11yAddBig3Button)
                }
            }

            if store.document.big3Items.isEmpty {
                big3QuickAddRow(placeholder: t.big3StarterPlaceholder)
            } else {
                VStack(spacing: Space.xs) {
                    ForEach(Array(store.document.big3Items.enumerated()), id: \.element.id) { index, item in
                        big3ItemRow(item: item, index: index)
                    }

                    if isAddingBig3Inline && store.canAddBig3 {
                        big3QuickAddRow(placeholder: t.big3AddPlaceholder)
                            .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                    }
                }
                .coordinateSpace(name: "big3List")
            }
        }
    }

    func big3QuickAddRow(placeholder: String) -> some View {
        let inlinePreview = CaptureParser.detectReminderPreview(newBig3Text, isTodo: true)
        let displayedReminder = inlinePreview ?? pendingBig3Reminder
        let showBig3Mention = activeMentionContext == .big3 && !activeMentionSuggestions.isEmpty

        return VStack(spacing: Space.sm) {
            HStack(spacing: Space.sm) {
                Image(systemName: "sparkle")
                    .font(.system(size: DrawerTheme.Typography.pillSize))
                    .foregroundStyle(palette.accent.opacity(0.65))
                    .frame(width: Space.lg, height: Space.xl)

                TextField(
                    "",
                    text: $newBig3Text,
                    prompt: Text(placeholder).foregroundStyle(palette.textPlaceholder)
                )
                .textFieldStyle(.plain)
                .font(DrawerTheme.Typography.compactBody)
                .foregroundStyle(palette.textPrimary)
                .focused($focusTarget, equals: .newBig3)
                .onSubmit {
                    if store.addBig3(text: newBig3Text, reminderTime: pendingBig3Reminder) {
                        newBig3Text = ""
                        pendingBig3Reminder = nil
                        dismissedBig3MentionText = nil
                        if editingReminder == .newBig3 {
                            editingReminder = nil
                        }
                        isAddingBig3Inline = false
                        focusTarget = .capture
                    }
                }

                if let displayedReminder {
                    if inlinePreview == nil {
                        pendingReminderChip(
                            displayedReminder,
                            onTap: {
                                toggleReminderEditor(for: .newBig3, currentTime: displayedReminder)
                            },
                            onClear: {
                                withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                                    pendingBig3Reminder = nil
                                    if editingReminder == .newBig3 {
                                        editingReminder = nil
                                    }
                                }
                            }
                        )
                    } else {
                        reminderSyntaxPreviewPill(displayedReminder)
                    }
                } else {
                    Button {
                        toggleReminderEditor(for: .newBig3, currentTime: pendingBig3Reminder)
                    } label: {
                        Image(systemName: "alarm")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(editingReminder == .newBig3 ? palette.accent : palette.textDim)
                            .frame(width: Space.xl, height: Space.xl)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(t.setReminderHelp)
                    .accessibilityLabel(t.setReminderHelp)
                }
            }
            .padding(.horizontal, Space.md)
            .padding(.vertical, Space.sm)
            .background(
                RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    .fill(palette.surfaceInput)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                            .strokeBorder(
                                (editingReminder == .newBig3 || focusTarget == .newBig3)
                                    ? palette.accent.opacity(0.45)
                                    : palette.borderCard,
                                lineWidth: 0.6
                            )
                    )
            )

            if showBig3Mention {
                ReminderMentionMenuView(
                    suggestions: activeMentionSuggestions,
                    selectedIndex: mentionSelectedIndex,
                    style: .darkObsidian,
                    t: t,
                    onPick: { suggestion in
                        applyMentionSuggestion(suggestion, context: .big3)
                    },
                    onDismiss: {
                        dismissActiveMention()
                    }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            } else if editingReminder == .newBig3 {
                inlineReminderEditor(
                    currentTime: pendingBig3Reminder,
                    onSave: { newTime in
                        pendingBig3Reminder = newTime
                        closeReminderEditor()
                    },
                    onClear: {
                        pendingBig3Reminder = nil
                        closeReminderEditor()
                    },
                    onCancel: {
                        closeReminderEditor()
                    }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}
