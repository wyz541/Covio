import XCTest
@testable import Covio

/// 设置项的目录表。
///
/// 目录表是搜索的唯一数据源。表里的锚点必须与页面上的
/// `.settingsRowAnchor(_:)` 一一对应，否则跳转会滚到一个不存在的位置。
@MainActor
final class SettingsCatalogTests: XCTestCase {
    /// 锚点全表唯一。重复的锚点会让 `ScrollViewReader` 滚错行。
    func testRowIDsAreUnique() {
        let ids = SettingsCatalog.entries.map(\.rowID)
        XCTAssertEqual(Set(ids).count, ids.count, "有重复的行锚点")
    }

    /// 每个分类都有可搜的设置项。
    func testEverySectionHasRows() {
        for section in SettingsSection.allCases {
            XCTAssertFalse(
                SettingsCatalog.entries.filter { $0.section == section }.isEmpty,
                "\(section.rawValue) 没有任何设置项"
            )
        }
    }

    /// 目录表按五个长期分类排列，且顺序与侧栏一致。
    func testSectionOrderFollowsTheSectionList() {
        var seen: [SettingsSection] = []
        for entry in SettingsCatalog.entries where seen.last != entry.section {
            if !seen.contains(entry.section) { seen.append(entry.section) }
        }
        XCTAssertEqual(seen, SettingsSection.allCases)
    }

    /// 每个分类都有唯一图标。
    func testEverySectionHasAUniqueSymbol() {
        let symbols = SettingsSection.allCases.map(\.symbolName)
        XCTAssertTrue(symbols.allSatisfy { !$0.isEmpty })
        XCTAssertEqual(Set(symbols).count, symbols.count)
    }

    /// 每条都有合同键的标题，中英都不为空。
    func testEveryEntryHasCopy() {
        for entry in SettingsCatalog.entries {
            XCTAssertNotNil(entry.title.key, "\(entry.rowID) 的标题没有合同键")
            XCTAssertFalse(entry.title.en.isEmpty, "\(entry.rowID) 缺英文标题")
            XCTAssertFalse(entry.title.zhHans.isEmpty, "\(entry.rowID) 缺中文标题")
            XCTAssertFalse(entry.keywords.isEmpty, "\(entry.rowID) 没有关键词")
        }
    }

    /// 锚点常量与目录表里的值一致。
    ///
    /// 页面引用的是常量，目录表写的是字符串。两边不一致时跳转会失效。
    func testAnchorConstantsMatchTheCatalog() {
        let constants: [String] = [
            SettingsRowID.generalLanguage,
            SettingsRowID.generalLogin,
            SettingsRowID.generalNotifications,
            SettingsRowID.workbenchMaster,
            SettingsRowID.workbenchTriggerShortcut,
            SettingsRowID.workbenchTriggerGesture,
            SettingsRowID.workbenchTriggerTopEdge,
            SettingsRowID.clipboardEnabled,
            SettingsRowID.clipboardHotKeys,
            SettingsRowID.assistantChat,
            SettingsRowID.assistantModel,
            SettingsRowID.assistantExternalAgent,
            SettingsRowID.updatesAboutUpdates,
            SettingsRowID.updatesAboutVersion,
            SettingsRowID.updatesAboutLogs,
            SettingsRowID.updatesAboutReset,
        ]
        XCTAssertEqual(Set(constants), Set(SettingsCatalog.entries.map(\.rowID)))
    }

    /// 旧页面与运行控制不再进入搜索目录。
    func testScreenPowerAndRemovedPageRowsAreAbsent() {
        let removedTerms = [
            "电池", "闲置", "休眠", "屏幕", "电源", "合盖",
            "battery", "idle", "hibernate", "screen", "power", "lid",
        ]
        for term in removedTerms {
            XCTAssertTrue(
                SettingsSearchIndex.search(term, language: .simplifiedChinese).isEmpty,
                "\(term) 仍然能搜到已移出 Settings 的控制项"
            )
        }
    }

