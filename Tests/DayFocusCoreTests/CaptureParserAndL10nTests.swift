import Foundation
import Testing
@testable import DayFocusCore

@Suite("Localization (L10n)")
struct LocalizationTests {
    @Test("Detects Simplified Chinese, Traditional Chinese, and English cleanly")
    func detectsSystemLanguages() {
        #expect(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh-Hans-CN"]) == .zhHans)
        #expect(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh-Hant-TW"]) == .zhHant)
        #expect(AppLanguage.detectSystemLanguage(preferredLanguages: ["zh-HK"]) == .zhHant)
        #expect(AppLanguage.detectSystemLanguage(preferredLanguages: ["en-US"]) == .en)
        #expect(AppLanguage.detectSystemLanguage(preferredLanguages: ["ja-JP"]) == .en)
    }

    @Test("Provides distinct natural localized copy across Simplified Chinese, Traditional Chinese, and English")
    func providesNaturalLocalizedCopy() {
        let hans = L10n(.zhHans)
        let hant = L10n(.zhHant)
        let en = L10n(.en)

        #expect(hans.backToToday == "返回今日")
        #expect(hant.backToToday == "返回今日")
        #expect(en.backToToday == "Back to Today")

        #expect(hans.focusSectionTitle == "今日重点")
        #expect(hant.focusSectionTitle == "今日重點")
        #expect(en.focusSectionTitle == "FOCUS")
        #expect(hans.focusPinButton == "置顶")
        #expect(en.focusPinButton == "Focus")
        #expect(hans.modeTodo == "待办")
        #expect(hans.modeNote == "闪念")
        #expect(hans.weekdayShortHeaders.count == 7)
        #expect(en.weekdayShortHeaders.count == 7)
        #expect(hans.calendarMonthTitle(year: 2026, month: 12) == "2026年12月")
        #expect(en.calendarMonthTitle(year: 2026, month: 12) == "Dec 2026")

        #expect(hans.sectionGeneral == "通用")
        #expect(hant.sectionGeneral == "一般")
        #expect(en.sectionGeneral == "General")

        #expect(hans.settingsTabStorage == "存储")
        #expect(en.settingsTabStorage == "Storage")
        #expect(hans.settingsTabAppearance == "外观")
        #expect(en.settingsTabAppearance == "Appearance")
        #expect(hans.appearanceModeLabel == "外观模式")
        #expect(hant.appearanceModeLabel == "外觀模式")
        #expect(en.appearanceModeLabel == "Appearance")
        #expect(hans.themeLabel == "主题配色")
        #expect(hant.themeLabel == "主題配色")
        #expect(en.themeLabel == "Theme")
        #expect(hans.appearanceOptionTitle(.system) == "跟随系统")
        #expect(hans.appearanceOptionTitle(.light) == "浅色")
        #expect(hans.appearanceOptionTitle(.dark) == "深色")
        #expect(en.appearanceOptionTitle(.system) == "System")
        #expect(en.appearanceOptionTitle(.light) == "Light")
        #expect(en.appearanceOptionTitle(.dark) == "Dark")
        #expect(hans.themeOptionTitle(.violet) == "紫罗兰")
        #expect(hans.themeOptionTitle(.warmPaper) == "暖纸")
        #expect(hans.themeOptionTitle(.slateOcean) == "静谧蓝")
        #expect(hans.themeOptionTitle(.forestSage) == "林间绿")
        #expect(hans.themeOptionTitle(.monochrome) == "极简石墨")
        #expect(en.themeOptionTitle(.warmPaper) == "Warm Paper")
        #expect(en.themeOptionTitle(.monochrome) == "Monochrome")
        #expect(en.msgRoutinesApplied(1) == "Inserted 1 routine into today")
        #expect(en.msgRoutinesApplied(3) == "Inserted 3 routines into today")
        #expect(en.msgCarriedOver(1) == "Carried over 1 item")
        #expect(en.msgCarriedOver(2) == "Carried over 2 items")
    }

