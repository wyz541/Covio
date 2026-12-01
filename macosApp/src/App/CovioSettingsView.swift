import AppKit
import Observation
import SwiftUI

/// SwiftUI Settings 场景可能在运行时创建前就实例化，所以单独发布运行时。
@MainActor
@Observable
final class SettingsRuntimeProvider {
    var runtime: AppRuntime?
}

struct SettingsSceneRoot: View {
    @Bindable var runtimeProvider: SettingsRuntimeProvider
    let chrome: HubChromeModel
    let onSettingsAppear: () -> Void

    var body: some View {
        if let runtime = runtimeProvider.runtime {
            CovioSettingsView(
                runtime: runtime,
                chrome: chrome,
                onSettingsAppear: onSettingsAppear
            )
        } else {
            ProgressView()
                .frame(
                    width: SettingsWindowMetrics.contentSize.width,
                    height: SettingsWindowMetrics.contentSize.height
                )
        }
    }
}

/// 原生 Settings 场景的内容。
///
/// 左侧是固定的长期分类导航，右侧是当前分类的分组表单。搜索框留在
/// 系统工具栏；搜索结果浮在右侧内容上。内容层不使用 Liquid Glass。
struct CovioSettingsView: View {
    let runtime: AppRuntime
    @Bindable var chrome: HubChromeModel
    var onSettingsAppear: () -> Void = {}

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(
                language: runtime.language,
                selection: Binding(
                    get: { chrome.settingsSection },
                    set: { chrome.select($0) }
                )
            )
            .frame(width: SettingsWindowMetrics.sidebarWidth)

            Divider()

            SettingsDetailPane(runtime: runtime, chrome: chrome)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(
            width: SettingsWindowMetrics.contentSize.width,
            height: SettingsWindowMetrics.contentSize.height
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                SettingsSearchField(
                    text: $chrome.searchText,
                    placeholder: ContractCopy.copySettingsSearchPlaceholder.text(
                        for: runtime.language
                    ),
                    onMoveSelection: { offset in
                        chrome.moveSearchSelection(
                            by: offset,
                            language: runtime.language,
                            scope: .settings
                        )
                    },
                    onSubmit: {
                        guard let hit = chrome.selectedSearchHit(
                            language: runtime.language,
                            scope: .settings
                        ) else { return }
                        chrome.reveal(hit)
                    }
                )
                .frame(width: 220, height: 24)
            }
        }
        .onExitCommand { chrome.clearSearch() }
        .environment(\.settingsContentSurface, true)
        .onAppear(perform: onSettingsAppear)
        .background(
            SettingsWindowConfigurator(title: windowTitle)
                .frame(width: 0, height: 0)
        )
    }

    private var windowTitle: String {
        chrome.settingsSection.pageTitle.text(for: runtime.language)
    }
}

/// 五个长期分类的左侧导航。
///
/// 使用原生 `List` 的 sidebar 样式，因此方向键、选中态和 VoiceOver 都由系统处理。
struct SettingsSidebar: View {
    let language: AppLanguage
    @Binding var selection: SettingsSection

    private var listSelection: Binding<SettingsSection?> {
        Binding(
            get: { selection },
            set: { newValue in
                guard let newValue else { return }
                selection = newValue
            }
        )
    }

    var body: some View {
        List(selection: listSelection) {
            ForEach(SettingsSection.allCases) { section in
                Label(
                    section.navTitle.text(for: language),
                    systemImage: section.symbolName
                )
                .font(.body)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
                .tag(section)
                .accessibilityLabel(section.navTitle.text(for: language))
            }
        }
        .listStyle(.sidebar)
        .accessibilityIdentifier("settings.sidebar")
    }
}

/// 右侧页头和当前分类内容。搜索覆盖在内容上，不影响左侧导航。
private struct SettingsDetailPane: View {
    let runtime: AppRuntime
    let chrome: HubChromeModel

