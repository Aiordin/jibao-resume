<p align="center">
  <img src="docs/icon.png" width="104" alt="鸡煲简历 Flutter 图标" />
</p>

<h1 align="center">鸡煲简历</h1>

<p align="center">
  <b>Material Design 3 的开源简历制作应用</b><br />
  用 Flutter 重制 <a href="https://github.com/Hacker233/resume-design">猫步简历（resume-design）</a> 的核心简历制作能力：模板、模块、主题、实时 A4 预览与多格式导出。
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter" />
  <img alt="Material 3" src="https://img.shields.io/badge/Material-3-6750A4" />
  <img alt="Platform" src="https://img.shields.io/badge/Android-5.0%2B-3DDC84?logo=android" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-blue" />
</p>

---

## 简介

鸡煲简历是一个开源免费的简历制作项目。本仓库用 **Flutter + Material Design 3** 重新实现了它最核心的「选模板 → 填内容 → 调主题 → 导简历」流程。

应用完全离线运行，简历数据保存在手机本地，不需要登录，也不会上传任何内容。

> 本项目是独立的 Flutter 实现，遵循 MIT 协议参考了原项目的产品思路与数据结构设计。原项目的后端、在线模板素材、AI 服务等不在本仓库内。原项目版权归 [猫步简历 / Hacker233](https://github.com/Hacker233/resume-design) 所有。

## 快速开始

### 环境要求

- Flutter **3.50+**（stable，Dart 3.14+）
- Android SDK（编译 APK 时）
- JDK 17+

> 本项目的 `android/` 使用 Flutter 3.50 官方模板对应的 Gradle / AGP 配置（Gradle 9.5、AGP 9.3.1）。首次构建时 Flutter 会自动补齐 `gradlew`、`gradle-wrapper.jar` 和 `local.properties`。

### 运行

```bash
git clone https://github.com/Aiordin/jibao-resume
cd jibao-resume
flutter pub get
flutter run
```

### 构建 APK

```bash
# 生成按 ABI 拆分的小体积 APK（推荐）
flutter build apk --release --split-per-abi
# 产物：build/app/outputs/flutter-apk/app-arm64-v8a-release.apk 等

# 或生成通用 APK
flutter build apk --release
```

发布前请在 `android/app/build.gradle.kts` 中配置自己的签名；仓库默认使用 debug 签名以便直接运行。

### 静态检查与测试

```bash
flutter analyze
flutter test
```

## 项目结构

```
lib/
├── main.dart                    # 入口，加载本地数据
├── app.dart                     # MaterialApp / 主题 / 本地化
├── app_scope.dart               # InheritedNotifier 状态注入
├── models/
│   ├── resume_models.dart       # ResumeDoc / ResumeSection / ResumeTheme
│   ├── section_schema.dart      # 各模块字段定义与空白数据
│   ├── templates.dart           # 内置模板、示例内容、配色盘
│   └── export_kind.dart         # 导出类型
├── screens/
│   ├── home_screen.dart         # 模板库 / 我的简历 / 外观设置 / JSON 文件导入
│   ├── editor_screen.dart       # 编辑器外壳、导出流程、菜单
│   ├── content_panel.dart       # 内容 Tab：排序、显隐、添加模块
│   ├── design_panel.dart        # 设计 Tab：布局、配色、字号间距
│   ├── preview_panel.dart       # 预览 Tab：A4 画布 + 导出按钮
│   ├── section_editor_screen.dart
│   └── item_editor_screen.dart
├── services/
│   ├── storage_service.dart     # library.json / 头像文件
│   ├── export_service.dart      # 截图 → PNG / 多页 PDF / 分享
│   ├── docx_service.dart        # Word (.docx) 导出
│   └── markdown_service.dart    # Markdown 导出
├── state/app_state.dart         # 简历库、主题设置、防抖持久化
├── widgets/
│   ├── resume_sheet.dart        # A4 简历渲染（单栏 / 侧栏）
│   ├── resume_thumbnail.dart    # 模板缩略图绘制
│   └── palette.dart             # 颜色圆点 / RGB 取色器
└── theme/                       # 预留（主题集中在 app.dart）
```

## 数据格式

简历库保存在应用私有目录的 `library.json`：

```json
{
  "version": 1,
  "settings": { "themeMode": "system", "seedColor": 4283423743 },
  "resumes": [
    {
      "format": "maobu-resume",
      "version": 1,
      "id": "r...",
      "title": "我的简历",
      "templateId": "classic-blue",
      "updatedAt": "2026-12-07T10:00:00.000",
      "theme": {
        "layout": "classic",
        "accent": 4283423743,
        "textColor": 4280234544,
        "titleSize": 16,
        "bodySize": 13
      },
      "sections": [
        {
          "id": "education_...",
          "kind": "education",
          "title": "教育背景",
          "visible": true,
          "side": false,
          "data": { "items": [ { "school": "……" } ] }
        }
      ]
    }
  ]
}
```

JSON 导出使用相同的 `ResumeDoc` 结构，可直接再次导入。

## 技术实现

| 能力 | 方案 |
| --- | --- |
| A4 渲染 | 普通 Widget 以 794 × 1123 逻辑像素绘制，预览用 `FittedBox` 等比缩放 |
| 高清导出 | `RepaintBoundary.toImage(pixelRatio ≈ 2.5)`，按 30MP 上限自动降采样 |
| PDF | 将长图按 A4 比例切片，每页保留底部白边、等比缩放后写入 `pdf` 包的 `pw.Image` |
| 分享 | `share_plus` 调起系统分享面板 |
| 头像 | `image_picker` 选择后复制到应用私有目录 |
| 存储 | `path_provider` + `library.json` 原子写入 + 防抖自动保存 |
| 状态 | `ChangeNotifier` + `InheritedNotifier`，不依赖第三方状态库 |

## 已知限制

- 暂不支持 Word / PPT 导出、在线模板市场、AI 生成 / 润色（原项目这些能力依赖后端）。
- 暂不支持多页手动分页、页面内自由拖拽排版（原项目的「积木设计器」）。
- 导入仅支持本应用 JSON 格式；原项目模板 JSON 不兼容。

## Roadmap

- [ ] 更多内置模板、自定义模板
- [ ] 证书 / 语言能力 / 作品图集等模块
- [ ] 可选接入用户自己的 AI API（润色、翻译、生成）
- [ ] 适配 Flutter 新的 `material_ui` / `cupertino_ui` 包拆分
- [ ] 平板与桌面布局、Web 版
- [ ] 国际化（英文简历）

## 贡献

欢迎 Issue 与 PR：

1. Fork 并创建分支；
2. 运行 `flutter analyze` 与 `flutter test`；
3. 提交前用 `flutter run` 在真机确认预览与导出；
4. 在 PR 中说明改动与截图。

## 协议

[MIT](LICENSE)。原项目 [Hacker233/resume-design](https://github.com/Hacker233/resume-design) 同样使用 MIT 协议，本仓库在协议下保留其版权声明。
