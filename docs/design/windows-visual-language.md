# Windows egui visual language

> 2026-11-10：本文件描述当前 Windows egui 视觉基线。ADR-0035 将 Compose Multiplatform 设为目标 UI。迁移完成前，本文件继续作为当前实现参考。

Windows 以当前 macOS SwiftUI 实现作为唯一视觉基准。

取值来源是 `docs/covio-design-contract.json` 及其 Swift、Rust 和 Compose 生成物。
Windows 不使用第二份设计合同。

egui 不复制 Liquid Glass 的底层模糊。Windows 使用语义色、圆角、间距、描边和阴影表达相同层级。

## 颜色

| 概念 | Light | Dark |
| --- | --- | --- |
| Canvas | `#F2F2F7` | `#1C1C1E` |
| Surface | `#FFFFFF` | `#2C2C2E` |
| Material thin | `#FFFFFFB2` | `#1C1C1E7A` |
| Elevated | `#F7F7F9` | `#3A3A3C` |
| Primary text | `#1D1D1F` | `#F5F5F7` |
| Secondary text | `#6E6E73` | `#AEAEB2` |
| Accent | `#007AFF` | `#0A84FF` |
| Divider | `#D1D1D6` | `#3A3A3C` |

这些值与 `macosApp/src/Design/ContractTokens.swift` 相同。

## 字体和控件

- Windows 首选 `Segoe UI Variable`。
- Windows 在变量字体不可用时回退到 `Segoe UI`。
- Windows 不加载 `SF Pro`。
- 正文字号为 13。
- 按钮和页签字号为 12。
- 辅助文字字号为 11。
- 控件圆角为 8。
- 卡片圆角为 16。
- 面板圆角为 22。

## Workbench 几何

- 窗口内容基准尺寸为 `960 × 880`。
- 面板内边距为 24。
- 内容列宽度为 912。
- 顶部栏高度为 46。
- 搜索框为 `190 × 30`。
- Home 按钮为 `52 × 30`。
- 每个工作区页签为 `72 × 30`。
- 页签间距为 4。
- 右侧动作宽度为 52。
- Bento 网格使用 4 列。
- 每行高度为 96。
- 网格间距为 12。
- 卡片内边距为 14。

默认 Bento 布局与 macOS 默认组件一致：

| 卡片 | 列跨度 | 行跨度 |
| --- | --- | --- |
| Now | 2 | 1 |
| Battery | 1 | 1 |
| Transfer | 2 | 1 |
| Quick actions | 1 | 2 |
| Recent screenshots | 2 | 2 |
| Monitor | 1 | 1 |

## Workbench 顶部栏

- 搜索框位于左端。
- Home 入口紧随搜索框。
- Shelf、Clipboard 和 Workspace 使用固定宽度页签。
- Settings 是对齐右侧的页面动作。
- Windows 不显示 `Covio` 品牌文字。
- Windows 不使用 `Hide` 文字按钮。原生窗口关闭按钮和 `Escape` 保持隐藏行为。
- 选中页签使用 Accent 胶囊。
- 未选中页签使用透明背景和次要文字色。

## Settings 几何

- 窗口内容基准尺寸为 `900 × 640`。
- 左侧分类导航宽 190，复用 Workbench 搜索框宽度。
- 顶部工具栏高度为 54。
- 内容列最大宽度为 620。
- 分组圆角为 16。
- 设置行高度为 44。
- 开关大小为 `38 × 22`。
- 内容使用 macOS grouped form 结构。
- 分类导航使用图标和合同文案，顺序固定为 General、Workbench、Clipboard、Assistant、Updates & About。
- 右侧先显示合同页标题和摘要，再显示分组表单。
- 搜索框位于右侧工具栏右端，只索引 Settings 中仍然存在的行。
- Windows 保留一个返回箭头。原因是 Windows 用同一窗口显示 Workbench 和 Settings。
- 设置项修改后自动保存。Windows 不显示 macOS 样式中不存在的 `Save changes` 按钮。

## Settings 分类内容

- General 管理外观、登录时启动和通知。
- Workbench 管理 Covio 总开关、顶部边缘、全局快捷键和托盘行为。
- Clipboard 管理剪贴板历史，并说明快捷键在 egui host 不可用。
- Assistant 保留分类入口，但本地 Agent、本地模型和外部 Agent 显示禁用态和原因。
- Updates & About 管理更新检查、版本、发布入口，并说明日志与重置在 egui host 不可用。
- 屏幕、电源、合盖和睡眠控制不进入 Settings。

## Workbench 屏幕与电源

- Home 的 Monitor 卡片使用合同名称 Screen & Power。
- 卡片是唯一入口，打开同一个 Screen & Power 子页面。
- 子页面顺序固定为 Current state、Lid open、Lid closed。
- Windows egui host 尚无实时电源或显示控制能力，因此三组内容显示禁用态和具体原因。
- Workbench 搜索将 `screen`、`power`、`lid`、`sleep` 及对应中文词只路由到这一入口；`screen` 不匹配 `screenshots`。

## 平台边界

- Windows 保留原生标题栏和窗口行为。
- Windows 不绘制 macOS traffic-light controls。
- Windows 不复制 Liquid Glass blur。
- Windows 不支持的能力显示禁用态和具体原因。
- 硬件不存在的能力不显示。
- Windows 不伪造 Battery、Transfer 或 Monitor 数据。

## 证据

- 视觉预览位于 `docs/design/previews/700-windows-macos-parity/`。
- UI 测试覆盖 Bento 尺寸、卡片跨度和 Settings 搜索。