    private var isSearching: Bool {
        !chrome.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollViewReader { proxy in
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 0) {
                    SettingsPageHeader(
                        section: chrome.settingsSection,
                        language: runtime.language
                    )

                    page
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if isSearching {
                    SettingsSearchResults(
                        chrome: chrome,
                        language: runtime.language,
                        scope: .settings
                    ) { hit in
                        chrome.reveal(hit)
                    }
                    .frame(maxWidth: 620, alignment: .leading)
                    .padding(SettingsWindowMetrics.overlayPadding)
                    .zIndex(1)
                }
            }
            .environment(\.highlightedSettingsRow, chrome.highlightedRowID)
            .onChange(of: chrome.revealCount) { _, _ in
                guard let target = chrome.scrollTarget else { return }
                DispatchQueue.main.async {
                    proxy.scrollTo(target, anchor: .center)
                }
            }
            .onAppear {
                guard chrome.highlightedRowID != nil, let target = chrome.scrollTarget else { return }
                DispatchQueue.main.async {
                    proxy.scrollTo(target, anchor: .center)
                }
            }
            .accessibilityIdentifier("settings.page.\(chrome.settingsSection.rawValue)")
        }
    }

    @ViewBuilder
    private var page: some View {
        switch chrome.settingsSection {
        case .general:
            GeneralPage(runtime: runtime)
        case .workbench:
            WorkbenchPage(runtime: runtime)
        case .clipboard:
            ClipboardPage(runtime: runtime)
        case .assistant:
            AssistantPage(runtime: runtime)
        case .updatesAbout:
            UpdatesAboutPage(runtime: runtime)
        }
    }
}

struct SettingsPageHeader: View {
    let section: SettingsSection
    let language: AppLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: MacTheme.space2) {
            Text(section.pageTitle.text(for: language))
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(MacTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text(section.pageSummary.text(for: language))
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, MacTheme.space6)
        .padding(.top, MacTheme.space5)
        .padding(.bottom, MacTheme.space2)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// AppKit 搜索框避免 macOS 工具栏同时显示系统搜索标签。
struct SettingsSearchField: NSViewRepresentable {
    @Binding var text: String
    let placeholder: String
    var onMoveSelection: (Int) -> Void = { _ in }
    var onSubmit: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSView(context: Context) -> NSSearchField {
        let field = NSSearchField()
        field.delegate = context.coordinator
        field.sendsSearchStringImmediately = true
        field.maximumRecents = 0
        field.placeholderString = placeholder
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ field: NSSearchField, context: Context) {
        context.coordinator.parent = self
        field.placeholderString = placeholder
        if field.stringValue != text {
            field.stringValue = text
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSSearchFieldDelegate {
        var parent: SettingsSearchField

        init(parent: SettingsSearchField) {
            self.parent = parent
        }

        func controlTextDidChange(_ notification: Notification) {
            guard let field = notification.object as? NSSearchField else { return }
            parent.text = field.stringValue
        }

        func control(
            _ control: NSControl,
            textView: NSTextView,
            doCommandBy commandSelector: Selector
        ) -> Bool {
            switch commandSelector {
            case #selector(NSResponder.moveDown(_:)):
                parent.onMoveSelection(1)
                return true
            case #selector(NSResponder.moveUp(_:)):
                parent.onMoveSelection(-1)
                return true
            case #selector(NSResponder.insertNewline(_:)),
                 #selector(NSResponder.insertLineBreak(_:)):
                parent.onSubmit()
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                parent.text = ""
                control.stringValue = ""
                control.window?.makeFirstResponder(nil)
                return true
            default:
                return false
            }
        }
    }
}

enum SettingsWindowMetrics {
    static let contentSize = NSSize(width: 900, height: 640)
    static let sidebarWidth: CGFloat = 196
    static let overlayPadding: CGFloat = MacTheme.space6
    static let identifier = NSUserInterfaceItemIdentifier("CovioSettingsWindow")
}

private struct SettingsContentSurfaceKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// 设置窗口把内容层切换成系统表单材质，避免在内容层叠加 Liquid Glass。
    var settingsContentSurface: Bool {
        get { self[SettingsContentSurfaceKey.self] }
        set { self[SettingsContentSurfaceKey.self] = newValue }
    }
}

/// 把 SwiftUI Settings 场景的窗口配置成固定设置窗口。
private struct SettingsWindowConfigurator: NSViewRepresentable {
    let title: String

    func makeNSView(context: Context) -> SettingsWindowProbeView {
        let view = SettingsWindowProbeView()
        view.title = title
        return view
    }

    func updateNSView(_ nsView: SettingsWindowProbeView, context: Context) {
        nsView.title = title
        nsView.configureWindow()
    }
}

@MainActor
private final class SettingsWindowProbeView: NSView {
    var title = "" {
        didSet { configureWindow() }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureWindow()
    }

    func configureWindow() {
        guard let window else { return }
        window.identifier = SettingsWindowMetrics.identifier
        window.title = title
        window.tabbingMode = .disallowed
        window.contentMinSize = SettingsWindowMetrics.contentSize
        window.contentMaxSize = SettingsWindowMetrics.contentSize
        window.standardWindowButton(.miniaturizeButton)?.isEnabled = false
        window.standardWindowButton(.zoomButton)?.isEnabled = false
        window.toolbar?.allowsUserCustomization = false
        window.toolbar?.isVisible = true
    }
}
