import SwiftUI

/// Workbench 管理 Covio 总开关和工作台触发入口。
///
/// 屏幕、电源、合盖与睡眠的运行控制不在这里；它们属于 Monitor 的
/// 「屏幕与电源」控制面。
struct WorkbenchPage: View {
    let runtime: AppRuntime

    var body: some View {
        Form {
            Section {
                Toggle(
                    ContractCopy.copyOverviewRulesMaster.text(for: runtime.language),
                    isOn: Binding(
                        get: { runtime.config.enabled },
                        set: { runtime.setEnabled($0) }
                    )
                )
                .toggleStyle(.switch)
                .settingsRowAnchor(SettingsRowID.workbenchMaster)
            }

            triggerSection
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var triggerSection: some View {
        Section {
            LabeledContent(ContractCopy.copyGeneralTriggerShortcut.text(for: runtime.language)) {
                HStack(spacing: MacTheme.space2) {
                    Text(GlobalHotKey.hubToggle.displayName)
                        .font(.system(.body, design: .monospaced))
                    TriggerAvailabilityLabel(
                        available: runtime.globalTriggerStatus.hotKeyRegistered,
                        language: runtime.language
                    )
                }
            }
            .settingsRowAnchor(SettingsRowID.workbenchTriggerShortcut)

            Toggle(
                isOn: Binding(
                    get: { runtime.config.trackpadGestureEnabled },
                    set: { runtime.setTrackpadGestureEnabled($0) }
                )
            ) {
                Text(ContractCopy.copyGeneralTriggerGesture.text(for: runtime.language))
            }
            .toggleStyle(.switch)
            .settingsRowAnchor(SettingsRowID.workbenchTriggerGesture)

            LabeledContent(ContractCopy.copyGeneralTriggerSwipeDown.text(for: runtime.language)) {
                if runtime.config.trackpadGestureEnabled {
                    TriggerAvailabilityLabel(
                        available: runtime.globalTriggerStatus.swipeAvailable,
                        language: runtime.language
                    )
                } else {
                    Label(
                        ContractCopy.copyGeneralTriggerOff.text(for: runtime.language),
                        systemImage: "minus.circle"
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
            }

            LabeledContent(ContractCopy.copyGeneralTriggerTopEdge.text(for: runtime.language)) {
                TriggerAvailabilityLabel(available: true, language: runtime.language)
            }
            .settingsRowAnchor(SettingsRowID.workbenchTriggerTopEdge)
        } header: {
            Text(ContractCopy.copyGeneralSectionTriggers.text(for: runtime.language))
        } footer: {
            Text(ContractCopy.copyGeneralTriggerFooter.text(for: runtime.language))
        }
    }
}

private struct TriggerAvailabilityLabel: View {
    let available: Bool?
    let language: AppLanguage

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.callout)
            .foregroundStyle(color)
            .accessibilityElement(children: .combine)
    }

    private var text: String {
        switch available {
        case true:
            ContractCopy.copyGeneralTriggerAvailable.text(for: language)
        case false:
            ContractCopy.copyGeneralTriggerUnavailable.text(for: language)
        case nil:
            ContractCopy.copyStateLoading.text(for: language)
        }
    }

    private var symbol: String {
        switch available {
        case true: "checkmark.circle.fill"
        case false: "xmark.circle.fill"
        case nil: "clock"
        }
    }

    private var color: Color {
        switch available {
        case true: .green
        case false: .red
        case nil: .secondary
        }
    }
}
