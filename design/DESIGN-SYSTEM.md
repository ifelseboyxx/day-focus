# Design System — DayFocus

DayFocus pairs an intentional hardware-blending obsidian canvas (`BezelDrawerPanel`) with native macOS Light/Dark controls (`SettingsView`). Every visual value comes from centralized tokens so Views remain consistent and maintainable.

## Token Files

| File | Scope | Contents |
| :--- | :--- | :--- |
| `Sources/DayFocus/Theme/DrawerTheme.swift` | Pure SwiftUI only (`import SwiftUI`) | `Colors`, `Metrics`, `Typography`, `Motion` for the obsidian bezel panel |
| `Sources/DayFocus/Theme/Grid.swift` | SwiftUI + layout verification | `Space` (`4pt` scale), `Radius` (`6/8/10/12/18/26`), `GridProbes`, `GridOverlay` |
| `Sources/DayFocus/Theme/StatusDotPalette.swift` | AppKit menu bar icon (`import AppKit`) | `NSColor` equivalents matching `DrawerTheme.Colors` exactly |

## Colors

- **Obsidian Surface**: `bezelObsidian` (`#060609`) for the top-bezel silhouette; translucent subtle white steps (`0.04` hover, `0.06` card, `0.10` hairline, `0.14` subtle separator) for layering without harsh borders.
- **Text Ink**: High-legibility `textPrimary` (`0.94`), `textSecondary` (`0.68`), `textMuted` (`0.52`), `textDim` (`0.42`, bumped for readable metadata/completed contrast), `textPlaceholder` (`0.38`), `textFaint` (`0.34`).
- **Semantic Accents**:
  - `accentViolet` (`#B894FA` on dark bezel; adaptive `#7C3AED` / `#B894FA` on light/dark menu bar): Big 3 badge, Violet Focus halo/strip dot, active reminder badge, drop well accent.
  - `doneViolet` (`#887CB0` on dark bezel; adaptive `#6E6291` / `#887CB0` on light/dark menu bar): calm muted-lavender completed checkboxes and settled status dots in the monochrome violet scale.
  - `noteSlate` (`#8A87A3`): vertical note pill bar.
  - `vaultAccent` (`#AB9CFA`): neutral Vault Marker icon tint.
  - `alertRed` (`#FB7185`): destructive delete confirmation and failure dot.
  - `dueWarmGlow` (`#FCA5A5`): pulsing/lit due-reminder ring and strip pop highlight.
- **Native Settings**: Uses semantic system materials, `.formStyle(.grouped)`, system accent `.tint`, and native Light/Dark adaptation without overriding `NSApp.appearance`.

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
