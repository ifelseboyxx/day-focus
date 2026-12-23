# Changelog

All notable changes to `day-focus` are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.0] - 2026-12-23

### 新增

- 应用内直接更新：点「立即更新」后自动下载、核对、替换并重新打开，不用再拖 DMG。下载文件与 GitHub 公布的校验值不一致时不会安装；正在输入时会等你写完。从包含此功能的版本开始生效。
- 左键点菜单栏图标，面板直接在图标下方展开，菜单改为右键打开；悬停、点击顶栏与快捷键仍从屏幕顶部展开。

### 优化

- 存储目录位于 Obsidian Vault 时，改用 Obsidian 官方图标标示。

### 修复

- 昨天的重点全部完成后，不再提示「沿用昨天」。
- 写回 Markdown 时只改动你操作过的条目，其余内容逐字节保留。此前 `## Tasks` 下的说明文字、小标题与代码块会丢失，`## Meeting Notes` 等标题会被改写成 `## Notes`，子任务层级、`[/]` `[-]` 状态与 `^block-id` 会被破坏。
- 修复与其他编辑器同时编辑时互相覆盖的问题：保存前先合并磁盘上的最新改动，并能实时识别 Obsidian 等编辑器的原地保存。
- 外部改动同步后，未变化的条目不再整体刷新，底部也不再一直显示「已同步外部改动」。
- 自选的存储文件夹被移走或改名后，不再在原位置重建空文件夹，改为在底部提示；期间记录的内容会在文件夹恢复或重新选择后自动写入，中途跨过零点、退出或更新应用也不会丢失。
- 当天笔记与例行事项分别显示保存状态，其中一个保存成功不再掩盖另一个的失败。
- 两条同名任务、在其他编辑器中移到别的章节的任务，以及两边同时新建的任务，现在都能正确对应，不再勾错、重复或丢失提醒。
- 保存笔记时保留文件的创建时间与 Finder 标签；四个及以上反引号的代码块内的示例不再被当成任务。
- 用 VoiceOver 按菜单栏图标会打开面板，菜单可从「显示菜单」操作打开。
- 修改例行事项时只改动对应的那一行，`Routines/routines.md` 中手写的说明、标题与代码块不再丢失。
- 正在编辑的条目被其他编辑器删除，或编辑时跨过零点，已输入的文字不再丢失。
- 在其他编辑器中修改往日笔记或例行事项后，归档、晨间提示与例行列表会立即更新。
- 笔记中的第 4 条重点会在腾出位置后立即补上，待办转为闪念时会立即显示其下的缩进内容。
- 不再覆盖无法读取（非 UTF-8）的文件；关闭「午夜重置」时，跨天不再覆盖当天已有的笔记，也不再把前一天的日期、标题与其他章节带入新文件。

---

### Added

- Update from inside the app. Update Now downloads, verifies, and installs the new version, then reopens DayFocus, with no DMG to drag. A file that does not match the checksum on GitHub is never installed, and DayFocus waits until you finish typing. This works from the first version that includes it.
- Clicking the menu bar icon opens the drawer right below it, and the menu moves to right-click. Hover, clicking the top strip, and the shortcut still open it from the top of the screen.

### Changed

- Mark a storage folder inside an Obsidian Vault with the official Obsidian logo.

### Fixed

- Stop offering to reuse yesterday's Big 3 once all of it is done.
- Saving now changes only the items you touched and keeps everything else byte-identical. Previously prose, subheadings, and code blocks under `## Tasks` were lost, headings such as `## Meeting Notes` were rewritten to `## Notes`, and subtask nesting, `[/]` and `[-]` statuses, and `^block-id` anchors were damaged.
- Stop overwriting edits made at the same time in another editor. DayFocus merges the latest file before saving and notices in-place saves from editors such as Obsidian right away.
- Keep unchanged items in place after an external edit, and stop showing "Synced external edit" in the footer indefinitely.
- Stop recreating an empty folder when the storage folder you chose was moved or renamed. The footer reports it, and anything captured meanwhile is written once the folder returns or you pick a new one, even if midnight, a quit, or an update comes in between.
- Report problems saving the day and the routines separately, so one succeeding no longer hides the other failing.
- Tell apart tasks with the same text, tasks moved to another section elsewhere, and tasks created on both sides, instead of ticking the wrong one, duplicating it, or dropping its reminder.
- Keep a note's creation date and Finder tags when saving, and stop reading examples inside longer code fences as tasks.
- Pressing the menu bar icon with VoiceOver opens the drawer, and its Show menu action opens the menu.
- Change only the matching line when you edit a routine. Notes, headings, and code blocks you wrote in `Routines/routines.md` are no longer lost.
- Keep the text you are typing when another editor deletes that item or midnight passes during the edit.
- Refresh the archive, Morning Whisper, and routine list right away when past days or routines change in another editor.
- Move a fourth Big 3 line up as soon as there is room, and show the details under a task at once when it becomes a note.
- Never overwrite a file that cannot be read as UTF-8. With midnight reset turned off, a new day no longer overwrites a note that already exists or inherits the previous day's date, title, and other sections.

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

[Unreleased]: https://github.com/ifelseboyxx/day-focus/compare/v1.2.0...HEAD
[1.2.0]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.2...v1.2.0
[1.1.2]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/ifelseboyxx/day-focus/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/ifelseboyxx/day-focus/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/ifelseboyxx/day-focus/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/ifelseboyxx/day-focus/releases/tag/v1.0.0
