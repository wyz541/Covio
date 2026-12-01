import XCTest
@testable import Covio

/// Hub 外壳状态的行为。
///
/// 外壳的几何由 `HubMetricsTests` 与 `ScreenGeometryTests` 覆盖，搜索的匹配
/// 由 `SettingsSearchIndexTests` 覆盖。这里覆盖把两者接起来的那一层：
/// Escape 的分段行为、分类恢复，以及搜索跳转改动的状态。
@MainActor
final class HubChromeModelTests: XCTestCase {
    private func makeChrome() -> HubChromeModel {
        let suiteName = "HubChromeModelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return HubChromeModel(defaults: defaults)
    }

    // MARK: - Escape 的分段行为

    /// 第一次 Escape 只清搜索。
    func testEscapeClearsTheSearchFirst() {
        let chrome = makeChrome()
        chrome.searchText = "语言"

        XCTAssertTrue(chrome.handleEscape(), "有查询时这一步应该已经处理完")
        XCTAssertEqual(chrome.searchText, "")
    }

    /// 查询已经是空的时候，交给调用方收起面板。
    func testEscapeLeavesTheCollapseToTheCaller() {
        let chrome = makeChrome()

        XCTAssertFalse(chrome.handleEscape(), "查询为空时该由调用方收起面板")
        XCTAssertEqual(chrome.searchText, "")
    }

    /// 两次 Escape 合起来就是「先清查询，再收起」。
    func testTheSecondEscapeHandsOverTheCollapse() {
        let chrome = makeChrome()
        chrome.searchText = "语言"

        XCTAssertTrue(chrome.handleEscape(), "第一次应该清查询")
        XCTAssertFalse(chrome.handleEscape(), "第二次应该收起面板")
    }

    /// 剪切板有选中项时，空查询下的 Escape 先清选中态。
    func testEscapeClearsTheClipboardSelectionBeforeCollapse() {
        let chrome = makeChrome()
        chrome.clipboardSelectionID = "clip:1"

        XCTAssertTrue(chrome.handleEscape(), "有选中项时这一步应该已经处理完")
        XCTAssertNil(chrome.clipboardSelectionID)
        XCTAssertFalse(chrome.handleEscape(), "选中态清空后才收起面板")
    }

    /// 剪切板搜索和选中态同时存在时，两次 Escape 依次清掉它们。
    func testEscapeClearsSearchThenClipboardSelection() {
        let chrome = makeChrome()
        chrome.searchText = "Safari"
        chrome.clipboardSelectionID = "clip:1"

        XCTAssertTrue(chrome.handleEscape())
        XCTAssertEqual(chrome.searchText, "")
        XCTAssertEqual(chrome.clipboardSelectionID, "clip:1")

        XCTAssertTrue(chrome.handleEscape())
        XCTAssertNil(chrome.clipboardSelectionID)
        XCTAssertFalse(chrome.handleEscape(), "两步清完后才收起面板")
    }

    // MARK: - 分类恢复

    /// 重新创建外壳时恢复上次选择的分类。
    func testRestoresTheLastSelectedSection() {
        let suiteName = "HubChromeModelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let first = HubChromeModel(defaults: defaults)
        XCTAssertEqual(first.settingsSection, .general)
        first.select(.updatesAbout)

        let restored = HubChromeModel(defaults: defaults)
        XCTAssertEqual(restored.settingsSection, .updatesAbout)
    }

    // MARK: - 搜索跳转

    /// 跳转改分类、换锚点、清查询，并记一次跳转序号。
    ///
    /// 序号驱动滚动：连着两次跳同一行时，`scrollTarget` 不变，视图不会重滚。
    func testRevealJumpsAndClearsTheSearch() throws {
        let chrome = makeChrome()
        chrome.searchText = "手势"
        let hit = try XCTUnwrap(
            SettingsSearchIndex.search("手势", language: .simplifiedChinese)
                .first { $0.rowID == SettingsRowID.workbenchTriggerGesture }
        )

        chrome.reveal(hit)

        XCTAssertEqual(chrome.settingsSection, .workbench)
        XCTAssertEqual(chrome.highlightedRowID, SettingsRowID.workbenchTriggerGesture)
        XCTAssertEqual(chrome.scrollTarget, SettingsRowID.workbenchTriggerGesture)
        XCTAssertEqual(chrome.revealCount, 1)
        XCTAssertEqual(chrome.searchText, "", "跳转后查询要清掉")

        // 同一个目标再跳一次：锚点不变，序号要变。
        chrome.reveal(hit)
        XCTAssertEqual(chrome.revealCount, 2)

        chrome.clearHighlight()
        XCTAssertNil(chrome.highlightedRowID)
    }

