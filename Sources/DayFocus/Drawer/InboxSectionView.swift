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
                            .foregroundStyle(activeFilter == filter ? Color.white.opacity(0.92) : DrawerTheme.Colors.textMuted)
                            .padding(.horizontal, Space.sm)
                            .padding(.vertical, Space.xs)
                            .background(
                                Capsule()
                                    .fill(activeFilter == filter ? Color.white.opacity(DrawerTheme.Colors.surfaceFilterSelectedOpacity) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if !store.document.inbox.isEmpty {
                    Text(t.itemCount(visibleInboxItems.count))
                        .font(.system(size: 10.5))
                        .monospacedDigit()
                        .foregroundStyle(DrawerTheme.Colors.textPlaceholder)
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
                            .foregroundStyle(showCompletedInbox ? DrawerTheme.Colors.doneViolet.opacity(0.85) : DrawerTheme.Colors.textMuted)
                            .padding(.horizontal, Space.sm)
                            .padding(.vertical, Space.xs)
                            .background(
                                Capsule()
                                    .fill(showCompletedInbox ? DrawerTheme.Colors.doneViolet.opacity(0.12) : Color.clear)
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
                    .frame(maxHeight: DrawerTheme.Metrics.inboxScrollMaxHeight)
                    .onChange(of: lastAppendedInboxID) { _, newID in
                        guard let newID else { return }
                        withAnimation(motion(.easeOut(duration: 0.2))) {
                            scrollProxy.scrollTo(newID, anchor: .bottom)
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
                .padding(.bottom, -Space.xs)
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
                .foregroundStyle(effectiveTodoMode ? DrawerTheme.Colors.todoBadgeTint : DrawerTheme.Colors.textSecondary)
                .padding(.horizontal, Space.sm)
                .padding(.vertical, Space.xs)
                .background(
                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                        .fill(effectiveTodoMode ? DrawerTheme.Colors.todoBadgeFill : Color.white.opacity(DrawerTheme.Colors.surfacePillOpacity))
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
                    .foregroundStyle(DrawerTheme.Colors.textPlaceholder),
                axis: .vertical
            )
            .textFieldStyle(.plain)
            .font(DrawerTheme.Typography.body)
            .foregroundStyle(DrawerTheme.Colors.textPrimary)
            .lineLimit(1...4)
            .focused($focusTarget, equals: .capture)
            .onSubmit {
                submitCapture()
            }

            if let displayedCaptureReminder {
                if inlineCapturePreview == nil {
                    pendingReminderChip(displayedCaptureReminder) {
                        withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                            pendingCaptureReminder = nil
                            uiState.hasActiveDraftText = !captureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        }
                    }
                } else {
                    reminderSyntaxPreviewPill(displayedCaptureReminder)
                }
            } else if effectiveTodoMode {
                Button {
                    focusTarget = .capture
                    withAnimation(motion(DrawerTheme.Motion.chipSpring)) {
                        manualCaptureMentionOpen.toggle()
                    }
                } label: {
                    Image(systemName: "alarm")
                        .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                        .foregroundStyle(manualCaptureMentionOpen ? DrawerTheme.Colors.alertRed : DrawerTheme.Colors.textDim)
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
                .fill(
                    Color.white.opacity(
                        focusTarget == .capture
                            ? DrawerTheme.Colors.surfaceInputFocusedOpacity
                            : DrawerTheme.Colors.surfaceInputOpacity
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .strokeBorder(
                            (activeMentionContext == .capture && !activeMentionSuggestions.isEmpty)
                                ? DrawerTheme.Colors.alertRed.opacity(0.36)
                                : Color.white.opacity(focusTarget == .capture ? DrawerTheme.Colors.borderFocusOpacity : 0.085),
                            lineWidth: 0.6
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
        .foregroundStyle(DrawerTheme.Colors.textFaint)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.xl)
    }
}
