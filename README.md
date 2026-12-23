<div align="center">
  <br />
  <img src="Resources/AppIcon-1024.png" width="104" height="104" alt="DayFocus App Icon" />
  <h1>DayFocus</h1>
  <p>
    <strong>Your calm daily Inbox living quietly inside the top bezel of your Mac.</strong><br />
    Big 3, Tasks, and Quick Notes in one obsidian canvas, backed by pure Markdown.
  </p>

  <p>
    <a href="https://github.com/ifelseboyxx/day-focus/releases/latest">
      <img src="https://img.shields.io/badge/Download-v1.1.2%20(.dmg)-7C3AED?style=for-the-badge&logo=apple&logoColor=FFFFFF&labelColor=2E1065" alt="Download v1.1.2 DMG" />
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-6D28D9?style=flat-square&labelColor=F3F0FF" alt="macOS 14+" />
    <img src="https://img.shields.io/badge/Arch-Apple%20Silicon-6D28D9?style=flat-square&labelColor=F3F0FF" alt="Apple Silicon" />
    <img src="https://img.shields.io/badge/Swift-6.0-6D28D9?style=flat-square&labelColor=F3F0FF" alt="Swift 6" />
    <img src="https://img.shields.io/badge/Storage-Pure%20Markdown-6D28D9?style=flat-square&labelColor=F3F0FF" alt="Pure Markdown" />
    <img src="https://img.shields.io/badge/License-MIT-6D28D9?style=flat-square&labelColor=F3F0FF" alt="MIT License" />
  </p>

  <p>
    <strong>English</strong> &nbsp;·&nbsp; <a href="README.zh-CN.md">简体中文</a>
  </p>

  <br />
  <img src="docs/hero-en.png" width="100%" alt="DayFocus Product Preview" />

  <p>
    <a href="https://ifelseboyxx.github.io/day-focus/media/day-focus-film-en.mp4"><strong>Demo video</strong></a> (18 s, 1080p60, MP4, 2 MB)
  </p>
</div>

<br />

## Designed to stay invisible until you need it

Most note and task apps pull you into folders, tags, and heavy workspaces just to capture a passing thought. **DayFocus** does the opposite: glide your pointer to the top center of your screen (or press `⌥ Space`), drop what matters into today's canvas, and go right back to work.

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Fluid Top-Bezel Canvas</h3>
      <p>Emerges from the display edge with an organic non-linear spring and follows your pointer across multiple monitors. Choose Hover, Click, or Menu Bar activation.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Big 3 & Violet Focus</h3>
      <p>Keep 1 to 3 priorities without empty-slot clutter. Drag at 120Hz to reprioritize, or spotlight your single active task in <strong>Violet Focus</strong> so it stays visible right in the collapsed Top Bezel Strip.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Compact Menu Bar & Quiet Notch</h3>
      <p>A square monochrome template icon sits unobtrusively in the macOS menu bar while the Top Bezel Strip stays flush inside MacBook camera notches—never covering app menus or status icons—with near-zero idle CPU.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Pure Markdown & Vault Ready</h3>
      <p>One daily <code>YYYY-MM-DD.md</code> file is the single source of truth with real-time two-way sync. Automatically detects enclosing <code>.obsidian</code> Vaults while preserving custom frontmatter and extra sections.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Zero-Friction Capture</h3>
      <p>Bottom-anchored input appends naturally to the end of your list. Press <code>Tab</code> to toggle Todo / Note in <strong>All</strong>; <strong>Tasks</strong> and <strong>Notes</strong> tabs lock capture to their respective type.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Past Days, Time Zones & Safety</h3>
      <p>Inspect any previous day and cherry-pick items back into Today. Supports independent time zones, midnight rollover, inline blur-to-save editing, two-step delete confirmation, and EN / 简中 / 繁中.</p>
    </td>
  </tr>
</table>

<br />

