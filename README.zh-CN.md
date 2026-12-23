<div align="center">
  <br />
  <img src="Resources/AppIcon-1024.png" width="104" height="104" alt="DayFocus 图标" />
  <h1>DayFocus</h1>
  <p>
    <strong>把今天的重点、待办与闪念，收进 Mac 顶部的一块黑曜石画布。</strong><br />
    原生 macOS 顶栏每日 Inbox，底层只保留一份纯 Markdown。
  </p>

  <p>
    <a href="https://github.com/ifelseboyxx/day-focus/releases/latest">
      <img src="https://img.shields.io/badge/下载-v1.1.2%20(.dmg)-7C3AED?style=for-the-badge&logo=apple&logoColor=FFFFFF&labelColor=2E1065" alt="下载 v1.1.2 DMG" />
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-6D28D9?style=flat-square&labelColor=F3F0FF" alt="macOS 14+" />
    <img src="https://img.shields.io/badge/架构-Apple%20Silicon-6D28D9?style=flat-square&labelColor=F3F0FF" alt="Apple Silicon" />
    <img src="https://img.shields.io/badge/Swift-6.0-6D28D9?style=flat-square&labelColor=F3F0FF" alt="Swift 6" />
    <img src="https://img.shields.io/badge/存储-纯%20Markdown-6D28D9?style=flat-square&labelColor=F3F0FF" alt="纯 Markdown" />
    <img src="https://img.shields.io/badge/License-MIT-6D28D9?style=flat-square&labelColor=F3F0FF" alt="MIT License" />
  </p>

  <p>
    <a href="README.md">English</a> &nbsp;·&nbsp; <strong>简体中文</strong>
  </p>

  <br />
  <img src="docs/hero-zh.png" width="100%" alt="DayFocus 产品界面预览" />

  <p>
    <a href="https://ifelseboyxx.github.io/day-focus/media/day-focus-film-zh.mp4"><strong>演示视频</strong></a>（18 秒，1080p60，MP4，约 2 MB）
  </p>
</div>

<br />

## 平时隐身，需要时一秒到位

大多数笔记与待办软件太重，只是想记下一句闪念或盯紧今天的重点，却要切窗口、选分类、翻目录。**DayFocus** 反其道而行：鼠标滑到屏幕顶部中央（或按 `⌥ Space`），黑曜石画布顺滑展开，写完即走，不打断心流。

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>顶部黑曜石流态画布</h3>
      <p>以非对称有机非线性弹簧从屏幕顶部边缘展开，支持多屏自动跟随指针；自由选择悬停、点击或仅菜单栏唤出。</p>
    </td>
    <td width="50%" valign="top">
      <h3>今日重点与暮紫专注</h3>
      <p>1 至 3 项动态重点，无空槽焦虑，支持 120Hz 原生拖拽改序；可将当前最想攻克的 1 件事点亮为<strong>暮紫专注</strong>，收起态在刘海正下方轻柔显示任务标题。</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>极简菜单栏图标 · 零遮挡刘海贴合</h3>
      <p>菜单栏采用正方形原生单色模板图标，不再占用多余宽度；刘海屏收起态零横向伸出，不遮挡菜单文字与系统图标，常驻待机接近 0% CPU 占用。</p>
    </td>
    <td width="50%" valign="top">
      <h3>纯 Markdown · 自动识别 Vault</h3>
      <p>按日保存为 <code>YYYY-MM-DD.md</code> 唯一源文件，外部修改双向实时同步；自动向上识别 <code>.obsidian</code> Vault，写回时无损保留自定义 frontmatter 与其它章节。</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>零摩擦底部输入</h3>
      <p>输入框常驻底部，新条目自然追加到末尾。「全部」下默认记 Todo、按 <code>Tab</code> 切 Note；「待办 / 闪念」下自动锁定对应类型。</p>
    </td>
    <td width="50%" valign="top">
      <h3>历史归档、时区与防误触</h3>
      <p>点进任意过往日期查看详情并单条同步回今日；支持独立时区选择、午夜切日、行内双击失焦自动保存、防双击误删二次确认，以及简中 / 繁中 / English。</p>
    </td>
  </tr>
</table>

<br />

## 只保留一份干净的 Markdown

