import Foundation

/// 搜索发生在哪个表面。Settings 只返回长期偏好；Workbench 还能返回 Monitor 入口。
enum SettingsSearchScope: Sendable {
    case settings
    case workbench
}

/// 一条搜索结果最终要去的位置。
enum SettingsSearchDestination: Equatable, Sendable {
    case setting(section: SettingsSection, rowID: String)
    case screenPower(ScreenPowerControlTarget)
}

enum SettingsSearchResultID {
    static let screenPower = "monitor.screen-power"
}

/// 一条搜索命中。
struct SettingsSearchHit: Sendable, Equatable, Identifiable {
    let rowID: String
    let title: LocalizedCopy
    /// 结果所在的位置，例如 Settings 分类或 Monitor。
    let locationTitle: LocalizedCopy
    /// VoiceOver 对打开结果的补充说明。
    let accessibilityHint: LocalizedCopy
    let destination: SettingsSearchDestination

    var id: String { rowID }
}

/// 设置项的搜索。纯函数，不碰界面，所以可以单独测。
///
/// 匹配规则：
/// - 空查询返回空结果。清空搜索框就等于关掉搜索。
/// - 不区分大小写。
/// - 查标题、说明与关键词。关键词里同时有中文与英文，所以两种界面语言都能搜到。
/// - 结果按目录表顺序返回，也就是按分节顺序。
enum SettingsSearchIndex {
    /// 结果最多几条。再多用户也不会往下看，面板也放不下。
    static let maxResults = 8

    /// 高亮持续多久。合同没有这枚令牌，取值按一眼能看到的时长定。
    static let highlightDuration: TimeInterval = 1.2

    /// 查一次。
    static func search(
        _ query: String,
        language: AppLanguage,
        scope: SettingsSearchScope = .settings
    ) -> [SettingsSearchHit] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return [] }

        var hits: [SettingsSearchHit] = []
        for entry in SettingsCatalog.entries {
            guard matches(entry, needle: needle, language: language) else { continue }
            hits.append(SettingsSearchHit(
                rowID: entry.rowID,
                title: entry.title,
                locationTitle: entry.section.navTitle,
                accessibilityHint: entry.section.navTitle,
                destination: .setting(section: entry.section, rowID: entry.rowID)
            ))
            if hits.count == maxResults { break }
        }

        if scope == .workbench, hits.count < maxResults,
           let screenPower = screenPowerHit(needle: needle, language: language) {
            hits.append(screenPower)
        }
        return hits
    }

    /// 一条是否命中。
    ///
    /// 界面语言之外的那一种文案也参与匹配：用户可能用英文搜中文界面。
    private static func matches(_ entry: SettingsCatalogEntry, needle: String, language: AppLanguage) -> Bool {
        if contains(entry.title.text(for: language), needle) { return true }
        if contains(entry.title.en, needle) || contains(entry.title.zhHans, needle) { return true }
        if let summary = entry.summary {
            if contains(summary.text(for: language), needle) { return true }
            if contains(summary.en, needle) || contains(summary.zhHans, needle) { return true }
        }
        return entry.keywords.contains { contains($0, needle) }
    }

    private static func contains(_ haystack: String, _ needle: String) -> Bool {
        haystack.lowercased().contains(needle)
    }

    /// Monitor 的「屏幕与电源」只有一条结果；查询词决定控制面滚到哪一组规则。
    private static func screenPowerHit(
        needle: String,
        language: AppLanguage
    ) -> SettingsSearchHit? {
        let title = ContractCopy.copyScreenPowerTitle
        let summary = ContractCopy.copyScreenPowerSummary
        let keywords = [
            "screen", "display", "power", "sleep", "sleeping", "idle", "hibernate",
            "closed lid", "closed-lid", "lid closed", "clamshell", "lid",
            "monitor", "监控", "显示器", "屏幕", "显示", "电源", "睡眠", "休眠",
            "闲置", "合盖", "闭盖", "盖子",
        ]
        let matches = contains(title.text(for: language), needle)
            || contains(title.en, needle)
            || contains(title.zhHans, needle)
            || contains(summary.text(for: language), needle)
            || contains(summary.en, needle)
            || contains(summary.zhHans, needle)
            || keywords.contains { contains($0, needle) }
        guard matches else { return nil }

        return SettingsSearchHit(
            rowID: SettingsSearchResultID.screenPower,
            title: title,
            locationTitle: ContractCopy.copyHubTabDevices,
            accessibilityHint: ContractCopy.copyScreenPowerSearchHint,
            destination: .screenPower(screenPowerTarget(for: needle))
        )
    }

    private static func screenPowerTarget(for needle: String) -> ScreenPowerControlTarget {
        if matchesAny(needle, in: [
            "closed lid", "closed-lid", "lid closed", "close lid", "clamshell", "lid",
            "合盖", "闭盖", "盖子", "盖上",
        ]) {
            return .lidClosed
        }
        if matchesAny(needle, in: [
            "sleep", "sleeping", "hibernate", "idle", "睡眠", "休眠", "闲置",
        ]) {
            return .lidOpen
        }
        return .currentState
    }

    private static func matchesAny(_ needle: String, in terms: [String]) -> Bool {
        terms.contains { contains($0, needle) || contains(needle, $0) }
    }
}
