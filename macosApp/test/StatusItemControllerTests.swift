import AppKit
import XCTest
@testable import Covio

/// Covio 使用一个原生菜单栏状态项。
@MainActor
final class StatusItemControllerTests: XCTestCase {
    private func waitUntil(
        _ message: String,
        timeout: TimeInterval = 3,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ condition: () -> Bool
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition(), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.02))
        }
        XCTAssertTrue(condition(), message, file: file, line: line)
    }

    func testTheNativeStatusItemIsVisibleAfterPresentation() {
        let controller = StatusItemController(shell: NotchShellController())
        defer { controller.tearDown() }

        XCTAssertFalse(controller.isVisible)
        controller.present()
        XCTAssertTrue(controller.isVisible)
    }

    /// 菜单栏入口先出现，宿主完成装配后才接受点击。
    func testTheStatusItemWaitsForTheHostToFinishLaunching() {
        let controller = StatusItemController(shell: NotchShellController())
        defer { controller.tearDown() }

        XCTAssertFalse(controller.isReady)
        controller.setReady()
        XCTAssertTrue(controller.isReady)
    }

    /// 状态栏左键点击时指针停在菜单栏，工作台仍要保持展开，再次点击才收起。
    func testPrimaryClickOpensAndClosesTheHubWhilePointerIsOutside() throws {
        let screen = try XCTUnwrap(NSScreen.main)
        let rect = ScreenGeometry(screen: screen).expandedRect
        let pointer = CGPoint(x: rect.midX, y: rect.minY - 20)
        let shell = NotchShellController(pointerLocation: { pointer })
        shell.start()
        defer { shell.stop() }

        let controller = StatusItemController(shell: shell)
        defer { controller.tearDown() }
        controller.present()
        controller.setReady()

        controller.handlePrimaryAction()
        waitUntil("状态栏入口打开后应该进入 OPEN") { shell.state == .open }

        RunLoop.current.run(until: Date().addingTimeInterval(0.7))
        XCTAssertEqual(shell.state, .open, "指针在菜单栏时不应自动收起")
        XCTAssertTrue(shell.isHubPanelOnScreen)

        controller.handlePrimaryAction()
        waitUntil("再次点击状态栏后应该回到 HIDDEN") { shell.state == .hidden }
    }

    /// 状态栏菜单中的设置项接到独立窗口入口。
    func testTheStatusMenuWiresSettingsToTheFixedAction() throws {
        let shell = NotchShellController()
        let controller = StatusItemController(shell: shell)
        defer { controller.tearDown() }

        var didOpenSettings = false
        var receivedHit: SettingsSearchHit?
        shell.onOpenSettings = { hit in
            didOpenSettings = true
            receivedHit = hit
        }

        let item = try XCTUnwrap(
            controller.menu.items.first { $0.title == ContractCopy.copyTrayActionSettings.text }
        )
        let action = try XCTUnwrap(item.action)

        XCTAssertTrue(item.target === controller)
        XCTAssertEqual(NSStringFromSelector(action), "openSettings")

        item.target?.perform(action, with: item)
        XCTAssertTrue(didOpenSettings)
        XCTAssertNil(receivedHit)
    }
}
