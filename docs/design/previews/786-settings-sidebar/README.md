# #786 Settings 左侧分类导航

## 验证信息

- 日期：2026-12-01。
- 设备：MacBook Pro（MacBookPro18,2）。
- 系统：macOS 27.0.1。
- 页面：Settings > Workbench。
- 主题：Light、Dark。
- 状态：Workbench 选中；Covio 总开关开启；触控板手势关闭。
- Before 来源：#703 的当前 Settings 视觉证据。
- After 来源：Debug 构建的真实 Settings 窗口，通过 `COVIO_HUB_PREVIEW=1` 和隔离的 `COVIO_SUPPORT_DIR` 打开。

## Before

| Light | Dark |
| --- | --- |
| ![Before light](786-settings-before-light.png) | ![Before dark](786-settings-before-dark.png) |

## After

| Light | Dark |
| --- | --- |
| ![After light](786-settings-after-light.png) | ![After dark](786-settings-after-dark.png) |

## 检查结果

- 左侧固定为 General、Workbench、Clipboard、Assistant、Updates & About。
- 右侧使用页头和 grouped Form。
- 工具栏搜索框仍可用。
- 屏幕、电源、合盖和睡眠运行控制不再出现在 Settings。
- 键盘和 VoiceOver 导航复用原生 `List` 的 sidebar 语义。
