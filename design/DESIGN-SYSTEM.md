# Design System — DayFocus

DayFocus pairs an adaptive Light/Dark bezel drawer (`BezelDrawerPanel` via `DrawerPalette`) with native macOS Light/Dark controls (`SettingsView` and `AboutPanel`), controlled globally by Settings -> Appearance (`System / Light / Dark`). Every visual value comes from centralized tokens so Views remain consistent and maintainable.

## Token Files

| File | Scope | Contents |
| :--- | :--- | :--- |
| `Sources/DayFocus/Theme/DrawerTheme.swift` | Pure SwiftUI only (`import SwiftUI`) | Base `DrawerPalette` (`lightPalette` / `darkPalette`, `onAccent`), `Colors`, `Metrics`, `Typography`, `Motion` |
| `Sources/DayFocus/Theme/DrawerThemePresets.swift` | SwiftUI + `DayFocusCore` | 5 curated Light/Dark theme palettes (`violet`, `warmPaper`, `slateOcean`, `forestSage`, `monochrome`), swatch previews, `settingsTint`, `settingsAccentText`, `accentSRGB` |
| `Sources/DayFocus/Theme/ThemeWindowSync.swift` | AppKit + `DayFocusCore` | Synchronizes `NSTextView` insertion cursor (`insertionPointColor`), text selection highlights, and live About links across all windows when `AppTheme` changes |
| `Sources/DayFocus/Settings/SettingsThemedControls.swift` | SwiftUI + `DayFocusCore` | Theme-reactive `.preference` toolbar tabs (`SettingsToolbarTabView`), `ThemedCheckboxToggleStyle`, `ThemedSlider`, and neutral `ThemedPopupPicker` |
| `Sources/DayFocus/Theme/Grid.swift` | SwiftUI + layout verification | `Space` (`4pt` scale), `Radius` (`6/8/10/12/18/26`), `GridProbes`, `GridOverlay` |
| `Sources/DayFocus/Theme/MenuBarIcon.swift` | AppKit menu bar template icon (`import AppKit`) | Compact 18x18 monochrome `isTemplate` folded-checkmark glyph echoing `Icon/AppIcon.icon` |

## Colors, Themes & Adaptive Light/Dark Surfaces

- **Appearance Mode (`AppAppearance`)**: Defaults to `.system` and follows macOS Light/Dark automatically, or can be pinned to `.light` / `.dark` in Settings -> Appearance (`NSApp.appearance`).
- **Curated Themes (`AppTheme`)**: Orthogonal to Light/Dark mode and selected via the dual-tone circular swatch picker (`ThemeSwatchPickerView`) in Settings -> Appearance, updating the drawer, Settings controls/links, and About panel live:
  1. `violet` (default): Porcelain `#F7F7FA` / Obsidian `#060609` + Brand Violet (`#7C3AED` / `#B894FA`)
  2. `warmPaper`: Warm Cream `#F8F4EC` / Espresso `#120F0C` + Terracotta Amber (`#C25E18` / `#F0A45D`)
  3. `slateOcean`: Cool Ice `#F3F6FA` / Midnight Ocean `#070B12` + Cobalt Blue (`#2563EB` / `#60A5FA`)
  4. `forestSage`: Sage Mist `#F3F7F4` / Spruce Night `#070E0A` + Forest Green (`#15803D` / `#5CD68D`)
  5. `monochrome`: Neutral Paper `#F5F5F6` / Matte Black `#050506` + Charcoal/Silver (`#27272A` / `#E4E4E7`, using dark `onAccent` `#121214` on solid silver fills and graphite `#575761` `settingsTint` for native macOS white-checkmark controls)
