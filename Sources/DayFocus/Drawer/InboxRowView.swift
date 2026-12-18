import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    func inboxRow(_ item: InboxItem) -> some View {
        let isHovered = hoveringInboxID == item.id
        let isEditing = editingInboxID == item.id
        let isBeingDragged = draggingInboxID == item.id
        let isConfirmingDelete = pendingDelete == .inbox(item.id)
        let isEditingReminder = editingReminder == .inbox(item.id)
        let isDue = item.kind == .todo && store.isReminderDue(inboxID: item.id)
        let isReminderDismissed = item.kind == .todo && store.isReminderDismissed(inbox: item)

        return VStack(spacing: Space.xs) {
            HStack(alignment: .center, spacing: Space.sm) {
                inboxLeadingMarker(item: item, isDue: isDue, isEditingReminder: isEditingReminder)
                inboxRowContent(item: item, isEditing: isEditing, isDue: isDue)

                if !isEditing {
                    inboxTrailingAccessory(
                        item: item,
                        isHovered: isHovered,
                        isConfirmingDelete: isConfirmingDelete,
                        isEditingReminder: isEditingReminder,
                        isDue: isDue,
                        isReminderDismissed: isReminderDismissed
                    )
                }
            }
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.sm)
            .background(
                inboxRowBackground(
                    isHovered: isHovered,
                    isEditing: isEditing,
                    isBeingDragged: isBeingDragged,
                    isConfirmingDelete: isConfirmingDelete,
                    isDue: isDue
                )
            )
            .onHover { hovering in
                hoveringInboxID = hovering ? item.id : (hoveringInboxID == item.id ? nil : hoveringInboxID)
            }
            .contextMenu {
                if !isEditing {
                    inboxContextMenu(item: item, isEditingReminder: isEditingReminder)
                }
            }

            if activeMentionContext == .editInbox(item.id) {
                editMentionPopup(context: .editInbox(item.id))
            }

            if isEditingReminder && item.kind == .todo {
                inlineReminderEditor(
                    currentTime: item.reminderTime,
                    onSave: { newTime in
                        store.setInboxReminder(id: item.id, time: newTime)
                        closeReminderEditor()
                    },
                    onClear: {
                        store.setInboxReminder(id: item.id, time: nil)
                        closeReminderEditor()
                    },
                    onCancel: {
                        closeReminderEditor()
                    }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        .scaleEffect(reduceMotion ? 1.0 : (isBeingDragged ? 1.015 : 1.0))
        .offset(y: isBeingDragged ? (inboxDragTranslationY - inboxDragAccumulatedStepY) : 0) // grid: ok live drag reorder tracking
        .zIndex(isBeingDragged ? 100 : 0)
    }

    @ViewBuilder
    private func inboxContextMenu(item: InboxItem, isEditingReminder: Bool) -> some View {
        let filtered = store.filteredInbox(activeFilter)
        let pos = filtered.firstIndex(where: { $0.id == item.id })

        if item.kind == .todo {
            Button(t.a11yTodoCheck(item.text, isDone: item.isDone)) {
                if isEditingReminder { closeReminderEditor() }
                store.toggleInboxTodo(item.id)
                let isNowDone = store.document.inbox.first(where: { $0.id == item.id })?.isDone == true
                if !isNowDone {
                    cancelLingerHide(for: item.id)
                } else if !showCompletedInbox {
                    lingerThenHideCompleted(item.id)
                }
            }
        }
        Button(t.pinToBig3Help) {
            if isEditingReminder { closeReminderEditor() }
            _ = store.pinInboxItemToBig3(item.id)
        }
        Button(item.kind == .note ? t.toTodoAction : t.toNoteAction) {
            if item.kind == .note {
                store.convertNoteToTodo(item.id)
            } else {
                store.convertTodoToNote(item.id)
            }
        }
        Divider()
        Button(t.editAction) {
            disarmDelete()
            closeReminderEditor()
            editingInboxText = item.text
            editingInboxID = item.id
            focusTarget = .editInbox(item.id)
        }
        if item.kind == .todo && !item.isDone {
            Button(item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp) {
                toggleReminderEditor(for: .inbox(item.id), currentTime: item.reminderTime)
            }
            if item.reminderTime != nil {
                Button(t.clearReminderAction) {
                    store.setInboxReminder(id: item.id, time: nil)
                }
            }
        }
        if let pos, filtered.count > 1 {
            Divider()
            Button(t.moveUpAction) {
                store.moveInboxItem(id: item.id, by: -1, within: activeFilter)
            }
            .disabled(pos == 0)
            Button(t.moveDownAction) {
                store.moveInboxItem(id: item.id, by: 1, within: activeFilter)
            }
            .disabled(pos >= filtered.count - 1)
        }
        Divider()
        Button(t.copyHelp) {
            copyToClipboard(item.text)
        }
        Button(t.deleteHelp, role: .destructive) {
            if isEditingReminder { closeReminderEditor() }
            store.deleteInboxItem(item.id)
        }
    }

    @ViewBuilder
    private func inboxLeadingMarker(item: InboxItem, isDue: Bool, isEditingReminder: Bool) -> some View {
        if item.kind == .todo {
            CompletionCheckboxView(
                isDone: item.isDone,
                isFocused: false,
                isDue: isDue,
                size: 16,
                accessibilityLabel: t.a11yTodoCheck(item.text, isDone: item.isDone)
            ) {
                withAnimation(motion(DrawerTheme.Motion.snappySpring)) {
                    if isEditingReminder { closeReminderEditor() }
                    store.toggleInboxTodo(item.id)
                }
                let isNowDone = store.document.inbox.first(where: { $0.id == item.id })?.isDone == true
                if !isNowDone {
                    cancelLingerHide(for: item.id)
                } else if !showCompletedInbox {
                    lingerThenHideCompleted(item.id)
                }
            }
        } else {
            RoundedRectangle(cornerRadius: 2)
                .fill(palette.noteSlate.opacity(0.70))
                .frame(width: 2, height: Space.md)
                .frame(width: Space.xxl, height: Space.xxl)
        }
    }

    @ViewBuilder
    private func inboxRowContent(item: InboxItem, isEditing: Bool, isDue: Bool) -> some View {
        if isEditing {
            TextField("", text: $editingInboxText, axis: .vertical)
                .textFieldStyle(.plain)
                .font(DrawerTheme.Typography.body)
                .foregroundStyle(palette.textStrong)
                .lineLimit(1...5)
                .focused($focusTarget, equals: .editInbox(item.id))
                .onSubmit {
                    store.updateInboxText(item.id, text: editingInboxText)
                    editingInboxID = nil
                    focusTarget = .capture
                }
        } else {
            Text(item.text)
                .font(.system(size: DrawerTheme.Typography.bodySize, weight: isDue ? .medium : .regular))
                .foregroundStyle(
                    item.isDone
                        ? palette.textDim
                        : (isDue ? palette.textStrong : palette.textBody)
                )
                .strikethrough(item.isDone, color: palette.strikethrough)
                .lineSpacing(2)
                .lineLimit(4)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .help(item.text.count > 90 ? item.text : "")
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    disarmDelete()
                    closeReminderEditor()
                    editingInboxText = item.text
                    editingInboxID = item.id
                    focusTarget = .editInbox(item.id)
                }
                .gesture(
                    DragGesture(minimumDistance: 5, coordinateSpace: .named("inboxList"))
                        .onChanged { value in
                            handleInboxDragChanged(itemID: item.id, value: value)
                        }
                        .onEnded { _ in
                            handleInboxDragEnded()
                        }
                )
        }
    }

    @ViewBuilder
    private func inboxTrailingAccessory(
        item: InboxItem,
        isHovered: Bool,
        isConfirmingDelete: Bool,
        isEditingReminder: Bool,
        isDue: Bool,
        isReminderDismissed: Bool
    ) -> some View {
        if isConfirmingDelete {
            inlineDeleteConfirmation(
                confirmLabel: t.confirmDeleteButton,
                onConfirm: {
                    disarmDelete()
                    if isEditingReminder { closeReminderEditor() }
                    withAnimation(motion(.easeOut(duration: 0.16))) {
                        store.deleteInboxItem(item.id)
                    }
                },
                onCancel: {
                    disarmDelete()
                }
            )
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .trailing)))
        } else if isHovered && draggingInboxID == nil {
            inboxHoverActions(item: item, isDue: isDue, isEditingReminder: isEditingReminder)
        } else if item.kind == .todo, !item.isDone, isDue, let reminder = item.reminderTime {
            dueReminderBadge(
                time: reminder,
                onEdit: { toggleReminderEditor(for: .inbox(item.id), currentTime: reminder) },
                onDismiss: {
                    withAnimation(motion(DrawerTheme.Motion.mediumEase)) {
                        store.dismissReminder(inboxID: item.id)
                    }
                }
            )
        } else if item.kind == .todo, !item.isDone, let reminder = item.reminderTime {
            scheduledReminderPill(
                time: reminder,
                isDismissed: isReminderDismissed,
                onTap: { toggleReminderEditor(for: .inbox(item.id), currentTime: reminder) }
            )
        } else {
            Text(DateKeyFormatter.timeString(for: item.createdAt, timeZone: store.activeTimeZone))
                .font(.system(size: 10.5))
                .monospacedDigit()
                .foregroundStyle(palette.textFaint)
                .frame(minHeight: Space.xl)
        }
    }

    private func inboxHoverActions(item: InboxItem, isDue: Bool, isEditingReminder: Bool) -> some View {
        let reminderHelp = item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp
        return HStack(spacing: Space.xs) {
            if item.kind == .todo && !item.isDone {
                if isDue {
                    Button {
                        withAnimation(motion(DrawerTheme.Motion.mediumEase)) {
                            store.dismissReminder(inboxID: item.id)
                        }
                    } label: {
                        HStack(spacing: Space.xs) {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            Text(t.dismissReminderButton)
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(palette.alertRed)
                        .padding(.horizontal, Space.sm)
                        .frame(minHeight: Space.xl)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.alertRed.opacity(0.16)))
                    }
                    .buttonStyle(.plain)
                    .help(t.dismissReminderHelp)
                    .accessibilityLabel(t.dismissReminderHelp)
                }

                Button {
                    toggleReminderEditor(for: .inbox(item.id), currentTime: item.reminderTime)
                } label: {
                    Image(systemName: item.reminderTime != nil ? "alarm.fill" : "clock")
                        .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                        .foregroundStyle(
                            isDue
                                ? palette.alertRed
                                : (item.reminderTime != nil ? palette.accent.opacity(0.92) : palette.textSecondary)
                        )
                        .frame(width: Space.xl, height: Space.xl)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.xs)
                                .fill(
                                    isDue
                                        ? palette.alertRed.opacity(0.15)
                                        : ((isEditingReminder || item.reminderTime != nil)
                                            ? palette.accent.opacity(0.14)
                                            : palette.surfaceChip)
                                )
                        )
                }
                .buttonStyle(.plain)
                .help(reminderHelp)
                .accessibilityLabel(reminderHelp)
            }

            Button {
                if isEditingReminder { closeReminderEditor() }
                withAnimation(motion(DrawerTheme.Motion.panelSpring)) {
                    _ = store.pinInboxItemToBig3(item.id)
                }
            } label: {
                HStack(spacing: Space.xs) {
                    Image(systemName: "pin.fill")
                        .font(.system(size: DrawerTheme.Typography.pillSize))
                    Text(t.focusPinButton)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(palette.accent)
                .padding(.horizontal, Space.sm)
                .frame(minHeight: Space.xl)
                .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.accent.opacity(0.13)))
            }
            .buttonStyle(.plain)
            .help(t.pinToBig3Help)
            .accessibilityLabel(t.pinToBig3Help)

            if item.kind == .note {
                Button {
                    store.convertNoteToTodo(item.id)
                } label: {
                    Text(t.toTodoAction)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, Space.sm)
                        .frame(minHeight: Space.xl)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.surfaceChip))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.toTodoAction)
            }

            Button {
                disarmDelete()
                closeReminderEditor()
                editingInboxText = item.text
                editingInboxID = item.id
                focusTarget = .editInbox(item.id)
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: DrawerTheme.Typography.microSize))
                    .foregroundStyle(palette.textMuted)
                    .frame(width: Space.xl, height: Space.xl)
            }
            .buttonStyle(.plain)
            .help(t.editHelp)
            .accessibilityLabel(t.editHelp)

            Button {
                armDelete(.inbox(item.id))
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                    .foregroundStyle(palette.textMuted)
                    .frame(width: Space.xl, height: Space.xl)
            }
            .buttonStyle(.plain)
            .help(t.deleteHelp)
            .accessibilityLabel(t.deleteHelp)
        }
    }

    private func inboxRowBackground(
        isHovered: Bool,
        isEditing: Bool,
        isBeingDragged: Bool,
        isConfirmingDelete: Bool,
        isDue: Bool
    ) -> some View {
        let fillColor: Color = if isBeingDragged {
            palette.dragCardFill
        } else if isConfirmingDelete {
            palette.deleteRed.opacity(0.08)
        } else if isDue {
            palette.alertRed.opacity(isHovered ? 0.13 : 0.09)
        } else if isHovered || isEditing {
            palette.surfaceSubtleHover
        } else {
            Color.clear
        }

        let borderColor: Color = if isBeingDragged {
            palette.borderDrag
        } else if isConfirmingDelete {
            palette.deleteRed.opacity(0.40)
        } else if isDue {
            palette.alertRed.opacity(0.48)
        } else if isEditing {
            palette.borderFocus
        } else {
            Color.clear
        }

        let borderWidth: CGFloat = (isBeingDragged || isConfirmingDelete || isDue) ? 0.85 : 0.6
        return RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            )
    }
}
