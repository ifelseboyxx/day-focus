# User Stories — DayFocus

Canonical domain names follow [GLOSSARY.md](../GLOSSARY.md).

## M1 Core Bezel Loop

### S-001 Top Bezel Strip and Drawer Expansion
As a user, I hover over the Top Bezel Strip or press Option + Space so the Bezel Drawer opens cleanly from the display edge without disturbing my active app.
Screens: bezel-collapsed, bezel-expanded
Acceptance:
- [unit] `BezelStripMetrics` positions the strip flush with the right edge of a physical camera bay and centered on external displays.
- [snap] Light and dark captures show balanced bezel ears without clipping or status-bar overlap.
Status: done

### S-002 Quick Capture with Prefix Detection
As a user, I type in the composer and press Return so plain text captures as a Note (in All/Notes) or Todo (with `[] `, `- `, `todo: `, or in Tasks tab) at the bottom of the Unified Inbox.
Acceptance:
- [unit] `CaptureParser` detects todo prefixes and respects `lockedKind` when filtered to Tasks or Notes.
Status: done

### S-003 Pure Markdown Single-Source Persistence
As a user, I store today's items in `YYYY-MM-DD.md` so edits in Obsidian or another editor reload back without losing custom frontmatter or extra sections.
Acceptance:
- [unit] Changing one item leaves every other line of the file byte-identical.
- [unit] Edits saved in place or atomically by another editor reload with stable item IDs, and a local change made at the same moment keeps both, even while the other editor has the file emptied or saves again right away.
- [unit] Tasks with the same text, tasks moved to another section, and tasks created on both sides stay one item each.
- [unit] A row being typed in stays when another editor deletes it, and is written back only if its text changed.
- [unit] Past-day edits refresh the archive without reopening the drawer.
- [unit] A chosen folder that disappears is reported instead of recreated, and unsaved items are written once it returns, also after midnight or a relaunch.
- [unit] The day file and the routines file report save problems separately.
Status: done

## M2 Obsidian Canvas & Big 3

### S-004 Dynamic Big 3 Priorities and Drag Reordering
As a user, I guard 1 to 3 Big 3 tasks, pin items from Unified Inbox, drag to reorder them, or toggle them via Command + 1/2/3.
Acceptance:
- [unit] `DumpStore` enforces max 3 items and preserves order across Markdown reloads.
Status: done

### S-005 Violet Focus Mode
As a user, I focus a single incomplete Big 3 task so its progress halo highlights in the Bezel Drawer and appears inside the collapsed Top Bezel Strip.
Acceptance:
- [unit] Focusing one item unfocuses others and persists quietly in `settings.json`.
Status: done

### S-006 Unified Inbox Filters and Task/Note Conversion
As a user, I filter Unified Inbox across All, Tasks, and Notes, toggle completion, edit inline, and convert items between Todo and Note.
Acceptance:
- [unit] `convertNoteToTodo` and `convertTodoToNote` update kind cleanly and persist to `## Tasks` / `## Notes`.
Status: done

## M3 Reminders, Routines & Rollover

### S-007 Inline `@HH:mm` Reminders and Time Picker
As a user, I attach a time via `@10:30` while typing or from the clock popover so the Top Bezel Strip alerts me when due.
Acceptance:
- [unit] `ReminderTime.extractAtToken` and `evaluateReminders` detect due reminders reliably.
Status: done

### S-008 Daily Routine Templates and Morning Whisper Rollover
As a user, I define Routine Templates in `Routines/routines.md` and review unfinished items in Morning Whisper after midnight.
Acceptance:
- [unit] Changing one routine leaves every other line of `Routines/routines.md` byte-identical.
- [unit] New dates apply routines once per date key and surface unfinished yesterday items for carryover or dismissal.
Status: done

### S-009 Past-Day Archive Browse and Cherry-Pick
As a user, I open the calendar archive browser to inspect past `YYYY-MM-DD.md` files and copy an item into today's Big 3 or Unified Inbox.
Acceptance:
- [unit] `syncArchivedBig3ToToday` and `syncArchivedInboxItemToToday` copy items into the active day cleanly.
Status: done

## M4 Optimization — Correctness & Engineering

