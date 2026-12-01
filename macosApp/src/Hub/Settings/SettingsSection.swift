import Foundation

/// 设置窗口左侧的五个长期分类。
///
/// 名称与顺序来自设计合同：
/// - `copy/settings/nav/*` 是导航文案。
/// - `copy/settings/page/*/title` 与 `summary` 是右侧页头。
///
/// 当前选中的分类住在 `HubChromeModel.settingsSection`。窗口重新打开时
/// 沿用同一个选择，并写入用户偏好供下次启动恢复。
enum SettingsSection: String, CaseIterable, Identifiable, Sendable {
    case general
    case workbench
    case clipboard
    case assistant
    case updatesAbout = "updates-about"

    var id: String { rawValue }

    /// 左侧导航上的短名称。合同 `copy/settings/nav/*`。
    var navTitle: LocalizedCopy {
        switch self {
        case .general: ContractCopy.copySettingsNavGeneral
        case .workbench: ContractCopy.copySettingsNavWorkbench
        case .clipboard: ContractCopy.copySettingsNavClipboard
        case .assistant: ContractCopy.copySettingsNavAssistant
        case .updatesAbout: ContractCopy.copySettingsNavUpdatesAbout
        }
    }

    /// 右侧页标题。合同 `copy/settings/page/*/title`。
    var pageTitle: LocalizedCopy {
        switch self {
        case .general: ContractCopy.copySettingsPageGeneralTitle
        case .workbench: ContractCopy.copySettingsPageWorkbenchTitle
        case .clipboard: ContractCopy.copySettingsPageClipboardTitle
        case .assistant: ContractCopy.copySettingsPageAssistantTitle
        case .updatesAbout: ContractCopy.copySettingsPageUpdatesAboutTitle
        }
    }

    /// 右侧页说明。合同 `copy/settings/page/*/summary`。
    var pageSummary: LocalizedCopy {
        switch self {
        case .general: ContractCopy.copySettingsPageGeneralSummary
        case .workbench: ContractCopy.copySettingsPageWorkbenchSummary
        case .clipboard: ContractCopy.copySettingsPageClipboardSummary
        case .assistant: ContractCopy.copySettingsPageAssistantSummary
        case .updatesAbout: ContractCopy.copySettingsPageUpdatesAboutSummary
        }
    }

    /// 左侧分类图标。
    var symbolName: String {
        switch self {
        case .general: "gearshape"
        case .workbench: "rectangle.3.group"
        case .clipboard: "doc.on.clipboard"
        case .assistant: "sparkles"
        case .updatesAbout: "arrow.triangle.2.circlepath"
        }
    }
}
