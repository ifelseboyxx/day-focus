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
                        .foregroundStyle(Color.white.opacity(0.24))
                    Text(t.noArchiveTitle)
                        .font(.system(size: DrawerTheme.Typography.compactBodySize, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.48))
                    Text(t.noArchiveDetail)
                        .font(.system(size: DrawerTheme.Typography.stripSize))
                        .foregroundStyle(DrawerTheme.Colors.textPlaceholder)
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
        let isHovered = hoveringArchiveDayKey == archive.dateKey
        let totalItems = archive.big3.count + archive.inbox.count

        return Button {
            withAnimation(motion(DrawerTheme.Motion.interactiveSpring)) {
                uiState.selectedArchiveDateKey = archive.dateKey
            }
        } label: {
            VStack(alignment: .leading, spacing: Space.xs) {
                HStack(spacing: Space.sm) {
                    Text(archive.dateKey)
                        .font(.system(size: 12, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(DrawerTheme.Colors.accentViolet.opacity(0.92))

                    if !archive.big3.isEmpty {
                        Text("BIG 3 · \(archive.completedBig3Count)/\(archive.big3.count)")
                            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(DrawerTheme.Colors.textMuted)
                            .padding(.horizontal, Space.sm)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.white.opacity(0.06)))
                    }

                    Spacer()

                    Text(t.itemCount(totalItems))
                        .font(.system(size: 10.5))
                        .monospacedDigit()
                        .foregroundStyle(DrawerTheme.Colors.textDim)

                    Image(systemName: "chevron.right")
                        .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(isHovered ? 0.65 : 0.28))
                }

                if let preview = archive.big3.first?.text ?? archive.inbox.first?.text {
                    Text(preview)
                        .font(DrawerTheme.Typography.caption)
                        .foregroundStyle(Color.white.opacity(0.54))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, Space.md)
            .padding(.vertical, Space.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                    .fill(Color.white.opacity(isHovered ? DrawerTheme.Colors.surfaceChipOpacity : DrawerTheme.Colors.surfaceSubtleOpacity))
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.md, style: .continuous)
                            .strokeBorder(Color.white.opacity(isHovered ? 0.12 : 0.06), lineWidth: 0.5)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            hoveringArchiveDayKey = hovering ? archive.dateKey : (hoveringArchiveDayKey == archive.dateKey ? nil : hoveringArchiveDayKey)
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
                    .foregroundStyle(DrawerTheme.Colors.accentViolet)

                if !archive.big3.isEmpty {
                    Text("BIG 3 · \(archive.completedBig3Count)/\(archive.big3.count)")
                        .font(.system(size: 10.5, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(DrawerTheme.Colors.textMuted)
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
                        .foregroundStyle(DrawerTheme.Colors.textMuted)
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
                            Text("BIG 3")
                                .font(.system(size: DrawerTheme.Typography.microSize, weight: .semibold))
                                .tracking(1.0)
                                .foregroundStyle(DrawerTheme.Colors.accentViolet.opacity(0.8))

                            ForEach(archive.big3) { item in
                                archiveBig3Row(item)
                            }
                        }
                    }

                    if !tasks.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(t.sectionTasks)
                                .font(DrawerTheme.Typography.sectionLabel)
                                .foregroundStyle(DrawerTheme.Colors.textMuted)

                            ForEach(tasks) { item in
                                archiveInboxRow(item)
                            }
                        }
                    }

                    if !notes.isEmpty {
                        VStack(alignment: .leading, spacing: Space.xs) {
                            Text(t.sectionNotes)
                                .font(DrawerTheme.Typography.sectionLabel)
                                .foregroundStyle(DrawerTheme.Colors.textMuted)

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
        let isHovered = hoveringArchiveItemID == item.id
        let isSynced = syncedArchiveItemIDs.contains(item.id)

        return HStack(spacing: Space.sm) {
            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 12))
                .foregroundStyle(item.isDone ? DrawerTheme.Colors.doneViolet : DrawerTheme.Colors.accentViolet.opacity(0.6))

            Text(item.text)
                .font(DrawerTheme.Typography.compactBody)
                .foregroundStyle(Color.white.opacity(item.isDone ? 0.5 : 0.9))
                .strikethrough(item.isDone, color: Color.white.opacity(0.3))
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)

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
                        .foregroundStyle(DrawerTheme.Colors.accentViolet)
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(DrawerTheme.Colors.accentViolet.opacity(0.14)))
                    }

                    Button(t.syncToToday) {
                        if store.syncArchivedBig3ToToday(item, preferBig3: false) {
                            syncedArchiveItemIDs.insert(item.id)
                        }
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .padding(.horizontal, Space.sm)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: Radius.xs).fill(Color.white.opacity(DrawerTheme.Colors.surfaceFilterSelectedOpacity)))
                }
            }
        }
        .padding(.horizontal, Space.sm)
        .padding(.vertical, Space.sm)
        .background(
            RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                .fill(Color.white.opacity(isHovered ? DrawerTheme.Colors.surfaceCardHoverOpacity : DrawerTheme.Colors.surfaceSubtleOpacity))
        )
        .onHover { hovering in
            hoveringArchiveItemID = hovering ? item.id : (hoveringArchiveItemID == item.id ? nil : hoveringArchiveItemID)
        }
    }

    func archiveInboxRow(_ item: InboxItem) -> some View {
        let isHovered = hoveringArchiveItemID == item.id
        let isSynced = syncedArchiveItemIDs.contains(item.id)

        return HStack(alignment: .top, spacing: Space.sm) {
            if item.kind == .todo {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: DrawerTheme.Typography.captionSize))
                    .foregroundStyle(item.isDone ? DrawerTheme.Colors.doneViolet : Color.white.opacity(0.38))
                    .padding(.top, 2)
            } else {
                RoundedRectangle(cornerRadius: 2)
                    .fill(DrawerTheme.Colors.noteSlate.opacity(0.65))
                    .frame(width: 2, height: Space.md)
                    .padding(.horizontal, Space.xs)
                    .padding(.top, 2)
            }

            Text(item.text)
                .font(DrawerTheme.Typography.compactBody)
                .foregroundStyle(Color.white.opacity(item.isDone ? 0.45 : 0.84))
                .strikethrough(item.isDone, color: DrawerTheme.Colors.textFaint)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)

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
                    .foregroundStyle(DrawerTheme.Colors.textBody)
                    .padding(.horizontal, Space.sm)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: Radius.xs).fill(Color.white.opacity(0.11)))

                    if store.canAddBig3 {
                        Button(t.syncToBig3) {
                            if store.syncArchivedInboxItemToToday(item, toBig3: true) {
                                syncedArchiveItemIDs.insert(item.id)
                            }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: DrawerTheme.Typography.pillSize, weight: .semibold))
                        .foregroundStyle(DrawerTheme.Colors.accentViolet)
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: Radius.xs).fill(DrawerTheme.Colors.accentViolet.opacity(0.14)))
                    }
                }
            }
        }
        .padding(.horizontal, Space.sm)
        .padding(.vertical, Space.sm)
        .background(
            RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                .fill(Color.white.opacity(isHovered ? DrawerTheme.Colors.surfaceSubtleHoverOpacity : 0.0))
        )
        .onHover { hovering in
            hoveringArchiveItemID = hovering ? item.id : (hoveringArchiveItemID == item.id ? nil : hoveringArchiveItemID)
        }
    }

    private var archiveSyncedBadge: some View {
        Text(t.syncedBadge)
            .font(.system(size: DrawerTheme.Typography.pillSize, weight: .medium))
            .foregroundStyle(DrawerTheme.Colors.doneViolet)
            .padding(.horizontal, Space.sm)
            .padding(.vertical, 2)
            .background(Capsule().fill(DrawerTheme.Colors.doneViolet.opacity(0.14)))
    }
}
