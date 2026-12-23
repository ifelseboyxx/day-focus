import AppKit
import DayFocusCore
import SwiftUI

/// The drawer as a card under the menu bar icon, used whenever the icon is what opened it.
@MainActor
extension DrawerPanelController {
    struct MenuBarCard {
        let screen: NSScreen
        let panelFrame: NSRect
        let posture: DrawerPosture
    }

    func toggleFromMenuBar(under icon: NSRect?) {
        if uiState.isExpanded {
            collapse()
        } else {
            expand(source: .menuBar, under: icon)
        }
    }

    /// The status menu opens in the same place as the card, so the drawer makes room unless it is pinned.
    func makeRoomForStatusMenu() {
        if uiState.isExpanded && !uiState.isPinned {
            collapse()
        }
    }

    /// Nil when the icon is on no display, for example when macOS hides it for lack of space.
    func menuBarCard(under icon: NSRect) -> MenuBarCard? {
        let iconCenter = NSPoint(x: icon.midX, y: icon.midY)
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(iconCenter) }) else { return nil }
        let gap = DrawerTheme.Metrics.menuBarCardGap
        let margin = DrawerTheme.Metrics.menuBarCardShadowMargin
        let placement = screen.bezelMetrics.menuBarCard(
            under: icon,
            width: drawerWidth,
            maxHeight: expandedCanvasHeight,
            gap: gap,
            screenInset: DrawerTheme.Metrics.menuBarCardScreenInset
        )
        let card = placement.card
        return MenuBarCard(
            screen: screen,
            panelFrame: NSRect(
                x: card.x - margin,
                y: card.y - margin,
                width: card.width + margin * 2,
                height: card.height + margin + gap
            ),
            posture: .menuBarCard(iconX: placement.iconX)
        )
    }

    /// Switches layout at once. Only opening and closing animate, never the change between strip and card.
    func setPosture(_ posture: DrawerPosture) {
        guard uiState.posture != posture else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            uiState.posture = posture
        }
    }

    /// The icon answers its own click. Closing on mouse down as well would make the same click reopen the drawer.
    func isOnMenuBarIcon(_ location: NSPoint) -> Bool {
        menuBarIconFrames().contains { $0.contains(location) }
    }

    /// The strip was replaced by the card, so it comes back with a fade instead of popping in.
    func fadeStripBackIn() {
        panel.alphaValue = 0
        NSAnimationContext.runAnimationGroup { context in
            context.duration = DrawerTheme.Motion.stripReturnDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
    }
}
