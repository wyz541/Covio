import SwiftUI

/// General 只保留长期、应用级偏好。
///
/// 屏幕与电源的运行控制归 Monitor；Workbench 总开关与触发入口归 Workbench；
/// 更新、版本、日志和重置归 Updates & About。
struct GeneralPage: View {
    let runtime: AppRuntime

    var body: some View {
        Form {
            Section {
                Picker(
                    ContractCopy.copyGeneralLanguage.text(for: runtime.language),
                    selection: Binding(
                        get: { runtime.languagePreference },
                        set: { runtime.setLanguagePreference($0) }
                    )
                ) {
                    ForEach(LanguageOptions.preferences, id: \.self) { preference in
                        Text(LanguageOptions.title(preference, language: runtime.language))
                            .tag(preference)
                    }
                }
                .pickerStyle(.menu)
                .settingsRowAnchor(SettingsRowID.generalLanguage)
            }

            Section {
                Toggle(
                    isOn: Binding(
                        get: { runtime.config.launchAtLogin },
                        set: { runtime.setLaunchAtLogin($0) }
                    )
                ) {
                    Text(ContractCopy.copyGeneralLaunchAtLogin.text(for: runtime.language))
                }
                .toggleStyle(.switch)
                .settingsRowAnchor(SettingsRowID.generalLogin)

                Toggle(
                    isOn: Binding(
                        get: { runtime.config.notificationsEnabled },
                        set: { runtime.setNotifications($0) }
                    )
                ) {
                    Text(ContractCopy.copyGeneralNotifications.text(for: runtime.language))
                }
                .toggleStyle(.switch)
                .settingsRowAnchor(SettingsRowID.generalNotifications)
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// 界面语言。第一项重新跟随系统。
enum LanguageOptions {
    static let preferences: [AppLanguagePreference] = [
        .system,
        .english,
        .simplifiedChinese,
    ]

    static func title(_ preference: AppLanguagePreference, language: AppLanguage) -> String {
        switch preference {
        case .system: ContractCopy.copyGeneralLanguageSystem.text(for: language)
        case .english: ContractCopy.copyGeneralLanguageEnglish.text(for: language)
        case .simplifiedChinese: ContractCopy.copyGeneralLanguageChinese.text(for: language)
        }
    }
}
