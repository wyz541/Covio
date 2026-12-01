import SwiftUI

/// 一个动作的快捷键。失败时在下面挂一条警告。
struct HotKeyRow: View {
    let action: ClipboardHotKeyAction
    let runtime: AppRuntime

    var body: some View {
        // 配置里手写的组合可能不在备选里，这时把它排在最前面，
        // 否则分段控件会显示成第一项，与实际情况不符。
        let current = runtime.clipboard.hotKeySpec(for: action).binding
        let options = action.candidates.contains(current)
            ? action.candidates
            : [current] + action.candidates

        VStack(alignment: .leading, spacing: MacTheme.space1) {
            LabeledContent(title) {
                Picker(title, selection: Binding(
                    get: { current },
                    set: { runtime.setClipboardHotKey(action, to: $0) }
                )) {
                    ForEach(options, id: \.self) { option in
                        Text(displayName(of: option)).tag(option)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(minWidth: 160)
            }
            if runtime.clipboard.hasHotKeyConflict(action) {
                Label(
                    ContractCopy.copyClipboardSettingsHotKeyConflict.text(for: runtime.language),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.callout)
                .foregroundStyle(.orange)
            }
        }
    }

    private var title: String {
        switch action {
        case .pasteStack: ContractCopy.copyClipboardSettingsPasteStackHotKey.text(for: runtime.language)
        case .captureSelection: ContractCopy.copyClipboardSettingsCaptureHotKey.text(for: runtime.language)
        }
    }

    /// 界面上的写法。认不出的组合原样显示，用户还能看出自己写错了。
    private func displayName(of binding: String) -> String {
        GlobalHotKey.Spec(binding: binding, id: action.hotKeyID)?.displayName ?? binding
    }
}
