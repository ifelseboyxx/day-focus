import AppKit
import DayFocusCore
import SwiftUI

extension InboxDrawerView {
    @ViewBuilder
    var archiveView: some View {
        if let selectedKey = uiState.selectedArchiveDateKey,
           let archive = store.document.archives.first(where: { $0.dateKey == selectedKey }) {
            archiveDetailView(archive)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .trailing)))
        } else {
            archiveListView
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .leading)))
        }
    }

    var archiveListView: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            if store.document.archives.isEmpty {
                VStack(spacing: Space.sm) {
                    Image(systemName: "tray")
                        .font(.system(size: 20))
                        .foregroundStyle(palette.textFaint)
                    Text(t.noArchiveTitle)
                        .font(.system(size: DrawerTheme.Typography.compactBodySize, weight: .medium))
                        .foregroundStyle(palette.textMuted)
                    Text(t.noArchiveDetail)
                        .font(.system(size: DrawerTheme.Typography.stripSize))
                        .foregroundStyle(palette.textPlaceholder)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Space.xxl)
                .padding(.horizontal, Space.xxl)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: Space.sm) {
                        ForEach(store.document.archives) { archive in
                            archiveDayCard(archive)
                        }
                    }
                    .padding(.horizontal, Space.lg)
                    .padding(.vertical, Space.sm)
                }
                .frame(maxHeight: DrawerTheme.Metrics.archiveListMaxHeight)
            }
        }
    }

    private func archiveDayCard(_ archive: DayArchive) -> some View {
        let totalItems = archive.big3.count + archive.inbox.count

        return HoverScope { isHovered in
            Button {
                withAnimation(motion(DrawerTheme.Motion.interactiveSpring)) {
                    uiState.selectedArchiveDateKey = archive.dateKey
                }
            } label: {
                VStack(alignment: .leading, spacing: Space.xs) {
                    HStack(spacing: Space.sm) {
                        Text(archive.dateKey)
                            .font(.system(size: 12, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(palette.accent.opacity(0.94))

                        if !archive.big3.isEmpty {
                            Text(t.archiveFocusSummary(done: archive.completedBig3Count, total: archive.big3.count))
                                .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                                .monospacedDigit()
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(palette.textMuted)
                                .padding(.horizontal, Space.sm)
                                .frame(minHeight: Space.xl)
                                .background(Capsule().fill(palette.surfaceQuickButton))
                        }

                        Spacer()

                        Text(t.itemCount(totalItems))
                            .font(.system(size: 10.5))
                            .monospacedDigit()
                            .foregroundStyle(palette.textDim)

                        Image(systemName: "chevron.right")
                            .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                            .foregroundStyle(isHovered ? palette.textSecondary : palette.textFaint)
                    }

                    if let preview = archive.big3.first?.text ?? archive.inbox.first?.text {
                        Text(preview)
                            .font(DrawerTheme.Typography.caption)
                            .foregroundStyle(palette.textMuted)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(preview.count > 60 ? preview : "")
                    }
                }
                .padding(.horizontal, Space.md)
                .padding(.vertical, Space.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                        .fill(isHovered ? palette.surfaceCardHover : palette.surfaceCard)
                        .overlay(
                            RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                                .strokeBorder(isHovered ? palette.borderHover : palette.borderCard, lineWidth: 0.6)
                        )
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    func archiveDetailView(_ archive: DayArchive) -> some View {
        let tasks = archive.inbox.filter { $0.kind == .todo }
        let notes = archive.inbox.filter { $0.kind == .note }

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.sm) {
                Text(archive.dateKey)
                    .font(.system(size: DrawerTheme.Typography.compactBodySize, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.accent)

                if !archive.big3.isEmpty {
                    Text(t.archiveFocusSummary(done: archive.completedBig3Count, total: archive.big3.count))
                        .font(.system(size: 10.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(palette.textMuted)
                }

                Spacer()

                Button {
                    RevealInFinderHelper.reveal(
                        fileURL: archive.fileURL,
                        fallbackDirectory: archive.fileURL.deletingLastPathComponent()
                    )
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                        .font(.system(size: DrawerTheme.Typography.stripSize))
                        .foregroundStyle(palette.textMuted)
                        .frame(width: Space.xl, height: Space.xl)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(t.revealInFinderHelp)
                .accessibilityLabel(t.revealInFinderHelp)
            }
            .padding(.horizontal, Space.lg)
            .padding(.top, Space.sm)
            .padding(.bottom, Space.sm)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Space.md) {
                    if !archive.big3.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(t.focusSectionTitle)
                                .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                                .tracking(1.0)
                                .foregroundStyle(palette.accent.opacity(0.85))

                            ForEach(archive.big3) { item in
                                archiveBig3Row(item)
                            }
                        }
                    }

                    if !tasks.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(t.sectionTasks)
                                .font(DrawerTheme.Typography.sectionLabel)
                                .foregroundStyle(palette.textMuted)

                            ForEach(tasks) { item in
                                archiveInboxRow(item)
                            }
                        }
                    }

                    if !notes.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(t.sectionNotes)
                                .font(DrawerTheme.Typography.sectionLabel)
                                .foregroundStyle(palette.textMuted)

                            ForEach(notes) { item in
                                archiveInboxRow(item)
                            }
                        }
                    }
                }
                .padding(.horizontal, Space.lg)
                .padding(.bottom, Space.sm)
            }
            .frame(maxHeight: DrawerTheme.Metrics.archiveDetailMaxHeight)
        }
    }

    func archiveBig3Row(_ item: Big3Item) -> some View {
        let isSynced = syncedArchiveItemIDs.contains(item.id)

        return HoverScope { isHovered in
            HStack(alignment: .center, spacing: Space.sm) {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12))
                    .foregroundStyle(item.isDone ? palette.doneAccent : palette.accent.opacity(0.68))
                    .frame(width: Space.lg, height: Space.xl)

                Text(item.text)
                    .font(DrawerTheme.Typography.compactBody)
                    .foregroundStyle(item.isDone ? palette.textDim : palette.textPrimary)
                    .strikethrough(item.isDone, color: palette.strikethrough)
                    .lineLimit(3)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .help(item.text.count > 60 ? item.text : "")

                if isSynced {
                    archiveSyncedBadge
                } else if isHovered {
                    HStack(spacing: Space.xs) {
                        if store.canAddBig3 {
                            Button(t.syncToBig3) {
                                if store.syncArchivedBig3ToToday(item, preferBig3: true) {
                                    syncedArchiveItemIDs.insert(item.id)
                                }
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: Space.xl)
                            .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.accent.opacity(0.14)))
                        }

                        Button(t.syncToToday) {
                            if store.syncArchivedBig3ToToday(item, preferBig3: false) {
                                syncedArchiveItemIDs.insert(item.id)
                            }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(palette.textBody)
                        .padding(.horizontal, Space.sm)
                        .frame(minHeight: Space.xl)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.surfaceFilterSelected))
                    }
                }
            }
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.sm)
            .background(
                RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                    .fill(isHovered ? palette.surfaceCardHover : palette.surfaceCard)
            )
        }
        .contextMenu {
            if !isSynced {
                if store.canAddBig3 {
                    Button(t.syncToBig3) {
                        if store.syncArchivedBig3ToToday(item, preferBig3: true) {
                            syncedArchiveItemIDs.insert(item.id)
                        }
                    }
                }
                Button(t.syncToToday) {
                    if store.syncArchivedBig3ToToday(item, preferBig3: false) {
                        syncedArchiveItemIDs.insert(item.id)
                    }
                }
            }
        }
        .accessibilityAction(named: Text(t.syncToToday)) {
            guard !isSynced else { return }
            if store.syncArchivedBig3ToToday(item, preferBig3: false) {
                syncedArchiveItemIDs.insert(item.id)
            }
        }
        .accessibilityAction(named: Text(t.syncToBig3)) {
            guard !isSynced, store.canAddBig3 else { return }
            if store.syncArchivedBig3ToToday(item, preferBig3: true) {
                syncedArchiveItemIDs.insert(item.id)
            }
        }
    }

    func archiveInboxRow(_ item: InboxItem) -> some View {
        let isSynced = syncedArchiveItemIDs.contains(item.id)

        return HoverScope { isHovered in
            HStack(alignment: .center, spacing: Space.sm) {
                if item.kind == .todo {
                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: DrawerTheme.Typography.captionSize))
                        .foregroundStyle(item.isDone ? palette.doneAccent : palette.checkboxStroke)
                        .frame(width: Space.lg, height: Space.xl)
                } else {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(palette.noteSlate.opacity(0.70))
                        .frame(width: 2, height: Space.md)
                        .frame(width: Space.lg, height: Space.xl)
                }

                Text(item.text)
                    .font(DrawerTheme.Typography.compactBody)
                    .foregroundStyle(item.isDone ? palette.textDim : palette.textBody)
                    .strikethrough(item.isDone, color: palette.strikethrough)
                    .lineSpacing(2)
                    .lineLimit(4)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .help(item.text.count > 90 ? item.text : "")

                if isSynced {
                    archiveSyncedBadge
                } else if isHovered {
                    HStack(spacing: Space.xs) {
                        Button(t.syncToToday) {
                            if store.syncArchivedInboxItemToToday(item, toBig3: false) {
                                syncedArchiveItemIDs.insert(item.id)
                            }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(palette.textBody)
                        .padding(.horizontal, Space.sm)
                        .frame(minHeight: Space.xl)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.surfacePill))

                        if store.canAddBig3 {
                            Button(t.syncToBig3) {
                                if store.syncArchivedInboxItemToToday(item, toBig3: true) {
                                    syncedArchiveItemIDs.insert(item.id)
                                }
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: Space.xl)
                            .background(RoundedRectangle(cornerRadius: Radius.xs).fill(palette.accent.opacity(0.14)))
                        }
                    }
                }
            }
            .padding(.horizontal, Space.sm)
            .padding(.vertical, Space.sm)
            .background(
                RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                    .fill(isHovered ? palette.surfaceSubtleHover : Color.clear)
            )
        }
        .contextMenu {
            if !isSynced {
                Button(t.syncToToday) {
                    if store.syncArchivedInboxItemToToday(item, toBig3: false) {
                        syncedArchiveItemIDs.insert(item.id)
                    }
                }
                if store.canAddBig3 {
                    Button(t.syncToBig3) {
                        if store.syncArchivedInboxItemToToday(item, toBig3: true) {
                            syncedArchiveItemIDs.insert(item.id)
                        }
                    }
                }
            }
        }
        .accessibilityAction(named: Text(t.syncToToday)) {
            guard !isSynced else { return }
            if store.syncArchivedInboxItemToToday(item, toBig3: false) {
                syncedArchiveItemIDs.insert(item.id)
            }
        }
        .accessibilityAction(named: Text(t.syncToBig3)) {
            guard !isSynced, store.canAddBig3 else { return }
            if store.syncArchivedInboxItemToToday(item, toBig3: true) {
                syncedArchiveItemIDs.insert(item.id)
            }
        }
    }

    private var archiveSyncedBadge: some View {
        Text(t.syncedBadge)
            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(palette.doneAccent)
            .padding(.horizontal, Space.sm)
            .frame(minHeight: Space.xl)
            .background(Capsule().fill(palette.doneAccent.opacity(0.14)))
    }
}