- **Smart Notch Continuity**: On MacBooks with a physical black camera notch (`hasCameraHousing == true`), the collapsed top strip keeps an obsidian black shell (`forceObsidianShell`) regardless of active theme or Light/Dark mode so it stays optically continuous with the hardware notch while displaying the chosen theme's accent dot and focus text; the expanded drawer and non-notch displays render the full theme palette.
- **Semantic Invariants**:
  - Text on solid accent buttons/pills always uses `palette.onAccent` (never fixed `Color.white`).
  - No static `NSAccentColorName` is baked into `Info.plist` / `Assets.car`: every app surface (Drawer `.tint(palette.accent)`, AppKit `NSTextView` cursors/selections via `ThemeWindowSync`, Settings toolbar tabs, checkboxes, slider, neutral popup buttons, links, vault icons, routine chips, and About links) dynamically reflects the active `AppTheme` without purple leakage.
  - `alertRed` / `deleteRed` / `settingsAlertRed`: strictly reserved for urgent/danger semantics only — actively due reminders (`isDue`), destructive delete confirmation, and input validation errors / hotkey conflicts.
  - `dueWarmGlow` (`#FCA5A5`): pulsing/lit due-reminder ring and strip pop highlight.
- **Native Settings & About**: Uses native `NSWindow` with `window.toolbarStyle = .preference` (`SettingsWindowController`), right-aligned labels + left-aligned controls on a single vertical spine (`SettingsPaneContainer`/`SettingsPaneRow`), native checkboxes, adaptive Light/Dark theme accents, and the standard macOS About panel (`AboutPanel`).

## Spacing (`Space`) & Radius (`Radius`)

- Every view padding, gap, and frame uses `Space` on a strict **4 pt grid** (`0`, `1`, `2`, `4`, `8`, `12`, `16`, `20`, `24`, `32`), or an annotated `// grid: ok <reason>` exception only for physical notch/optical centering or `1/2 pt` hairline alignment.
- `Radius`: `xs = 6` (chips, reminder pills, keycaps), `sm = 8` (buttons, composer box), `row = 10` (row hover pills), `md = 12` (cards, Whisper/Undo banner, menus), `lg = 18` (expanded drawer / floating containers).
- Concentric corners: inner element corner radius equals outer radius minus inset (`18 - 6 = 12`, `12 - 4 = 8`).

## Typography (`DrawerTheme.Typography`)

- **Minimum Size Floor**: **10 pt** minimum across all UI (`micro` raised from `9.5` to `10`). Never drop below `10 pt` inside interactive drawers, rows, badges, or popovers.
- **Scale**:
  - `caption` / `badge`: `10.5–11 pt` medium/semibold
  - `micro`: `10 pt` semibold (`fontVariant(.smallCaps)` / tracked badges)
  - `sectionHeader`: `11 pt` bold (`.tracking(0.6)`)
  - `body`: `12.5–13 pt` regular/medium (drawer tasks & notes)
  - `dateTitle`: `13 pt` semibold
  - `clockDisplay`: `10.5–11 pt` `.monospacedDigit()`
- **Number Formatting**: Apply `.monospacedDigit()` on all clocks, reminder times (`HH:mm`), counters (`01..03`), and countdown/archive item counts.

## Motion & Accessibility

- Read `@Environment(\.accessibilityReduceMotion)` in animated views and respect `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion` in `DrawerPanelController` / panel shrink timers.
- **Reduce Motion behavior**:
  - Replace spring bounces (`panelExpand`, `panelCollapse`, `rowReorder`) with crisp linear/opacity transitions (`0.14s` dissolve or `nil` animation).
  - Disable continuous pulse scaling/rotation (`duePulse`) and keep a clear static tint indicator instead.
- **Controls & VoiceOver**:
  - Every icon-only button, toggle checkbox, reminder chip, and top-bezel collapsed trigger has explicit `.accessibilityLabel` (plus `.accessibilityValue` / `.accessibilityHint` where state matters).
  - Hover-only row buttons are mirrored in `.contextMenu` and keyboard shortcuts so pointer-less users and VoiceOver can reach every action.
