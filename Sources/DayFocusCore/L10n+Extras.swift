import Foundation

extension L10n {
    // MARK: - Today Badge & Calendar Picker Copy
    public var todayBadge: String { pick("今日", "今日", "Today") }
    public var todayShort: String { pick("今天", "今天", "Today") }
    public var tomorrowShort: String { pick("明天", "明天", "Tomorrow") }
    public var dayAfterTomorrowShort: String { pick("后天", "後天", "+2d") }
    public var previousMonthHelp: String { pick("上个月", "上個月", "Previous month") }
    public var nextMonthHelp: String { pick("下个月", "下個月", "Next month") }
    public var decreaseTimeHelp: String { pick("提前 15 分钟", "提前 15 分鐘", "15 minutes earlier") }
    public var increaseTimeHelp: String { pick("推后 15 分钟", "推後 15 分鐘", "15 minutes later") }
    public var weekdayShortHeaders: [String] {
        switch lang {
        case .zhHans, .zhHant:
            return ["一", "二", "三", "四", "五", "六", "日"]
        case .en:
            return ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
        }
    }
    public func calendarMonthTitle(year: Int, month: Int) -> String {
        switch lang {
        case .zhHans, .zhHant:
            return "\(year)年\(month)月"
        case .en:
            let names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
            let idx = min(max(month - 1, 0), 11)
            return "\(names[idx]) \(year)"
        }
    }

    // MARK: - Login Items Status
    public var loginItemEnabled: String {
        pick("已开启开机自启", "已開啟登入自動啟動", "Enabled at login")
    }
    public var loginItemRequiresApproval: String {
        pick("请在「系统设置 -> 登录项」中允许", "請在「系統設定 -> 登入項目」中允許", "Allow in System Settings -> Login Items")
    }
    public var loginItemNotRegistered: String {
        pick("未开启", "未開啟", "Off")
    }
    public var loginItemNotFound: String {
        pick("需作为已安装的 .app 运行后可用", "需作為已安裝的 .app 執行後可用", "Requires installed DayFocus.app bundle")
    }
    public var loginItemOpenSettings: String {
        pick("打开登录项设置…", "打開登入項目設定…", "Open Login Items…")
    }

    // MARK: - Context Menu & Row Actions
    public var toNoteAction: String { pick("转闪念", "轉閃念", "To Note") }
    public var editAction: String { pick("编辑", "編輯", "Edit") }
    public var moveUpAction: String { pick("上移一项", "上移一項", "Move Up") }
    public var moveDownAction: String { pick("下移一项", "下移一項", "Move Down") }
    public var clearReminderAction: String { pick("清除提醒", "清除提醒", "Clear Reminder") }

    // MARK: - Undo Actions
    public var undoButton: String { pick("撤销", "撤銷", "Undo") }
    public var undoMenuTitle: String { pick("撤销上次操作", "撤銷上次操作", "Undo Last Action") }
    public var msgUndone: String { pick("已撤销", "已撤銷", "Undone") }
    public func msgDeletedUndoable(_ itemText: String) -> String {
        let preview = DumpStore.formatFocusPreview(itemText, maxChars: 12, appendEllipsis: true)
        return pick("已删除「\(preview)」", "已刪除「\(preview)」", "Deleted \"\(preview)\"")
    }
    public var msgWhisperDismissedUndoable: String {
        pick("已跳过昨日未完成项", "已略過昨日未完成項", "Dismissed yesterday's items")
    }

    // MARK: - Extended Settings
    public var sectionBehavior: String { pick("行为与提示", "行為與提示", "Behavior & Alerts") }
    public var showAmbientDotsToggle: String {
        pick("在顶部栏显示重点状态点", "在頂部列顯示重點狀態點", "Show focus status dots in strip")
    }
    public var midnightResetToggle: String {
        pick("跨午夜后开启新一日并提示结转", "跨午夜後開啟新一日並提示結轉", "Start fresh sheet at midnight with carryover")
    }
    public var hoverDwellTitle: String { pick("悬停展开延迟", "懸停展開延遲", "Hover dwell delay") }
    public func hoverDwellUnitMs(_ ms: Int) -> String {
        pick("\(ms) 毫秒", "\(ms) 毫秒", "\(ms) ms")
    }
    public var hoverDwellFooter: String {
        pick(
            "鼠标停留在顶部栏时等待多久再展开。悬停模式关闭时此项不生效。",
            "滑鼠停留在頂部列時等待多久再展開。懸停模式關閉時此項不生效。",
            "How long pointer hover waits before opening the drawer. Only active in Hover + Shortcut mode."
        )
    }

