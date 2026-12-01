import AppKit
import SwiftUI

/// The single control surface opened by the Power and Screen cards in Monitor.
struct ScreenPowerControlPanel: View {
    let model: any PowerManagementModel
    let onClose: () -> Void
    let initialTarget: ScreenPowerControlTarget
    var panelHeightOverride: CGFloat? = nil

    init(
        model: any PowerManagementModel,
        onClose: @escaping () -> Void,
        initialTarget: ScreenPowerControlTarget = .currentState,
        panelHeightOverride: CGFloat? = nil
    ) {
        self.model = model
        self.onClose = onClose
        self.initialTarget = initialTarget
        self.panelHeightOverride = panelHeightOverride
    }

    private var panelHeight: CGFloat {
        if let panelHeightOverride { return panelHeightOverride }
        let available = NSScreen.main?.visibleFrame.height ?? 800
        return min(760, max(520, available - 100))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MacTheme.space3) {
            header
            ScreenPowerControlsContent(model: model, initialTarget: initialTarget)
        }
        .padding(MacTheme.space4)
        .frame(width: 640, height: panelHeight)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: MacTheme.space3) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ContractCopy.copyScreenPowerTitle.text(for: model.language))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(MacTheme.textPrimary)
                    Text(ContractCopy.copyScreenPowerSummary.text(for: model.language))
                        .font(.caption)
                        .foregroundStyle(MacTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: "display.and.arrow.down")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(MacTheme.brand)
            }
            .accessibilityAddTraits(.isHeader)

            Spacer(minLength: MacTheme.space2)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(MacTheme.textSecondary)
            .accessibilityLabel(ContractCopy.copyScreenPowerCloseControls.text(for: model.language))
        }
        .frame(minHeight: 44)
    }
}

struct ScreenPowerControlsContent: View {
    let model: any PowerManagementModel
    private let initialTarget: ScreenPowerControlTarget

    @State private var sessionMode: PowerRuntime.SessionMode = .system
    @State private var sessionDuration: PowerRuntime.SessionDuration = .oneHour
    @State private var outcome: ScreenPowerOutcome?
    @State private var advancedRulesExpanded = false
    @State private var historyExpanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var language: AppLanguage { model.language }

