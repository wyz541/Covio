import Foundation

/// 设置行的锚点。
///
/// 这些字符串是唯一的：搜索跳转、滚动定位与高亮都用它。
/// 目录表与各页的 `.settingsRowAnchor(_:)` 都引用这里的常量，
/// 所以字符串不会两处各写一遍。
enum SettingsRowID {
    // 通用
    static let generalLanguage = "general.language"
    static let generalLogin = "general.login"
    static let generalNotifications = "general.notifications"

    // 工作台
    static let workbenchMaster = "workbench.master"
    static let workbenchTriggerShortcut = "workbench.trigger.shortcut"
    static let workbenchTriggerGesture = "workbench.trigger.gesture"
    static let workbenchTriggerTopEdge = "workbench.trigger.top-edge"

    // 剪贴板
    static let clipboardEnabled = "clipboard.enabled"
    static let clipboardHotKeys = "clipboard.hot-keys"

    // 助手
    static let assistantChat = "assistant.chat"
    static let assistantModel = "assistant.local-model"
    static let assistantExternalAgent = "assistant.external-agent"

    // 更新与关于
    static let updatesAboutUpdates = "updates-about.updates"
    static let updatesAboutVersion = "updates-about.version"
    static let updatesAboutLogs = "updates-about.logs"
    static let updatesAboutReset = "updates-about.reset"

}

/// 一条可搜索的设置项。
struct SettingsCatalogEntry: Sendable, Equatable {
    /// 行锚点。与页面上 `.settingsRowAnchor(_:)` 的值一致。
    let rowID: String
    /// 所属分类。跳转时切到这一分类。
    let section: SettingsSection
    /// 行标题。合同 `copy/*`。
    let title: LocalizedCopy
    /// 行的补充说明。没有说明的行是 nil。
    let summary: LocalizedCopy?
    /// 补充关键词。里面同时放中文与英文，所以两种界面语言都能搜到。
    let keywords: [String]
}

/// 设置项的目录表。
///
/// 这是搜索的唯一数据源：界面不参与搜索，只消费 `SettingsSearchIndex` 的结果。
/// 表里的顺序就是界面上的顺序，结果也按这个顺序返回。
///
/// 每加一行设置，这里要加一条，并在页面上加 `.settingsRowAnchor(_:)`。
/// `SettingsCatalogTests` 会检查锚点不重复、每节都有行。
enum SettingsCatalog {
    static let entries: [SettingsCatalogEntry] =
        general + workbench + clipboard + assistant + updatesAbout

    private static let general: [SettingsCatalogEntry] = [
        SettingsCatalogEntry(
            rowID: SettingsRowID.generalLanguage,
            section: .general,
            title: ContractCopy.copyGeneralLanguage,
            summary: ContractCopy.copySettingsPageGeneralSummary,
            keywords: [
                "language", "locale", "system", "english", "chinese",
                "语言", "系统语言", "跟随系统", "英文", "中文",
            ]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.generalLogin,
            section: .general,
            title: ContractCopy.copyGeneralLaunchAtLogin,
            summary: nil,
            keywords: ["login", "startup", "boot", "登录", "开机", "自启"]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.generalNotifications,
            section: .general,
            title: ContractCopy.copyGeneralNotifications,
            summary: nil,
            keywords: ["notification", "alert", "通知", "提醒"]
        ),
    ]