    // MARK: - Shortcuts Tab
    public var shortcutsTabTitle: String { pick("快捷键", "快捷鍵", "Shortcuts") }
    public var sectionDrawerShortcuts: String { pick("面板与全局", "面板與全域", "Drawer & Global") }
    public var sectionEditorShortcuts: String { pick("输入与列表", "輸入與列表", "Capture & Lists") }
    public var shortcutsFooter: String {
        pick(
            "在列表项目上按右键可呼出完整菜单（含编辑、设置提醒、转换待办/闪念与删除）。",
            "於列表項目上按右鍵可開啟完整選單（含編輯、設定提醒、轉換待辦/閃念與刪除）。",
            "Right-click any Focus or Inbox row for a full context menu of edit, reminder, move, convert, and delete actions."
        )
    }

    public var shortcutToggleLabel: String { pick("展开 / 收起面板", "展開 / 收起面板", "Toggle drawer") }
    public var shortcutFocusBig3Items: String { pick("完成 / 取消今日重点（1-3 项）", "完成 / 取消今日重點（1-3 項）", "Toggle Focus item 1 to 3") }
    public var shortcutUndoLabel: String { pick("撤销删除或跳过结转", "撤銷刪除或略過結轉", "Undo delete or dismiss") }
    public var shortcutSwitchFilter: String { pick("切换全部 / 待办 / 闪念", "切換全部 / 待辦 / 閃念", "Switch All / Tasks / Notes") }
    public var shortcutToggleArchive: String { pick("打开 / 返回历史归档", "打開 / 返回歷史歸檔", "Toggle Archive view") }
    public var shortcutPinDrawer: String { pick("固定 / 取消固定面板", "固定 / 取消固定面板", "Pin / unpin drawer") }
    public var shortcutToggleDone: String { pick("显示 / 隐藏已完成", "顯示 / 隱藏已完成", "Show / hide completed") }
    public var shortcutSettingsLabel: String { pick("打开偏好设置", "打開偏好設定", "Open Settings") }
    public var shortcutTabModeLabel: String { pick("切换待办 / 闪念输入模式", "切換待辦 / 閃念輸入模式", "Switch Task / Note mode") }
    public var shortcutAtReminderLabel: String { pick("插入并选择提醒时间", "插入並選擇提醒時間", "Pick inline reminder time") }
    public var shortcutEscLabel: String { pick("取消编辑或收起面板", "取消編輯或收起面板", "Cancel edit or close") }

    // MARK: - Accessibility Labels
    public func a11yBig3Check(_ text: String, isDone: Bool) -> String {
        isDone
            ? pick("取消完成今日重点：\(text)", "取消完成今日重點：\(text)", "Mark Focus incomplete: \(text)")
            : pick("完成今日重点：\(text)", "完成今日重點：\(text)", "Complete Focus: \(text)")
    }
    public func a11yTodoCheck(_ text: String, isDone: Bool) -> String {
        isDone
            ? pick("取消完成待办：\(text)", "取消完成待辦：\(text)", "Mark task incomplete: \(text)")
            : pick("完成待办：\(text)", "完成待辦：\(text)", "Complete task: \(text)")
    }
    public func a11yCollapsedStripSummary(focus: String?, reminder: String?, completedBig3: Int, totalBig3: Int) -> String {
        var parts: [String] = [AppMetadata.appName]
        if let reminder {
            parts.append(pick("到期提醒：\(reminder)", "到期提醒：\(reminder)", "Due reminder: \(reminder)"))
        } else if let focus {
            parts.append(pick("当前专注：\(focus)", "目前專注：\(focus)", "Focusing: \(focus)"))
        }
        if totalBig3 > 0 {
            parts.append(pick("今日重点已完成 \(completedBig3)/\(totalBig3)", "今日重點已完成 \(completedBig3)/\(totalBig3)", "Focus \(completedBig3) of \(totalBig3) done"))
        }
        return parts.joined(separator: ", ")
    }
    public var a11yMenuBarItem: String { AppMetadata.appName }
    public var a11yAddBig3Button: String { addBig3Help }
    public var a11yClearReminderButton: String { clearReminderHelp }
    public var clearReminderHelp: String { pick("清除当前提醒", "清除目前提醒", "Clear reminder") }
    public var a11yDismissPopoverButton: String { pick("关闭弹窗", "關閉彈窗", "Close popover") }

