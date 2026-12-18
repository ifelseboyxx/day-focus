import AppKit
import SwiftUI
import DayFocusCore

extension InboxDrawerView {
    // MARK: - 120Hz Direct Drag-to-Reorder Engine

    func estimatedBig3RowStep(for item: Big3Item) -> CGFloat {
        let lines = max(1, min(2, Int(ceil(Double(item.text.count) / 24.0))))
        return (lines == 1 ? 40 : 56) + 5
    }

    func estimatedInboxRowStep(for item: InboxItem) -> CGFloat {
        let explicitLines = item.text.split(separator: "\n", omittingEmptySubsequences: false).count
        let wrappedLines = Int(ceil(Double(max(1, item.text.count)) / 24.0))
        let lines = max(1, min(4, max(explicitLines, wrappedLines)))
        return CGFloat(35 + (lines - 1) * 18) + 2
    }

    /// Apple rubber-band boundary damping so dragging past list edges resists smoothly.
    func dampedDragOffset(rawOffset: CGFloat, isAtTop: Bool, isAtBottom: Bool) -> CGFloat {
        let dimension: CGFloat = 120
        let constant: CGFloat = 0.45
        if isAtTop && rawOffset < 0 {
            return (rawOffset * dimension * constant) / (dimension + constant * abs(rawOffset))
        }
        if isAtBottom && rawOffset > 0 {
            return (rawOffset * dimension * constant) / (dimension + constant * abs(rawOffset))
        }
        return rawOffset
    }

    func handleBig3DragChanged(itemID: UUID, value: DragGesture.Value) {
        if draggingBig3ID != itemID {
            disarmDelete()
            draggingBig3ID = itemID
            big3DragAccumulatedStepY = 0
            big3DidReorderDuringDrag = false
            uiState.isDraggingItem = true
        }

        let items = store.document.big3Items
        guard let currentIndex = items.firstIndex(where: { $0.id == itemID }) else { return }

        let rawEffective = value.translation.height - big3DragAccumulatedStepY
        let clampedEffective = dampedDragOffset(
            rawOffset: rawEffective,
            isAtTop: currentIndex == 0,
            isAtBottom: currentIndex == items.count - 1
        )
        big3DragTranslationY = big3DragAccumulatedStepY + clampedEffective
        let effectiveOffset = big3DragTranslationY - big3DragAccumulatedStepY

        if currentIndex + 1 < items.count {
            let nextItem = items[currentIndex + 1]
            let step = estimatedBig3RowStep(for: nextItem)
            if effectiveOffset > step * 0.55 {
                withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
                    store.moveBig3(fromID: itemID, toID: nextItem.id, persist: false)
                    big3DragAccumulatedStepY += step
                }
                big3DidReorderDuringDrag = true
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                return
            }
        }

        if currentIndex - 1 >= 0 {
            let prevItem = items[currentIndex - 1]
            let step = estimatedBig3RowStep(for: prevItem)
            if effectiveOffset < -step * 0.55 {
                withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
                    store.moveBig3(fromID: itemID, toID: prevItem.id, persist: false)
                    big3DragAccumulatedStepY -= step
                }
                big3DidReorderDuringDrag = true
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        }
    }

    func handleBig3DragEnded() {
        let shouldPersist = big3DidReorderDuringDrag
        withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
            draggingBig3ID = nil
            big3DragTranslationY = 0
            big3DragAccumulatedStepY = 0
        }
        big3DidReorderDuringDrag = false
        uiState.isDraggingItem = false
        if shouldPersist {
            store.commitBig3Reorder()
        }
    }

    func handleInboxDragChanged(itemID: UUID, value: DragGesture.Value) {
        if draggingInboxID != itemID {
            disarmDelete()
            draggingInboxID = itemID
            inboxDragAccumulatedStepY = 0
            inboxDidReorderDuringDrag = false
            uiState.isDraggingItem = true
        }

        let visibleItems = visibleInboxItems
        guard let currentIndex = visibleItems.firstIndex(where: { $0.id == itemID }) else { return }

        let rawEffective = value.translation.height - inboxDragAccumulatedStepY
        let clampedEffective = dampedDragOffset(
            rawOffset: rawEffective,
            isAtTop: currentIndex == 0,
            isAtBottom: currentIndex == visibleItems.count - 1
        )
        inboxDragTranslationY = inboxDragAccumulatedStepY + clampedEffective
        let effectiveOffset = inboxDragTranslationY - inboxDragAccumulatedStepY

        if currentIndex + 1 < visibleItems.count {
            let nextItem = visibleItems[currentIndex + 1]
            let step = estimatedInboxRowStep(for: nextItem)
            if effectiveOffset > step * 0.55 {
                withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
                    store.moveInboxItem(fromID: itemID, toID: nextItem.id, persist: false)
                    inboxDragAccumulatedStepY += step
                }
                inboxDidReorderDuringDrag = true
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                return
            }
        }

        if currentIndex - 1 >= 0 {
            let prevItem = visibleItems[currentIndex - 1]
            let step = estimatedInboxRowStep(for: prevItem)
            if effectiveOffset < -step * 0.55 {
                withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
                    store.moveInboxItem(fromID: itemID, toID: prevItem.id, persist: false)
                    inboxDragAccumulatedStepY -= step
                }
                inboxDidReorderDuringDrag = true
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        }
    }

    func handleInboxDragEnded() {
        let shouldPersist = inboxDidReorderDuringDrag
        withAnimation(motion(DrawerTheme.Motion.reorderSpring)) {
            draggingInboxID = nil
            inboxDragTranslationY = 0
            inboxDragAccumulatedStepY = 0
        }
        inboxDidReorderDuringDrag = false
        uiState.isDraggingItem = false
        if shouldPersist {
            store.commitInboxReorder()
        }
    }

    func resetAllDragStates() {
        draggingBig3ID = nil
        big3DragTranslationY = 0
        big3DragAccumulatedStepY = 0
        big3DidReorderDuringDrag = false
        draggingInboxID = nil
        inboxDragTranslationY = 0
        inboxDragAccumulatedStepY = 0
        inboxDidReorderDuringDrag = false
    }
}
