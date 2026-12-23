# Architecture

`day-focus` is a zero-dependency Swift 6 macOS menu-bar and top-bezel application split into a pure core library (`DayFocusCore`) and an AppKit + SwiftUI presentation target (`DayFocus`).

## Runtime Entrypoints

| Target | Entrypoint / Controller | Responsibility |
| :--- | :--- | :--- |
| `DayFocus` | `Sources/DayFocus/main.swift` | Initializes `NSApplication.shared`, binds `AppDelegate`, starts the run loop. |
| `DayFocus` | `AppDelegate` | Configures `.accessory` policy, compact monochrome `NSStatusBar` template icon (`MenuBarIcon`), `GlobalHotKeyManager`, 1-second reminder ticker, day-change/wake observers, `SettingsView`, and `UpdateController`. |
| `DayFocus` | `DrawerPanelController` | Manages the borderless `NSPanel` (**Bezel Drawer** / **Top Bezel Strip** / **Menu Bar Card**), multi-monitor pointer targeting (`TopBezelGeometry`), hover dwell/exit tasks, spring expand/collapse animations, and reminder pop-out pulses. |
| `DayFocusCore` | `DumpStore` | `@MainActor @Observable` state coordinator owning settings, **Daily Markdown** documents, **Routine Template** injection, **Morning Whisper** carryover, archive loading, and reminder evaluation. |

## Layering and Boundaries

Dependencies flow downward from the macOS shell to `DayFocusCore`, with `Theme/DrawerTheme.swift` isolated to SwiftUI only:

```text
Sources/DayFocus/
  ├── AppDelegate + DrawerPanelController + GlobalHotKeyManager + LaunchAtLogin + UpdateController
  ├── Drawer/* (modular SwiftUI drawer sections, rows, archive browser, reminder popovers)
  ├── Components/* (shared controls, VaultBadgeIcon, and the unmodified ObsidianLogo)
  └── Theme/
        ├── DrawerTheme.swift      (SwiftUI-only colors, metrics, typography, springs)
        └── MenuBarIcon.swift      (AppKit 18x18 monochrome menu bar template glyph)
                │
                v
Sources/DayFocusCore/             (Foundation, Observation, Dispatch, CryptoKit, Security only; zero UI/Carbon imports)
  ├── Store/*                      (DumpStore + storage/rollover/archive/routine/reminder extensions)
  ├── Models/*                     (AppSettings, DumpDocument, Big3Item, InboxItem, ReminderTime, DayArchive)
  ├── MarkdownDocumentCodec.swift  (Daily Markdown + RoutineDocumentCodec parse/render entry points)
  ├── DailyMarkdown*.swift         (file layout, line reader, and three-way merge for Daily Markdown)
  ├── DailyItemBlock.swift, MarkdownItemLine.swift (Managed Line editing and line grammar)
  ├── MarkdownFileWatcher.swift    (FSEvents monitor for daily files, routines, and the folder itself)
  ├── ObsidianVaultDetector.swift  (Ancestor .obsidian directory scanner for Vault Marker)
  ├── CaptureParser.swift          (Inline @HH:mm token parsing and Todo/Note capture parsing)
  ├── UpdateChecker.swift          (GitHub Releases JSON parser, gated by AppMetadata.latestReleaseURL)
  ├── UpdateInstaller.swift        (Downloads, verifies, and swaps in a new version)
  ├── AppMetadata.swift            (Bundle ID, queue labels, GitHub Releases latest endpoint)
  ├── BezelStripLayout.swift       (Pure collapsed/popped/expanded notch-flush and Menu Bar Card frame geometry)
  └── L10n.swift                   (System / zh-Hans / zh-Hant / en localization)
```

Static boundary checks in `Scripts/validate-repo.py` enforce two strict rules:

1. No file in `Sources/DayFocusCore/` may import `AppKit`, `SwiftUI`, `Carbon`, or `ServiceManagement`.
2. `Sources/DayFocus/Theme/DrawerTheme.swift` may import only `SwiftUI`.

## Markdown Single-Source Storage Flow

Every day corresponds to one `YYYY-MM-DD.md` file inside `settings.storagePath` (default `~/Documents/DayFocus/`), with optional recurring templates in `<storagePath>/Routines/routines.md`:

1. **Read & Bind**: `MarkdownDocumentCodec` splits the file into its original lines and binds every **Big 3**, Task, and Note to its **Managed Lines** (`DailyMarkdownLayout`). Frontmatter, headings, prose, code fences, tables, and custom task statuses stay in the layout verbatim.
2. **Focus Isolation**: **Violet Focus** (`focusedBig3DateKey`, `focusedBig3Text`) and dismissed reminder signatures persist in `settings.json` under `~/Library/Application Support/DayFocus/` so transient UI focus never pollutes **Daily Markdown**.
3. **Merge, Patch & Write**: Before each save `DumpStore` reads the file again. If another editor changed it, `DailyMarkdownMerge` runs a three-way merge between the last synced layout, the items in memory, and the file, keeping item IDs stable. Only changed **Managed Lines** are then replaced, and the file is swapped atomically (`SharedMarkdownFile`). If the version swapped out is not the one that was read, it goes back and the merge starts over. A file another editor has just emptied is left alone until that save is complete. A reload is skipped when the file equals the last synced layout. A file that cannot be read is never overwritten. See [ADR-0001](adr/0001-edit-only-managed-lines.md).
4. **Archive & Carryover**: Non-today `YYYY-MM-DD.md` files load into sorted `DayArchive` snapshots for **Past-Day Cherry-Pick** and feed **Morning Whisper** carryover after midnight rollover.
5. **Missing Folder**: Only the default folder is created on demand. When a folder the user chose disappears, `syncStatus` becomes `.folderMissing`. Whatever a file could not take, for this or any other reason, is kept per file as `UnsavedText` in `unsaved.json` next to `settings.json`, so it survives midnight, a quit, and an update. It is merged into the file once that is possible, or into the new folder if one is picked.
6. **Uncovered Lines**: When an item arrives, leaves, or changes section, the saved text is read once more, so a fourth **Big 3** line or the details under a converted Task appear at once.
7. **Held Items**: While an item is being typed in (`holdItem` / `releaseItem`), a deletion made elsewhere or a midnight rollover leaves its row in place. It is written back only if the user changed it.

`Routines/routines.md` goes through the same layout, merge, and hold rules as a day file, with one list for the whole file.

## In-App Updates

`UpdateController` owns the steps shown in the update window. `UpdateInstaller` does the work off the main actor:

1. **Offer**: The in-app button appears only if the release has a `.zip` whose SHA-256 GitHub lists and the running app sits in a writable folder. Otherwise the window offers the `.dmg`.
2. **Stage**: The `.zip` is downloaded to a temporary folder on the app's own volume and must pass every check: SHA-256, bundle ID, announced version, intact code signature, and minimum macOS version. If the running app has a Developer ID, the new one must come from the same team.
3. **Swap**: The staged app replaces the current one, DayFocus quits, and a small shell process opens the new version once the old one is gone. If text is still being typed, the window waits for the user to press Reopen and warns once if the text is still there. Closing the window then keeps the download for later.

Until the swap, any failure, cancellation, or window closed during the download leaves the installed app untouched.

## Reminder, Rollover, and Hotkey Concurrency

- **Main-actor single ownership**: `DumpStore` and `DrawerPanelController` run strictly on `@MainActor`; `DayFocusCore` model structs are `Sendable` and `Equatable`.
- **Filesystem watcher**: `DirectoryChangeWatcher` runs one FSEvents stream for the storage folder on a serial utility `DispatchQueue`. It reports in-place saves (which editors such as Obsidian use), atomic saves, and the folder moving away or coming back, sorts them into today, past days, and routines, and ignores other files in a Vault. Reloads are debounced by 160 ms onto `@MainActor`.
- **Global hotkey**: `GlobalHotKeyManager` registers Carbon `EventHotKeyRef` presets (`⌥ Space`, `⇧⌘ D`, `⌥ D`, `⌃ Space`). Its C event callback reads `EventHotKeyID` and hops to `@MainActor` via `Task { @MainActor in ... }` to toggle the **Bezel Drawer** without Accessibility permissions.
- **Reminder and rollover ticker**: `AppDelegate` runs a 1-second `Timer` (with 0.2s tolerance) plus `NSCalendarDayChanged` and `NSWorkspace.didWakeNotification` observers, calling `store.checkMidnightRollover()` and `store.evaluateReminders(emitTrigger: true)` idempotently so newly due reminders trigger one pop-out pulse per date/signature while respecting persisted dismissals.