    private static let workbench: [SettingsCatalogEntry] = [
        SettingsCatalogEntry(
            rowID: SettingsRowID.workbenchMaster,
            section: .workbench,
            title: ContractCopy.copyOverviewRulesMaster,
            summary: ContractCopy.copySettingsPageWorkbenchSummary,
            keywords: ["covio", "master", "rules", "enable", "总开关", "主控", "规则", "启用"]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.workbenchTriggerShortcut,
            section: .workbench,
            title: ContractCopy.copyGeneralTriggerShortcut,
            summary: ContractCopy.copyGeneralSectionTriggers,
            keywords: [
                "trigger", "global", "shortcut", "hotkey", "keyboard",
                "触发", "全局", "快捷键", "键盘",
            ]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.workbenchTriggerGesture,
            section: .workbench,
            title: ContractCopy.copyGeneralTriggerGesture,
            summary: ContractCopy.copyGeneralTriggerSwipeDown,
            keywords: [
                "trigger", "gesture", "trackpad", "swipe", "two finger", "option", "⌥",
                "触发", "手势", "触控板", "双指", "下滑", "Option", "⌥",
            ]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.workbenchTriggerTopEdge,
            section: .workbench,
            title: ContractCopy.copyGeneralTriggerTopEdge,
            summary: ContractCopy.copyGeneralTriggerFooter,
            keywords: [
                "trigger", "top edge", "hover", "pointer",
                "触发", "顶边", "顶部边缘", "悬停", "指针",
            ]
        ),
    ]

    private static let clipboard: [SettingsCatalogEntry] = [
        SettingsCatalogEntry(
            rowID: SettingsRowID.clipboardEnabled,
            section: .clipboard,
            title: ContractCopy.copyClipboardSettingsEnabled,
            summary: ContractCopy.copyClipboardSettingsAccessibilityFallback,
            keywords: ["clipboard", "history", "paste", "剪贴板", "剪切板", "历史", "粘贴"]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.clipboardHotKeys,
            section: .clipboard,
            title: ContractCopy.copyClipboardSettingsHotKeys,
            summary: nil,
            keywords: ["clipboard", "hotkey", "shortcut", "剪贴板", "剪切板", "快捷键"]
        ),
    ]

    private static let assistant: [SettingsCatalogEntry] = [
        SettingsCatalogEntry(
            rowID: SettingsRowID.assistantChat,
            section: .assistant,
            title: ContractCopy.copySettingsAssistant,
            summary: ContractCopy.copyHubTabAgentSummary,
            keywords: ["agent", "assistant", "chat", "offline", "助手", "对话", "聊天", "离线"]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.assistantModel,
            section: .assistant,
            title: ContractCopy.copyGeneralLocalModelTitle,
            summary: ContractCopy.copyGeneralLocalModelSummary,
            keywords: [
                "model", "mlx", "qwen", "download", "import", "license", "revision",
                "offline", "local", "模型", "下载", "导入", "许可证", "版本", "离线", "本地",
            ]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.assistantExternalAgent,
            section: .assistant,
            title: ContractCopy.copyGeneralExternalAgentTitle,
            summary: ContractCopy.copyGeneralExternalAgentSummary,
            keywords: ["agent", "mcp", "loopback", "offline", "token", "外部", "本地", "服务"]
        ),
    ]

    private static let updatesAbout: [SettingsCatalogEntry] = [
        SettingsCatalogEntry(
            rowID: SettingsRowID.updatesAboutUpdates,
            section: .updatesAbout,
            title: ContractCopy.copyGeneralCheckUpdates,
            summary: ContractCopy.copyGeneralUpdateAutomatic,
            keywords: [
                "update", "automatic", "install", "restart", "version", "release",
                "更新", "自动", "安装", "重启", "版本", "升级",
            ]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.updatesAboutVersion,
            section: .updatesAbout,
            title: ContractCopy.copyGeneralVersionTitle,
            summary: nil,
            keywords: [
                "version", "build", "channel", "git", "commit", "release",
                "版本", "构建", "渠道", "提交", "协议", "发布",
            ]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.updatesAboutLogs,
            section: .updatesAbout,
            title: ContractCopy.copyHubLogView,
            summary: nil,
            keywords: ["log", "export", "diagnose", "日志", "导出", "诊断"]
        ),
        SettingsCatalogEntry(
            rowID: SettingsRowID.updatesAboutReset,
            section: .updatesAbout,
            title: ContractCopy.copyGeneralClearConfig,
            summary: ContractCopy.copyDialogResetBody,
            keywords: ["reset", "clear", "default", "重置", "清除", "默认"]
        ),
    ]
}