    // MARK: - Settings Tabs & Maccy-Style Labels
    public var settingsTabStorage: String { pick("存储", "儲存", "Storage") }
    public var settingsTabAppearance: String { pick("外观", "外觀", "Appearance") }
    public var settingsLabelColon: String { pick("：", "：", ":") }
    public var storageLocationLabel: String { pick("存储位置", "儲存位置", "Folder") }
    public var storageDescription: String {
        pick(
            "每日任务与闪念以纯文本 YYYY-MM-DD.md 保存在此目录，自动兼容 Obsidian Vault。",
            "每日任務與閃念以純文字 YYYY-MM-DD.md 儲存在此資料夾，自動相容 Obsidian Vault。",
            "Daily tasks and notes are saved as plain YYYY-MM-DD.md files here, with automatic Obsidian Vault detection."
        )
    }
    public var appearanceTopBarLabel: String { pick("顶部栏", "頂部列", "Top Bar") }
    public var appearanceModeLabel: String { pick("外观模式", "外觀模式", "Appearance") }
    public func appearanceOptionTitle(_ mode: AppAppearance) -> String {
        switch mode {
        case .system: return pick("跟随系统", "跟隨系統", "System")
        case .light: return pick("浅色", "淺色", "Light")
        case .dark: return pick("深色", "深色", "Dark")
        }
    }
    public var themeLabel: String { pick("主题配色", "主題配色", "Theme") }
    public func themeOptionTitle(_ theme: AppTheme) -> String {
        switch theme {
        case .violet: return pick("紫罗兰", "紫羅蘭", "Violet")
        case .warmPaper: return pick("暖纸", "暖紙", "Warm Paper")
        case .slateOcean: return pick("静谧蓝", "靜謐藍", "Slate Ocean")
        case .forestSage: return pick("林间绿", "林間綠", "Forest Sage")
        case .monochrome: return pick("极简石墨", "極簡石墨", "Monochrome")
        }
    }
    public var appearanceFocusBarLabel: String { pick("专注显示", "專注顯示", "Focus Bar") }
    public var behaviorRowLabel: String { pick("行为", "行為", "Behavior") }
    public var routineFileLabel: String { pick("模板文件", "範本檔案", "Template File") }

    // MARK: - About Panel
    public var menuAbout: String {
        pick("关于 \(AppMetadata.appName)", "關於 \(AppMetadata.appName)", "About \(AppMetadata.appName)")
    }
    public var aboutTagline: String {
        pick(
            "轻盈的 macOS 顶栏每日专注与任务面板",
            "輕盈的 macOS 頂欄每日專注與任務面板",
            "Lightweight macOS top-bezel focus & task drawer"
        )
    }
    public var aboutGitHubLink: String { "GitHub" }
    public var aboutReleasesLink: String { pick("更新日志", "更新日誌", "Releases") }
    public var aboutIssuesLink: String { pick("问题反馈", "問題回饋", "Feedback") }

    // MARK: - HotKey Conflict
    public func msgHotKeyUnavailable(_ hotkeyTitle: String) -> String {
        pick(
            "快捷键「\(hotkeyTitle)」已被系统或其他应用占用，请更换。",
            "快捷鍵「\(hotkeyTitle)」已被系統或其他應用程式佔用，請更換。",
            "Shortcut \"\(hotkeyTitle)\" is in use by macOS or another app. Pick another."
        )
    }
}
