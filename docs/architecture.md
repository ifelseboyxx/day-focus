# Architecture

`day-focus` is a zero-dependency Swift 6 macOS menu-bar and top-bezel application split into a pure core library (`DayFocusCore`) and an AppKit + SwiftUI presentation target (`DayFocus`).

## Runtime Entrypoints

| Target | Entrypoint / Controller | Responsibility |
| :--- | :--- | :--- |
| `DayFocus` | `Sources/DayFocus/main.swift` | Initializes `NSApplication.shared`, binds `AppDelegate`, starts the run loop. |
| `DayFocus` | `AppDelegate` | Configures `.accessory` policy, compact monochrome `NSStatusBar` template icon (`MenuBarIcon`), `GlobalHotKeyManager`, 1-second reminder ticker, day-change/wake observers, `SettingsView`, and `UpdateController`. |
| `DayFocus` | `DrawerPanelController` | Manages the borderless `NSPanel` (**Bezel Drawer** / **Top Bezel Strip**), multi-monitor pointer targeting (`TopBezelGeometry`), hover dwell/exit tasks, spring expand/collapse animations, and reminder pop-out pulses. |
| `DayFocusCore` | `DumpStore` | `@MainActor @Observable` state coordinator owning settings, **Daily Markdown** documents, **Routine Template** injection, **Morning Whisper** carryover, archive loading, and reminder evaluation. |

## Layering and Boundaries

Dependencies flow downward from the macOS shell to `DayFocusCore`, with `Theme/DrawerTheme.swift` isolated to SwiftUI only:

```text
Sources/DayFocus/
  ├── AppDelegate + DrawerPanelController + GlobalHotKeyManager + LaunchAtLogin + UpdateController
  ├── Drawer/* (modular SwiftUI drawer sections, rows, archive browser, reminder popovers)
  ├── Components/* (neutral UI icons such as VaultBadgeIcon)
  └── Theme/
        ├── DrawerTheme.swift      (SwiftUI-only colors, metrics, typography, springs)
        └── MenuBarIcon.swift      (AppKit 18x18 monochrome menu bar template glyph)
                │
                v
Sources/DayFocusCore/             (Foundation, Observation, Dispatch only; zero UI/Carbon imports)
  ├── Store/*                      (DumpStore + storage/rollover/archive/routine/reminder extensions)
  ├── Models/*                     (AppSettings, DumpDocument, Big3Item, InboxItem, ReminderTime, DayArchive)
  ├── MarkdownDocumentCodec.swift  (Daily Markdown + RoutineDocumentCodec lossless parser/renderer)
  ├── MarkdownFileWatcher.swift    (DispatchSourceFileSystemObject directory change monitor)
  ├── ObsidianVaultDetector.swift  (Ancestor .obsidian directory scanner for Vault Marker)
  ├── CaptureParser.swift          (Inline @HH:mm token parsing and Todo/Note capture parsing)
  ├── UpdateChecker.swift          (GitHub Releases JSON parser, gated by AppMetadata.latestReleaseURL)
  ├── AppMetadata.swift            (Bundle ID, queue labels, GitHub Releases latest endpoint)
  ├── BezelStripLayout.swift       (Pure collapsed/popped/expanded notch-flush frame geometry)
  └── L10n.swift                   (System / zh-Hans / zh-Hant / en localization)
```

Static boundary checks in `Scripts/validate-repo.py` enforce two strict rules:

1. No file in `Sources/DayFocusCore/` may import `AppKit`, `SwiftUI`, `Carbon`, or `ServiceManagement`.
2. `Sources/DayFocus/Theme/DrawerTheme.swift` may import only `SwiftUI`.

## Markdown Single-Source Storage Flow

Every day corresponds to one `YYYY-MM-DD.md` file inside `settings.storagePath` (default `~/Documents/DayFocus/`), with optional recurring templates in `<storagePath>/Routines/routines.md`:

1. **Read & Parse**: `DumpStore` reads UTF-8 text from disk and parses YAML frontmatter, optional H1 header, `## Big 3` (capped at 3 items), `## Tasks`, `## Notes` (including indented multiline continuations), and any unmanaged trailing sections (`extraTrailingContent`) via `MarkdownDocumentCodec`.
2. **Focus Isolation**: **Violet Focus** (`focusedBig3DateKey`, `focusedBig3Text`) and dismissed reminder signatures persist in `settings.json` under `~/Library/Application Support/DayFocus/` so transient UI focus never pollutes **Daily Markdown**.
3. **Atomic Write & Echo Suppression**: Any mutation renders the updated document, records `lastSyncedMarkdown`, and writes atomically (`Data.write(to:options: .atomic)`). When `DirectoryChangeWatcher` detects a directory rename/write (including atomic temp-file swaps from Obsidian), `DumpStore` debounces for 160 ms and skips reload if the on-disk string equals `lastSyncedMarkdown`.
4. **Archive & Carryover**: Non-today `YYYY-MM-DD.md` files load into sorted `DayArchive` snapshots for **Past-Day Cherry-Pick** and feed **Morning Whisper** carryover after midnight rollover.

## Reminder, Rollover, and Hotkey Concurrency

- **Main-actor single ownership**: `DumpStore` and `DrawerPanelController` run strictly on `@MainActor`; `DayFocusCore` model structs are `Sendable` and `Equatable`.
- **Filesystem watcher**: `DirectoryChangeWatcher` monitors the storage folder with `O_EVTONLY` on a serial utility `DispatchQueue` and dispatches debounced reload tasks onto `@MainActor`.
- **Global hotkey**: `GlobalHotKeyManager` registers Carbon `EventHotKeyRef` presets (`⌥ Space`, `⇧⌘ D`, `⌥ D`, `⌃ Space`). Its C event callback reads `EventHotKeyID` and hops to `@MainActor` via `Task { @MainActor in ... }` to toggle the **Bezel Drawer** without Accessibility permissions.
- **Reminder and rollover ticker**: `AppDelegate` runs a 1-second `Timer` (with 0.2s tolerance) plus `NSCalendarDayChanged` and `NSWorkspace.didWakeNotification` observers, calling `store.checkMidnightRollover()` and `store.evaluateReminders(emitTrigger: true)` idempotently so newly due reminders trigger one pop-out pulse per date/signature while respecting persisted dismissals.