## One Clean Markdown File, Zero Lock-In

Every day lives in a plain `YYYY-MM-DD.md` file (default `~/Documents/DayFocus/`, or any folder inside your Obsidian Vault). Edit it in DayFocus or any external editor; both stay in live sync.

```markdown
---
date: 2026-12-15
type: day-focus
---

# DayFocus · 2026-12-15

## Big 3
- [ ] Ship DayFocus v1.0.0
- [x] Polish organic spring physics

## Tasks
- [ ] Record launch clip `10:15`

## Notes
- `10:22` Great tools stay invisible until you need them.
```

<br />

## Install

1. Download **`DayFocus-1.1.2-macOS-arm64.dmg`** from [**Releases**](https://github.com/ifelseboyxx/day-focus/releases/latest).
2. Open the `.dmg` and drag **DayFocus.app** into **Applications**.
3. Launch **DayFocus**.

Later versions can be installed from inside the app with **Update Now** (available in versions after 1.1.2).

> **First-launch note (Gatekeeper):** DayFocus is distributed as a free open-source build without paid Apple Developer Program notarization. If macOS reports that it cannot verify `DayFocus.app` on first launch, use either option:
> - Open **System Settings -> Privacy & Security** and click **Open Anyway** next to DayFocus.
> - Or run `xattr -cr /Applications/DayFocus.app` in Terminal, then open the app again.

<br />

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `⌥ Space` | Expand / collapse drawer (customizable) |
| `Tab` / `⌘ T` | Switch Todo / Note (in **All** tab) |
| `@` | Set a reminder time on a Todo / Big 3 (`↑↓←→` pick, `↵` confirm) |
| `↵` | Capture item to bottom of list |
| `⌘ 1` `⌘ 2` `⌘ 3` | Toggle Big 3 item 1 to 3 |
| `⌘ ←` / `⌘ →` | Switch All / Tasks / Notes filter (when composer is empty) |
| `⌘ Z` | Undo last delete or carryover dismissal |
| `⌘ B` | Toggle Archive view |
| `⌘ P` | Pin / unpin drawer |
| `⌘ H` | Show / hide completed tasks |
| `⌘ ,` | Open Settings |
| `Esc` / `⌘ W` | Cancel delete or edit, go back, or collapse |
| `⌘ Q` | Quit DayFocus |

<br />

## Customize Styles and Features

- **Visual Theme**: All colors, metrics, typography, and spring animations live in [Sources/DayFocus/Theme/DrawerTheme.swift](Sources/DayFocus/Theme/DrawerTheme.swift) (pure SwiftUI, paired with `MenuBarIcon.swift` for the monochrome AppKit menu bar glyph).
- **Modular UI**: Drawer panels, **Big 3** rows, **Unified Inbox**, archive browser, and reminder popovers are separated under `Sources/DayFocus/Drawer/`.
- **Pure Core**: Parsing, **Daily Markdown** codecs, **Routine Template** rules, **Morning Whisper** carryover, and storage sync live in `Sources/DayFocusCore/` with zero UI framework imports.

<br />

## Verify and Build from Source

Requires **macOS 14+** and **Swift 6** (with zero external package dependencies):

```bash
./Scripts/verify.sh
./Scripts/selftest.sh
./Scripts/package-app.sh --install
./Scripts/build-dmg.sh
```

`./Scripts/verify.sh` runs `Scripts/validate-repo.py`, `swift build -Xswiftc -warnings-as-errors`, and `swift test`.

<br />

## Credits and License

Forked from [qizong007/today-dump](https://github.com/qizong007/today-dump) and maintained under the [MIT License](LICENSE).

The Obsidian name and logo are trademarks of Obsidian, used unmodified to mark a detected Vault. They are not covered by the MIT License, and DayFocus is not affiliated with Obsidian.

Demo film music: "Effervescence" by Scott Buckley, released under [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) (www.scottbuckley.com.au).
