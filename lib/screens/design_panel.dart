import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../models/avatar_crop_data.dart';
import '../models/resume_models.dart';
import '../models/templates.dart';
import '../widgets/avatar_photo.dart';
import '../widgets/palette.dart';

/// “设计”标签：版面、配色、字体、字号和间距。
class DesignPanel extends StatelessWidget {
  const DesignPanel({super.key, required this.doc, required this.onChanged});

  final ResumeDoc doc;
  final VoidCallback onChanged;

  ResumeTheme get theme => doc.theme;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      key: const PageStorageKey<String>('design-panel-list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: <Widget>[
        _PanelCard(
          title: '版面布局',
          subtitle: '侧栏布局会自动把基础信息放到侧栏',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SegmentedButton<ResumeLayout>(
                showSelectedIcon: false,
                segments: const <ButtonSegment<ResumeLayout>>[
                  ButtonSegment<ResumeLayout>(
                    value: ResumeLayout.classic,
                    label: Text('单栏'),
                  ),
                  ButtonSegment<ResumeLayout>(
                    value: ResumeLayout.sidebarLeft,
                    label: Text('左栏'),
                  ),
                  ButtonSegment<ResumeLayout>(
                    value: ResumeLayout.sidebarRight,
                    label: Text('右栏'),
                  ),
                ],
                selected: <ResumeLayout>{theme.layout},
                onSelectionChanged: (selection) {
                  final bool hadSidebar = theme.layout.hasSidebar;
                  theme.layout = selection.first;
                  if (!hadSidebar && theme.layout.hasSidebar) {
                    for (final section in doc.sections) {
                      section.side =
                          section.kind == SectionKind.baseInfo ||
                          defaultSideFor(theme.layout, section.kind);
                    }
                  }
                  onChanged();
                },
              ),
            ],
          ),
        ),
        _PanelCard(
          title: '主题色',
          subtitle: '用在标题、线条与强调文字上',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  for (final color in kAccentPalette)
                    PaletteDot(
                      color: color,
                      selected: theme.accent.toARGB32() == color.toARGB32(),
                      onTap: () {
                        theme.accent = color;
                        onChanged();
                      },
                    ),
                  InkWell(
                    onTap: () async {
                      final picked = await showColorPickerDialog(
                        context,
                        theme.accent,
                      );
                      if (picked != null) {
                        theme.accent = picked;
                        onChanged();
                      }
                    },
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: const Icon(Icons.colorize_outlined, size: 18),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (theme.layout.hasSidebar)
          _PanelCard(
            title: '侧栏设置',
            subtitle: '配色与宽度，宽度范围 180–340',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    for (final color in kSidebarPalette)
                      PaletteDot(
                        color: color,
                        selected:
                            theme.sidebarBg.toARGB32() == color.toARGB32(),
                        onTap: () {
                          theme.sidebarBg = color;
                          onChanged();
                        },
                      ),
                    InkWell(
                      onTap: () async {
                        final Color? picked = await showColorPickerDialog(
                          context,
                          theme.sidebarBg,
                        );
                        if (picked != null) {
                          theme.sidebarBg = picked;
                          onChanged();
                        }
                      },
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: const Icon(Icons.colorize_outlined, size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _slider(
                  context: context,
                  label: '侧栏宽度',
                  value: theme.sidebarWidth.clamp(180, 340).toDouble(),
                  min: 180,
                  max: 340,
                  divisions: 32,
                  suffix: 'px',
                  onChanged: (value) {
                    theme.sidebarWidth = value;
                    onChanged();
                  },
                ),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    Expanded(child: _sidebarImagePreview(context)),
                    const SizedBox(width: 12),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        TextButton.icon(
                          onPressed: () => _pickSidebarImage(context),
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 18,
                          ),
                          label: Text(
                            theme.sidebarImage.isEmpty ? '背景图片' : '更换图片',
                          ),
                        ),
                        if (theme.sidebarImage.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              theme.sidebarImage = '';
                              onChanged();
                            },
                            child: const Text('移除图片'),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        _PanelCard(
          title: '页面背景',
          subtitle: '可选，导入图片会以水印形式铺满整页',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: _backgroundPreview(context)),
                  const SizedBox(width: 12),
                  Column(
                    children: <Widget>[
                      FilledButton.tonalIcon(
                        onPressed: () => _pickBackground(context),
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 18,
                        ),
                        label: Text(
                          theme.backgroundImage.isEmpty ? '导入图片' : '更换图片',
                        ),
                      ),
                      if (theme.backgroundImage.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            theme.backgroundImage = '';
                            onChanged();
                          },
                          child: const Text('移除背景'),
                        ),
                    ],
                  ),
                ],
              ),
              if (theme.backgroundImage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _slider(
                    context: context,
                    label: '背景浓度',
                    value: theme.backgroundOpacity.clamp(0.05, 1.0).toDouble(),
                    min: 0.05,
                    max: 1.0,
                    divisions: 19,
                    suffix: '',
                    onChanged: (value) {
                      theme.backgroundOpacity = value;
                      onChanged();
                    },
                  ),
                ),
            ],
          ),
        ),
        if (doc.firstOf(SectionKind.baseInfo) != null)
          _PanelCard(
            title: '照片样式与位置',
            subtitle: '仅单栏布局下支持调整位置',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _photoPreview(context),
                if (!theme.layout.hasSidebar) ...<Widget>[
                  _slider(
                    context: context,
                    label: '照片缩放',
                    value: _designParam(
                      'avatarDesignScale',
                      1.0,
                    ).clamp(0.5, 2.0).toDouble(),
                    min: 0.5,
                    max: 2.0,
                    divisions: 30,
                    suffix: 'x',
                    onChanged: (value) {
                      _setDesignParam('avatarDesignScale', value);
                      onChanged();
                    },
                  ),
                  _slider(
                    context: context,
                    label: '水平位置',
                    value: _designParam(
                      'avatarDesignX',
                      0,
                    ).clamp(-140, 140).toDouble(),
                    min: -140,
                    max: 140,
                    divisions: 56,
                    suffix: 'px',
                    onChanged: (value) {
                      _setDesignParam('avatarDesignX', value);
                      onChanged();
                    },
                  ),
                  _slider(
                    context: context,
                    label: '垂直位置',
                    value: _designParam(
                      'avatarDesignY',
                      0,
                    ).clamp(-140, 140).toDouble(),
                    min: -140,
                    max: 140,
                    divisions: 56,
                    suffix: 'px',
                    onChanged: (value) {
                      _setDesignParam('avatarDesignY', value);
                      onChanged();
                    },
                  ),
                ],
                _slider(
                  context: context,
                  label: '圆角',
                  value: _styleParam(
                    'avatarRadius',
                    12,
                  ).clamp(0, 40).toDouble(),
                  min: 0,
                  max: 40,
                  divisions: 40,
                  suffix: 'px',
                  onChanged: (value) {
                    _setStyleParam('avatarRadius', value);
                    onChanged();
                  },
                ),
                _slider(
                  context: context,
                  label: '边框粗细',
                  value: _styleParam(
                    'avatarBorderWidth',
                    0,
                  ).clamp(0, 6).toDouble(),
                  min: 0,
                  max: 6,
                  divisions: 12,
                  suffix: 'px',
                  onChanged: (value) {
                    _setStyleParam('avatarBorderWidth', value);
                    onChanged();
                  },
                ),
                Row(
                  children: <Widget>[
                    Expanded(child: const Text('边框颜色')),
                    Wrap(
                      spacing: 8,
                      children: <Widget>[
                        for (final color in <Color>[
                          const Color(0xFF000000),
                          const Color(0xFF9E9E9E),
                          const Color(0xFFFFFFFF),
                          theme.accent,
                        ])
                          PaletteDot(
                            color: color,
                            size: 30,
                            selected:
                                _styleColor('avatarBorderColor', 0xFFBDBDBD) ==
                                color.toARGB32(),
                            onTap: () {
                              _setStyleColor('avatarBorderColor', color);
                              onChanged();
                            },
                          ),
                        InkWell(
                          onTap: () async {
                            final Color? picked = await showColorPickerDialog(
                              context,
                              Color(
                                _styleColor('avatarBorderColor', 0xFFBDBDBD),
                              ),
                            );
                            if (picked != null) {
                              _setStyleColor('avatarBorderColor', picked);
                              onChanged();
                            }
                          },
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: const Icon(
                              Icons.colorize_outlined,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        _PanelCard(
          title: '字体',
          subtitle: '使用系统自带字体，导出时所见即所得',
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: <ButtonSegment<String>>[
              for (final label in kFontOptions)
                ButtonSegment<String>(value: label, label: Text(label)),
            ],
            selected: <String>{fontFamilyToLabel(theme.fontFamily)},
            onSelectionChanged: (selection) {
              theme.fontFamily = labelToFontFamily(selection.first);
              onChanged();
            },
          ),
        ),
        _PanelCard(
          title: '字号与间距',
          subtitle: '微调排版，让内容刚好铺满一页',
          child: Column(
            children: <Widget>[
              _slider(
                context: context,
                label: '姓名字号',
                value: theme.nameSize.clamp(22, 48).toDouble(),
                min: 22,
                max: 48,
                divisions: 26,
                suffix: 'px',
                onChanged: (value) {
                  theme.nameSize = value;
                  onChanged();
                },
              ),
              _slider(
                context: context,
                label: '模块标题',
                value: theme.titleSize.clamp(12, 24).toDouble(),
                min: 12,
                max: 24,
                divisions: 24,
                suffix: 'px',
                onChanged: (value) {
                  theme.titleSize = value;
                  onChanged();
                },
              ),
              _slider(
                context: context,
                label: '正文字号',
                value: theme.bodySize.clamp(10, 18).toDouble(),
                min: 10,
                max: 18,
                divisions: 16,
                suffix: 'px',
                onChanged: (value) {
                  theme.bodySize = value;
                  onChanged();
                },
              ),
              _slider(
                context: context,
                label: '行高',
                value: theme.lineHeight.clamp(1.2, 2.2).toDouble(),
                min: 1.2,
                max: 2.2,
                divisions: 20,
                suffix: ' 倍',
                onChanged: (value) {
                  theme.lineHeight = value;
                  onChanged();
                },
              ),
              _slider(
                context: context,
                label: '模块间距',
                value: theme.sectionGap.clamp(8, 56).toDouble(),
                min: 8,
                max: 56,
                divisions: 24,
                suffix: 'px',
                onChanged: (value) {
                  theme.sectionGap = value;
                  onChanged();
                },
              ),
              _slider(
                context: context,
                label: '页面边距',
                value: theme.pagePadding.clamp(24, 72).toDouble(),
                min: 24,
                max: 72,
                divisions: 24,
                suffix: 'px',
                onChanged: (value) {
                  theme.pagePadding = value;
                  onChanged();
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
          child: Text(
            '提示：所有修改会自动保存，并在“预览”页实时呈现。',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _photoPreview(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ResumeSection base = doc.firstOf(SectionKind.baseInfo)!;
    final String path = base.field('avatar').trim();
    final bool hasPhoto = path.isNotEmpty && File(path).existsSync();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          AvatarPhoto(
            path: path,
            name: base.field('name'),
            width: 56,
            crop: AvatarCropData.fromSection(base),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '效果预览',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (!hasPhoto) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    '尚未添加照片，可在「内容 → 个人照片」上传',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarImagePreview(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bool hasImage =
        theme.sidebarImage.isNotEmpty && File(theme.sidebarImage).existsSync();
    return Container(
      height: 64,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.sidebarBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: hasImage
          ? Image.file(File(theme.sidebarImage), fit: BoxFit.cover)
          : Center(
              child: Text(
                '图片背景',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
            ),
    );
  }

  Future<void> _pickSidebarImage(BuildContext context) async {
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 90,
      );
      if (picked == null) return;
      if (!context.mounted) return;
      final bytes = await picked.readAsBytes();
      final String extension = picked.path.toLowerCase().endsWith('.png')
          ? 'png'
          : 'jpg';
      final String path = await AppScope.read(context)
          .saveAsset(bytes, extension);
      theme.sidebarImage = path;
      onChanged();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导入侧栏图片失败：$error')));
      }
    }
  }

  Widget _backgroundPreview(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bool hasImage =
        theme.backgroundImage.isNotEmpty &&
        File(theme.backgroundImage).existsSync();
    return Container(
      height: 64,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: hasImage
          ? Image.file(File(theme.backgroundImage), fit: BoxFit.cover)
          : Center(
              child: Icon(Icons.image_outlined, color: scheme.onSurfaceVariant),
            ),
    );
  }

  Future<void> _pickBackground(BuildContext context) async {
    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;
      if (!context.mounted) return;
      final bytes = await picked.readAsBytes();
      final String extension = picked.path.toLowerCase().endsWith('.png')
          ? 'png'
          : 'jpg';
      final String path = await AppScope.read(context)
          .saveAsset(bytes, extension);
      theme.backgroundImage = path;
      theme.backgroundOpacity = theme.backgroundOpacity < 0.05
          ? 0.15
          : theme.backgroundOpacity;
      onChanged();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导入背景图片失败：$error')));
      }
    }
  }

  double _styleParam(String key, double fallback) {
    final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
    if (base == null) return fallback;
    final Object? value = base.data[key];
    return value is num ? value.toDouble() : fallback;
  }

  int _styleColor(String key, int fallback) {
    final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
    if (base == null) return fallback;
    final Object? value = base.data[key];
    return value is num ? value.toInt() : fallback;
  }

  void _setStyleParam(String key, double value) {
    final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
    if (base == null) return;
    base.data[key] = value;
  }

  void _setStyleColor(String key, Color value) {
    final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
    if (base == null) return;
    base.data[key] = value.toARGB32();
  }

  double _designParam(String key, double fallback) {
    final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
    if (base == null) return fallback;
    final Object? value = base.data[key];
    return value is num ? value.toDouble() : fallback;
  }

  void _setDesignParam(String key, double value) {
    final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
    if (base == null) return;
    base.data[key] = value;
  }

  Widget _slider({
    required BuildContext context,
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String suffix,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label)),
              Text(
                suffix.trim() == '倍'
                    ? '${value.toStringAsFixed(1)} 倍'
                    : suffix.isEmpty
                    ? '${(value * 100).round()}%'
                    : '${value.round()}$suffix',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 3),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
