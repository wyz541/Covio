# ADR-0036：Settings 与「屏幕与电源」的信息架构

- Status：accepted
- Kind：architecture
- Date：2026-12-01
- Supersedes：none
- Implements：#783
- 相关：[Discussion #782](https://github.com/wyz541/Covio/discussions/782)、ADR-0024、ADR-0025

## 背景

Covio 的睡眠、屏幕和电源能力分散在 Settings 与 Monitor：

- Settings 保留 Overview、Battery、Idle 等页面。
- Monitor 同时有 Power 和 Screen 两张卡，各自打开详情与设置浮层。
- 用户无法从入口名称判断“当前会话”“全局默认值”和“最终生效策略”的区别。
- 设置搜索与工作台搜索存在相关但重复的结果。

ADR-0025 已决定：开盖状态由 Power 管理，合盖状态由 Screen 管理。
该运行时职责边界仍然成立，但用户入口仍需要统一。

## 决策

1. Settings 只管理长期、应用级偏好。
2. Settings 的一级分类固定为 General、Workbench、Clipboard、Assistant、Updates & About。
3. Settings 使用左侧分类导航、右侧分组表单和统一搜索框。
4. Settings 不再提供 Battery、Idle、合盖或屏幕/电源运行控制。
5. Monitor 保留 Power 和 Screen 两张实时概览卡。
6. Power 与 Screen 的详情与设置合并为一个「屏幕与电源」控制面。
7. 「屏幕与电源」顶部先显示当前生效结果、原因和平台能力状态。
8. 「屏幕与电源」按“开盖时”和“合盖时”组织规则。
9. 开盖时继续由 Power 管理空闲睡眠、供电条件、定时取消和安全护栏。
10. 合盖时继续由 Screen 管理合盖策略、时长上限、屏幕模式和外接屏规则。
11. Settings 与 Monitor 不得同时暴露同一个可修改控制项。
12. 搜索对同一个控制项只返回一个目标；Workbench 结果必须标明目标位于 Monitor。
13. macOS 与 Windows 使用同一套分类、入口名称和搜索语义。
14. 硬件不存在的能力隐藏；平台或 Covio 暂不支持的能力用禁用态和原因解释；缺少 Helper 或权限时显示对应安装或授权动作。
15. 本决策不改变 Rust、Helper、安全护栏或持久化字段的权威边界。

## 后果

### 正面

- 用户通过一个入口回答“合盖后会不会睡眠、屏幕是否关闭”。
- Settings 只保留真正的长期偏好，分类更稳定。
- Power 与 Screen 仍能各自显示实时指标，不牺牲 Monitor 的概览能力。
- 搜索和跨平台命名只有一套语义。
- 后续新增电源或显示能力时有明确归属。

### 负面

- Settings 的分类和搜索索引需要迁移。
- Monitor 的两张卡需要共享一个控制面状态。
- macOS 与 Windows 需要同步新的导航和文案合同。
- 删除旧页面会影响已有深链接和测试。

### 风险

- 中间 PR 可能短暂出现搜索入口缺失。缓解：先交付统一控制面，再删除 Settings 重复入口。
- 两张概览卡与控制面状态可能不同步。缓解：控制面读取同一份运行时状态，并在关闭后重新读取生效结果。
- Windows 能力差异可能导致文案或控件分叉。缓解：平台差异只通过覆盖记录和能力状态表达，不复制共享值。
- 旧的 Battery/Idle 书签可能失效。缓解：搜索和深链接映射到新的「屏幕与电源」目标。

## 备选方案

### 备选 1：所有设备控制继续放在 Settings

未采纳。用户看实时状态时需要跨窗口操作，而且无法在一个地方回答当前生效结果。

### 备选 2：把 Settings 的所有内容并入 Monitor

未采纳。更新、语言、登录项和助手配置不是当前设备状态，放进 Monitor 会破坏实时监控页的语义。

### 备选 3：把 Power 与 Screen 合并成一张概览卡

未采纳。电量、功耗、亮度和显示状态是不同指标，合并后概览密度过高；需要合并的是控制入口，不是所有遥测。

### 备选 4：保留两个详情浮层，只统一搜索

未采纳。搜索可以找到两个入口，但用户仍要推导开盖、合盖和最终生效结果之间的关系。

## 未决事项

| 项目 | 状态 | 确认方法 |
| --- | --- | --- |
| 「屏幕与电源」内部采用分段导航还是单页分组 | 单页分组 | #785 以“当前状态、开盖时、合盖时”纵向分组交付。 |
| Windows 能力覆盖的最终白名单 | 已记录 | #788：General、Workbench、Clipboard、Updates & About 使用现有 egui 能力；Assistant 与 Screen & Power 显示禁用态和原因；硬件专属能力隐藏。 |

## 参考

- [Discussion #782](https://github.com/wyz541/Covio/discussions/782)
- [跨平台产品规格](../design/cross-platform-product.md)
- [ADR-0024：把显示行为从电源策略中拆开](adr-0024-split-display-behavior-from-power-policy.md)
- [ADR-0025：由 Screen card 统一管理合盖策略](adr-0025-screen-card-owns-closed-lid-policy.md)
