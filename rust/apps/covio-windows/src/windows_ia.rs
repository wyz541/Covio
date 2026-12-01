//! Shared Windows information architecture and search semantics.

use covio_core::contract_design;

/// Durable Settings categories shared with macOS.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SettingsSection {
    General,
    Workbench,
    Clipboard,
    Assistant,
    UpdatesAbout,
}

impl SettingsSection {
    pub fn nav_title(self) -> &'static str {
        contract_copy(match self {
            Self::General => "copy/settings/nav/general",
            Self::Workbench => "copy/settings/nav/workbench",
            Self::Clipboard => "copy/settings/nav/clipboard",
            Self::Assistant => "copy/settings/nav/assistant",
            Self::UpdatesAbout => "copy/settings/nav/updates-about",
        })
    }

    pub fn page_title(self) -> &'static str {
        contract_copy(match self {
            Self::General => "copy/settings/page/general/title",
            Self::Workbench => "copy/settings/page/workbench/title",
            Self::Clipboard => "copy/settings/page/clipboard/title",
            Self::Assistant => "copy/settings/page/assistant/title",
            Self::UpdatesAbout => "copy/settings/page/updates-about/title",
        })
    }

    pub fn page_summary(self) -> &'static str {
        contract_copy(match self {
            Self::General => "copy/settings/page/general/summary",
            Self::Workbench => "copy/settings/page/workbench/summary",
            Self::Clipboard => "copy/settings/page/clipboard/summary",
            Self::Assistant => "copy/settings/page/assistant/summary",
            Self::UpdatesAbout => "copy/settings/page/updates-about/summary",
        })
    }

    pub const fn search_terms(self) -> &'static str {
        match self {
            Self::General => {
                "startup launch login notification alert theme light dark system motion reduce appearance 启动 登录 通知 主题 外观 动效"
            }
            Self::Workbench => {
                "covio enable master workbench trigger top edge hover pointer global shortcut hotkey tray gesture 180 工作台 总开关 触发 顶边 快捷键"
            }
            Self::Clipboard => {
                "clipboard history paste shortcut adapter copy 剪贴板 剪切板 历史 粘贴 快捷键"
            }
            Self::Assistant => {
                "assistant agent chat local model external mcp offline 助手 对话 模型 外部服务"
            }
            Self::UpdatesAbout => {
                "update release version check build about logs reset 更新 升级 版本 关于 日志 重置"
            }
        }
    }
}

/// Settings categories in the exact display and search order.
pub const SETTINGS_SECTIONS: [SettingsSection; 5] = [
    SettingsSection::General,
    SettingsSection::Workbench,
    SettingsSection::Clipboard,
    SettingsSection::Assistant,
    SettingsSection::UpdatesAbout,
];

/// Settings search keywords that must stay owned by Monitor rather than Settings.
pub const SCREEN_POWER_SEARCH_TERMS: &str =
    "monitor screen power display lid sleep 屏幕 电源 显示器 合盖 开盖 睡眠";

/// Resolves a Windows screenshot/deep-link argument to a durable Settings category.
pub fn settings_section_from_value(value: &str) -> Option<SettingsSection> {
    match value {
        "general" | "overview" | "appearance" => Some(SettingsSection::General),
        "workbench" | "triggers" => Some(SettingsSection::Workbench),
        "clipboard" => Some(SettingsSection::Clipboard),
        "assistant" => Some(SettingsSection::Assistant),
        "updates-about" | "updates" | "capabilities" => Some(SettingsSection::UpdatesAbout),
        _ => None,
    }
}

/// Whether one Settings category is returned by a query.
pub fn settings_section_matches(section: SettingsSection, query: &str) -> bool {
    search_text_matches(section.nav_title(), query)
        || search_text_matches(section.page_summary(), query)
        || search_text_matches(section.search_terms(), query)
}

/// Whether a Workbench card or route is returned by a query.
pub fn workbench_item_matches(query: &str, title: &str, detail: &str, terms: &str) -> bool {
    search_text_matches(title, query)
        || search_text_matches(detail, query)
        || search_text_matches(terms, query)
}

