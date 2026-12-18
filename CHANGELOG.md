# Changelog

All notable changes to `day-focus` are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.2] - 2026-12-18

### 优化

- 将全仓仅剩的 3 处系统 `NSAlert`（已是最新版本、检查更新失败、切换存储目录迁移确认）与日常模板提醒保存按钮统一升级为跟随当前主题配色与深浅色外观的轻量原生弹窗及主按钮，彻底消除系统默认蓝色按钮与当前主题割裂的问题。

---

### Changed

- Replace the remaining 3 native `NSAlert` dialogs (up-to-date notice, update check failure, and storage folder migration confirmation) and the routine reminder popover Save button with theme-reactive `ThemedAlertController` / `ThemedPrimaryButton` controls that follow the active Settings theme and Light/Dark appearance.

## [1.1.1] - 2026-12-18

### 新增

- 升级软件更新提示为原生可滚动窗口，完整排版分类与条目并同步当前主题配色与深浅色外观，跟随「设置 -> 通用 -> 语言」自动切换中英文说明。
- 新增单实例启动保护，重复打开 DayFocus 时自动唤起已有实例而不再产生多个进程。

### 优化

- 修复设置面板切换顶部标签时的卡顿问题：改为非阻塞窗口缩放动画、顶部锚定表单内容、移除多余子树重建与异步状态回写，并缓存开机自启状态查询。
- 修复抽屉非激活态下的悬停失效问题：将抽屉内所有行级与行内日历悬停迁移为 AppKit `NSTrackingArea(.activeAlways)`，新增待办后无需右键或激活应用即可直接悬停显示定时、置顶、编辑与删除入口。
- 隔离今日重点、收件箱、历史归档与日常模板的行级悬停状态，避免鼠标划过列表时触发整块面板重绘，同时缓存 Markdown 解析正则并消除逐行 `DateFormatter` 分配。
- `Scripts/package-app.sh --install` 安装完成后自动清理 `dist/DayFocus.app`，避免本机同时出现两个应用副本。

---

### Added

- Upgrade software update prompts to a native scrollable window with structured release notes synced to the active theme, appearance, and language setting.
- Add single-instance launch protection so reopening DayFocus activates the existing instance instead of spawning duplicates.

### Changed

- Eliminate Settings toolbar tab switching lag by switching to non-blocking `NSAnimationContext` window resizes, top-anchored pane layout, non-observable popup anchors, and cached Launch at Login status.
- Fix drawer row and inline calendar hover not triggering in the non-activating panel before app activation by backing `HoverScope` with AppKit `NSTrackingArea(.activeAlways)` and toggling `acceptsMouseMovedEvents` with drawer expansion.
- Isolate row-level hover state across Big 3, Inbox, Archive, and Routine lists (`HoverScope`) and hoist per-line Markdown regexes while replacing per-line `DateFormatter` allocations.
- Clean up `dist/DayFocus.app` automatically after `./Scripts/package-app.sh --install` so Spotlight does not index duplicate bundles.

## [1.1.0] - 2026-12-18

### 新增

- 新增 5 套自适应深浅色主题（暮紫、暖纸、海岩、森苔、极简黑白）与全局外观切换（跟随系统 / 浅色 / 深色），可在「设置 -> 外观」随时切换。
- 新增行内日历与时间提醒编辑器，支持跨日提醒、快捷相对时间（`+15m`、`+30m`、`+1h` 且自动跨午夜顺延）与次日结转归一。
- 重构设置窗口为 macOS 原生工具栏样式，标签、复选框、滑块、下拉菜单与关于面板均实时跟随所选主题配色。
- 将菜单栏图标精简为紧凑的原生单色模板图标。

### 优化与修复

- 精细对齐刘海屏顶栏几何，收起态紧贴硬件刘海不遮挡菜单栏图标。
- 优化「今日重点」等本地化文案，保留底层 Markdown `## Big 3` 兼容。
- 修复提醒校验过去时间、收起行内添加栏时残余编辑器状态以及关于面板实时主题同步问题。

---

### Added

- Add 5 curated adaptive Light and Dark themes (`violet`, `warmPaper`, `slateOcean`, `forestSage`, `monochrome`) paired with a global Appearance switcher (`System` / `Light` / `Dark`) in Settings -> Appearance.
- Add inline calendar date and time reminder editor supporting multi-day dated reminders (`@YYYY-MM-DD HH:mm`), quick relative chips (`+15m`, `+30m`, `+1h` with automatic midnight rollover), localized relative labels, and morning carryover normalization.
- Redesign Settings into a native macOS `.preference` toolbar window with theme-reactive toolbar tabs, custom checkboxes, keyboard-accessible slider, neutral popup pickers, and dedicated Storage and Appearance panes.
- Add a native macOS About panel with live theme-synced repository links and window-wide cursor/selection accent synchronization.
- Replace the wide three-dot status indicator with a compact monochrome macOS menu bar template icon.

### Changed

- Refine notch-display top-bezel alignment to prevent menu bar overlap while keeping an obsidian collapsed shell on hardware-notch MacBooks.
- Replace raw `Big 3` UI copy with natural localized Focus labels across simplified Chinese, traditional Chinese, and English while preserving Markdown `## Big 3` compatibility.
- Remove static `NSAccentColorName` from `Info.plist` / `Resources/Assets.car` so every theme recolors controls, cursors, and links dynamically without purple leakage.

### Fixed

- Reject past dates and elapsed times in the reminder editor before saving, and read live `now` values instead of frozen open-time snapshots.
- Clear hidden `.newBig3` reminder editor state when collapsing the inline Big 3 add row so shortcuts and inbox scroll height recover immediately.
- Add `.contextMenu` and `.accessibilityAction` sync actions on Archive rows, native checkbox accessibility state, keyboard arrow control on the dwell slider, and `accessibilityReduceMotion` support in Routines.
- Fix About panel window identification and live theme restyling with explicit `NSUserInterfaceItemIdentifier` tracking.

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

[Unreleased]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.2...HEAD
[1.1.2]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/ifelseboyxx/day-focus/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/ifelseboyxx/day-focus/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/ifelseboyxx/day-focus/releases/tag/v1.0.0
