# 架构说明

## 目标

用一份 Flutter 代码实现「模板选择 → 模块编辑 → 主题定制 → A4 预览 → 多格式导出」的完整闭环，离线可用、数据本地化。

## 分层

```
UI (screens / widgets)
   │ 读取 doc / 调用回调
状态 AppState (ChangeNotifier)
   │ 简历列表 + 设置 + 防抖持久化
模型 (ResumeDoc / ResumeSection / ResumeTheme)
   │ 纯数据、可 JSON 序列化
服务 (Storage / Export / Markdown)
   │ 文件读写、截图渲染、PDF、分享
```

- 不使用第三方状态管理库：`AppState` 通过 `AppScope`（`InheritedNotifier`）注入，页面按需订阅。
- 主题颜色变化通过 `AppState.settingsTick`（`ValueNotifier`）通知 `MaterialApp`，避免编辑时重建整棵树。
- 编辑器持有 `ResumeDoc` 引用，修改后调用 `AppState.touch(doc)`：更新 `updatedAt`、通知 UI、400ms 防抖写盘。

## 数据模型

### ResumeDoc

| 字段 | 说明 |
| --- | --- |
| `id` | 简历唯一 id |
| `title` | 简历名称 |
| `templateId` | 创建时使用的模板 id |
| `updatedAt` | 最后编辑时间 |
| `theme` | `ResumeTheme` |
| `sections` | `ResumeSection` 列表，顺序即渲染顺序 |

### ResumeSection

| 字段 | 说明 |
| --- | --- |
| `id` | 模块 id（也作为列表项 key） |
| `kind` | `SectionKind` 枚举 |
| `title` | 模块标题，可自定义 |
| `visible` | 是否渲染 |
| `side` | 侧栏布局时是否显示在侧栏 |
| `data` | 模块数据 Map |

`data` 的形态由 `kind` 决定：

- 单对象模块（`baseInfo` / `jobIntention`）：直接存字段，如 `data['name']`。
- 文本模块（`hobbies` / `selfEvaluation` / `custom`）：`data['content']`。
- 列表模块：`data['items']` 为 `List<Map<String, dynamic>>`。

字段定义集中在 `lib/models/section_schema.dart`，表单与渲染共享同一份 schema，新增字段只需改一处。

### ResumeTheme

`layout`（classic / sidebarLeft / sidebarRight）、`accent`、`sidebarBg`、`textColor`、`mutedColor`、`nameSize`、`titleSize`、`bodySize`、`lineHeight`、`sectionGap`、`pagePadding`、`sidebarWidth`、`fontFamily`。

颜色以 ARGB int 存入 JSON（`Color.toARGB32()`），避免十六进制字符串解析问题。

## A4 渲染

`ResumeSheet` 以固定宽度 794（96 DPI 下的 A4 宽）绘制，最小高度 1123，高度随内容增长。

- 单栏：页边距内纵向排列模块。
- 侧栏：`IntrinsicHeight + Row`，侧栏 `ColoredBox` 拉伸到整页高度；基础信息强制在侧栏。
- 预览：`FittedBox(fit: fitWidth)` 等比缩小到屏幕宽度；使用 `MediaQuery.withNoTextScaling` 避免系统字体缩放破坏排版。

## 导出

### 高清截图

`RepaintBoundary` 包住 A4 画布，`toImage(pixelRatio)` 得到位图。像素比例动态计算：

- 默认 2.5x；
- 总像素超过 30MP 时按面积开方降采样；
- 最终限制在 1.1x–3.0x。

### PNG

位图直接 `toByteData(format: png)`，写入缓存目录后通过系统分享面板交给用户。

### PDF

分页点由 `services/pagination.dart` 依据预览中每个模块的实际高度计算（优先在模块边界断开）。导出时把长图按这些分页点切分，每页底部预留 44 逻辑像素白边，源切片按宽度等比缩放到白底 A4 页面中，再以 `pw.Image` 铺满写入 `pdf`。预览分页卡片、PDF 与 Word 导出共用同一分页方案。

### JSON / Markdown

- JSON：`ResumeDoc.toPrettyJson()`，包含 `format/version` 便于以后迁移。
- Markdown：`buildMarkdown` 按模块类型输出标题、时间、要点列表。

## 存储

- `getApplicationDocumentsDirectory()/library.json`：简历库 + 外观设置。
- `getApplicationDocumentsDirectory()/avatars/`：头像副本（避免依赖相册临时路径）。
- 写入采用 `write tmp → rename`，失败时退化为直接写入。

## 模块职责

| 文件 | 职责 |
| --- | --- |
| `app.dart` | MaterialApp、ColorScheme.fromSeed、中文本地化 |
| `app_scope.dart` | 状态注入与只读访问 |
| `models/*` | 纯数据与 schema |
| `state/app_state.dart` | 简历库 CRUD、设置、防抖保存 |
| `screens/home_screen.dart` | 模板库、简历库、设置、剪贴板导入 |
| `screens/editor_screen.dart` | 编辑器外壳、Tab、导出协调 |
| `screens/content_panel.dart` | 模块排序 / 显隐 / 添加 |
| `screens/design_panel.dart` | 布局、配色、字体、字号、间距 |
| `screens/preview_panel.dart` | 预览与导出按钮 |
| `screens/section_editor_screen.dart` | 模块详情与条目管理 |
| `screens/item_editor_screen.dart` | 单条经历编辑 |
| `services/export_service.dart` | 截图、PNG、PDF、临时文件与分享 |
| `services/docx_service.dart` | 生成 Word (.docx) ZIP/XML（照片/分页符） |
| `services/pagination.dart` | 模块边界分页计算与高度测量 |
| `screens/avatar_crop_screen.dart` | 证件照 3:4 裁剪（拖动/缩放/位置） |
| `widgets/avatar_photo.dart` | 按裁剪参数渲染证件照 |
| `widgets/resume_sheet.dart` | A4 简历视觉渲染 |
| `widgets/resume_thumbnail.dart` | 模板缩略图 |

## 扩展指引

### 新增模块类型

1. 在 `SectionKind` 中加枚举值与 `label` / `icon` / `isList`。
2. 在 `section_schemas` 注册字段。
3. 在 `emptySectionData` 处理空白数据。
4. 在 `resume_sheet.dart` 的 `_SectionBody` 与 `content_panel.dart` 的摘要、`markdown_service.dart` 中补充分支。
5. 在模板示例内容中可选添加数据。

### 新增导出格式

实现 `ExportKind` 分支与对应的序列化函数，并在 `EditorScreen._export` 中接线。图片类导出复用 `ExportService.capture`。