### S-010 Focus Text Edit Sync and Reminder State Fixes
As a user, I want editing a focused Big 3 item to immediately update the Top Bezel Strip, editing a dismissed reminder item not to re-trigger after restart, and `midnightResetEnabled == false` not to wipe active state.
Acceptance:
- [unit] `updateBig3` invokes `onBig3DidChange` when editing the focused item, reminder dismissal keys stay tied to item identity/updated signature across text edits, and `checkMidnightRollover` respects `midnightResetEnabled == false`.
- [unit] `extractAtToken` leaves URLs (`https://example.com/@12`) untouched and handles CJK suffixes (`@10点半`), `suggestions(forQuery:)` deduplicates late-night `23:59` entries cleanly, and `lastSyncedMarkdown` updates only after write succeeds while external deletion clears active state on watcher reload.
- [unit] `fillBig3FromPreviousDay` only removes carried-over Big 3 items from `pendingCarryover` rather than dropping unfinished Inbox Todos.
Status: done

### S-011 Non-Notched Strip Truncation and Shortcut Modifier Guards
As a user, I want long reminder/focus labels on non-notched screens not to clip awkwardly, `Command + T/1/2/3/Q` to ignore `Shift+Command` / `Option+Command` chords, and `didChangeScreenParametersNotification` observers to clean up properly.
Acceptance:
- [snap] Non-notched strip snapshot truncates cleanly inside `256 pt` max width without clipping.
- [unit] Shortcut matching requires exact modifiers and respects view context (disabled in Archive / active inline text edits).
Status: done

### S-012 Engineering Verification, Snapshot Harness, and Shared UI Extraction
As a developer/user, I want `grid-lint.sh`, `check-layout.swift`, an isolated test-directory snapshot mode (`APP_STORE`/`APP_SNAPSHOT`), shared `@` mention / checkbox components, and localized strings across all files including `LaunchAtLogin.swift`.
Acceptance:
- [self] Snapshot mode writes window PNGs and `*-layout.json` to `/tmp/day-focus-shots` without touching user data, and `swift Scripts/check-layout.swift` + `Scripts/grid-lint.sh` pass.
- [unit] Zero files exceed 500 lines and `./Scripts/verify.sh` passes with 0 errors and 0 warnings.
Status: done

## M5 Optimization — Liquid Glass Icon, Design Tokens & Settings

### S-013 Liquid Glass Icon and Aligned Brand Visuals
As a user, I want a crisp layered Liquid Glass `Icon/AppIcon.icon` compiled with `actool` into `Assets.car` + `AppIcon.icns`, paired with an updated DMG background and accurate README hero images matching the real app UI (`v0.1.4` / current UI without phantom controls).
Screens: `/tmp/DayFocus-icon.png`, `Resources/DMGBackground.png`, `docs/hero-en.png`, `docs/hero-zh.png`
Acceptance:
- [snap] `ictool` contact sheet (`Default`, `Dark`, `TintedDark`, `ClearLight` at 256pt plus `32pt` and `16pt`) renders a crisp, centered folded lilac/crystal-white checkmark on a mineral amethyst-violet tile without baked frame edges, readable at `16pt`.
- [snap] `docs/hero-en.png` and `docs/hero-zh.png` show real controls (item count + completed-visibility eye toggle, `## Tasks` / `## Notes`, header actions) and legible contrast.
UX: Mineral amethyst-violet surface fill gradient paired with high-contrast crystal-white and luminous-lilac 45-degree folded checkmark layers; zero SF Symbols inside the app icon layers.
Status: done

### S-014 4pt Grid Design Tokens, >=10pt Typography, and Unified Surfaces
As a user, I want every spacing, padding, radius, and typography token in the Bezel Drawer and Settings to follow `design/DESIGN-SYSTEM.md` with at least `10 pt` text and aligned AppKit/SwiftUI status colors.
Acceptance:
- [self] `Scripts/grid-lint.sh` passes with 0 off-grid findings across `Sources/`.
- [unit] `DrawerTheme.Typography.microSize >= 10` and `StatusDotPalette` matches `DrawerTheme.Colors`.
Status: done

