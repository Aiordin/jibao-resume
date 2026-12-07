# 贡献指南

感谢你愿意参与猫步简历！

## 开发环境

- Flutter 3.50+，Dart 3.12+
- Android SDK 与 JDK 17+

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## 提交规范

- 一个 PR 只做一件事，标题清晰，例如 `feat: 增加证书模块`。
- 新增功能请补充 README 的「功能」或「Roadmap」。
- 修改数据模型时，保持 `ResumeDoc.toJson()` / `fromJson()` 向后兼容；不要破坏用户已保存的 `library.json`。
- 涉及导出的改动，请在真机上验证 PDF / PNG 的清晰度与分页。

## 代码风格

- 使用 `dart format .` 格式化。
- 遵循 `flutter_lints`；新代码尽量无 analyzer 警告。
- 中文注释即可，与现有代码保持一致。