    /// Workbench 搜索只给 Monitor 的屏幕与电源一个入口。
    func testWorkbenchScreenPowerTermsReturnOneResult() {
        let terms = [
            "screen", "power", "closed lid", "sleep",
            "屏幕", "电源", "合盖", "睡眠",
        ]
        for term in terms {
            let hits = SettingsSearchIndex.search(
                term,
                language: .simplifiedChinese,
                scope: .workbench
            )
            XCTAssertEqual(hits.map(\.id), [SettingsSearchResultID.screenPower], term)
            XCTAssertEqual(hits.first?.locationTitle, ContractCopy.copyHubTabDevices, term)
        }
    }

    /// 搜索词决定共享控制面打开后停在哪个分组。
    func testScreenPowerSearchMapsTermsToTheirControlTarget() throws {
        func target(_ query: String) throws -> ScreenPowerControlTarget {
            let hit = try XCTUnwrap(
                SettingsSearchIndex.search(query, language: .english, scope: .workbench).first
            )
            guard case let .screenPower(target) = hit.destination else {
                XCTFail("\(query) 没有路由到 Screen & Power")
                return .currentState
            }
            return target
        }

        XCTAssertEqual(try target("screen"), .currentState)
        XCTAssertEqual(try target("power"), .currentState)
        XCTAssertEqual(try target("sleep"), .lidOpen)
        XCTAssertEqual(try target("closed lid"), .lidClosed)
        XCTAssertEqual(try target("合盖"), .lidClosed)
        XCTAssertEqual(try target("睡眠"), .lidOpen)
    }
}

/// 搜索索引。
@MainActor
final class SettingsSearchIndexTests: XCTestCase {
    func testEmptyQueryReturnsNothing() {
        XCTAssertTrue(SettingsSearchIndex.search("", language: .simplifiedChinese).isEmpty)
        XCTAssertTrue(SettingsSearchIndex.search("   ", language: .english).isEmpty)
    }

    /// 命中标题。
    func testMatchesTheTitle() {
        let hits = SettingsSearchIndex.search("language", language: .english)
        XCTAssertTrue(hits.contains { $0.rowID == SettingsRowID.generalLanguage })
    }

    /// 中文标题也能搜到。
    func testMatchesTheChineseTitle() {
        let hits = SettingsSearchIndex.search("通知", language: .simplifiedChinese)
        XCTAssertTrue(hits.contains { $0.rowID == SettingsRowID.generalNotifications })
    }

    /// Helper 不是用户设置；助手与模型现在是设置项。
    func testHelperIsNotAUserFacingSettingAndAssistantIs() {
        XCTAssertTrue(SettingsSearchIndex.search("helper", language: .english).isEmpty)
        XCTAssertTrue(SettingsSearchIndex.search("privileged", language: .english).isEmpty)
        XCTAssertTrue(
            SettingsSearchIndex.search("助手", language: .simplifiedChinese)
                .contains { $0.rowID == SettingsRowID.assistantChat }
        )
    }

    func testMatchesAllTrackpadGestureTerms() {
        for term in ["option", "trackpad", "gesture", "two finger"] {
            XCTAssertTrue(
                SettingsSearchIndex.search(term, language: .english)
                    .contains { $0.rowID == SettingsRowID.workbenchTriggerGesture },
                term
            )
        }
        for term in ["option", "触控板", "手势", "双指"] {
            XCTAssertTrue(
                SettingsSearchIndex.search(term, language: .simplifiedChinese)
                    .contains { $0.rowID == SettingsRowID.workbenchTriggerGesture },
                term
            )
        }
    }

