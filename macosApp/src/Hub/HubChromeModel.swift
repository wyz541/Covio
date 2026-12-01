import Foundation
import Observation
import SwiftUI

/// Hub 外壳的共享状态。
///
/// 左侧导航栏、顶部胶囊与页内容读同一份选中态，所以放进一个可观察对象。
/// 测试直接改这个对象，不构建视图。与 `AppRuntime` 同一手法。
///
/// 持有者是 `NotchShellController`，所以面板收起再展开时状态不丢。
@MainActor
@Observable
final class HubChromeModel {
    /// 搜索框里的文字。
    var searchText = "" {
        didSet {
            guard searchText != oldValue else { return }
            searchSelectionID = nil
        }
    }

    /// 键盘当前选中的搜索结果。查询变化后从第一条重新开始。
    private(set) var searchSelectionID: String?

    /// 当前选中的剪切板条目。面板收到 Escape 时，用它判断是否先清除选中态。
    var clipboardSelectionID: String?

    /// 设置窗口当前选择的分类。
    var settingsSection: SettingsSection

    /// 上次选择的分类。窗口关闭或应用重启后继续使用。
    @ObservationIgnored private let defaults: UserDefaults

    private static let settingsSectionDefaultsKey = "covio.settings.last-section"

    /// 要高亮的设置行锚点。搜索跳转后亮一会儿。
    private(set) var highlightedRowID: String?

    /// 要滚动到的设置行锚点。每次跳转都会换一个新值，视图据此再滚一次。
    private(set) var scrollTarget: String?

    /// 跳转序号。滚动目标与上一次相同时，`scrollTarget` 不变，
    /// 视图不会重新滚动，所以滚动由这个序号驱动。
    private(set) var revealCount = 0

    private var highlightTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        settingsSection = defaults.string(forKey: Self.settingsSectionDefaultsKey)
            .flatMap(SettingsSection.init(rawValue:))
            ?? .general
    }

    /// 切到某个设置分类。侧栏切换与搜索跳转都走这里。
    func select(_ section: SettingsSection) {
        settingsSection = section
        defaults.set(section.rawValue, forKey: Self.settingsSectionDefaultsKey)
    }

    /// 当前查询命中的设置项。
    func results(
        language: AppLanguage,
        scope: SettingsSearchScope = .settings
    ) -> [SettingsSearchHit] {
        SettingsSearchIndex.search(searchText, language: language, scope: scope)
    }

    /// 上下方向键移动搜索结果。还没有选中项时，向下从第一条开始，向上从最后一条开始。
    func moveSearchSelection(
        by offset: Int,
        language: AppLanguage,
        scope: SettingsSearchScope = .settings
    ) {
        let hits = results(language: language, scope: scope)
        guard !hits.isEmpty else {
            searchSelectionID = nil
            return
        }

        let current = hits.firstIndex { $0.id == searchSelectionID }
        let next: Int
        if let current {
            next = (current + offset + hits.count) % hits.count
        } else {
            next = offset < 0 ? hits.count - 1 : 0
        }
        searchSelectionID = hits[next].id
    }

    /// Enter 打开当前选中项；还没用方向键时默认打开第一条。
    func selectedSearchHit(
        language: AppLanguage,
        scope: SettingsSearchScope = .settings
    ) -> SettingsSearchHit? {
        let hits = results(language: language, scope: scope)
        return hits.first { $0.id == searchSelectionID } ?? hits.first
    }

    /// 跳到一个搜索命中：切到对应分类、滚到该行、高亮一会儿。
    ///
    /// `reduceMotion` 为真时高亮不闪，只描边，时长不变。
    func reveal(_ hit: SettingsSearchHit, clearSearch: Bool = true) {
        guard case let .setting(section, rowID) = hit.destination else { return }
        select(section)
        highlightedRowID = rowID
        scrollTarget = rowID
        revealCount += 1
        if clearSearch { searchText = "" }

        highlightTask?.cancel()
        highlightTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(SettingsSearchIndex.highlightDuration))
            guard !Task.isCancelled else { return }
            self?.highlightedRowID = nil
        }
    }

    /// 清掉高亮。Esc 与面板收起时调用。
    func clearHighlight() {
        highlightTask?.cancel()
        highlightTask = nil
        highlightedRowID = nil
    }

    /// 清空搜索。Esc 先做这件事，查询已经是空的时候才收起面板。
    func clearSearch() {
        searchText = ""
        searchSelectionID = nil
    }

    /// 清除剪切板选中态。切离剪切板页签时也调用。
    func clearClipboardSelection() {
        clipboardSelectionID = nil
    }

    /// Escape 的分段行为。先清搜索，再清剪切板选中态，最后才收起面板。
    ///
    /// 返回值表示这一步是否已经处理完。真表示调用方不该收起面板。
    /// 用户想退出搜索或选中态，不是每次都收起整个面板。
    /// 面板收到 Escape 的那一段见 `HubPanel.keyDown`。
    func handleEscape() -> Bool {
        if !searchText.isEmpty {
            clearSearch()
            return true
        }
        if clipboardSelectionID != nil {
            clearClipboardSelection()
            return true
        }
        return false
    }
}
