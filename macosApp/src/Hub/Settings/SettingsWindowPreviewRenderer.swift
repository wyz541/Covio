#if DEBUG
import AppKit
import ScreenCaptureKit
import SwiftUI

private struct SettingsWindowPreviewRoot: View {
    let language: AppLanguage
    @State private var selection: SettingsSection = .workbench
    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Spacer()
                SettingsSearchField(
                    text: $searchText,
                    placeholder: ContractCopy.copySettingsSearchPlaceholder.text(for: language)
                )
                .frame(width: 220, height: 24)
                Spacer()
            }
            .frame(height: 52)
            .background(.bar)

            Divider()

            HStack(spacing: 0) {
                SettingsSidebar(language: language, selection: $selection)
                    .frame(width: SettingsWindowMetrics.sidebarWidth)

                Divider()

                VStack(alignment: .leading, spacing: 0) {
                    SettingsPageHeader(section: selection, language: language)
                    previewPage
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(
            width: SettingsWindowMetrics.contentSize.width,
            height: SettingsWindowMetrics.contentSize.height
        )
        .background(MacTheme.canvas)
        .environment(\.settingsContentSurface, true)
    }

    @ViewBuilder
    private var previewPage: some View {
        Form {
            Section {
                Toggle(
                    ContractCopy.copyOverviewRulesMaster.text(for: language),
                    isOn: .constant(true)
                )
                .toggleStyle(.switch)
            }

            Section {
                LabeledContent(ContractCopy.copyGeneralTriggerShortcut.text(for: language)) {
                    HStack(spacing: MacTheme.space2) {
                        Text(GlobalHotKey.hubToggle.displayName)
                            .font(.system(.body, design: .monospaced))
                        Label(
                            ContractCopy.copyGeneralTriggerAvailable.text(for: language),
                            systemImage: "checkmark.circle.fill"
                        )
                        .font(.callout)
                        .foregroundStyle(.green)
                    }
                }

                Toggle(
                    ContractCopy.copyGeneralTriggerGesture.text(for: language),
                    isOn: .constant(false)
                )
                .toggleStyle(.switch)

                LabeledContent(ContractCopy.copyGeneralTriggerSwipeDown.text(for: language)) {
                    Label(
                        ContractCopy.copyGeneralTriggerOff.text(for: language),
                        systemImage: "minus.circle"
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }

                LabeledContent(ContractCopy.copyGeneralTriggerTopEdge.text(for: language)) {
                    Label(
                        ContractCopy.copyGeneralTriggerAvailable.text(for: language),
                        systemImage: "checkmark.circle.fill"
                    )
                    .font(.callout)
                    .foregroundStyle(.green)
                }
            } header: {
                Text(ContractCopy.copyGeneralSectionTriggers.text(for: language))
            } footer: {
                Text(ContractCopy.copyGeneralTriggerFooter.text(for: language))
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

private final class SettingsPreviewWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
enum SettingsWindowPreviewRenderer {
    static func render(to path: String) async -> Bool {
        let isDark = ProcessInfo.processInfo.environment["AppleInterfaceStyle"]?
            .lowercased() == "dark"
            || ProcessInfo.processInfo.environment["COVIO_FORCE_APPEARANCE"]?.lowercased() == "dark"
        let colorScheme: ColorScheme = isDark ? .dark : .light
        let language = AppLanguage.simplifiedChinese
        let size = SettingsWindowMetrics.contentSize
        let hosting = NSHostingView(
            rootView: SettingsWindowPreviewRoot(language: language)
                .environment(\.colorScheme, colorScheme)
        )
        hosting.frame = NSRect(origin: .zero, size: size)
        let window = SettingsPreviewWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
        window.contentView = hosting
        window.center()
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.makeKey()
        hosting.layoutSubtreeIfNeeded()
        hosting.displayIfNeeded()
        do {
            try await Task.sleep(for: .milliseconds(350))
        } catch {
            window.orderOut(nil)
            return false
        }
        hosting.needsLayout = true
        hosting.layoutSubtreeIfNeeded()
        hosting.displayIfNeeded()
        let bitmap: NSBitmapImageRep
        if let image = await screenCapture(window: window, size: size) {
            bitmap = NSBitmapImageRep(cgImage: image)
        } else if let cached = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
            hosting.cacheDisplay(in: hosting.bounds, to: cached)
            bitmap = cached
        } else {
            window.orderOut(nil)
            return false
        }
        window.orderOut(nil)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            return false
        }
        do {
            try png.write(to: URL(fileURLWithPath: path), options: .atomic)
            return true
        } catch {
            return false
        }
    }

    private static func screenCapture(window: NSWindow, size: CGSize) async -> CGImage? {
        for _ in 0..<4 {
            if let content = try? await SCShareableContent.excludingDesktopWindows(
                false,
                onScreenWindowsOnly: true
            ), let capturedWindow = content.windows.first(where: {
                $0.windowID == CGWindowID(window.windowNumber)
            }) {
                let configuration = SCStreamConfiguration()
                configuration.width = Int(size.width * 2)
                configuration.height = Int(size.height * 2)
                configuration.showsCursor = false
                let filter = SCContentFilter(desktopIndependentWindow: capturedWindow)
                return try? await SCScreenshotManager.captureImage(
                    contentFilter: filter,
                    configuration: configuration
                )
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return nil
    }
}
#endif
