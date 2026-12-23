# Coding Standards

Review and implementation standards for `day-focus`, complementing `./Scripts/verify.sh`.

## Swift 6 Concurrency & Resource Lifecycle

- **Strict isolation**: Keep `AppDelegate`, `DrawerPanelController`, SwiftUI views, and `DumpStore` on `@MainActor`. Keep `DayFocusCore` value models (`Big3Item`, `InboxItem`, `AppSettings`, `ParsedMarkdownDay`, `ReminderTime`, `RoutineItem`, `AppRelease`) `Sendable` and `Equatable`.
- **Explicit callback hops**: C callbacks from Carbon (`GlobalHotKeyManager`) and FSEvents (`DirectoryChangeWatcher`) must hop back to `@MainActor` explicitly via `Task { @MainActor in ... }` with weak captures on controller or store instances.
- **Paired cleanup**: Cancel active `Task` handles (hover dwell, hover exit, collapse shrink, debounce reload, toast hide), invalidate `Timer` instances, unregister Carbon hotkeys, and stop the `DirectoryChangeWatcher` event stream on teardown or reconfiguration.

## AppKit & SwiftUI Responsiveness

- **Never block the main thread with `NSWindow.setFrame(_:display:animate: true)`**: Use non-blocking `NSAnimationContext.runAnimationGroup` with `window.animator().setFrame(_:display:)` for animated resizes, or `animate: false` for instant repositions, so clicks remain interruptible.
- **Avoid destructive `.id(...)` resets and async `@State` bridge writebacks**: Do not attach `.id(selectedTab)` around entire preference panes, and never mutate `@State`/`@Binding` via `DispatchQueue.main.async` inside `NSViewRepresentable` `makeNSView`/`updateNSView` when a non-observable weak reference box suffices.
- **Keep hot paths off parent `body` and disk/IPC loops**: Isolate row hover state inside each row (`HoverScope`) instead of root container `@State`, cache `SMAppService.mainApp.status` outside SwiftUI `body`, avoid duplicate disk reloads on tab transitions, and hoist per-line `NSRegularExpression` / date parsing in codecs.
- **Top-anchor resizing window content**: Pin height-changing SwiftUI pane content to `.topLeading` (`maxHeight: .infinity, alignment: .topLeading`) so form controls do not drift vertically while the bottom window edge resizes.
- **Never rely on SwiftUI `.onHover` inside `.nonactivatingPanel`**: While `NSRunningApplication.current.isActive == false`, macOS drops SwiftUI `.onHover` inside non-activating panels. Always use `HoverScope` (backed by AppKit `NSTrackingArea` with `[.mouseEnteredAndExited, .activeAlways, .inVisibleRect]`, hit-test passthrough, and menu-end resync) across all drawer rows and inline controls, and toggle `panel.acceptsMouseMovedEvents` with drawer expansion.

## Layer Purity & Theme Separation

- **Pure core**: `Sources/DayFocusCore/` owns parsing, rendering, storage coordination, vault detection, localization, release checking, and update installing without UI framework imports (`AppKit`, `SwiftUI`, `Carbon`, `ServiceManagement`).
- **SwiftUI-only theme tokens**: `Sources/DayFocus/Theme/DrawerTheme.swift` holds centralized color, metric, typography, and spring-motion constants and must import only `SwiftUI`. Put AppKit-only rendering helpers (such as the monochrome menu bar template icon in `Sources/DayFocus/Theme/MenuBarIcon.swift`) in separate files under `Sources/DayFocus/Theme/`.
- **Modular shell views**: Keep UI feature modules under `Sources/DayFocus/Drawer/` and keep source files `<= 500` lines.

## Atomic Markdown & Persistence Contracts

- **Atomic writes**: Write daily `YYYY-MM-DD.md` files and `Routines/routines.md` only through `SharedMarkdownFile.replace`, which notices a save made by another editor in between. Write `settings.json` and `unsaved.json` using `Data.write(to:options: .atomic)` after creating parent directories.
- **Lossless external edits**: Saving may only change the **Managed Lines** of items the user changed. Every other line of a Daily Markdown file or `Routines/routines.md` must stay byte-identical, including line endings.
- **Merge before write**: Route every write through `writeActiveMarkdown()` or `writeRoutinesMarkdown()`, which fold in external edits first. Compare against `syncedLayout` and `syncedRoutines` so reloads skip files DayFocus wrote itself.
- **Hold what is being typed**: Any inline text field for an item must call `holdItem` when it opens and `releaseItem` when it closes, so an external deletion cannot take the row away mid-edit.
- **Never recreate a chosen folder**: Call `ensureStorageFolder()` before writing into `storagePath`; only the default folder may be created on demand.

## Test Hygiene & Positive Controls

- **Positive controls on boundary tests**: Any test asserting that invalid input, malformed JSON, unknown reminders, or non-matching conditions are rejected or ignored must first verify that the matching valid baseline succeeds under the same fixture.
- **Hermetic test isolation**: Keep every Swift test under `Tests/DayFocusCoreTests/`. Create isolated temporary storage and settings directories cleaned up in `defer`, inject deterministic `nowProvider` closures and `Calendar` values, and never read or write `~/Documents/DayFocus/` or `~/Library/Application Support/DayFocus/`. Pass `initialSettings` to every `DumpStore`, or use `relaunch(_:)`; `validate-repo.py` checks this.
- **Single-concern test cases**: Keep each `@Test` focused on one observable behavior or failure boundary.
- **Architecture docs describe boundaries**: Keep `docs/architecture.md` focused on layer contracts and concurrency flows rather than enumerating internal helper symbols that change during refactors.
