import AppKit
import XCTest
@testable import Covio

/// 原生 Settings 场景、侧栏分类与 Dock 激活策略。
@MainActor
final class CovioSettingsViewTests: XCTestCase {
    override func tearDown() {
        AppDelegate.current?.settingsWindow?.orderOut(nil)
    }

    private func appDelegate() throws -> AppDelegate {
        try XCTUnwrap(AppDelegate.current)
    }

    private func openSettings() throws -> NSWindow {
        let appDelegate = try appDelegate()
        appDelegate.settingsChrome.select(.general)
        XCTAssertTrue(appDelegate.openSettingsFromApplicationMenu())
        waitUntil { appDelegate.settingsWindow?.isVisible == true }
        return try XCTUnwrap(appDelegate.settingsWindow)
    }

    private func waitUntil(
        timeout: TimeInterval = 1,
        _ predicate: () -> Bool
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while !predicate(), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.01))
        }
    }

    func testBundleAndApplicationUseRegularActivation() {
        XCTAssertEqual(NSApp.activationPolicy(), .regular)
        XCTAssertFalse(
            Bundle(for: AppDelegate.self).object(forInfoDictionaryKey: "LSUIElement") as? Bool ?? false
        )
    }

    func testClosingTheLastWindowDoesNotTerminateCovio() throws {
        let appDelegate = try appDelegate()
        XCTAssertFalse(appDelegate.applicationShouldTerminateAfterLastWindowClosed(NSApp))
    }

    func testSettingsUseTheNativeWindowAndToolbar() throws {
        let appDelegate = try appDelegate()
        let window = try openSettings()
        waitUntil { window.toolbar?.allowsUserCustomization == false }
        let language = try XCTUnwrap(appDelegate.runtime).language

        XCTAssertFalse(window is NSPanel)
        XCTAssertEqual(window.level, .normal)
        XCTAssertEqual(window.identifier, SettingsWindowMetrics.identifier)
        XCTAssertEqual(window.title, ContractCopy.copySettingsPageGeneralTitle.text(for: language))
        XCTAssertTrue(window.toolbar?.isVisible == true)
        XCTAssertFalse(window.toolbar?.allowsUserCustomization ?? true)
        XCTAssertNotEqual(window.standardWindowButton(.miniaturizeButton)?.isEnabled, true)
        XCTAssertNotEqual(window.standardWindowButton(.zoomButton)?.isEnabled, true)
        XCTAssertEqual(window.contentMinSize, SettingsWindowMetrics.contentSize)
        XCTAssertEqual(window.contentMaxSize, SettingsWindowMetrics.contentSize)
    }

    func testWindowTitleTracksTheSelectedCategory() throws {
        let appDelegate = try appDelegate()
        let window = try openSettings()
        let language = try XCTUnwrap(appDelegate.runtime).language
        appDelegate.settingsChrome.select(.updatesAbout)
        appDelegate.showSettingsWindow()
        waitUntil {
            window.title == ContractCopy.copySettingsPageUpdatesAboutTitle.text(for: language)
        }

        XCTAssertEqual(
            window.title,
            ContractCopy.copySettingsPageUpdatesAboutTitle.text(for: language)
        )
    }

    func testDeepLinkRoutingSelectsEveryCategory() throws {
        let appDelegate = try appDelegate()
        _ = try openSettings()

        for section in SettingsSection.allCases {
            XCTAssertTrue(appDelegate.showSettingsWindow(section: section))
            XCTAssertEqual(appDelegate.settingsChrome.settingsSection, section)
        }
    }

    func testSearchHitSelectsTheMatchingCategoryAndRow() throws {
        let appDelegate = try appDelegate()
        let hit = try XCTUnwrap(
            SettingsSearchIndex.search("手势", language: .simplifiedChinese)
                .first { $0.rowID == SettingsRowID.workbenchTriggerGesture }
        )

        XCTAssertTrue(appDelegate.showSettingsWindow(reveal: hit))
        waitUntil { appDelegate.settingsChrome.scrollTarget == hit.rowID }

        XCTAssertEqual(appDelegate.settingsChrome.settingsSection, .workbench)
        XCTAssertEqual(appDelegate.settingsChrome.scrollTarget, hit.rowID)
    }

    func testDockReopenShowsTheWorkbenchWhenSettingsIsClosed() throws {
        let appDelegate = try appDelegate()
        appDelegate.settingsWindow?.orderOut(nil)

        XCTAssertTrue(appDelegate.applicationShouldHandleReopen(NSApp, hasVisibleWindows: false))
        var hub: HubPanel?
        waitUntil {
            hub = NSApp.windows.compactMap { $0 as? HubPanel }.first
            return hub?.isVisible == true
        }

        XCTAssertNotNil(hub)
        XCTAssertEqual(hub?.isVisible, true)
        hub?.orderOut(nil)
    }
}