    /// 保留查询的跳转。用户连着选几条结果时用得到。
    func testRevealCanKeepTheSearch() throws {
        let chrome = makeChrome()
        chrome.searchText = "手势"
        let hit = try XCTUnwrap(
            SettingsSearchIndex.search("手势", language: .simplifiedChinese).first
        )

        chrome.reveal(hit, clearSearch: false)

        XCTAssertEqual(chrome.searchText, "手势")
    }

    /// 侧栏切换只改分类，不动搜索。
    func testSelectChangesOnlyTheSection() {
        let chrome = makeChrome()
        chrome.searchText = "语言"

        chrome.select(.workbench)

        XCTAssertEqual(chrome.settingsSection, .workbench)
        XCTAssertEqual(chrome.searchText, "语言")
    }

    // MARK: - 搜索结果键盘

    func testArrowKeysSelectSearchResultsAndEnterUsesTheSelection() throws {
        let chrome = makeChrome()
        chrome.searchText = "e"

        chrome.moveSearchSelection(by: 1, language: .english, scope: .settings)
        let first = try XCTUnwrap(chrome.searchSelectionID)
        XCTAssertEqual(
            chrome.selectedSearchHit(language: .english, scope: .settings)?.id,
            first
        )

        chrome.moveSearchSelection(by: 1, language: .english, scope: .settings)
        XCTAssertNotEqual(chrome.searchSelectionID, first)
        XCTAssertEqual(
            chrome.selectedSearchHit(language: .english, scope: .settings)?.id,
            chrome.searchSelectionID
        )
    }

    func testChangingTheQueryResetsTheKeyboardSelection() {
        let chrome = makeChrome()
        chrome.searchText = "e"
        chrome.moveSearchSelection(by: 1, language: .english, scope: .settings)
        XCTAssertNotNil(chrome.searchSelectionID)

        chrome.searchText = "en"

        XCTAssertNil(chrome.searchSelectionID)
        XCTAssertEqual(
            chrome.selectedSearchHit(language: .english, scope: .settings)?.id,
            chrome.results(language: .english, scope: .settings).first?.id,
            "没有键盘选中项时 Enter 默认打开第一条"
        )
    }

    func testWorkbenchKeyboardSelectionCanChooseTheScreenPowerResult() {
        let chrome = makeChrome()
        chrome.searchText = "closed lid"

        chrome.moveSearchSelection(by: 1, language: .english, scope: .workbench)

        let hit = chrome.selectedSearchHit(language: .english, scope: .workbench)
        XCTAssertEqual(hit?.id, SettingsSearchResultID.screenPower)
        guard let hit, case .screenPower(.lidClosed) = hit.destination else {
            return XCTFail("Enter 应把屏幕与电源定位到合盖规则")
        }
    }

    /// Monitor 结果不属于 Settings 跳转，分类与高亮不能变化。
    func testRevealIgnoresTheMonitorDestination() throws {
        let chrome = makeChrome()
        chrome.searchText = "sleep"
        let hit = try XCTUnwrap(
            SettingsSearchIndex.search("sleep", language: .english, scope: .workbench).first
        )

        chrome.reveal(hit)

        XCTAssertEqual(chrome.settingsSection, .general)
        XCTAssertNil(chrome.highlightedRowID)
        XCTAssertNil(chrome.scrollTarget)
        XCTAssertEqual(chrome.revealCount, 0)
        XCTAssertEqual(chrome.searchText, "sleep")
    }
}
