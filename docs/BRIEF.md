# DayFocus

Your calm daily inbox living quietly inside the top bezel of your Mac: capture tasks and quick notes, guard your Big 3, and sync everything cleanly to pure Markdown.

## Replaces

- Heavy note/task apps (Obsidian capture plugins, Notion, Things quick-entry popups) and sticky notes that pull focus out of your flow.
- Scattered scratchpad files that fail to separate today's top priorities from passing thoughts.

## Main jobs

1. **Glanceable top-bezel strip**: Glance at Focus Mode text, Status Dots for your Big 3, or due Reminder pulses tucked asymmetrically into the MacBook camera bay (or centered on external displays), then expand smoothly on hover or hotkey (`Option + Space`).
2. **Capture Big 3, Tasks, and Notes in one obsidian canvas**: Guard 1-3 daily Big 3 priorities, drop Tasks or Quick Notes via natural prefixes (`[] `, `- `, `todo: `) and inline `@HH:mm` reminders, review past days, and undo mistakes safely.
3. **Own every word in plain Markdown**: Store each day as `YYYY-MM-DD.md` and routines as `Routines/routines.md` in a local folder or Obsidian Vault with lossless frontmatter/custom-section preservation and live reload.

## Data

- **Big3Item**: `id`, `text`, `isDone`, `isFocused`, `sourceKind`, `reminderTime`, `createdAt`, `completedAt`
- **InboxItem**: `id`, `kind` (`.todo` / `.note`), `text`, `isDone`, `reminderTime`, `createdAt`, `completedAt`
- **RoutineItem**: `id`, `text`, `reminderTime`
- **DayArchive**: `dateKey` (`YYYY-MM-DD`), `fileURL`, `big3`, `inbox`
- **AppSettings**: `storagePath`, `triggerMode`, `hotKey`, `language`, `hoverDwellMilliseconds`, `midnightResetEnabled`, `showAmbientDots`, `focusPreviewMaxChars`, reminder presentation settings

## Shape

- **Menu bar + Top-Bezel Panel** (`LSUIElement` accessory app, macOS 14+), paired with a native grouped **Settings** window (`Command + Comma`).
- Local files only (`~/Documents/DayFocus/` or any chosen Obsidian Vault). Works 100% offline. No accounts, no tracking.

## System hooks

- Global hot key (`Carbon` HIToolbox, default `Option + Space`) without Accessibility permission.
- Top-left menu bar Status Item with custom vector Status Dots and quick actions.
- Launch at Login (`SMAppService.mainApp`), Reveal in Finder, FSEvents-style `DispatchSource` folder watcher, and optional GitHub Releases version check.

## Reference

- None (custom physical-bezel hardware extension design paired with native macOS Settings).

## Look

- **Dual-surface identity**:
  - The **Top-Bezel Canvas** uses an intentional deep obsidian palette (`#060609`) in every appearance so it blends physically into the MacBook display bezel, using a monochrome violet scale: luminous iris violet (`#B894FA` focus/active, `#7C3AED` on light surfaces) paired with calm muted lavender (`#887CB0` done).
  - The **Settings Window** and system dialogs use native macOS light/dark `Form(.grouped)` surfaces following the user's macOS appearance and accent color. (Decided by the agent for native HIG alignment.)

## Design plan

- **Liquid Glass App Icon**: Replace the baked flat mini-UI icon with a layered `Icon/AppIcon.icon` (mineral amethyst-violet gradient tile `#613BC2` + two-layer 45-degree crystal-white and luminous-lilac folded checkmark layers) compiled with `actool` into `Assets.car` + `AppIcon.icns`, verified at 256pt/32pt/16pt across Default, Dark, Tinted, and Clear looks.
- **Unified Token & 4pt Grid**: Enforce `>= 10pt` typography everywhere (`micro` bumped from `9.5` to `10`), eliminate off-grid raw spacing (`10`, `6.5`, `5`, `7`), share popover/mention/checkbox primitives, and verify via `grid-lint.sh` + layout probes.
- **Safety, Keyboard & Accessibility**: Add `DumpStore` Undo stack (`Command + Z` + inline banner) for deletions and carryover dismiss, full row context menus (including `To Note` / `To Task`), Settings completion (exposing `showAmbientDots`, `hoverDwellMilliseconds`, `midnightResetEnabled`, Login Items status, and Shortcuts cheat sheet), full VoiceOver labels, and `@Environment(\.accessibilityReduceMotion)`.

## Not in version one

- Cloud sync servers, user accounts, team workspaces, or push notification relays.
- Rich-text block editors, image embeds, calendars, or multi-day Gantt timelines.
- Custom user themes/fonts on the obsidian bezel panel itself (keeps optical bezel continuity).
