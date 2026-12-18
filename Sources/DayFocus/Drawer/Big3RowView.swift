import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    func big3ItemRow(item: Big3Item, index: Int) -> some View {
        let isHovered = hoveringBig3ID == item.id
        let isBeingDragged = draggingBig3ID == item.id
        let isConfirmingDelete = pendingDelete == .big3(item.id)
        let isEditingReminder = editingReminder == .big3(item.id)
        let isDue = store.isReminderDue(big3ID: item.id)
        let isReminderDismissed = store.isReminderDismissed(big3: item)
        let totalCount = store.document.big3Items.count

        return VStack(spacing: Space.xs) {
            HStack(spacing: Space.sm) {
                Text("0\(index + 1)")
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(isDue ? DrawerTheme.Colors.alertRed.opacity(0.88) : DrawerTheme.Colors.accentViolet.opacity(0.56))
                    .frame(width: Space.lg, height: Space.xl)

                CompletionCheckboxView(
                    isDone: item.isDone,
                    isFocused: item.isFocused && !item.isDone,
                    isDue: isDue,
                    size: Space.lg,
                    accessibilityLabel: t.a11yBig3Check(item.text, isDone: item.isDone)
                ) {
                    withAnimation(motion(DrawerTheme.Motion.snappySpring)) {
                        if isEditingReminder { closeReminderEditor() }
                        let completed = store.toggleBig3(id: item.id)
                        if completed { performCompletionFeedback() }
                    }
                }

                big3ItemTitle(item: item, isDue: isDue)

                if editingBig3ID != item.id {
                    big3TrailingAccessory(
                        item: item,
                        isHovered: isHovered,
                        isConfirmingDelete: isConfirmingDelete,
                        isEditingReminder: isEditingReminder,
                        isDue: isDue,
                        isReminderDismissed: isReminderDismissed
                    )
                }
            }
            .padding(.horizontal, Space.md)
            .padding(.vertical, Space.sm)
            .background(
                big3RowBackground(
                    item: item,
                    isBeingDragged: isBeingDragged,
                    isConfirmingDelete: isConfirmingDelete,
                    isDue: isDue,
                    isHovered: isHovered
                )
            )
            .onHover { hovering in
                hoveringBig3ID = hovering ? item.id : (hoveringBig3ID == item.id ? nil : hoveringBig3ID)
            }
            .contextMenu {
                if editingBig3ID != item.id {
                    big3ContextMenu(item: item, index: index, totalCount: totalCount, isEditingReminder: isEditingReminder)
                }
            }

            if activeMentionContext == .editBig3(item.id) {
                editMentionPopup(context: .editBig3(item.id))
            }

            if isEditingReminder {
                inlineReminderEditor(
                    currentTime: item.reminderTime,
                    onSave: { newTime in
                        store.setBig3Reminder(id: item.id, time: newTime)
                        closeReminderEditor()
                    },
                    onClear: {
                        store.setBig3Reminder(id: item.id, time: nil)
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
        .offset(y: isBeingDragged ? (big3DragTranslationY - big3DragAccumulatedStepY) : 0) // grid: ok live drag reorder tracking
        .zIndex(isBeingDragged ? 100 : 0)
    }

    @ViewBuilder
    private func big3ContextMenu(
        item: Big3Item,
        index: Int,
        totalCount: Int,
        isEditingReminder: Bool
    ) -> some View {
        Button(t.a11yBig3Check(item.text, isDone: item.isDone)) {
            if isEditingReminder { closeReminderEditor() }
            let completed = store.toggleBig3(id: item.id)
            if completed { performCompletionFeedback() }
        }
        if !item.isDone {
            Button(item.isFocused ? t.cancelFocusHelp : t.focusOnItemHelp) {
                _ = store.toggleBig3Focus(id: item.id)
            }
        }
        Divider()
        Button(t.editAction) {
            disarmDelete()
            closeReminderEditor()
            editingBig3Text = item.text
            editingBig3ID = item.id
            focusTarget = .editBig3(item.id)
        }
        if !item.isDone {
            Button(item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp) {
                toggleReminderEditor(for: .big3(item.id), currentTime: item.reminderTime)
            }
            if item.reminderTime != nil {
                Button(t.clearReminderAction) {
                    store.setBig3Reminder(id: item.id, time: nil)
                }
            }
        }
        if totalCount > 1 {
            Divider()
            Button(t.moveUpAction) { store.moveBig3(id: item.id, by: -1) }
                .disabled(index == 0)
            Button(t.moveDownAction) { store.moveBig3(id: item.id, by: 1) }
                .disabled(index >= totalCount - 1)
        }
        Divider()
        Button(t.unpinToInboxHelp) {
            if isEditingReminder { closeReminderEditor() }
            store.unpinBig3ToInbox(id: item.id)
        }
        Button(t.copyHelp) {
            copyToClipboard(item.text)
        }
        Divider()
        Button(t.deleteHelp, role: .destructive) {
            if isEditingReminder { closeReminderEditor() }
            store.removeBig3(id: item.id)
        }
    }

    @ViewBuilder
    private func big3ItemTitle(item: Big3Item, isDue: Bool) -> some View {
        if editingBig3ID == item.id {
            TextField("", text: $editingBig3Text)
                .textFieldStyle(.plain)
                .font(DrawerTheme.Typography.body)
                .foregroundStyle(DrawerTheme.Colors.textPrimary)
                .focused($focusTarget, equals: .editBig3(item.id))
                .onSubmit {
                    store.updateBig3(id: item.id, text: editingBig3Text)
                    editingBig3ID = nil
                    focusTarget = .capture
                }
        } else {
            Text(item.text)
                .font(.system(size: DrawerTheme.Typography.bodySize, weight: (isDue || (item.isFocused && !item.isDone)) ? .medium : .regular))
                .foregroundStyle(
                    item.isDone
                        ? DrawerTheme.Colors.textDim
                        : (isDue ? Color.white.opacity(0.97) : (item.isFocused ? DrawerTheme.Colors.accentViolet : Color.white.opacity(0.93)))
                )
                .strikethrough(item.isDone, color: Color.white.opacity(0.28))
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture(count: 2) {
                    disarmDelete()
                    closeReminderEditor()
                    editingBig3Text = item.text
                    editingBig3ID = item.id
                    focusTarget = .editBig3(item.id)
                }
                .gesture(
                    DragGesture(minimumDistance: 5, coordinateSpace: .named("big3List"))
                        .onChanged { value in
                            handleBig3DragChanged(itemID: item.id, value: value)
                        }
                        .onEnded { _ in
                            handleBig3DragEnded()
                        }
                )
        }
    }

    @ViewBuilder
    private func big3TrailingAccessory(
        item: Big3Item,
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
                        store.removeBig3(id: item.id)
                    }
                },
                onCancel: {
                    disarmDelete()
                }
            )
            .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .trailing)))
        } else if isHovered && draggingBig3ID == nil {
            big3HoverActions(item: item, isDue: isDue, isEditingReminder: isEditingReminder)
                .transition(.opacity)
        } else if !item.isDone && isDue, let reminder = item.reminderTime {
            dueReminderBadge(
                time: reminder,
                onEdit: { toggleReminderEditor(for: .big3(item.id), currentTime: reminder) },
                onDismiss: {
                    withAnimation(motion(DrawerTheme.Motion.mediumEase)) {
                        store.dismissReminder(big3ID: item.id)
                    }
                }
            )
            .transition(.opacity)
        } else if !item.isDone, let reminder = item.reminderTime {
            HStack(spacing: Space.xs) {
                if item.isFocused {
                    Circle()
                        .fill(DrawerTheme.Colors.accentViolet)
                        .frame(width: DrawerTheme.Metrics.ambientDotSize, height: DrawerTheme.Metrics.ambientDotSize)
                        .shadow(color: DrawerTheme.Colors.accentViolet.opacity(0.85), radius: 3.5)
                }
                scheduledReminderPill(
                    time: reminder,
                    isDismissed: isReminderDismissed,
                    onTap: { toggleReminderEditor(for: .big3(item.id), currentTime: reminder) }
                )
            }
            .transition(.opacity)
        } else if item.isFocused && !item.isDone {
            HStack(spacing: Space.xs) {
                Circle()
                    .fill(DrawerTheme.Colors.accentViolet)
                    .frame(width: DrawerTheme.Metrics.ambientDotSize, height: DrawerTheme.Metrics.ambientDotSize)
                    .shadow(color: DrawerTheme.Colors.accentViolet.opacity(0.85), radius: 3.5)
                Text(t.inFocusBadge)
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                    .foregroundStyle(DrawerTheme.Colors.accentViolet.opacity(0.92))
            }
            .padding(.horizontal, Space.sm)
            .padding(.vertical, 2)
            .background(Capsule().fill(DrawerTheme.Colors.accentViolet.opacity(0.12)))
            .transition(.opacity)
        }
    }

    private func big3HoverActions(item: Big3Item, isDue: Bool, isEditingReminder: Bool) -> some View {
        let reminderHelp = item.reminderTime != nil ? t.editReminderHelp : t.setReminderHelp
        let focusHelp = item.isFocused ? t.cancelFocusHelp : t.focusOnItemHelp

        return HStack(spacing: Space.xs) {
            if !item.isDone {
                if isDue {
                    Button {
                        withAnimation(motion(DrawerTheme.Motion.mediumEase)) {
                            store.dismissReminder(big3ID: item.id)
                        }
                    } label: {
                        HStack(spacing: Space.xs) {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            Text(t.dismissReminderButton)
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        }
                        .foregroundStyle(DrawerTheme.Colors.alertRed)
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(DrawerTheme.Colors.alertRed.opacity(0.18)))
                    }
                    .buttonStyle(.plain)
                    .help(t.dismissReminderHelp)
                    .accessibilityLabel(t.dismissReminderHelp)
                }

                Button {
                    toggleReminderEditor(for: .big3(item.id), currentTime: item.reminderTime)
                } label: {
                    Image(systemName: item.reminderTime != nil ? "alarm.fill" : "clock")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(
                            isDue
                                ? DrawerTheme.Colors.alertRed
                                : (item.reminderTime != nil ? DrawerTheme.Colors.alertRed.opacity(0.82) : Color.white.opacity(0.58))
                        )
                        .frame(width: Space.xl, height: Space.xl)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.xs)
                                .fill(
                                    (isEditingReminder || item.reminderTime != nil)
                                        ? DrawerTheme.Colors.alertRed.opacity(0.16)
                                        : Color.white.opacity(DrawerTheme.Colors.surfaceChipOpacity)
                                )
                        )
                }
                .buttonStyle(.plain)
                .help(reminderHelp)
                .accessibilityLabel(reminderHelp)

                Button {
                    withAnimation(motion(DrawerTheme.Motion.snappySpring)) {
                        _ = store.toggleBig3Focus(id: item.id)
                    }
                } label: {
                    Image(systemName: "scope")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(item.isFocused ? DrawerTheme.Colors.accentViolet : Color.white.opacity(0.58))
                        .frame(width: Space.xl, height: Space.xl)
                        .background(
                            RoundedRectangle(cornerRadius: Radius.xs)
                                .fill(
                                    item.isFocused
                                        ? DrawerTheme.Colors.accentViolet.opacity(0.18)
                                        : Color.white.opacity(DrawerTheme.Colors.surfaceChipOpacity)
                                )
                        )
                }
                .buttonStyle(.plain)
                .help(focusHelp)
                .accessibilityLabel(focusHelp)
            }

            Button {
                if isEditingReminder { closeReminderEditor() }
                withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
                    store.unpinBig3ToInbox(id: item.id)
                }
            } label: {
                Image(systemName: "pin.slash")
                    .font(.system(size: DrawerTheme.Typography.pillSize))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .frame(width: Space.xl, height: Space.xl)
                    .background(RoundedRectangle(cornerRadius: Radius.xs).fill(Color.white.opacity(DrawerTheme.Colors.surfaceChipOpacity)))
            }
            .buttonStyle(.plain)
            .help(t.unpinToInboxHelp)
            .accessibilityLabel(t.unpinToInboxHelp)

            Button {
                armDelete(.big3(item.id))
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                    .foregroundStyle(DrawerTheme.Colors.textMuted)
                    .frame(width: Space.xl, height: Space.xl)
            }
            .buttonStyle(.plain)
            .help(t.removeHelp)
            .accessibilityLabel(t.removeHelp)
        }
    }

    private func big3RowBackground(
        item: Big3Item,
        isBeingDragged: Bool,
        isConfirmingDelete: Bool,
        isDue: Bool,
        isHovered: Bool
    ) -> some View {
        let isFocusedActive = item.isFocused && !item.isDone
        let fillColor: Color = if isBeingDragged {
            DrawerTheme.Colors.dragCardFill
        } else if isConfirmingDelete {
            DrawerTheme.Colors.deleteRed.opacity(0.09)
        } else if isDue {
            DrawerTheme.Colors.alertRed.opacity(isHovered ? 0.14 : 0.10)
        } else if isFocusedActive {
            DrawerTheme.Colors.accentViolet.opacity(isHovered ? 0.11 : 0.08)
        } else {
            Color.white.opacity(isHovered ? DrawerTheme.Colors.surfaceCardHoverOpacity : DrawerTheme.Colors.surfaceCardOpacity)
        }

        let borderColor: Color = if isBeingDragged {
            DrawerTheme.Colors.accentViolet.opacity(0.55)
        } else if isConfirmingDelete {
            DrawerTheme.Colors.deleteRed.opacity(0.42)
        } else if isDue {
            DrawerTheme.Colors.alertRed.opacity(0.50)
        } else if isFocusedActive {
            DrawerTheme.Colors.accentViolet.opacity(0.38)
        } else {
            Color.white.opacity(isHovered ? DrawerTheme.Colors.borderHoverOpacity : DrawerTheme.Colors.borderSubtleOpacity)
        }

        let borderWidth: CGFloat = (isBeingDragged || isConfirmingDelete || isDue || isFocusedActive) ? 0.9 : 0.5
        return RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            )
    }
}