### S-015 Complete, HIG-Aligned Native Settings Window
As a user, I want Settings (`Command + Comma`) to expose every persisted preference (`showAmbientDots`, `hoverDwellMilliseconds`, `midnightResetEnabled`, `LaunchAtLogin` live state + System Settings Login Items link, `focusPreviewMaxChars` up to 24, radio groups, `.controlSize(.mini)` switches, `.noInitialFocus()`, `.fitsContent()`), and add a Shortcuts cheat-sheet tab.
Screens: `settings-general-light.png`, `settings-general-dark.png`, `settings-routine-dark.png`, `settings-shortcuts-dark.png`
Acceptance:
- [snap] Settings opens without initial focus rings, switches cleanly between General, Routine, and Shortcuts tabs, and sizes dynamically to content in both light and dark mode.
UX: Three grouped tabs (`General`, `Routine`, `Shortcuts`) remembering last-selected tab via `UserDefaults`; disabling unavailable controls with explanatory section footers.
Status: done

## M6 Optimization — Undo, Context Menus, Keyboard & Accessibility

### S-016 Multi-Action Undo (`Command + Z` + Undo Banner)
As a user, when I delete a Big 3 item, delete an Inbox item, delete a Routine, or dismiss Morning Whisper, I want an inline Undo banner inside the Bezel Drawer and `Command + Z` support so I never lose items by accident.
Acceptance:
- [unit] Deleting Big 3, Inbox item, Routine, or dismissing Morning Whisper records an undo snapshot cleanly; triggering `undoLastAction()` restores the item, reminder, focus state, and persists Markdown atomically.
- [snap] Inline Undo toast with action button appears cleanly above the footer when an undoable deletion occurs.
UX: Footer bar displays inline `[item summary] · [Undo ⌘Z]` capsule for 4.5 seconds without overlapping the composer; `⌘Z` outside an active text editor triggers `store.undoLastAction()`.
Status: done

### S-017 Row Context Menus, Todo/Note Conversion & Keyboard Shortcuts
As a user, I want full `.contextMenu` menus on Big 3 and Inbox rows (including `To Note` / `To Task`, `Focus` / `Unfocus`, `Edit`, `Set/Clear Reminder`, `Copy Text`, `Move Up/Down`, `Delete`), single-key / keyboard-accessible actions, and shortcuts for Archive (`⌘B`), Pin Drawer (`⌘P`), Filter tabs (`⌘←/⌘→`), and Completed toggle (`⌘H`).
Acceptance:
- [unit] Switching Todo to Note (`convertTodoToNote`), keyboard reorder, and row actions preserve item ordering and Markdown sync.
- [snap] Expanded drawer and context menus show legible contrast and updated shortcuts tab lists every shortcut accurately.
UX: Keeps the obsidian surface minimal at rest (hover buttons still reveal on hover, context menu reveals every action reliably for keyboard/trackpad users).
Status: done

### S-018 Accessibility Labels, VoiceOver State, and Reduce Motion
As a user relying on VoiceOver or Reduce Motion, I want every icon button, completion checkbox, Top Bezel Strip, and menu bar Status Item labeled accurately, with springs/pulses replaced by subtle dissolves when Reduce Motion is enabled.
Acceptance:
- [unit] Accessibility helper formatters produce localized non-empty labels; Reduce Motion disables spring bounce / continuous pulse scaling in both `DrawerShellView` and `DrawerPanelController`.
- [snap] Zero missing accessibility coverage reported on primary interactive controls.
Status: done

## M7 Menu Bar Card and In-App Updates

### S-019 Menu Bar Card
As a user who works from the menu bar, I want a click on the icon to open the drawer right below it, so my eyes and pointer stay where I clicked.
Acceptance:
- [unit] The card is centered under the icon, stays on the display near either edge, and fits short displays.
- [selftest] Opening, reopening while it closes, and closing work from the icon, and the shortcut still opens from the top bezel.
- [snap] The card is legible in light and dark.
UX: Left-click opens the card in every trigger mode and right-click opens the status menu. The card grows out of the icon, or only fades with Reduce Motion.
Status: done

### S-020 In-App Updates
As a user, I want to install a new version from the update window, so I never have to drag a `.dmg` again.
Acceptance:
- [unit] Only an intact DayFocus of the announced version whose SHA-256 matches GitHub is installed. Every failure leaves the installed app untouched.
- [snap] The button row turns into progress and into the result without resizing the window.
UX: Cancel or closing the window stops the update. DayFocus reopens by itself unless text is being typed.
Status: done

## Dropped

- Cloud sync servers, user accounts, and login flows (local Markdown / Obsidian Vault handles syncing cleanly).
- Gamification streaks, XP badges, or telemetry analytics.
- Arbitrary color theming of the obsidian top bezel (required to match Mac hardware notch blackness).
