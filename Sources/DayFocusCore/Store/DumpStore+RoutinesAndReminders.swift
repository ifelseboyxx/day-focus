import Foundation

@MainActor
extension DumpStore {
    // MARK: - Daily Routine Templates (`Routines/routines.md`)

    public func reloadRoutinesFromDisk() {
        let url = routineFileURL
        guard FileManager.default.fileExists(atPath: url.path),
              let content = try? String(contentsOf: url, encoding: .utf8) else {
            routines = []
            return
        }
        routines = RoutineDocumentCodec.parse(content)
    }

    @discardableResult
    public func addRoutine(text: String, reminderTime: ReminderTime? = nil) -> RoutineItem? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        let extracted = ReminderTime.extractAtToken(from: cleaned)
        guard !extracted.text.isEmpty else { return nil }

        let item = RoutineItem(
            text: extracted.text,
            reminderTime: extracted.reminder ?? reminderTime
        )
        routines.append(item)
        if settings.appliedRoutineDateKey == nil {
            settings.appliedRoutineDateKey = document.activeDateKey
        }
        writeRoutinesMarkdown()
        return item
    }

    public func updateRoutine(id: UUID, text: String) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty,
              let idx = routines.firstIndex(where: { $0.id == id }) else { return }
        let extracted = ReminderTime.extractAtToken(from: cleaned)
        guard !extracted.text.isEmpty else { return }
        routines[idx].text = extracted.text
        if let newReminder = extracted.reminder {
            routines[idx].reminderTime = newReminder
        }
        writeRoutinesMarkdown()
    }

    public func setRoutineReminder(id: UUID, time: ReminderTime?) {
        guard let idx = routines.firstIndex(where: { $0.id == id }) else { return }
        routines[idx].reminderTime = time
        writeRoutinesMarkdown()
    }

    public func removeRoutine(id: UUID) {
        guard let idx = routines.firstIndex(where: { $0.id == id }) else { return }
        let removed = routines.remove(at: idx)
        recordUndo(.restoreRoutine(item: removed, index: idx))
        writeRoutinesMarkdown()
        showUndoableMessage(l10n.msgDeletedUndoable(removed.text))
    }

    public func moveRoutine(id: UUID, by offset: Int) {
        guard let index = routines.firstIndex(where: { $0.id == id }) else { return }
        let target = index + offset
        guard routines.indices.contains(target), target != index else { return }
        let item = routines.remove(at: index)
        routines.insert(item, at: target)
        writeRoutinesMarkdown()
    }

    /// Inserts all routine templates not already present in today's Tasks / Big 3 into today's Inbox as Todos.
    @discardableResult
    public func applyRoutinesToToday(markApplied: Bool = true, reloadFromDisk: Bool = true) -> Int {
        if reloadFromDisk {
            reloadRoutinesFromDisk()
        }
        guard !routines.isEmpty else {
            if markApplied {
                settings.appliedRoutineDateKey = document.activeDateKey
            }
            return 0
        }

        var existingTexts = Set<String>()
        for item in document.big3Items {
            existingTexts.insert(item.text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        for item in document.inbox where item.kind == .todo {
            existingTexts.insert(item.text.trimmingCharacters(in: .whitespacesAndNewlines))
        }

        let now = nowProvider()
        var inserted = 0
        for routine in routines {
            let key = routine.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !key.isEmpty, !existingTexts.contains(key) else { continue }
            existingTexts.insert(key)
            document.inbox.append(
                InboxItem(
                    kind: .todo,
                    text: routine.text,
                    isDone: false,
                    reminderTime: routine.reminderTime,
                    createdAt: now
                )
            )
            inserted += 1
        }

        if markApplied {
            settings.appliedRoutineDateKey = document.activeDateKey
        }

        if inserted > 0 {
            writeActiveMarkdown()
            evaluateReminders(emitTrigger: true)
            showMessage(l10n.msgRoutinesApplied(inserted))
        }
        return inserted
    }

    func applyRoutinesForActiveDayIfNeeded() {
        reloadRoutinesFromDisk()
        guard settings.appliedRoutineDateKey != document.activeDateKey else { return }
        guard !routines.isEmpty else { return }
        _ = applyRoutinesToToday(markApplied: true, reloadFromDisk: false)
    }

    func writeRoutinesMarkdown() {
        do {
            try FileManager.default.createDirectory(at: routineFolderURL, withIntermediateDirectories: true)
            let content = RoutineDocumentCodec.render(routines)
            guard let data = content.data(using: .utf8) else { return }
            try data.write(to: routineFileURL, options: .atomic)
            if case .failed = syncStatus {
                syncStatus = .ready(activeMarkdownFileURL.lastPathComponent)
            }
        } catch {
            syncStatus = .failed(error.localizedDescription)
        }
    }

    // MARK: - Reminder Scheduling & Evaluation Engine

    public func dismissReminder(big3ID: UUID) {
        guard let item = document.big3Items.first(where: { $0.id == big3ID }),
              let time = item.reminderTime else { return }
        recordDismissed(itemID: item.id, text: item.text, time: time)
        evaluateReminders(emitTrigger: false)
        showMessage(l10n.msgReminderDismissed)
    }

    public func dismissReminder(inboxID: UUID) {
        guard let item = document.inbox.first(where: { $0.id == inboxID }),
              item.kind == .todo,
              let time = item.reminderTime else { return }
        recordDismissed(itemID: item.id, text: item.text, time: time)
        evaluateReminders(emitTrigger: false)
        showMessage(l10n.msgReminderDismissed)
    }

    public func dismissReminder(_ reminder: ActiveReminder) {
        switch reminder.target {
        case .big3(let id):
            dismissReminder(big3ID: id)
        case .inbox(let id):
            dismissReminder(inboxID: id)
        }
    }

    /// Re-evaluates all scheduled reminders against current time.
    /// Safe to call periodically (e.g., every second) — only notifies UI/callbacks on actual transitions.
    public func evaluateReminders(emitTrigger: Bool = true) {
        let now = nowProvider()
        let dateKey = document.activeDateKey
        let tz = activeTimeZone

        var due: [(reminder: ActiveReminder, order: Int)] = []
        var order = 0

        for item in document.big3Items where !item.isDone {
            guard let time = item.reminderTime,
                  let triggerDate = time.date(on: dateKey, timeZone: tz),
                  now >= triggerDate,
                  !isDismissed(itemID: item.id, text: item.text, time: time) else {
                continue
            }
            due.append((
                ActiveReminder(
                    target: .big3(item.id),
                    itemID: item.id,
                    isBig3: true,
                    text: item.text,
                    reminderTime: time,
                    triggerDate: triggerDate
                ),
                order
            ))
            order += 1
        }

        for item in document.inbox where item.kind == .todo && !item.isDone {
            guard let time = item.reminderTime,
                  let triggerDate = time.date(on: dateKey, timeZone: tz),
                  now >= triggerDate,
                  !isDismissed(itemID: item.id, text: item.text, time: time) else {
                continue
            }
            due.append((
                ActiveReminder(
                    target: .inbox(item.id),
                    itemID: item.id,
                    isBig3: false,
                    text: item.text,
                    reminderTime: time,
                    triggerDate: triggerDate
                ),
                order
            ))
            order += 1
        }

        // Most recently triggered reminder takes spotlight; ties favor Big 3 then document order.
        let sortedDue = due.sorted { lhs, rhs in
            if lhs.reminder.triggerDate != rhs.reminder.triggerDate {
                return lhs.reminder.triggerDate > rhs.reminder.triggerDate
            }
            if lhs.reminder.isBig3 != rhs.reminder.isBig3 {
                return lhs.reminder.isBig3
            }
            return lhs.order < rhs.order
        }.map(\.reminder)

        let previousPrimary = activeDueReminders.first
        let didListChange = sortedDue != activeDueReminders
        if didListChange {
            activeDueReminders = sortedDue
        }

        var newlyTriggered: ActiveReminder? = nil
        for reminder in sortedDue {
            let sig = reminderSignature(text: reminder.text, time: reminder.reminderTime)
            if !triggeredReminderKeys.contains(sig) {
                triggeredReminderKeys.insert(sig)
                if newlyTriggered == nil {
                    newlyTriggered = reminder
                }
            }
        }

        if previousPrimary != activeDueReminders.first {
            onBig3DidChange?()
        }

        if emitTrigger, let newlyTriggered {
            onReminderTriggered?(newlyTriggered)
        }

        let nextWake = nextScheduledWakeDate()
        if nextWake != lastReportedWakeDate {
            lastReportedWakeDate = nextWake
            onScheduleStateDidChange?()
        }
    }

    /// Returns the earliest future wakeup date across upcoming reminders and local midnight rollover.
    public func nextScheduledWakeDate() -> Date? {
        let now = nowProvider()
        let dateKey = document.activeDateKey
        let cal = activeCalendar
        let tz = activeTimeZone

        var candidates: [Date] = []
        if let todayStart = cal.startOfDay(for: now) as Date?,
           let tomorrowMidnight = cal.date(byAdding: .day, value: 1, to: todayStart) {
            candidates.append(tomorrowMidnight)
        }

        for item in document.big3Items where !item.isDone {
            guard let time = item.reminderTime,
                  !isDismissed(itemID: item.id, text: item.text, time: time),
                  let triggerDate = time.date(on: dateKey, timeZone: tz),
                  triggerDate > now else {
                continue
            }
            candidates.append(triggerDate)
        }

        for item in document.inbox where item.kind == .todo && !item.isDone {
            guard let time = item.reminderTime,
                  !isDismissed(itemID: item.id, text: item.text, time: time),
                  let triggerDate = time.date(on: dateKey, timeZone: tz),
                  triggerDate > now else {
                continue
            }
            candidates.append(triggerDate)
        }

        return candidates.min()
    }

    private func reminderSignature(text: String, time: ReminderTime) -> String {
        "\(time.resolvedDateKey(fallback: document.activeDateKey))|\(text)|\(time.formatted)"
    }

    func isDismissed(itemID: UUID, text: String, time: ReminderTime) -> Bool {
        if dismissedRemindersByID[itemID] == time {
            return true
        }
        guard settings.dismissedReminderDateKey == document.activeDateKey else {
            return false
        }
        let sig = reminderSignature(text: text, time: time)
        return settings.dismissedReminderKeys.contains(sig)
    }

    private func recordDismissed(itemID: UUID, text: String, time: ReminderTime) {
        dismissedRemindersByID[itemID] = time
        let sig = reminderSignature(text: text, time: time)
        if settings.dismissedReminderDateKey != document.activeDateKey {
            settings.dismissedReminderDateKey = document.activeDateKey
            settings.dismissedReminderKeys = [sig]
        } else if !settings.dismissedReminderKeys.contains(sig) {
            settings.dismissedReminderKeys.append(sig)
        }
    }

    func clearDismissedAndTriggered(itemID: UUID, text: String, time: ReminderTime) {
        if dismissedRemindersByID[itemID] == time {
            dismissedRemindersByID.removeValue(forKey: itemID)
        }
        let sig = reminderSignature(text: text, time: time)
        triggeredReminderKeys.remove(sig)
        if settings.dismissedReminderDateKey == document.activeDateKey,
           settings.dismissedReminderKeys.contains(sig) {
            settings.dismissedReminderKeys.removeAll { $0 == sig }
        }
    }

    func migrateDismissedReminderSignature(from oldText: String, to newText: String, time: ReminderTime) {
        guard settings.dismissedReminderDateKey == document.activeDateKey else { return }
        let oldSig = reminderSignature(text: oldText, time: time)
        let newSig = reminderSignature(text: newText, time: time)
        if settings.dismissedReminderKeys.contains(oldSig) {
            settings.dismissedReminderKeys.removeAll { $0 == oldSig }
            if !settings.dismissedReminderKeys.contains(newSig) {
                settings.dismissedReminderKeys.append(newSig)
            }
        }
        if triggeredReminderKeys.remove(oldSig) != nil {
            triggeredReminderKeys.insert(newSig)
        }
    }

    func resetReminderSessionStateForNewDay() {
        dismissedRemindersByID.removeAll()
        triggeredReminderKeys.removeAll()
        activeDueReminders = []
        if settings.dismissedReminderDateKey != document.activeDateKey {
            settings.dismissedReminderDateKey = document.activeDateKey
            settings.dismissedReminderKeys = []
        }
    }
}