每天对应一份纯文本 `YYYY-MM-DD.md`（默认位于 `~/Documents/DayFocus/`，也可直接指向 Obsidian Vault 内的任意目录并一键迁移历史笔记）：

```markdown
---
date: 2026-12-15
type: day-focus
---

# DayFocus · 2026-12-15

## Big 3
- [ ] 发布 DayFocus v1.0.0
- [x] 打磨展开非线性弹簧动效

## Tasks
- [ ] 录制 30 秒产品演示 `10:15`

## Notes
- `10:22` 好工具平时隐身，需要时一秒到位。
```

<br />

## 下载安装

1. 前往 [**Releases**](https://github.com/ifelseboyxx/day-focus/releases/latest) 下载 **`DayFocus-1.1.2-macOS-arm64.dmg`**。
2. 打开 `.dmg`，将 **DayFocus.app** 拖入 **Applications**。
3. 打开 **DayFocus** 即可使用。

之后的新版本可以在应用内点「立即更新」直接安装（1.1.2 之后的版本支持）。

> **首次打开说明（Gatekeeper）：** 本应用以免费开源方式分发，暂未接入付费 Apple Developer Program 公证。若拖入「应用程序」后首次双击提示「Apple 无法验证……恶意软件」，请任选以下方式放行：
> - 打开「系统设置 -> 隐私与安全性」，在页面底部点击「仍要打开」。
> - 或在终端执行 `xattr -cr /Applications/DayFocus.app` 后重新打开。

<br />

## 快捷键

| 快捷键 | 功能 |
| :--- | :--- |
| `⌥ Space` | 展开 / 收起面板（可在设置中更改） |
| `Tab` / `⌘ T` | 切换待办 / 闪念（「全部」分类下） |
| `@` | 给待办 / 今日重点设提醒时间（支持日历选日期与时间，`↑↓←→` 选择，`↵` 确认） |
| `↵` | 写入条目并追加至末尾 |
| `⌘ 1` `⌘ 2` `⌘ 3` | 快速勾选今日重点第 1 至 3 项 |
| `⌘ ←` / `⌘ →` | 切换全部 / 待办 / 闪念过滤（输入栏为空时） |
| `⌘ Z` | 撤销删除或跳过结转 |
| `⌘ B` | 打开 / 返回历史归档 |
| `⌘ P` | 固定 / 取消固定面板 |
| `⌘ H` | 显示 / 隐藏已完成待办 |
| `⌘ ,` | 打开偏好设置 |
| `Esc` / `⌘ W` | 取消删除或编辑，返回，或收起面板 |
| `⌘ Q` | 退出 DayFocus |

<br />

## 自定义样式与功能扩展

- **视觉主题**：配色、尺寸、字体与弹簧动效参数统一收口在 [Sources/DayFocus/Theme/DrawerTheme.swift](Sources/DayFocus/Theme/DrawerTheme.swift)（纯 SwiftUI，菜单栏原生单色模板图标位于 `MenuBarIcon.swift`）。
- **模块化面板**：顶栏抽屉、**Big 3** 卡片、**Unified Inbox**、历史归档与提醒气泡拆分在 `Sources/DayFocus/Drawer/` 下。
- **纯核心逻辑**：Markdown 编解码、**Routine Template** 每日模板、**Morning Whisper** 跨夜结转与文件监听位于纯 `Sources/DayFocusCore/`，零 UI 框架耦合。

<br />

## 验证与从源码构建

需要 **macOS 14+** 与 **Swift 6**（零第三方包依赖）：

```bash
./Scripts/verify.sh
./Scripts/selftest.sh
./Scripts/package-app.sh --install
./Scripts/build-dmg.sh
```

`./Scripts/verify.sh` 会依次执行 `Scripts/validate-repo.py`、`swift build -Xswiftc -warnings-as-errors` 与 `swift test`。

<br />

## 致谢与开源协议

本项目基于 [qizong007/today-dump](https://github.com/qizong007/today-dump) Fork 演进，遵循 [MIT License](LICENSE) 开源。

Obsidian 名称与图标是 Obsidian 的商标，此处按原样使用，仅用于标示检测到的 Vault，不在 MIT License 授权范围内。DayFocus 与 Obsidian 官方无关联。

演示短片配乐："Effervescence" by Scott Buckley，依据 [CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/) 许可使用（www.scottbuckley.com.au）。