    init(
        model: any PowerManagementModel,
        initialTarget: ScreenPowerControlTarget = .currentState
    ) {
        self.model = model
        self.initialTarget = initialTarget
        _sessionMode = State(initialValue: model.sessionMode == .lid ? .system : model.sessionMode ?? .system)
        #if DEBUG
        let previewExpanded = ProcessInfo.processInfo.environment["COVIO_POWER_PREVIEW_ADVANCED"] == "1"
        #else
        let previewExpanded = false
        #endif
        _advancedRulesExpanded = State(initialValue: previewExpanded)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: MacTheme.space4) {
                    currentStateCard
                        .id(ScreenPowerControlTarget.currentState.rawValue)
                    lidOpenCard
                        .id(ScreenPowerControlTarget.lidOpen.rawValue)
                    lidClosedCard
                        .id(ScreenPowerControlTarget.lidClosed.rawValue)
                    historyCard
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(.bottom, MacTheme.space4)
            }
            .scrollIndicators(.automatic)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .onAppear {
                DispatchQueue.main.async {
                    proxy.scrollTo(initialTarget.rawValue, anchor: .top)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Current state

    private var currentStateCard: some View {
        ScreenPowerSettingsCard {
            HStack(alignment: .center, spacing: MacTheme.space3) {
                sectionHeader(
                    title: ContractCopy.copyScreenPowerCurrentStateTitle.text(for: language),
                    symbol: "waveform.path.ecg"
                )
                Spacer(minLength: MacTheme.space3)
                Text(ContractCopy.copyOverviewRulesMaster.text(for: language))
                    .font(.callout)
                    .foregroundStyle(MacTheme.textSecondary)
                MacSwitch(
                    label: ContractCopy.copyOverviewRulesMaster.text(for: language),
                    isOn: Binding(
                        get: { model.powerConfig.enabled },
                        set: { model.setPowerEnabled($0) }
                    ),
                    size: .regular
                )
            }

            HStack(alignment: .center, spacing: MacTheme.space4) {
                ZStack {
                    Circle()
                        .fill(currentTint.opacity(0.12))
                    Image(systemName: currentSymbol)
                        .font(.system(size: 23, weight: .medium))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(currentTint)
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: MacTheme.space1) {
                    Text(currentHeadline)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(MacTheme.textPrimary)
                    Text(currentReason)
                        .font(.callout)
                        .foregroundStyle(MacTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: MacTheme.space2)
            }
            .accessibilityElement(children: .combine)

            rowDivider()

            HStack(alignment: .top, spacing: MacTheme.space5) {
                ScreenPowerMetric(
                    title: ContractCopy.copyMonitorDisplayStatusTitle.text(for: language),
                    value: lidValue
                )
                ScreenPowerMetric(
                    title: ContractCopy.copyMonitorBatterySource.text(for: language),
                    value: powerSourceValue
                )
                ScreenPowerMetric(
                    title: ContractCopy.copyPowerSectionSafety.text(for: language),
                    value: guardValue
                )
                ScreenPowerMetric(
                    title: ContractCopy.copyPowerStatusExternalDisplay.text(for: language),
                    value: externalDisplayValue
                )
            }

            Divider().overlay(MacTheme.divider)

            GlassEffectContainer(spacing: MacTheme.space2) {
                HStack(spacing: MacTheme.space2) {
                    MonitorGlassActionButton(
                        title: ContractCopy.copyMonitorDisplayActionSleep.text(for: language),
                        symbol: "display"
                    ) {
                        model.displaySleepNow()
                    }
                    MonitorGlassActionButton(
                        title: ContractCopy.copyMonitorDisplayActionSettings.text(for: language),
                        symbol: "gearshape"
                    ) {
                        model.openDisplaySettings()
                    }
                    Spacer(minLength: 0)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(ContractCopy.copyMonitorDisplayActionsTitle.text(for: language))
        }
    }

    // MARK: - Lid open

    private var lidOpenCard: some View {
        ScreenPowerSettingsCard {
            sectionHeader(
                title: ContractCopy.copyScreenPowerLidOpenTitle.text(for: language),
                symbol: "sun.max.fill"
            )
            Text(ContractCopy.copyPowerDescriptionMaster.text(for: language))
                .font(.caption)
                .foregroundStyle(MacTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if !model.sleepProtectionEnabled || !model.powerConfig.enabled {
                MacAlert(
                    message: ContractCopy.copyPowerErrorMasterOff.text(for: language),
                    kind: .warning,
                    language: language
                )
            }
            if hasExternalSleepConflict {
                MacAlert(
                    message: ContractCopy.copyPowerAlertExternalConflict.text(for: language),
                    kind: .error,
                    language: language
                )
            }
            if thermalNeedsAttention {
                MacAlert(
                    message: ContractCopy.copyPowerAlertThermal.text(for: language),
                    kind: .warning,
                    language: language
                )
            }

            openLidSession

            rowDivider()
            ruleGroupTitle(ContractCopy.copyPowerSectionAutomatic.text(for: language))
            settingToggleRow(
                title: ContractCopy.copyPowerRulesAdapter.text(for: language),
                isOn: Binding(
                    get: { model.powerConfig.keepAwakeOnAdapter },
                    set: { model.setPowerKeepAwakeOnAdapter($0) }
                )
            )
            rowDivider()
            settingToggleRow(
                title: ContractCopy.copyPowerRulesBattery.text(for: language),
                description: ContractCopy.copyPowerRulesBatteryHint.text(for: language),
                isOn: Binding(
                    get: { model.powerConfig.keepAwakeOnBattery },
                    set: { model.setPowerKeepAwakeOnBattery($0) }
                )
            )

            rowDivider()
            DisclosureGroup(isExpanded: $advancedRulesExpanded) {
                advancedRulesContent
                    .padding(.top, MacTheme.space2)
            } label: {
                HStack(alignment: .center, spacing: MacTheme.space3) {
                    Label {
                        Text(ContractCopy.copyPowerSectionAdvanced.text(for: language))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MacTheme.textPrimary)
                    } icon: {
                        Image(systemName: "shield.lefthalf.filled")
                            .foregroundStyle(MacTheme.brand)
                    }
                    Spacer(minLength: MacTheme.space3)
                }
                .frame(minHeight: 44)
            }
        }
    }

    private var openLidSession: some View {
        VStack(alignment: .leading, spacing: MacTheme.space3) {
            HStack(alignment: .center, spacing: MacTheme.space3) {
                Label {
                    Text(ContractCopy.copyPowerSectionSession.text(for: language))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MacTheme.textPrimary)
                } icon: {
                    Image(systemName: "cup.and.saucer.fill")
                        .foregroundStyle(MacTheme.brand)
                }
                Spacer(minLength: MacTheme.space3)
                ScreenPowerPill(
                    label: (sessionIsActive ? ContractCopy.copyPowerSessionActive : ContractCopy.copyPowerSessionInactive)
                        .text(for: language),
                    symbol: sessionIsActive ? "checkmark.circle.fill" : "pause.circle",
                    tint: sessionIsActive ? MacTheme.successText : MacTheme.textSecondary
                )
            }

            if model.hasManualSession {
                activeSessionSummary
            } else {
                sessionSetup
            }

            if !supportingReasons.isEmpty {
                VStack(alignment: .leading, spacing: MacTheme.space1) {
                    ForEach(supportingReasons) { reason in
                        sessionReasonRow(reason)
                    }
                }
            }

            if let message = safetyVetoMessage {
                MacAlert(message: message, kind: .warning, language: language)
            }
            if let error = powerExecutionError {
                MacAlert(message: executionErrorText(error), kind: .error, language: language)
            } else if let outcome {
                MacAlert(message: outcome.message, kind: outcome.kind, language: language)
            } else if let message = model.statusMessage, !message.isEmpty {
                MacAlert(message: message, kind: .info, language: language)
            }
        }
    }

    private var activeSessionSummary: some View {
        HStack(alignment: .center, spacing: MacTheme.space3) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(MacTheme.successText)

            VStack(alignment: .leading, spacing: MacTheme.space1) {
                Text(model.sessionMode.map(sessionModeTitle) ?? ContractCopy.copyPowerSessionActive.text(for: language))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(MacTheme.textPrimary)
                Text(sessionRemainingText)
                    .font(.callout)
                    .foregroundStyle(MacTheme.textSecondary)
            }

            Spacer(minLength: MacTheme.space3)

            MonitorGlassActionButton(
                title: ContractCopy.copyPowerSessionEnd.text(for: language),
                symbol: "stop.fill"
            ) {
                model.endSession()
                outcome = ScreenPowerOutcome(
                    message: ContractCopy.copyStateSuccess.text(for: language),
                    kind: .success
                )
            }
        }
        .padding(MacTheme.space3)
        .background(
            MacTheme.successBackground,
            in: RoundedRectangle(cornerRadius: MacTheme.compactRadius, style: .continuous)
        )
        .accessibilityElement(children: .contain)
    }

    private var sessionSetup: some View {
        VStack(alignment: .leading, spacing: MacTheme.space1) {
            MacSettingRow(title: ContractCopy.copyPowerSessionMode.text(for: language)) {
                Picker(
                    ContractCopy.copyPowerSessionMode.text(for: language),
                    selection: $sessionMode
                ) {
                    ForEach(PowerSessionPresentation.availableModes) { mode in
                        Text(sessionModeTitle(mode)).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(minWidth: 210, alignment: .trailing)
                .accessibilityLabel(ContractCopy.copyPowerSessionMode.text(for: language))
            }

            rowDivider()

            MacSettingRow(title: ContractCopy.copyPowerSessionDuration.text(for: language)) {
                Picker(
                    ContractCopy.copyPowerSessionDuration.text(for: language),
                    selection: $sessionDuration
                ) {
                    ForEach(PowerRuntime.SessionDuration.allCases) { duration in
                        Text(durationTitle(duration)).tag(duration)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(minWidth: 150, alignment: .trailing)
                .accessibilityLabel(ContractCopy.copyPowerSessionDuration.text(for: language))
            }

            HStack(alignment: .center, spacing: MacTheme.space3) {
                VStack(alignment: .leading, spacing: MacTheme.space1) {
                    Text(sessionSetupStatusText)
                        .font(.callout)
                        .foregroundStyle(MacTheme.textSecondary)
                    Text(ContractCopy.copyPowerSessionStartHint.text(for: language))
                        .font(.caption)
                        .foregroundStyle(MacTheme.textSecondary)
                }
                Spacer(minLength: MacTheme.space3)
                MonitorGlassActionButton(
                    title: ContractCopy.copyPowerSessionStart.text(for: language),
                    symbol: "play.fill",
                    isEnabled: canStartSession
                ) {
                    let started = model.startSession(mode: sessionMode, duration: sessionDuration)
                    outcome = ScreenPowerOutcome(
                        message: (started ? ContractCopy.copyStateSuccess : ContractCopy.copyStateError)
                            .text(for: language),
                        kind: started ? .success : .error
                    )
                }
            }
            .padding(.top, MacTheme.space2)
        }
    }

    private var advancedRulesContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            ruleGroupTitle(ContractCopy.copyPowerSectionSafety.text(for: language))
            MacSettingRow(
                title: ContractCopy.copyPowerRulesBatteryFloor.text(for: language),
                description: ContractCopy.copyPowerRulesBatteryFloorHint.text(for: language)
            ) {
                Stepper(
                    value: Binding(
                        get: { Int(model.powerConfig.batteryFloorPercent) },
                        set: { model.setPowerBatteryFloor($0) }
                    ),
                    in: 5...50,
                    step: 5
                ) {
                    Text("\(model.powerConfig.batteryFloorPercent)%")
                        .font(.callout.weight(.medium))
                        .monospacedDigit()
                        .frame(minWidth: 42, alignment: .trailing)
                }
                .accessibilityLabel(ContractCopy.copyPowerRulesBatteryFloor.text(for: language))
            }
            rowDivider()
            settingToggleRow(
                title: ContractCopy.copyPowerStatusLowPowerMode.text(for: language),
                description: ContractCopy.copyPowerRulesLowPowerHint.text(for: language),
                isOn: Binding(
                    get: { model.powerConfig.yieldOnLowPowerMode },
                    set: { model.setPowerYieldOnLowPowerMode($0) }
                )
            )
            rowDivider()
            settingToggleRow(
                title: ContractCopy.copyPowerRulesHeatGuard.text(for: language),
                description: ContractCopy.copyPowerRulesHeatGuardHint.text(for: language),
                isOn: Binding(
                    get: { model.powerConfig.heatGuardEnabled },
                    set: { model.setPowerHeatGuard($0) }
                )
            )
        }
    }

    // MARK: - Lid closed

    private var lidClosedCard: some View {
        ScreenPowerSettingsCard {
            HStack(alignment: .center, spacing: MacTheme.space3) {
                sectionHeader(
                    title: ContractCopy.copyScreenPowerLidClosedTitle.text(for: language),
                    symbol: "laptopcomputer"
                )
                Spacer(minLength: MacTheme.space3)
                ScreenPowerPill(
                    label: model.closedLidPowerPolicy.keepsAwake
                        ? ContractCopy.copyPowerRulesOn.text(for: language)
                        : ContractCopy.copyPowerRulesOff.text(for: language),
                    symbol: model.closedLidPowerPolicy.keepsAwake ? "checkmark.shield.fill" : "moon.fill",
                    tint: model.closedLidPowerPolicy.keepsAwake ? MacTheme.successText : MacTheme.textSecondary
                )
            }

            if model.helperStatus != .match || model.helperServiceState != .enabled {
                MacAlert(
                    message: ContractCopy.copyPowerAlertHelperMissing.text(for: language),
                    kind: .warning,
                    language: language
                )
            }
            if !model.sleepProtectionEnabled || !model.powerConfig.enabled {
                MacAlert(
                    message: ContractCopy.copyPowerErrorMasterOff.text(for: language),
                    kind: .warning,
                    language: language
                )
            }
            if let error = closedLidRuntimeError {
                MacAlert(message: error, kind: .error, language: language)
            }
            if let message = ClosedLidSettingsPresentation.guardMessage(
                for: model.decision.safetyVetoes,
                policy: model.closedLidPowerPolicy,
                language: language
            ) {
                MacAlert(message: message, kind: .warning, language: language)
            }

            MacSettingRow(
                title: ContractCopy.copyLidHoldPolicy.text(for: language),
                description: ContractCopy.copyPowerRulesLidHint.text(for: language)
            ) {
                Picker(
                    ContractCopy.copyLidHoldPolicy.text(for: language),
                    selection: Binding(
                        get: { model.closedLidPowerPolicy },
                        set: { model.setClosedLidPowerPolicy($0) }
                    )
                ) {
                    ForEach(ClosedLidPowerPolicy.allCases, id: \.self) { policy in
                        Text(policyTitle(policy)).tag(policy)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(minWidth: 240, alignment: .trailing)
                .accessibilityLabel(ContractCopy.copyLidHoldPolicy.text(for: language))
            }

            if model.closedLidPowerPolicy == .battery || model.closedLidPowerPolicy == .any {
                MacAlert(
                    message: ContractCopy.copyLidWarning.text(for: language),
                    kind: .warning,
                    language: language
                )
            }

            if ClosedLidSettingsPresentation.showsTimeCap(for: model.closedLidPowerPolicy) {
                rowDivider()

                MacSettingRow(
                    title: ContractCopy.copyMonitorDisplayTimeCap.text(for: language),
                    description: ContractCopy.copyMonitorDisplayTimeCapHint.text(for: language)
                ) {
                    Picker(
                        ContractCopy.copyMonitorDisplayTimeCap.text(for: language),
                        selection: Binding(
                            get: { Int(model.powerConfig.closedLidTimeCapMinutes) },
                            set: { model.setPowerClosedLidTimeCapMinutes($0) }
                        )
                    ) {
                        ForEach(ClosedLidSettingsPresentation.timeCapOptions, id: \.self) { minutes in
                            Text(SettingsFormat.duration(seconds: Int64(minutes) * 60, language: language))
                                .tag(minutes)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .frame(minWidth: 140, alignment: .trailing)
                    .accessibilityLabel(ContractCopy.copyMonitorDisplayTimeCap.text(for: language))
                }

                rowDivider()

                MacSettingRow(title: ContractCopy.copyMonitorDisplayMode.text(for: language)) {
                    Picker(
                        ContractCopy.copyMonitorDisplayMode.text(for: language),
                        selection: Binding(
                            get: { effectiveDisplayMode },
                            set: { model.setDisplayClosedLidMode($0) }
                        )
                    ) {
                        Text(ContractCopy.copyMonitorDisplayModeOff.text(for: language))
                            .tag(ClosedLidDisplayMode.displayOff)
                        Text(ContractCopy.copyMonitorDisplayModeBlack.text(for: language))
                            .tag(ClosedLidDisplayMode.blackScreenPipeline)
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .frame(minWidth: 210, alignment: .trailing)
                    .disabled(model.helperStatus != .match)
                    .accessibilityLabel(ContractCopy.copyMonitorDisplayMode.text(for: language))
                }

                if !model.closedLidZeroBrightnessAvailability.isAvailable {
                    Text(ContractCopy.copyPowerRulesClosedLidZeroBrightnessUnavailable.text(for: language))
                        .font(.caption)
                        .foregroundStyle(MacTheme.warningText)
                }

                rowDivider()

                MacSettingRow(
                    title: ContractCopy.copyPowerRulesExternalDisplay.text(for: language),
                    description: ContractCopy.copyPowerRulesExternalDisplayHint.text(for: language)
                ) {
                    MacSwitch(
                        label: ContractCopy.copyPowerRulesExternalDisplay.text(for: language),
                        isOn: Binding(
                            get: { model.displayConfig.pauseWhenExternalDisplayConnected },
                            set: { model.setDisplayPauseWithExternalDisplay($0) }
                        ),
                        isEnabled: model.helperStatus == .match
                    )
                }
            }

            if effectiveDisplayMode == .blackScreenPipeline {
                Text(ContractCopy.copyPowerRulesClosedLidZeroBrightnessHint.text(for: language))
                    .font(.caption)
                    .foregroundStyle(MacTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let error = model.closedLidZeroBrightnessError, !error.isEmpty,
               model.displayConfig.closedLidDisplayMode == .blackScreenPipeline {
                MacAlert(
                    message: "\(ContractCopy.copyPowerRulesClosedLidZeroBrightnessFailed.text(for: language)) \(error)",
                    kind: .warning,
                    language: language
                )
            }
        }
    }

    // MARK: - History

    private var historyCard: some View {
        ScreenPowerSettingsCard {
            DisclosureGroup(isExpanded: $historyExpanded) {
                VStack(alignment: .leading, spacing: MacTheme.space2) {
                    Text(ContractCopy.copyPowerHistoryHint.text(for: language))
                        .font(.caption)
                        .foregroundStyle(MacTheme.textSecondary)

                    if model.recentHistory.isEmpty {
                        Label(
                            ContractCopy.copyPowerHistoryNoEvents.text(for: language),
                            systemImage: "tray"
                        )
                        .font(.callout)
                        .foregroundStyle(MacTheme.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(model.recentHistory.enumerated()), id: \.element.id) { index, event in
                                historyRow(event)
                                if index < model.recentHistory.count - 1 {
                                    rowDivider()
                                }
                            }
                        }
                    }
                }
                .padding(.top, MacTheme.space2)
            } label: {
                HStack(alignment: .center, spacing: MacTheme.space3) {
                    sectionHeader(
                        title: ContractCopy.copyPowerSectionHistory.text(for: language),
                        symbol: "clock.arrow.circlepath"
                    )
                    Spacer(minLength: MacTheme.space3)
                    Text(ContractCopy.copyPowerHistoryWindow.text(for: language))
                        .font(.caption)
                        .foregroundStyle(MacTheme.textSecondary)
                }
                .frame(minHeight: 44)
            }
            .accessibilityHint(ContractCopy.copyPowerHistoryHint.text(for: language))
        }
    }

    private func historyRow(_ event: PowerHistoryEvent) -> some View {
        HStack(alignment: .center, spacing: MacTheme.space2) {
            Text(Self.historyTime.string(
                from: Date(timeIntervalSince1970: TimeInterval(event.atEpochSeconds))
            ))
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(MacTheme.textSecondary)
            .frame(width: 42, alignment: .leading)
            Image(systemName: historySymbol(event.kind))
                .font(.caption)
                .foregroundStyle(historyColor(event.kind))
                .frame(width: 16)
            Text(historyTitle(event.kind))
                .font(.callout.weight(.medium))
                .foregroundStyle(MacTheme.textPrimary)
            Spacer(minLength: MacTheme.space2)
            if let detail = historyDetail(event) {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(MacTheme.textSecondary)
                    .lineLimit(1)
            }
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Derived state

    private var currentState: ScreenPowerCurrentState {
        ScreenPowerPresentation.currentState(
            observation: model.observation,
            decision: model.decision,
            displayConfig: model.displayConfig,
            powerConfig: model.powerConfig,
            helperStatus: model.helperStatus,
            helperServiceState: model.helperServiceState,
            zeroBrightnessAvailable: model.closedLidZeroBrightnessAvailability.isAvailable
        )
    }

    private var effectiveDisplayMode: ClosedLidDisplayMode {
        ScreenPowerPresentation.effectiveClosedLidDisplayMode(
            model.displayConfig,
            zeroBrightnessAvailable: model.closedLidZeroBrightnessAvailability.isAvailable
        )
    }

    private var currentHeadline: String {
        return switch currentState.outcome {
        case .powerOff:
            ContractCopy.copyPowerRulesOff.text(for: language)
        case .helperUnavailable:
            ContractCopy.copyPowerStatusGuardMissing.text(for: language)
        case .paused:
            ContractCopy.copyPowerSessionInactive.text(for: language)
        case let .lidHeld(mode):
            switch mode {
            case .displayOff:
                ContractCopy.copyPowerSessionLidDisplayOff.text(for: language)
            case .blackScreenPipeline:
                ContractCopy.copyPowerSessionLidZeroBrightness.text(for: language)
            case .system:
                ContractCopy.copyPowerSessionLid.text(for: language)
            }
        case .sleep:
            ContractCopy.copyLidHoldPolicySleep.text(for: language)
        case .systemAwake:
            ContractCopy.copyPowerSessionSystem.text(for: language)
        case .displayAwake:
            ContractCopy.copyPowerSessionDisplay.text(for: language)
        case .idle:
            ContractCopy.copyPowerSessionInactive.text(for: language)
        case .unknown:
            ContractCopy.copyMonitorStateUnknown.text(for: language)
        }
    }

    private var currentReason: String {
        return switch currentState.outcome {
        case .powerOff:
            ContractCopy.copyPowerErrorMasterOff.text(for: language)
        case .helperUnavailable:
            ContractCopy.copyPowerAlertHelperMissing.text(for: language)
        case let .paused(vetoes):
            pausedReason(vetoes)
        case .lidHeld:
            ContractCopy.copyPowerSessionReasonLid.text(for: language)
        case .sleep:
            ContractCopy.copyLidHoldPolicyHint.text(for: language)
        case .systemAwake, .displayAwake:
            ContractCopy.copyPowerSessionStartHint.text(for: language)
        case .idle:
            ContractCopy.copyPowerSessionNone.text(for: language)
        case .unknown:
            ContractCopy.copyScreenPowerSummary.text(for: language)
        }
    }

    private func pausedReason(_ vetoes: [SafetyVeto]) -> String {
        let reasons = vetoes.compactMap {
            ClosedLidSettingsPresentation.guardReason($0, language: language)
        }
        return String(
            format: ContractCopy.copyMonitorDisplayGuardPaused.text(for: language),
            reasons.joined(separator: " · ")
        )
    }

    private var currentSymbol: String {
        switch currentState.outcome {
        case .powerOff: "power"
        case .helperUnavailable: "exclamationmark.shield"
        case .paused: "pause.circle"
        case .lidHeld: "laptopcomputer"
        case .sleep: "moon.fill"
        case .systemAwake: "desktopcomputer"
        case .displayAwake: "display"
        case .idle: "sun.max"
        case .unknown: "questionmark.circle"
        }
    }

    private var currentTint: Color {
        switch currentState.outcome {
        case .powerOff, .helperUnavailable, .paused:
            MacTheme.warningText
        case .lidHeld, .systemAwake, .displayAwake:
            MacTheme.successText
        case .sleep, .idle, .unknown:
            MacTheme.textSecondary
        }
    }

    private var lidValue: String {
        switch currentState.lidState {
        case .open: ContractCopy.copyScreenPowerLidOpenTitle.text(for: language)
        case .closed: ContractCopy.copyScreenPowerLidClosedTitle.text(for: language)
        case .unknown: ContractCopy.copyMonitorStateUnknown.text(for: language)
        }
    }

    private var powerSourceValue: String {
        switch model.observation.powerState {
        case .charging, .charged, .acPower:
            ContractCopy.copyPowerStatusAdapter.text(for: language)
        case .discharging:
            ContractCopy.copyMonitorPowerStateBattery.text(for: language)
        case .unknown:
            ContractCopy.copyMonitorStateUnknown.text(for: language)
        }
    }

    private var guardValue: String {
        currentState.helperReady
            ? ContractCopy.copyPowerStatusGuardReady.text(for: language)
            : ContractCopy.copyPowerStatusGuardMissing.text(for: language)
    }

    private var externalDisplayValue: String {
        guard let count = model.observation.externalDisplayCount else {
            return ContractCopy.copyMonitorStateUnknown.text(for: language)
        }
        return count == 0
            ? ContractCopy.copyPowerStatusNoExternalDisplay.text(for: language)
            : String(count)
    }

    private var sessionIsActive: Bool {
        model.hasManualSession ||
            model.decision.preventUserIdleSystemSleep ||
            model.decision.preventUserIdleDisplaySleep
    }

    private var canStartSession: Bool {
        model.sleepProtectionEnabled &&
            model.powerConfig.enabled &&
            (!model.hasManualSession || model.sessionMode != sessionMode)
    }

    private var sessionSetupStatusText: String {
        sessionIsActive
            ? ContractCopy.copyPowerSessionActive.text(for: language)
            : ContractCopy.copyPowerSessionNone.text(for: language)
    }

    private var sessionRemainingText: String {
        guard let remaining = model.remainingSeconds else {
            return ContractCopy.copyPowerSessionDurationOpen.text(for: language)
        }
        return "\(ContractCopy.copyPowerSessionExpires.text(for: language)) \(SettingsFormat.duration(seconds: remaining, language: language))"
    }

    private var supportingReasons: [ScreenPowerReason] {
        let reasons = powerReasons
        guard model.hasManualSession else { return reasons }
        return reasons.filter { $0.id != "session" }
    }

    private var powerReasons: [ScreenPowerReason] {
        var result: [ScreenPowerReason] = []
        if model.decision.automaticRuleApplied {
            result.append(
                ScreenPowerReason(
                    id: "automatic",
                    title: ContractCopy.copyPowerSessionReasonAdapter.text(for: language),
                    detail: ContractCopy.copyPowerSessionActive.text(for: language)
                )
            )
        }
        if model.hasManualSession, let mode = model.sessionMode {
            result.append(
                ScreenPowerReason(
                    id: "session",
                    title: sessionModeTitle(mode),
                    detail: model.remainingSeconds.map {
                        "\(ContractCopy.copyPowerSessionExpires.text(for: language)) \(SettingsFormat.duration(seconds: $0, language: language))"
                    } ?? ContractCopy.copyPowerSessionDurationOpen.text(for: language)
                )
            )
        }
        if let remaining = model.appState.idleCancelRemainingSeconds?.int64Value {
            result.append(
                ScreenPowerReason(
                    id: "legacy-idle-timer",
                    title: ContractCopy.copyPowerSessionSystem.text(for: language),
                    detail: SettingsFormat.duration(seconds: remaining, language: language)
                )
            )
        }
        if !model.appState.idleSleepAvailable,
           !model.decision.preventUserIdleSystemSleep,
           model.appState.idleCancelRemainingSeconds == nil {
            result.append(
                ScreenPowerReason(
                    id: "engine-idle",
                    title: ContractCopy.copyPowerSessionSystem.text(for: language),
                    detail: ContractCopy.copyPowerSessionActive.text(for: language)
                )
            )
        }
        return result
    }

    private var safetyVetoMessage: String? {
        var seen = Set<String>()
        let messages = powerSafetyVetoes.compactMap { veto -> String? in
            let text = vetoText(veto)
            guard seen.insert(text).inserted else { return nil }
            return text
        }
        return messages.isEmpty ? nil : messages.joined(separator: "\n")
    }

    private var powerSafetyVetoes: [SafetyVeto] {
        model.decision.safetyVetoes.filter { veto in
            switch veto {
            case .closedLidDisabled,
                 .helperUnavailable,
                 .externalDisplayConnected,
                 .externalDisplayUnknown:
                false
            default:
                true
            }
        }
    }

    private var powerExecutionError: String? {
        guard let error = model.executionError else { return nil }
        if error == "helper-unavailable" || error == "lid-hold-not-applied" {
            return nil
        }
        return error
    }

    private var closedLidRuntimeError: String? {
        guard let error = model.executionError,
              error != model.closedLidZeroBrightnessError
        else { return nil }
        return switch error {
        case "helper-unavailable":
            ContractCopy.copyPowerAlertHelperMissing.text(for: language)
        case "lid-hold-not-applied":
            ContractCopy.copyPowerErrorLidNotApplied.text(for: language)
        default:
            error
        }
    }

    private var thermalNeedsAttention: Bool {
        model.observation.thermalState == .serious || model.observation.thermalState == .critical
    }

    private var hasExternalSleepConflict: Bool {
        model.snapshot.sleepDisabled?.boolValue == true &&
            model.snapshot.covioOwnsSleepDisabled?.boolValue != true
    }

    private func sessionReasonRow(_ reason: ScreenPowerReason) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: MacTheme.space2) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(MacTheme.successText)
            Text(reason.title)
                .font(.callout)
                .foregroundStyle(MacTheme.textPrimary)
            Spacer(minLength: MacTheme.space2)
            if let detail = reason.detail {
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(MacTheme.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func settingToggleRow(
        title: String,
        description: String? = nil,
        isOn: Binding<Bool>,
        isEnabled: Bool = true
    ) -> some View {
        MacSettingRow(title: title, description: description) {
            MacSwitch(label: title, isOn: isOn, isEnabled: isEnabled)
        }
    }

    private func sessionModeTitle(_ mode: PowerRuntime.SessionMode) -> String {
        switch mode {
        case .system:
            ContractCopy.copyPowerSessionSystem.text(for: language)
        case .display:
            ContractCopy.copyPowerSessionDisplay.text(for: language)
        case .lid:
            model.powerConfig.closedLidZeroBrightness &&
                model.closedLidZeroBrightnessAvailability.isAvailable
                ? ContractCopy.copyPowerSessionLidZeroBrightness.text(for: language)
                : ContractCopy.copyPowerSessionLidDisplayOff.text(for: language)
        }
    }

    private func durationTitle(_ duration: PowerRuntime.SessionDuration) -> String {
        switch duration {
        case .fifteenMinutes: ContractCopy.copyPowerSessionDuration15m.text(for: language)
        case .oneHour: ContractCopy.copyPowerSessionDuration1h.text(for: language)
        case .twoHours: ContractCopy.copyPowerSessionDuration2h.text(for: language)
        case .fourHours: ContractCopy.copyPowerSessionDuration4h.text(for: language)
        case .untilOff: ContractCopy.copyPowerSessionDurationOpen.text(for: language)
        }
    }

    private func policyTitle(_ policy: ClosedLidPowerPolicy) -> String {
        switch policy {
        case .sleep: ContractCopy.copyLidHoldPolicySleep.text(for: language)
        case .adapter: ContractCopy.copyLidHoldPolicyAdapter.text(for: language)
        case .battery: ContractCopy.copyLidHoldPolicyBattery.text(for: language)
        case .any: ContractCopy.copyLidHoldPolicyAny.text(for: language)
        }
    }

    private func executionErrorText(_ error: String) -> String {
        switch error {
        case "sleep-protection-disabled":
            ContractCopy.copyPowerErrorMasterOff.text(for: language)
        case "lid-hold-not-applied":
            ContractCopy.copyPowerErrorLidNotApplied.text(for: language)
        case "helper-unavailable":
            ContractCopy.copyPowerAlertHelperMissing.text(for: language)
        default:
            error
        }
    }

    private func vetoText(_ veto: SafetyVeto) -> String {
        switch veto {
        case .powerDisabled:
            ContractCopy.copyPowerRulesOff.text(for: language)
        case .batteryFloor:
            ContractCopy.copyPowerRulesBatteryFloor.text(for: language)
        case .thermalSerious, .thermalCritical:
            ContractCopy.copyPowerAlertThermal.text(for: language)
        case .lowPowerMode:
            ContractCopy.copyPowerStatusLowPowerMode.text(for: language)
        case .closedLidTimeCap:
            ContractCopy.copyMonitorDisplayTimeCap.text(for: language)
        case .closedLidDisabled:
            ContractCopy.copyPowerRulesLid.text(for: language)
        case .helperUnavailable:
            ContractCopy.copyPowerStatusGuardMissing.text(for: language)
        case .batteryStateUnknown:
            ContractCopy.copyMonitorStateUnknown.text(for: language)
        case .externalDisplayConnected, .externalDisplayUnknown:
            ContractCopy.copyPowerStatusExternalDisplay.text(for: language)
        case .sleepDisabledStateUnknown, .externalSleepDisabledConflict:
            ContractCopy.copyPowerAlertExternalConflict.text(for: language)
        case .explicitlyPaused:
            ContractCopy.copyPowerSessionInactive.text(for: language)
        }
    }

    private func historyTitle(_ kind: PowerHistoryKind) -> String {
        switch kind {
        case .adapterConnected:
            ContractCopy.copyPowerHistoryAdapterConnected.text(for: language)
        case .adapterDisconnected:
            ContractCopy.copyPowerHistoryAdapterDisconnected.text(for: language)
        case .slept:
            ContractCopy.copyPowerHistorySlept.text(for: language)
        case .darkWake, .fullWake:
            ContractCopy.copyPowerHistoryWoke.text(for: language)
        case .holdStarted:
            ContractCopy.copyPowerHistoryHoldStarted.text(for: language)
        case .guardReleased:
            ContractCopy.copyPowerHistoryGuardReleased.text(for: language)
        case .externalConflict:
            ContractCopy.copyPowerAlertExternalConflict.text(for: language)
        case .externalConflictCleared:
            ContractCopy.copyPowerHistoryExternalConflictCleared.text(for: language)
        default:
            ContractCopy.copyStateWarning.text(for: language)
        }
    }

    private func historyDetail(_ event: PowerHistoryEvent) -> String? {
        let detail = event.detail.trimmingCharacters(in: .whitespacesAndNewlines)
        return detail.isEmpty ? nil : detail
    }

    private func historySymbol(_ kind: PowerHistoryKind) -> String {
        switch kind {
        case .adapterConnected, .adapterDisconnected: "powerplug.fill"
        case .slept: "moon.fill"
        case .darkWake: "moon.haze.fill"
        case .fullWake: "sun.max.fill"
        case .holdStarted: "cup.and.saucer.fill"
        case .guardReleased: "shield.slash.fill"
        case .externalConflict: "exclamationmark.triangle.fill"
        case .externalConflictCleared: "checkmark.shield.fill"
        default: "circle.fill"
        }
    }

    private func historyColor(_ kind: PowerHistoryKind) -> Color {
        switch kind {
        case .guardReleased, .externalConflict: MacTheme.warningText
        case .fullWake, .externalConflictCleared: MacTheme.successText
        default: MacTheme.textSecondary
        }
    }

    private func sectionHeader(title: String, symbol: String) -> some View {
        Label {
            Text(title)
                .font(.headline)
                .foregroundStyle(MacTheme.textPrimary)
        } icon: {
            Image(systemName: symbol)
                .font(.callout.weight(.semibold))
                .foregroundStyle(MacTheme.brand)
        }
        .accessibilityAddTraits(.isHeader)
    }

    private func ruleGroupTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(MacTheme.textSecondary)
            .padding(.top, MacTheme.space2)
            .padding(.bottom, MacTheme.space1)
            .accessibilityAddTraits(.isHeader)
    }

    private func rowDivider() -> some View {
        Divider()
            .overlay(MacTheme.divider)
            .padding(.vertical, MacTheme.space1)
    }

    private static let historyTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

private struct ScreenPowerSettingsCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: MacTheme.space3) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MacTheme.space4)
        .popoverContentSurface()
        .accessibilityElement(children: .contain)
    }
}

private struct ScreenPowerMetric: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(MacTheme.textSecondary)
            Text(value)
                .font(.callout.weight(.medium))
                .foregroundStyle(MacTheme.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct ScreenPowerPill: View {
    let label: String
    let symbol: String
    let tint: Color

    var body: some View {
        Label(label, systemImage: symbol)
            .font(.caption.weight(.medium))
            .foregroundStyle(tint)
            .padding(.horizontal, MacTheme.space2)
            .padding(.vertical, MacTheme.space1)
            .background(tint.opacity(0.12), in: Capsule())
            .accessibilityElement(children: .combine)
    }
}

private struct ScreenPowerReason: Identifiable {
    let id: String
    let title: String
    let detail: String?
}

private struct ScreenPowerOutcome {
    let message: String
    let kind: MacAlertKind
}
