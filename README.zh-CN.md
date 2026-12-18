<div align="center">
  <br />
  <img src="Resources/AppIcon-1024.png" width="104" height="104" alt="DayFocus 图标" />
  <h1>DayFocus</h1>
  <p>
    <strong>把今天的 Big 3、待办与闪念，收进 Mac 顶部的一块黑曜石画布。</strong><br />
    原生 macOS 顶栏每日 Inbox，底层只保留一份纯 Markdown。
  </p>

  <p>
    <a href="https://github.com/ifelseboyxx/day-focus/releases/latest">
      <img src="https://img.shields.io/badge/下载-v1.0.1%20(.dmg)-7C3AED?style=for-the-badge&logo=apple&logoColor=FFFFFF&labelColor=2E1065" alt="下载 v1.0.1 DMG" />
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
      <h3>Big 3 与暮紫专注</h3>
      <p>1 至 3 项动态重点，无空槽焦虑，支持 120Hz 原生拖拽改序；可将当前最想攻克的 1 件事点亮为<strong>暮紫专注</strong>，收起态顶栏常驻显示任务标题。</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>三色呼吸信号灯</h3>
      <p>菜单栏与顶栏 <code>• • •</code> 实时映射 Big 3 状态：高光鸢尾紫专注中、沉静雾薰衣草已完成、静谧灰待办，常驻待机接近 0% CPU 占用。</p>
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

1. 前往 [**Releases**](https://github.com/ifelseboyxx/day-focus/releases/latest) 下载 **`DayFocus-1.0.1-macOS-arm64.dmg`**。
2. 打开 `.dmg`，将 **DayFocus.app** 拖入 **Applications**。
3. 打开即可使用（若使用无 Developer ID 签名的本地或 CI ad-hoc 构建，首次打开需在「系统设置 -> 隐私与安全性」中允许运行）。

<br />

## 快捷键

| 快捷键 | 功能 |
| :--- | :--- |
| `⌥ Space` | 展开 / 收起面板（可在设置中更改） |
| `Tab` / `⌘ T` | 切换 Todo / Note（「全部」分类下） |
| `@` | 给 Todo / Big 3 设提醒时间（`↑↓←→` 选择，`↵` 确认） |
| `↵` | 写入条目并追加至末尾 |
| `⌘ 1` `⌘ 2` `⌘ 3` | 快速勾选 Big 3 第 1 至 3 项 |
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

- **视觉主题**：配色、尺寸、字体与弹簧动效参数统一收口在 [Sources/DayFocus/Theme/DrawerTheme.swift](Sources/DayFocus/Theme/DrawerTheme.swift)（纯 SwiftUI，菜单栏 AppKit 信号灯配色位于 `StatusDotPalette.swift`）。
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
