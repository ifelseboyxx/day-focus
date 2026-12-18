import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    // MARK: - Top Bezel Header

    var bezelHeader: some View {
        let inDetail = uiState.showArchiveView && uiState.selectedArchiveDateKey != nil
        let archiveHelp = inDetail ? t.archiveListTitle : (uiState.showArchiveView ? t.backToToday : t.openArchiveHelp)
        let pinHelp = uiState.isPinned ? t.unpinHelp : t.pinHelp

        return HStack(spacing: Space.sm) {
            Button {
                withAnimation(motion(DrawerTheme.Motion.interactiveSpring)) {
                    if inDetail {
                        uiState.selectedArchiveDateKey = nil
                    } else {
                        uiState.showArchiveView.toggle()
                        if !uiState.showArchiveView {
                            uiState.selectedArchiveDateKey = nil
                            syncedArchiveItemIDs.removeAll()
                        }
                    }
                }
            } label: {
                HStack(spacing: Space.xs) {
                    Image(systemName: uiState.showArchiveView ? "chevron.left" : "calendar")
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(uiState.showArchiveView ? palette.accent : palette.textSecondary)
                    Text(
                        inDetail
                            ? t.archiveListTitle
                            : (uiState.showArchiveView ? t.backToToday : t.headerDate(for: Date(), timeZone: store.activeTimeZone))
                    )
                    .font(.system(size: DrawerTheme.Typography.headerDateSize, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                }
                .padding(.horizontal, uiState.showArchiveView ? Space.sm : 0)
                .padding(.vertical, Space.xs)
                .background(
                    RoundedRectangle(cornerRadius: Radius.xs, style: .continuous)
                        .fill(uiState.showArchiveView ? palette.surfaceChip : Color.clear)
                )
            }
            .buttonStyle(.plain)
            .help(archiveHelp)
            .accessibilityLabel(archiveHelp)
            .gridProbe("headerDate", area: "", edge: "=drawerLead<")

            Spacer()

            HStack(spacing: Space.xs) {
                Button {
                    withAnimation(motion(DrawerTheme.Motion.interactiveSpring)) {
                        uiState.showArchiveView.toggle()
                        if !uiState.showArchiveView {
                            uiState.selectedArchiveDateKey = nil
                            syncedArchiveItemIDs.removeAll()
                        }
                    }
                } label: {
                    Image(systemName: uiState.showArchiveView ? "archivebox.fill" : "archivebox")
                        .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                        .foregroundStyle(uiState.showArchiveView ? palette.accent : palette.textMuted)
                        .frame(width: Space.xxl, height: Space.xxl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("\(t.openArchiveHelp) (⌘B)")
                .accessibilityLabel(t.openArchiveHelp)

                Button {
                    uiState.isPinned.toggle()
                } label: {
                    Image(systemName: uiState.isPinned ? "pin.fill" : "pin")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(uiState.isPinned ? palette.accent : palette.textMuted)
                        .frame(width: Space.xxl, height: Space.xxl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(pinHelp)
                .accessibilityLabel(pinHelp)

                Button {
                    onOpenSettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: Space.xxl, height: Space.xxl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(t.settingsHelp)
                .accessibilityLabel(t.settingsHelp)
            }
        }
        .padding(.horizontal, Space.lg)
    }

    // MARK: - Main Inbox Body

    var mainInboxView: some View {
        VStack(spacing: 0) {
            if let carryover = store.document.pendingCarryover {
                morningWhisperBanner(carryover)
                    .gridProbe("whisper", area: "drawer", edge: "lead")
                    .padding(.horizontal, Space.lg)
                    .padding(.top, Space.xs)
                    .padding(.bottom, Space.sm)
            }

            big3Section
                .gridProbe("big3", area: "drawer", edge: "lead")
                .gridProbe("big3Lead", area: "", edge: "=drawerLead<")
                .padding(.horizontal, Space.lg)
                .padding(.top, Space.sm)
                .padding(.bottom, Space.sm)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(palette.divider)
                        .frame(height: 1) // grid: ok crisp hairline divider inside section padding
                        .padding(.horizontal, Space.lg)
                }

            inboxSection
                .gridProbe("inbox", area: "drawer", edge: "lead")
                .gridProbe("inboxLead", area: "", edge: "=drawerLead<")
                .padding(.horizontal, Space.lg)
                .padding(.top, Space.md)
                .padding(.bottom, Space.sm)
        }
        .gridArea("drawer", inset: Space.lg)
    }

    // MARK: - Morning Whisper

    func morningWhisperBanner(_ carryover: MorningCarryover) -> some View {
        HStack(spacing: Space.sm) {
            Image(systemName: "sun.horizon")
                .font(.system(size: DrawerTheme.Typography.captionSize))
                .foregroundStyle(palette.accent.opacity(0.88))

            Text(t.morningUnfinished(carryover.totalCount))
                .font(.system(size: DrawerTheme.Typography.captionSize, weight: .medium))
                .foregroundStyle(palette.textBody)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer()

            Button(t.carryOver) {
                withAnimation(motion(DrawerTheme.Motion.panelSpring)) {
                    store.acceptMorningCarryover()
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: DrawerTheme.Typography.stripSize, weight: .semibold))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(palette.accent)
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.xs)
            .background(Capsule().fill(palette.accent.opacity(0.14)))

            Button(t.clearWhisper) {
                withAnimation(motion(DrawerTheme.Motion.mediumEase)) {
                    store.dismissMorningCarryover()
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: DrawerTheme.Typography.stripSize))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(palette.textMuted)
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.xs)
        }
        .padding(.horizontal, Space.md)
        .padding(.vertical, Space.sm)
        .background(
            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                .fill(palette.accent.opacity(palette.isLight ? 0.08 : 0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .strokeBorder(palette.accent.opacity(0.20), lineWidth: 0.5)
                )
        )
    }

    // MARK: - Footer

    var footerBar: some View {
        HStack(spacing: Space.sm) {
            storageFooterIndicator
                .gridProbe("footerLead", area: "", edge: "=drawerLead<")
            Spacer(minLength: Space.sm)
            if let message = store.transientMessage {
                toastFooterPill(message)
                    .transition(.opacity)
            }
        }
        .frame(minHeight: Space.xxl)
        .padding(.horizontal, Space.lg)
        .padding(.top, Space.xs)
        .padding(.bottom, Space.md)
    }

    @ViewBuilder
    private func toastFooterPill(_ message: String) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
        HStack(spacing: Space.xs) {
            Text(message)
                .font(.system(size: DrawerTheme.Typography.stripSize, weight: .medium))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .truncationMode(.tail)

            if store.transientMessageIsUndoable && store.canUndo {
                Button {
                    withAnimation(motion(DrawerTheme.Motion.quickEase)) {
                        _ = store.undoLastAction()
                    }
                } label: {
                    HStack(spacing: Space.xs) {
                        Text(t.undoButton)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        Text("⌘Z")
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium, design: .monospaced))
                            .opacity(0.75)
                    }
                    .foregroundStyle(palette.accent)
                    .padding(.horizontal, Space.sm)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.sm, style: .continuous)
                            .fill(palette.accent.opacity(0.15))
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.undoMenuTitle)
            }
        }
        .padding(.horizontal, Space.sm)
        .padding(.vertical, Space.xs)
        .background(shape.fill(palette.toastSurface))
        .overlay(shape.strokeBorder(palette.borderInput, lineWidth: 0.8))
    }

    @ViewBuilder
    var storageFooterIndicator: some View {
        switch store.syncStatus {
        case .ready(let fileName):
            Button {
                onOpenSettings()
            } label: {
                HStack(spacing: Space.xs) {
                    if let vault = store.detectedObsidianVault {
                        VaultBadgeIcon(size: DrawerTheme.Metrics.vaultBadgeDrawerSize)
                            .help(t.detectedVaultHelp(vault.vaultName))
                    } else {
                        Circle()
                            .fill(palette.doneAccent.opacity(0.85))
                            .frame(width: DrawerTheme.Metrics.footerDotSize, height: DrawerTheme.Metrics.footerDotSize)
                    }
                    Text(uiState.showArchiveView ? "\(t.todayBadge) · \(fileName)" : fileName)
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textFaint)
                        .lineLimit(1)
                }
            }
            .buttonStyle(.plain)
            .help(t.activeFileHelp(store.activeMarkdownFileURL.path))
            .accessibilityLabel(t.activeFileHelp(fileName))

        case .reloadedFromDisk:
            Button {
                onOpenSettings()
            } label: {
                HStack(spacing: Space.xs) {
                    if store.detectedObsidianVault != nil {
                        VaultBadgeIcon(size: DrawerTheme.Metrics.vaultBadgeDrawerSize)
                    } else {
                        Circle()
                            .fill(palette.accent.opacity(0.9))
                            .frame(width: DrawerTheme.Metrics.footerDotSize, height: DrawerTheme.Metrics.footerDotSize)
                    }
                    Text(t.externalSynced)
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.accent.opacity(0.9))
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t.externalSynced)

        case .failed(let reason):
            Button {
                onOpenSettings()
            } label: {
                HStack(spacing: Space.xs) {
                    Circle()
                        .fill(palette.syncWarning.opacity(0.9))
                        .frame(width: DrawerTheme.Metrics.footerDotSize, height: DrawerTheme.Metrics.footerDotSize)
                    Text(t.syncFailed)
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.syncWarning.opacity(0.9))
                }
            }
            .buttonStyle(.plain)
            .help(reason)
            .accessibilityLabel("\(t.syncFailed): \(reason)")
        }
    }
}
