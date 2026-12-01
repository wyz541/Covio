import Foundation

/// A searchable group inside the shared Screen & Power control surface.
enum ScreenPowerControlTarget: String, CaseIterable, Sendable {
    case currentState = "screen-power.current-state"
    case lidOpen = "screen-power.lid-open"
    case lidClosed = "screen-power.lid-closed"
}

/// The effective result shown at the top of the shared Screen & Power surface.
enum ScreenPowerEffectiveOutcome: Equatable {
    case powerOff
    case helperUnavailable
    case paused([SafetyVeto])
    case lidHeld(ClosedLidDisplayMode)
    case sleep
    case systemAwake
    case displayAwake
    case idle
    case unknown
}

struct ScreenPowerCurrentState: Equatable {
    let outcome: ScreenPowerEffectiveOutcome
    let lidState: LidState
    let policyAppliesToCurrentPower: Bool
    let helperReady: Bool
}

enum ScreenPowerPresentation {
    static func currentState(
        observation: PowerObservation,
        decision: PowerDecision,
        displayConfig: DisplayConfig,
        powerConfig: PowerConfig,
        helperStatus: HelperStatus,
        helperServiceState: HelperServiceState,
        zeroBrightnessAvailable: Bool
    ) -> ScreenPowerCurrentState {
        let helperReady = helperStatus == .match && helperServiceState == .enabled
        let guardVetoes = decision.safetyVetoes.filter(isLidSafetyVeto)
        let applies = closedLidPolicyApplies(
            displayConfig.closedLidPowerPolicy,
            to: observation.powerState
        )

        let outcome: ScreenPowerEffectiveOutcome
        if !powerConfig.enabled {
            outcome = .powerOff
        } else if decision.preventLidSleep {
            outcome = .lidHeld(
                effectiveClosedLidDisplayMode(
                    displayConfig,
                    zeroBrightnessAvailable: zeroBrightnessAvailable
                )
            )
        } else if observation.lidState == .closed {
            if displayConfig.keepAwakeWhenLidClosed && !helperReady {
                outcome = .helperUnavailable
            } else if displayConfig.keepAwakeWhenLidClosed && !guardVetoes.isEmpty {
                outcome = .paused(guardVetoes)
            } else {
                outcome = .sleep
            }
        } else if decision.preventUserIdleDisplaySleep {
            outcome = .displayAwake
        } else if decision.preventUserIdleSystemSleep {
            outcome = .systemAwake
        } else if observation.lidState == .open {
            outcome = .idle
        } else {
            outcome = .unknown
        }

        return ScreenPowerCurrentState(
            outcome: outcome,
            lidState: observation.lidState,
            policyAppliesToCurrentPower: applies,
            helperReady: helperReady
        )
    }

    static func effectiveClosedLidDisplayMode(
        _ config: DisplayConfig,
        zeroBrightnessAvailable: Bool
    ) -> ClosedLidDisplayMode {
        guard config.keepAwakeWhenLidClosed else { return .displayOff }
        switch config.closedLidDisplayMode {
        case .system:
            return zeroBrightnessAvailable ? .blackScreenPipeline : .displayOff
        case .blackScreenPipeline:
            return zeroBrightnessAvailable ? .blackScreenPipeline : .displayOff
        case .displayOff:
            return .displayOff
        }
    }

    static func closedLidPolicyApplies(
        _ policy: ClosedLidPowerPolicy,
        to powerState: PowerState
    ) -> Bool {
        policy.appliesTo(powerState)
    }

    static func openLidRuleApplies(
        powerState: PowerState,
        keepsAwakeOnAdapter: Bool,
        keepsAwakeOnBattery: Bool
    ) -> Bool {
        switch powerState {
        case .discharging:
            keepsAwakeOnBattery
        case .charging, .charged, .acPower:
            keepsAwakeOnAdapter
        case .unknown:
            false
        }
    }

    private static func isLidSafetyVeto(_ veto: SafetyVeto) -> Bool {
        switch veto {
        case .batteryFloor,
             .thermalSerious,
             .thermalCritical,
             .lowPowerMode,
             .closedLidTimeCap,
             .closedLidDisabled,
             .helperUnavailable,
             .batteryStateUnknown,
             .externalDisplayConnected,
             .externalDisplayUnknown,
             .sleepDisabledStateUnknown,
             .externalSleepDisabledConflict,
             .explicitlyPaused:
            true
        case .powerDisabled:
            false
        }
    }
}
