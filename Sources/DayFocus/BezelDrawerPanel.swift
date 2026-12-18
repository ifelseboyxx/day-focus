import AppKit
import SwiftUI

@MainActor
final class BezelDrawerPanel: NSPanel {
    var pinnedTargetFrame: NSRect?
    var allowsKeyActivation: Bool = false
    var onEscapeKey: (() -> Bool)?
    var onTabKey: (() -> Bool)?
    var onArrowKey: ((MentionNavDirection) -> Bool)?
    var onReturnKey: (() -> Bool)?
    var onCommandShortcut: ((NSEvent) -> Bool)?
    var shouldPreserveFocusOnClick: (() -> Bool)?

    override var canBecomeKey: Bool { allowsKeyActivation }
    override var canBecomeMain: Bool { false }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        pinnedTargetFrame ?? super.constrainFrameRect(frameRect, to: screen)
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown,
           shouldPreserveFocusOnClick?() != true,
           let textView = firstResponder as? NSTextView,
           let hitView = contentView?.hitTest(event.locationInWindow) {
            // Clicking anywhere outside the currently active text field resigns focus so inline edits auto-save.
            let activeContainer: NSView = textView.superview?.superview ?? textView
            if !hitView.isDescendant(of: activeContainer) {
                makeFirstResponder(nil)
            }
        }

        if event.type == .keyDown {
            let isComposing = (firstResponder as? NSTextView)?.hasMarkedText() == true

            // Escape key (respecting active IME composition)
            if event.keyCode == 53, !isComposing, onEscapeKey?() == true {
                return
            }

            // Tab key (plain Tab without modifiers) confirms @ mention or switches Todo <-> Note
            let cleanMods = event.modifierFlags.intersection([.command, .option, .control, .shift])
            if event.keyCode == 48, cleanMods.isEmpty, !isComposing, onTabKey?() == true {
                return
            }

            // Arrow keys (Left/Right/Down/Up) navigate open 2x2 @ reminder menu
            if cleanMods.isEmpty, !isComposing {
                let arrowDir: MentionNavDirection? = switch event.keyCode {
                case 123: .left
                case 124: .right
                case 125: .down
                case 126: .up
                default: nil
                }
                if let arrowDir, onArrowKey?(arrowDir) == true {
                    return
                }
            }

            // Return / Enter confirms highlighted @ reminder suggestion when active
            if (event.keyCode == 36 || event.keyCode == 76), cleanMods.isEmpty, !isComposing, onReturnKey?() == true {
                return
            }

            if cleanMods == [.command] || cleanMods == [.command, .shift],
               event.modifierFlags.contains(.command),
               onCommandShortcut?(event) == true {
                return
            }
        }
        super.sendEvent(event)
    }
}

@MainActor
final class DrawerHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}