    /// 搜索结果带着新分类，跳转时直接进入对应页面。
    func testSettingsRouteToTheirDurableCategories() {
        for rowID in [
            SettingsRowID.generalLanguage,
            SettingsRowID.generalLogin,
            SettingsRowID.generalNotifications,
        ] {
            let hit = SettingsCatalog.entries.first { $0.rowID == rowID }
            XCTAssertEqual(hit?.section, .general)
        }

        for rowID in [
            SettingsRowID.workbenchMaster,
            SettingsRowID.workbenchTriggerShortcut,
            SettingsRowID.workbenchTriggerGesture,
            SettingsRowID.workbenchTriggerTopEdge,
        ] {
            let hit = SettingsCatalog.entries.first { $0.rowID == rowID }
            XCTAssertEqual(hit?.section, .workbench)
        }

        for rowID in [
            SettingsRowID.clipboardEnabled,
            SettingsRowID.clipboardHotKeys,
        ] {
            let hit = SettingsCatalog.entries.first { $0.rowID == rowID }
            XCTAssertEqual(hit?.section, .clipboard)
        }

        for rowID in [
            SettingsRowID.assistantChat,
            SettingsRowID.assistantModel,
            SettingsRowID.assistantExternalAgent,
        ] {
            let hit = SettingsCatalog.entries.first { $0.rowID == rowID }
            XCTAssertEqual(hit?.section, .assistant)
        }

        for rowID in [
            SettingsRowID.updatesAboutUpdates,
            SettingsRowID.updatesAboutVersion,
            SettingsRowID.updatesAboutLogs,
            SettingsRowID.updatesAboutReset,
        ] {
            let hit = SettingsCatalog.entries.first { $0.rowID == rowID }
            XCTAssertEqual(hit?.section, .updatesAbout)
        }
    }

    /// 命中关键词。关键词里同时有中文与英文，两种界面语言都能用。
    func testMatchesKeywordsInBothLanguages() {
        let english = SettingsSearchIndex.search("top edge", language: .english)
        let chinese = SettingsSearchIndex.search("top edge", language: .simplifiedChinese)
        XCTAssertFalse(english.isEmpty, "关键词没有命中")
        XCTAssertEqual(english.map(\.rowID), chinese.map(\.rowID))
    }

    /// 不区分大小写。
    func testIgnoresCase() {
        let lower = SettingsSearchIndex.search("language", language: .english)
        let upper = SettingsSearchIndex.search("LANGUAGE", language: .english)
        XCTAssertEqual(lower.map(\.rowID), upper.map(\.rowID))
        XCTAssertFalse(lower.isEmpty)
    }

    /// 用英文查中文界面也能查到。
    func testMatchesTheOtherLanguage() {
        let hits = SettingsSearchIndex.search("clipboard", language: .simplifiedChinese)
        XCTAssertTrue(hits.contains { $0.rowID == SettingsRowID.clipboardEnabled })
    }

    /// 没有命中时返回空列表。
    func testUnknownQueryReturnsNothing() {
        XCTAssertTrue(SettingsSearchIndex.search("zzzz-not-a-setting", language: .english).isEmpty)
    }

    /// 结果按分类顺序返回。
    func testResultsFollowTheSectionOrder() {
        let hits = SettingsSearchIndex.search("e", language: .english)
        XCTAssertGreaterThan(hits.count, 1)

        let order = SettingsSection.allCases
        let indices = hits.compactMap { hit -> Int? in
            guard case let .setting(section, _) = hit.destination else { return nil }
            return order.firstIndex(of: section)
        }
        XCTAssertEqual(indices, indices.sorted(), "结果没有按分类顺序返回")
    }

    /// 结果数量有上限。
    func testResultsAreCapped() {
        let hits = SettingsSearchIndex.search("e", language: .english)
        XCTAssertLessThanOrEqual(hits.count, SettingsSearchIndex.maxResults)
    }

    /// 命中带着所属分类，跳转时直接用它。
    func testHitCarriesTheSection() {
        let hits = SettingsSearchIndex.search("language", language: .english)
        XCTAssertFalse(hits.isEmpty)
        for hit in hits {
            XCTAssertEqual(hit.id, hit.rowID)
            guard case let .setting(section, rowID) = hit.destination else {
                return XCTFail("\(hit.rowID) 应该跳到 Settings")
            }
            XCTAssertEqual(rowID, hit.rowID)
            XCTAssertEqual(section, .general)
        }
    }
}

