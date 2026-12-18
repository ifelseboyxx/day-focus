import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    var inboxSection: some View {
        VStack(spacing: Space.sm) {
            // Stable filter bar always visible above the stream
            HStack(spacing: Space.xs) {
                ForEach(InboxFilter.allCases, id: \.self) { filter in
                    Button {
                        activeFilter = filter
                    } label: {
                        Text(t.filterLabel(filter))
                            .font(.system(size: DrawerTheme.Typography.stripSize, weight: activeFilter == filter ? .medium : .regular))
                            .foregroundStyle(activeFilter == filter ? palette.textPrimary : palette.textMuted)
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: Space.xl)
                            .background(
                                Capsule()
                                    .fill(activeFilter == filter ? palette.surfaceFilterSelected : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if !store.document.inbox.isEmpty {
                    Text(t.itemCount(visibleInboxItems.count))
                        .font(.system(size: 10.5))
                        .monospacedDigit()
                        .foregroundStyle(palette.textPlaceholder)
                        .frame(minHeight: Space.xl)
                }

                let completedCount = store.completedInboxTodoCount
                if completedCount > 0 {
                    let toggleHelp = showCompletedInbox ? t.hideCompletedHelp : t.showCompletedHelp(completedCount)
                    Button {
                        withAnimation(motion(DrawerTheme.Motion.slowEase)) {
                            showCompletedInbox.toggle()
                        }
                    } label: {
                        Image(systemName: showCompletedInbox ? "eye" : "eye.slash")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(showCompletedInbox ? palette.doneAccent.opacity(0.92) : palette.textMuted)
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: Space.xl)
                            .background(
                                Capsule()
                                    .fill(showCompletedInbox ? palette.doneAccent.opacity(0.14) : Color.clear)
                            )
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help(toggleHelp)
                    .accessibilityLabel(toggleHelp)
                    .transition(.opacity)
                }
            }

            let items = visibleInboxItems
            let scrollMaxHeight: CGFloat = if case .inbox = editingReminder {
                DrawerTheme.Metrics.inboxScrollEditingMaxHeight
            } else if editingReminder != nil {
                DrawerTheme.Metrics.inboxScrollCompactMaxHeight
            } else {
                DrawerTheme.Metrics.inboxScrollMaxHeight
            }
            if items.isEmpty {
                emptyStreamPlaceholder
            } else {
                ScrollViewReader { scrollProxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 2) {
                            ForEach(items) { item in
                                inboxRow(item)
                                    .id(item.id)
                            }
                        }
                        .padding(.vertical, 1)
                        .coordinateSpace(name: "inboxList")
                    }
                    .frame(maxHeight: scrollMaxHeight)
                    .onChange(of: lastAppendedInboxID) { _, newID in
                        guard let newID else { return }
                        withAnimation(motion(.easeOut(duration: 0.2))) {
                            scrollProxy.scrollTo(newID, anchor: .bottom)
                        }
                    }
                    .onChange(of: editingReminder) { _, newTarget in
                        guard case let .inbox(id) = newTarget else { return }
                        withAnimation(motion(.easeOut(duration: 0.2))) {
                            scrollProxy.scrollTo(id, anchor: .top)
                        }
                    }
                    .onChange(of: uiState.scrollToReminderTrigger.token) { _, _ in
                        guard let targetID = uiState.scrollToReminderTrigger.id else { return }
                        withAnimation(motion(.easeOut(duration: 0.2))) {
                            scrollProxy.scrollTo(targetID, anchor: .center)
                        }
                    }
                }
            }

            if activeMentionContext == .capture && !activeMentionSuggestions.isEmpty {
                ReminderMentionMenuView(
                    suggestions: activeMentionSuggestions,
                    selectedIndex: mentionSelectedIndex,
                    style: .darkObsidian,
                    t: t,
                    onPick: { suggestion in
                        applyMentionSuggestion(suggestion, context: .capture)
                    },
                    onDismiss: {
                        dismissActiveMention()
                    }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
            } else if editingReminder == .capture && effectiveTodoMode {
                inlineReminderEditor(
                    currentTime: pendingCaptureReminder,
                    onSave: { newTime in
                        pendingCaptureReminder = newTime
                        uiState.hasActiveDraftText = true
                        closeReminderEditor()
                    },
                    onClear: {
                        pendingCaptureReminder = nil
                        uiState.hasActiveDraftText = !captureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        closeReminderEditor()
                    },
                    onCancel: {
                        closeReminderEditor()
                    }
                )
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
            }

            captureInputDock
                .padding(.top, 2)
        }
    }

    private var captureInputDock: some View {
        let inlineCapturePreview = CaptureParser.detectReminderPreview(captureText, isTodo: effectiveTodoMode)
        let displayedCaptureReminder = effectiveTodoMode ? (inlineCapturePreview ?? pendingCaptureReminder) : nil

        return HStack(spacing: Space.sm) {
            let modeBadge = Text(effectiveTodoMode ? t.modeTodo : t.modeNote)
                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                .foregroundStyle(effectiveTodoMode ? palette.todoBadgeTint : palette.textSecondary)
                .padding(.horizontal, Space.sm)
                .frame(minHeight: Space.xl)
                .background(
                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                        .fill(effectiveTodoMode ? palette.todoBadgeFill : palette.surfacePill)
                )

            if let locked = lockedCaptureKind {
                modeBadge
                    .help(locked == .todo ? t.lockedTodoHelp : t.lockedNoteHelp)
            } else {
                Button {
                    withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                        isTodoMode.toggle()
                    }
                    focusTarget = .capture
                } label: {
                    modeBadge
                }
                .buttonStyle(.plain)
                .help(t.toggleModeHelp)
                .accessibilityLabel(t.toggleModeHelp)
            }

            TextField(
                "",
                text: $captureText,
                prompt: Text(capturePlaceholderText)
                    .foregroundStyle(palette.textPlaceholder),
                axis: .vertical
            )
            .textFieldStyle(.plain)
            .font(DrawerTheme.Typography.body)
            .foregroundStyle(palette.textPrimary)
            .lineLimit(1...4)
            .focused($focusTarget, equals: .capture)
            .onSubmit {
                submitCapture()
            }

            if let displayedCaptureReminder {
                if inlineCapturePreview == nil {
                    pendingReminderChip(
                        displayedCaptureReminder,
                        onTap: {
                            toggleReminderEditor(for: .capture, currentTime: displayedCaptureReminder)
                        },
                        onClear: {
                            withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                                pendingCaptureReminder = nil
                                if editingReminder == .capture {
                                    editingReminder = nil
                                }
                                uiState.hasActiveDraftText = !captureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            }
                        }
                    )
                } else {
                    reminderSyntaxPreviewPill(displayedCaptureReminder)
                }
            } else if effectiveTodoMode {
                Button {
                    toggleReminderEditor(for: .capture, currentTime: pendingCaptureReminder)
                } label: {
                    Image(systemName: "alarm")
                        .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                        .foregroundStyle(editingReminder == .capture ? palette.accent : palette.textDim)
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
                .fill(focusTarget == .capture ? palette.surfaceInputFocused : palette.surfaceInput)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .strokeBorder(
                            (editingReminder == .capture || (activeMentionContext == .capture && !activeMentionSuggestions.isEmpty))
                                ? palette.accent.opacity(0.45)
                                : (focusTarget == .capture ? palette.borderFocus : palette.borderCard),
                            lineWidth: 0.7
                        )
                )
        )
    }

    var visibleInboxItems: [InboxItem] {
        store.filteredInbox(activeFilter, hidingCompleted: !showCompletedInbox, keeping: lingeringDoneInboxIDs)
    }

    var emptyStreamPlaceholder: some View {
        let onlyCompletedHidden = !showCompletedInbox && !store.filteredInbox(activeFilter).isEmpty
        return Text(
            store.document.inbox.isEmpty
                ? t.emptyInboxHint
                : (onlyCompletedHidden ? t.allDoneHiddenHint : t.emptyFilterHint)
        )
        .font(DrawerTheme.Typography.caption)
        .foregroundStyle(palette.textFaint)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.xl)
    }
}