/// Screen & Power groups in the required reading order.
pub fn screen_power_section_titles() -> [&'static str; 3] {
    [
        contract_copy("copy/screen-power/current-state-title"),
        contract_copy("copy/screen-power/lid-open-title"),
        contract_copy("copy/screen-power/lid-closed-title"),
    ]
}

/// Resolves generated copy; a missing key is a contract integration failure.
pub fn contract_copy(key: &str) -> &'static str {
    contract_design::copy_entry(key)
        .unwrap_or_else(|| panic!("generated design contract is missing {key}"))
        .en
}

/// Matches complete words or phrases so `screen` does not also match `screenshots`.
fn search_text_matches(text: &str, query: &str) -> bool {
    let query = normalized_search_text(query);
    if query.is_empty() {
        return false;
    }
    format!(" {} ", normalized_search_text(text)).contains(&format!(" {query} "))
}

fn normalized_search_text(value: &str) -> String {
    value
        .to_lowercase()
        .chars()
        .map(|character| {
            if character.is_alphanumeric() {
                character
            } else {
                ' '
            }
        })
        .collect::<String>()
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn settings_categories_follow_the_shared_contract() {
        let titles: Vec<&str> = SETTINGS_SECTIONS
            .iter()
            .map(|section| section.nav_title())
            .collect();
        assert_eq!(
            titles,
            [
                "General",
                "Workbench",
                "Clipboard",
                "Assistant",
                "Updates & About"
            ]
        );

        for section in SETTINGS_SECTIONS {
            assert!(!section.page_title().is_empty());
            assert!(!section.page_summary().is_empty());
            assert!(!section.search_terms().is_empty());
        }
    }

    #[test]
    fn settings_search_never_owns_screen_or_power_rows() {
        for query in [
            "screen", "power", "lid", "sleep", "屏幕", "电源", "合盖", "睡眠",
        ] {
            assert!(
                SETTINGS_SECTIONS
                    .iter()
                    .all(|section| !settings_section_matches(*section, query)),
                "{query} must route to Monitor, not Settings"
            );
        }
    }

    #[test]
    fn settings_search_returns_the_matching_durable_category() {
        assert!(settings_section_matches(
            SettingsSection::General,
            "notifications"
        ));
        assert!(settings_section_matches(
            SettingsSection::Workbench,
            "top edge"
        ));
        assert!(settings_section_matches(
            SettingsSection::Clipboard,
            "history"
        ));
        assert!(settings_section_matches(
            SettingsSection::Assistant,
            "assistant"
        ));
        assert!(settings_section_matches(
            SettingsSection::UpdatesAbout,
            "version"
        ));
    }

    #[test]
    fn screen_power_is_the_only_workbench_route_for_power_queries() {
        for query in [
            "screen", "power", "lid", "sleep", "屏幕", "电源", "合盖", "睡眠",
        ] {
            assert!(workbench_item_matches(
                query,
                "Screen & Power",
                "Monitor · unavailable on Windows",
                SCREEN_POWER_SEARCH_TERMS,
            ));
            assert!(!workbench_item_matches(
                query,
                "Recent screenshots",
                "3",
                "screenshot capture",
            ));
        }

        assert!(workbench_item_matches(
            "screenshot",
            "Recent screenshots",
            "3",
            "screenshot capture",
        ));
        assert!(!workbench_item_matches(
            "screen",
            "Recent screenshots",
            "3",
            "screenshot capture",
        ));
    }

    #[test]
    fn screen_power_groups_use_shared_copy_in_order() {
        assert_eq!(
            screen_power_section_titles(),
            ["Current state", "Lid open", "Lid closed"]
        );
    }

    #[test]
    fn legacy_settings_arguments_map_to_durable_categories() {
        assert_eq!(
            settings_section_from_value("overview"),
            Some(SettingsSection::General)
        );
        assert_eq!(
            settings_section_from_value("triggers"),
            Some(SettingsSection::Workbench)
        );
        assert_eq!(
            settings_section_from_value("updates"),
            Some(SettingsSection::UpdatesAbout)
        );
        assert_eq!(
            settings_section_from_value("assistant"),
            Some(SettingsSection::Assistant)
        );
        assert_eq!(settings_section_from_value("screen-power"), None);
    }
}
