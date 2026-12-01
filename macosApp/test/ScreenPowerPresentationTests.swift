import XCTest
@testable import Covio

final class ScreenPowerPresentationTests: XCTestCase {
    func testClosedLidHoldUsesTheEffectiveDisplayMode() {
        var config = DisplayConfig()
        config.closedLidPowerPolicy = .adapter
        config.closedLidDisplayMode = .displayOff

        let state = ScreenPowerPresentation.currentState(
            observation: PowerObservation(lidState: .closed),
            decision: PowerDecision(preventLidSleep: true),
            displayConfig: config,
            powerConfig: PowerConfig(),
            helperStatus: .match,
            helperServiceState: .enabled,
            zeroBrightnessAvailable: true
        )

        XCTAssertEqual(state.outcome, .lidHeld(.displayOff))
        XCTAssertEqual(state.lidState, .closed)
        XCTAssertTrue(state.helperReady)
    }

    func testSleepPolicyFallsBackToSleepWhenNoHoldIsActive() {
        var config = DisplayConfig()
        config.keepAwakeWhenLidClosed = false
        config.closedLidPowerPolicy = .sleep

        let state = ScreenPowerPresentation.currentState(
            observation: PowerObservation(lidState: .closed),
            decision: PowerDecision(),
            displayConfig: config,
            powerConfig: PowerConfig(),
            helperStatus: .match,
            helperServiceState: .enabled,
            zeroBrightnessAvailable: true
        )

        XCTAssertEqual(state.outcome, .sleep)
    }

    func testMissingHelperIsReportedBeforeApplyingClosedLidPolicy() {
        var config = DisplayConfig()
        config.closedLidPowerPolicy = .adapter

        let state = ScreenPowerPresentation.currentState(
            observation: PowerObservation(lidState: .closed),
            decision: PowerDecision(),
            displayConfig: config,
            powerConfig: PowerConfig(),
            helperStatus: .missing,
            helperServiceState: .enabled,
            zeroBrightnessAvailable: true
        )

        XCTAssertEqual(state.outcome, .helperUnavailable)
        XCTAssertFalse(state.helperReady)
    }

    func testClosedLidSafetyVetoesAreExposedAsPausedReasons() {
        var config = DisplayConfig()
        config.closedLidPowerPolicy = .adapter

        let state = ScreenPowerPresentation.currentState(
            observation: PowerObservation(lidState: .closed),
            decision: PowerDecision(safetyVetoes: [.batteryFloor, .helperUnavailable]),
            displayConfig: config,
            powerConfig: PowerConfig(),
            helperStatus: .match,
            helperServiceState: .enabled,
            zeroBrightnessAvailable: true
        )

        XCTAssertEqual(state.outcome, .paused([.batteryFloor, .helperUnavailable]))
    }

    func testSystemDisplayModeFallsBackWhenBlackScreenIsUnavailable() {
        var config = DisplayConfig()
        config.closedLidDisplayMode = .system

        XCTAssertEqual(
            ScreenPowerPresentation.effectiveClosedLidDisplayMode(
                config,
                zeroBrightnessAvailable: true
            ),
            .blackScreenPipeline
        )
        XCTAssertEqual(
            ScreenPowerPresentation.effectiveClosedLidDisplayMode(
                config,
                zeroBrightnessAvailable: false
            ),
            .displayOff
        )
    }

    func testOpenLidPowerRulesRespectCurrentSupply() {
        XCTAssertTrue(
            ScreenPowerPresentation.openLidRuleApplies(
                powerState: .acPower,
                keepsAwakeOnAdapter: true,
                keepsAwakeOnBattery: false
            )
        )
        XCTAssertFalse(
            ScreenPowerPresentation.openLidRuleApplies(
                powerState: .discharging,
                keepsAwakeOnAdapter: true,
                keepsAwakeOnBattery: false
            )
        )
        XCTAssertTrue(
            ScreenPowerPresentation.openLidRuleApplies(
                powerState: .discharging,
                keepsAwakeOnAdapter: false,
                keepsAwakeOnBattery: true
            )
        )
    }

    func testPowerOffOverridesAllOtherCurrentState() {
        let state = ScreenPowerPresentation.currentState(
            observation: PowerObservation(lidState: .closed),
            decision: PowerDecision(preventLidSleep: true),
            displayConfig: DisplayConfig(),
            powerConfig: PowerConfig(enabled: false),
            helperStatus: .match,
            helperServiceState: .enabled,
            zeroBrightnessAvailable: true
        )

        XCTAssertEqual(state.outcome, .powerOff)
    }

    func testClosedLidPolicyUsesCurrentPowerSource() {
        XCTAssertTrue(
            ScreenPowerPresentation.closedLidPolicyApplies(.adapter, to: .charging)
        )
        XCTAssertFalse(
            ScreenPowerPresentation.closedLidPolicyApplies(.adapter, to: .discharging)
        )
        XCTAssertTrue(
            ScreenPowerPresentation.closedLidPolicyApplies(.any, to: .discharging)
        )
        XCTAssertFalse(
            ScreenPowerPresentation.closedLidPolicyApplies(.sleep, to: .acPower)
        )
    }
}
