import AppKit
import SwiftUI

/// Updates & About 管理更新、版本、日志和重置。
struct UpdatesAboutPage: View {
    let runtime: AppRuntime

    var body: some View {
        Form {
            updateSection
            versionSection
            diagnosticsSection
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var updateSection: some View {
        Section {
            UpdaterSettingsFormContent(
                presentation: UpdaterSettingsPresentation(
                    status: runtime.updaterStatus,
                    busy: runtime.updaterBusy,
                    unavailable: runtime.updaterUnavailable,
                    language: runtime.language
                ),
                language: runtime.language,
                onAutomaticUpdates: runtime.setUpdaterAutomatic,
                onCheck: runtime.checkUpdaterNow,
                onInstall: runtime.installAvailableUpdate,
                onRestart: runtime.restartAppForUpdate
            )
            .settingsRowAnchor(SettingsRowID.updatesAboutUpdates)
        } header: {
            Text(ContractCopy.copyGeneralSectionUpdates.text(for: runtime.language))
        }
        .onAppear {
            runtime.refreshUpdaterStatus()
            runtime.startUpdaterStatusMonitoring()
        }
        .onDisappear {
            runtime.stopUpdaterStatusMonitoring()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            runtime.refreshUpdaterStatus()
        }
    }

    private var versionSection: some View {
        Section {
            ReleaseIdentityRows(runtime: runtime)
                .settingsRowAnchor(SettingsRowID.updatesAboutVersion)
        } header: {
            Text(ContractCopy.copyGeneralVersionTitle.text(for: runtime.language))
        }
    }

    private var diagnosticsSection: some View {
        Section {
            HStack(spacing: MacTheme.space3) {
                Button(ContractCopy.copyHubLogView.text(for: runtime.language)) {
                    runtime.viewLog()
                }
                .buttonStyle(.bordered)

                Button(ContractCopy.copyHubLogExport.text(for: runtime.language)) {
                    runtime.exportLog()
                }
                .buttonStyle(.bordered)

                Spacer(minLength: 0)
            }
            .settingsRowAnchor(SettingsRowID.updatesAboutLogs)

            Button(
                ContractCopy.copyGeneralClearConfig.text(for: runtime.language),
                role: .destructive
            ) {
                confirmClearConfig()
            }
            .buttonStyle(.bordered)
            .tint(.red)
            .disabled(runtime.busy)
            .settingsRowAnchor(SettingsRowID.updatesAboutReset)
        } header: {
            Text(ContractCopy.copyGeneralSectionDiagnostics.text(for: runtime.language))
        }
    }

    private func confirmClearConfig() {
        let alert = NSAlert()
        alert.messageText = ContractCopy.copyDialogResetTitle.text(for: runtime.language)
        alert.informativeText = ContractCopy.copyDialogResetBody.text(for: runtime.language)
        alert.addButton(withTitle: ContractCopy.copyDialogResetTitle.text(for: runtime.language))
        alert.addButton(withTitle: ContractCopy.copyStateCancel.text(for: runtime.language))
        alert.alertStyle = .warning
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        runtime.clearConfig()
    }
}

private struct ReleaseIdentityRows: View {
    let runtime: AppRuntime

    private var display: ReleaseIdentityDisplay {
        ReleaseIdentityDisplay.live()
    }

    var body: some View {
        LabeledContent(ContractCopy.copyGeneralVersionClient.text(for: runtime.language)) {
            Text(display.clientVersion)
                .fontWeight(.medium)
                .monospacedDigit()
                .textSelection(.enabled)
        }
        LabeledContent(ContractCopy.copyGeneralVersionBuild.text(for: runtime.language)) {
            Text(display.buildNumber)
                .monospacedDigit()
                .textSelection(.enabled)
        }
        LabeledContent(ContractCopy.copyGeneralVersionChannel.text(for: runtime.language)) {
            Text(display.channel)
                .textSelection(.enabled)
        }
        LabeledContent(ContractCopy.copyGeneralVersionGit.text(for: runtime.language)) {
            Text(display.gitShortSHA)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
        }
        LabeledContent(ContractCopy.copyGeneralVersionHelper.text(for: runtime.language)) {
            Text(display.helperProtocolVersion)
                .monospacedDigit()
                .textSelection(.enabled)
        }
    }
}
