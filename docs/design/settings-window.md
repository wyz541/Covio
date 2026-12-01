# 设置窗口

## 目标

Covio 的设置窗口只管理长期、应用级偏好。
实时状态和运行控制留在 Workbench 与 Monitor，不在这里重复出现。

窗口由系统管理，使用固定的左侧分类导航和右侧分组表单。
窗口尺寸固定，用户可以关闭和移动窗口；最小化按钮和缩放按钮禁用。

## 结构

```text
Settings 场景
└── 左分类导航
    ├── General
    ├── Workbench
    ├── Clipboard
    ├── Assistant
    └── Updates & About
        └── 右侧页头 + grouped Form/ScrollView
```

分类名称、页标题和页说明来自设计合同 `copy/settings/*`。
设置搜索只索引当前仍然存在的行。

窗口标题显示当前分类名称。
重新打开窗口时恢复上次选择；应用重启后从用户偏好恢复。
无法识别旧值时回到 General。

## 内容所有权

| 分类 | 内容 |
| --- | --- |
| General | 语言、登录时启动、通知 |
| Workbench | Covio 总开关、全局快捷键、触控板手势、顶部边缘入口 |
| Clipboard | 剪贴板历史开关、快捷键、辅助功能授权 |
| Assistant | 对话、本地模型、外部 Agent 服务 |
| Updates & About | 更新、版本、日志、重置 |

屏幕、电源、合盖和睡眠的运行控制不在 Settings 中出现。
这些控制由 Monitor 的「屏幕与电源」入口统一管理。

## 搜索与导航

搜索框放在系统工具栏。
搜索只返回仍然存在的 Settings 行，并按分类顺序排列。
选择结果后，窗口切到目标分类、滚动到目标行并短暂高亮。

左侧使用原生 `List` 的 sidebar 样式。
方向键、选中态与 VoiceOver 语义由系统提供。
分类行使用系统图标和合同导航文案。
减少动态效果时，高亮只显示描边，不播放闪烁或位移动画。

## Liquid Glass 边界

Liquid Glass 只用于系统工具栏、搜索框和标准交互控件。
设置内容层使用标准材质。
不在表单、卡片和列表上重复叠加 Liquid Glass。

## 依据

- [ADR-0036](../adr/adr-0036-settings-screen-power-information-architecture.md)
- [跨平台产品规格](cross-platform-product.md)
- [Apple HIG: Settings](https://developer.apple.com/design/human-interface-guidelines/settings)
- [Apple HIG: Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- [Apple HIG: Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)
- [Apple HIG: Designing for macOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos)
- [SwiftUI Settings](https://developer.apple.com/documentation/swiftui/settings)
