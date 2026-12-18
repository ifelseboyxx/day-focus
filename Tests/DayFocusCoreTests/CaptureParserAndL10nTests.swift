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

    @Test("Provides distinct localized copy while preserving Today brand mark")
    func preservesTodayBrand() {
        let hans = L10n(.zhHans)
        let hant = L10n(.zhHant)
        let en = L10n(.en)

        #expect(hans.backToToday.contains("Today"))
        #expect(hant.backToToday.contains("Today"))
        #expect(en.backToToday.contains("Today"))

        #expect(hans.sectionGeneral == "通用")
        #expect(hant.sectionGeneral == "一般")
        #expect(en.sectionGeneral == "General")
    }

    @Test("Uses AppMetadata.appName in branded copy")
    func usesAppMetadataBrandName() {
        #expect(L10n(.en).settingsWindowTitle.contains(AppMetadata.appName))
        #expect(L10n(.zhHans).settingsWindowTitle.contains(AppMetadata.appName))
        #expect(L10n(.zhHant).settingsWindowTitle.contains(AppMetadata.appName))
        #expect(L10n(.en).menuToggleTitle("⌥ Space").contains(AppMetadata.appName))
        #expect(L10n(.en).menuQuit.contains(AppMetadata.appName))
        #expect(L10n(.en).updateAvailableTitle("0.2.0").contains(AppMetadata.appName))
        #expect(L10n(.en).updateUpToDateBody("0.2.0").contains(AppMetadata.appName))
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