    @Test("Uses AppMetadata.appName in branded copy")
    func usesAppMetadataBrandName() {
        #expect(L10n(.en).settingsWindowTitle.contains(AppMetadata.appName))
        #expect(L10n(.zhHans).settingsWindowTitle.contains(AppMetadata.appName))
        #expect(L10n(.zhHant).settingsWindowTitle.contains(AppMetadata.appName))
        #expect(L10n(.en).menuToggleTitle("⌥ Space").contains(AppMetadata.appName))
        #expect(L10n(.en).menuAbout.contains(AppMetadata.appName))
        #expect(L10n(.zhHans).menuAbout.contains(AppMetadata.appName))
        #expect(L10n(.en).menuQuit.contains(AppMetadata.appName))
        #expect(L10n(.en).updateAvailableTitle("0.2.0").contains(AppMetadata.appName))
        #expect(L10n(.en).updateUpToDateBody("0.2.0").contains(AppMetadata.appName))
    }

    @Test("AppSettings appearance and theme default cleanly and decode legacy JSON")
    func appSettingsAppearanceCoding() throws {
        let defaults = AppSettings()
        #expect(defaults.appearance == .system)
        #expect(defaults.theme == .violet)

        let legacyJSON = Data("""
        {
          "storagePath": "/tmp/day-focus-legacy",
          "triggerMode": "hoverAndShortcut",
          "hotKeyPreset": "optionSpace"
        }
        """.utf8)
        let decodedLegacy = try JSONDecoder().decode(AppSettings.self, from: legacyJSON)
        #expect(decodedLegacy.appearance == .system)
        #expect(decodedLegacy.theme == .violet)

        var custom = defaults
        custom.appearance = .light
        custom.theme = .warmPaper
        let encoded = try JSONEncoder().encode(custom)
        let roundTripped = try JSONDecoder().decode(AppSettings.self, from: encoded)
        #expect(roundTripped.appearance == .light)
        #expect(roundTripped.theme == .warmPaper)
    }
}

@Suite("CaptureParser")
struct CaptureParserTests {
    @Test("Plain text becomes a Quick Note when forceTodo is false")
    func plainTextIsNote() {
        let parsed = CaptureParser.parse("好的设计是做减法", forceTodo: false)
        #expect(parsed == ParsedCapture(kind: .note, text: "好的设计是做减法", isDone: false))
    }

    @Test("Todo prefixes automatically produce Todo items")
    func todoPrefixes() {
        #expect(CaptureParser.parse("[] 写完单测") == ParsedCapture(kind: .todo, text: "写完单测", isDone: false))
        #expect(CaptureParser.parse("[ ] 买咖啡豆") == ParsedCapture(kind: .todo, text: "买咖啡豆", isDone: false))
        #expect(CaptureParser.parse("[x] 已完成项") == ParsedCapture(kind: .todo, text: "已完成项", isDone: true))
        #expect(CaptureParser.parse("- [ ] 发版检查") == ParsedCapture(kind: .todo, text: "发版检查", isDone: false))
        #expect(CaptureParser.parse("- 回邮件") == ParsedCapture(kind: .todo, text: "回邮件", isDone: false))
        #expect(CaptureParser.parse("todo: 约牙医") == ParsedCapture(kind: .todo, text: "约牙医", isDone: false))
        #expect(CaptureParser.parse("/todo 整理桌面") == ParsedCapture(kind: .todo, text: "整理桌面", isDone: false))
    }

    @Test("Force todo flag converts plain text into Todo")
    func forceTodoMode() {
        let parsed = CaptureParser.parse("提交代码", forceTodo: true)
        #expect(parsed == ParsedCapture(kind: .todo, text: "提交代码", isDone: false))
    }

    @Test("Empty or prefix-only input returns nil")
    func rejectsEmpty() {
        #expect(CaptureParser.parse("   \n  ") == nil)
        #expect(CaptureParser.parse("[]   ") == nil)
        #expect(CaptureParser.parse("-   ") == nil)
    }
}
