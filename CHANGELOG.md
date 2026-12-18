# Changelog

All notable changes to `day-focus` are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.0] - 2026-12-18

### Added

- Add 5 curated adaptive Light and Dark themes (`violet`, `warmPaper`, `slateOcean`, `forestSage`, `monochrome`) paired with a global Appearance switcher (`System` / `Light` / `Dark`) in Settings -> Appearance.
- Add inline calendar date and time reminder editor (`ReminderCalendarEditorView`) supporting multi-day dated reminders (`@YYYY-MM-DD HH:mm`), quick relative chips (`+15m`, `+30m`, `+1h` with automatic midnight rollover), localized relative labels, and morning carryover normalization.
- Redesign Settings into a native macOS `.preference` toolbar window (`SettingsWindowController`) with theme-reactive toolbar tabs, custom checkboxes, keyboard-accessible slider, neutral popup pickers, and dedicated Storage and Appearance panes.
- Add a native macOS About panel (`AboutPanel`) with live theme-synced repository links and window-identifier tracking (`ThemeWindowSync`) synchronizing AppKit text cursors and selection highlights across all windows.
- Replace the wide three-dot status indicator with a compact monochrome macOS menu bar template icon (`MenuBarIcon`).

### Changed

- Refine notch-display top-bezel alignment (`BezelStripMetrics` and `TopBezelGeometry`) to prevent menu bar overlap while keeping an obsidian collapsed shell on hardware-notch MacBooks.
- Replace raw `Big 3` UI copy with natural localized Focus labels across simplified Chinese, traditional Chinese, and English while preserving Markdown `## Big 3` compatibility.
- Remove static `NSAccentColorName` from `Info.plist` / `Resources/Assets.car` so every theme recolors controls, cursors, and links dynamically without purple leakage.

### Fixed

- Reject past dates and elapsed times in the reminder editor before saving to prevent immediate unintended alarm triggers, and read live `now` values instead of frozen open-time snapshots.
- Clear hidden `.newBig3` reminder editor state when collapsing the inline Big 3 add row so shortcuts and inbox scroll height recover immediately.
- Add `.contextMenu` and `.accessibilityAction` sync actions on Archive rows, native checkbox accessibility state on `ThemedCheckboxToggleStyle`, keyboard arrow control on `ThemedSlider`, and `accessibilityReduceMotion` support in `SettingsRoutinesTab`.
- Fix `AboutPanel` window identification and live theme restyling by replacing `className` sniffing and redundant `window.close()` calls with explicit `NSUserInterfaceItemIdentifier` tracking.

## [1.0.1] - 2026-12-18

### Changed

- Refresh visual identity to a monochrome mineral **Iris Violet** scale (**Violet Focus**): replace `DrawerTheme.Colors.accentGold` with `accentViolet` (`#B894FA` on dark bezel) and `doneGreen` with calm muted lavender `doneViolet` (`#887CB0` on dark bezel), adapt menu bar status dots across light (`#7C3AED` / `#6E6291`) and dark (`#B894FA` / `#887CB0`) menu bars in `StatusDotPalette`, and tint Vault/Todo surfaces accordingly.
- Redesign `Icon/AppIcon.icon` to a mineral amethyst-violet (`#613BC2`) Liquid Glass tile with layered crystal-white and luminous-lilac checkmark planes, recompiling `Resources/Assets.car`, `Resources/AppIcon.icns`, and `Resources/AppIcon-1024.png`.
- Redesign README product showcase (`docs/hero-en.png`, `docs/hero-zh.png`) into an airy pearl-lavender editorial bento layout and refresh `Resources/DMGBackground.png` and README badges to match.

## [1.0.0] - 2026-12-18

### Added

- Launch **DayFocus** (`com.ifelseboyxx.dayfocus`), a zero-dependency Swift 6 macOS 14+ top-bezel and menu-bar daily inbox storing pure Markdown (`YYYY-MM-DD.md` and `Routines/routines.md`) with lossless YAML frontmatter, custom heading, and trailing-section preservation plus Obsidian Vault detection.
- Redesign collapsed notch-display bezel geometry (`BezelStripMetrics`) so the right edge stays flush against the physical camera housing (`8pt` concave fillet, `0pt` vertical protrusion) while displaying status dots, Warm Gold Focus text, and due reminders on the left shoulder without obstructing menu bar icons.
- Add multi-action Undo stack (`Command + Z` and inline undo banner) covering Big 3 deletion, Inbox deletion, Routine deletion, and Morning Whisper dismissal.
- Add full `.contextMenu` row menus (including Todo <-> Note conversion, focus toggle, inline edit, reminder management, reorder, copy, and delete) and expanded keyboard shortcuts (`Command + B` archive, `Command + P` pin, `Command + H` completed visibility, `Command + Left/Right` filters, `Command + Z` undo).
- Complete native grouped macOS Settings (`General`, `Routine`, `Shortcuts`) exposing ambient dots, hover dwell delay, midnight reset toggle, Launch at Login status and System Settings shortcut, focus preview length up to 24 characters, and a full shortcuts cheat sheet.
- Add VoiceOver accessibility labels across bezel controls, checkboxes, and menu bar status items, paired with `@Environment(\.accessibilityReduceMotion)` support replacing springs and continuous pulses with dissolves.
- Add layered Liquid Glass app icon (`Icon/AppIcon.icon` compiled into `Resources/Assets.car`, `Resources/AppIcon.icns`, and `Resources/AppIcon-1024.png`), redesigned `Resources/DMGBackground.png` and `docs/hero-{en,zh}.png`, and neutral `VaultBadgeIcon`.
- Add 4pt design tokens (`DrawerTheme`, `Grid`, `StatusDotPalette`), layout verification (`Scripts/grid-lint.sh`, `Scripts/check-layout.swift`, `Scripts/snap.sh`), in-app self-test (`Scripts/selftest.sh`), repository validation (`Scripts/validate-repo.py`, `Scripts/verify.sh`), GitHub Releases update checks (`AppMetadata.latestReleaseURL`), and GitHub Actions `CI` and `Release` workflows.

### Notes

- Evolved from the MIT-licensed `qizong007/today-dump` v0.1.3 baseline, preserving upstream MIT copyright alongside `ifelseboyxx` in `LICENSE` and keeping read compatibility for legacy `type: today-dump` daily Markdown frontmatter.

[Unreleased]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/ifelseboyxx/day-focus/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/ifelseboyxx/day-focus/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/ifelseboyxx/day-focus/releases/tag/v1.0.0