/// 行的锚点是否真的挂在视图上。
///
/// 目录表里有、页面上没挂锚点的行，搜索会跳到不存在的位置。
/// `ScrollViewReader.scrollTo` 找不到目标时什么都不做，也不报错，
/// 所以这类缺陷在界面上表现为「搜得到，点了没反应」。
///
/// 这个套件读源码文本，不构建视图。名字与值的对应关系由
/// `SettingsCatalogTests.testAnchorConstantsMatchTheCatalog` 负责，
/// 两条断言合起来覆盖「每个目录项都有锚点」。
final class SettingsRowAnchorCoverageTests: XCTestCase {
    private static let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// 页面上出现的锚点名，即 `.settingsRowAnchor(SettingsRowID.x)` 里的 `x`。
    private static let anchorMarker = ".settingsRowAnchor(SettingsRowID."
    /// `SettingsRowID` 里的常量声明前缀。
    private static let declarationMarker = "static let "

    /// 声明了却没有挂到任何视图上的锚点。
    func testEveryDeclaredRowIDIsAnchoredInAView() throws {
        let declared = try declaredRowIDNames()
        let anchored = try anchoredRowIDNames()

        XCTAssertGreaterThan(declared.count, 10, "没读到 SettingsRowID 的声明")
        XCTAssertFalse(anchored.isEmpty, "没读到任何锚点")

        let missing = declared.subtracting(anchored).sorted()
        XCTAssertTrue(
            missing.isEmpty,
            "这些锚点没有挂在视图上，搜索会跳到不存在的位置：\(missing)"
        )
    }

    /// 扫描范围包含当前页面与复用行件。路径算错时这条会失败，
    /// 而不是让上一条在空集合上白过。
    func testScanSeesTheSettingsViews() throws {
        let files = try sourceFiles()
            .map { $0.path.replacingOccurrences(of: Self.repoRoot.path + "/", with: "") }
        XCTAssertTrue(files.contains("macosApp/src/Hub/Settings/pages/GeneralPage.swift"))
        XCTAssertTrue(files.contains("macosApp/src/Hub/Settings/pages/WorkbenchPage.swift"))
        XCTAssertTrue(files.contains("macosApp/src/Hub/Settings/pages/UpdatesAboutPage.swift"))
        XCTAssertTrue(files.contains("macosApp/src/Hub/Settings/SettingsRows.swift"))
        XCTAssertTrue(files.contains("macosApp/src/Hub/Settings/SettingsCatalog.swift"))
    }

    /// 目录表里的锚点一定来自 `SettingsRowID`。
    func testCatalogRowIDsAreDeclaredConstants() {
        let declared = SettingsCatalog.entries.map(\.rowID)
        XCTAssertEqual(Set(declared).count, declared.count, "有重复的行锚点")
        for rowID in declared {
            XCTAssertFalse(rowID.isEmpty)
            XCTAssertTrue(rowID.contains("."), "\(rowID) 不像锚点常量，检查 SettingsCatalog")
        }
    }

    private func sourceFiles() throws -> [URL] {
        let root = Self.repoRoot.appendingPathComponent("macosApp/src")
        let enumerator = try XCTUnwrap(
            FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
        )
        return enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
    }

    /// 标记之后紧跟的标识符。扫描用的是纯文本，不引入正则。
    private func names(after marker: String, in text: Substring) -> Set<String> {
        var names: Set<String> = []
        var search = text
        while let range = search.range(of: marker) {
            let rest = search[range.upperBound...]
            let name = rest.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            if !name.isEmpty { names.insert(String(name)) }
            search = rest
        }
        return names
    }

    private func declaredRowIDNames() throws -> Set<String> {
        let url = Self.repoRoot.appendingPathComponent("macosApp/src/Hub/Settings/SettingsCatalog.swift")
        let text = try String(contentsOf: url, encoding: .utf8)
        let section = try XCTUnwrap(text.range(of: "enum SettingsRowID"))
        let body = text[section.lowerBound...]
        let end = body.range(of: "\n}")?.lowerBound ?? body.endIndex
        return names(after: Self.declarationMarker, in: body[..<end])
    }

    private func anchoredRowIDNames() throws -> Set<String> {
        var found: Set<String> = []
        for url in try sourceFiles() {
            let text = try String(contentsOf: url, encoding: .utf8)
            found.formUnion(names(after: Self.anchorMarker, in: text[...]))
        }
        return found
    }
}
