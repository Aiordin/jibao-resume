import 'dart:io';

import 'package:flutter/material.dart';

import '../models/avatar_crop_data.dart';
import '../models/resume_models.dart';
import '../models/section_schema.dart';
import 'avatar_photo.dart';

/// 简历渲染结果：固定 A4 宽度（96 DPI 下 794 × 1123），高度随内容增长。
class ResumeSheet extends StatelessWidget {
  const ResumeSheet({
    super.key,
    required this.doc,
    this.sectionKeys,
    this.layoutKey,
  });

  final ResumeDoc doc;

  /// 每个模块的 GlobalKey，用于测量模块高度做分页。
  final Map<String, GlobalKey>? sectionKeys;

  /// 整个画布的 GlobalKey，作为测量坐标系原点。
  final GlobalKey? layoutKey;

  static const double pageWidth = 794;
  static const double pageHeight = 1123;

  @override
  Widget build(BuildContext context) {
    final theme = doc.theme;
    final Widget content = theme.layout == ResumeLayout.classic
        ? _ClassicLayout(doc: doc, sectionKeys: sectionKeys)
        : _SidebarLayout(doc: doc, sectionKeys: sectionKeys);
    final bool hasBackground =
        theme.backgroundImage.trim().isNotEmpty &&
        File(theme.backgroundImage).existsSync();
    final List<Widget> stack = <Widget>[
      if (hasBackground)
        Positioned.fill(
          child: Image.file(
            File(theme.backgroundImage),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        ),
      if (hasBackground && theme.backgroundOpacity < 1)
        Positioned.fill(
          child: ColoredBox(
            color: Colors.white.withValues(alpha: 1 - theme.backgroundOpacity),
          ),
        ),
      if (theme.layout.hasSidebar)
        Positioned(
          top: 0,
          bottom: 0,
          left: theme.layout.sidebarOnLeft ? 0 : null,
          right: theme.layout.sidebarOnLeft ? null : 0,
          width: theme.sidebarWidth,
          child: _SidebarBackdrop(theme: theme),
        ),
      content,
    ];
    return MediaQuery.withNoTextScaling(
      child: Container(
        key: layoutKey,
        width: pageWidth,
        constraints: const BoxConstraints(minHeight: pageHeight),
        color: Colors.white,
        child: Stack(children: stack),
      ),
    );
  }
}

TextStyle _textStyle(
  ResumeTheme theme, {
  double? fontSize,
  Color? color,
  FontWeight? fontWeight,
  double? height,
  double? letterSpacing,
  FontStyle? fontStyle,
  TextDecoration? decoration,
}) {
  return TextStyle(
    fontFamily: theme.fontFamily.isEmpty ? null : theme.fontFamily,
    fontSize: fontSize ?? theme.bodySize,
    color: color ?? theme.textColor,
    fontWeight: fontWeight,
    height: height ?? 1.5,
    letterSpacing: letterSpacing,
    fontStyle: fontStyle,
    decoration: decoration,
  );
}

bool _hasContent(ResumeSection section) {
  if (section.kind.isContent) return section.content.trim().isNotEmpty;
  if (section.kind.isList) return section.items.isNotEmpty;
  final schema = schemaOf(section.kind);
  for (final field in schema.fields) {
    if (section.field(field.key).trim().isNotEmpty) return true;
  }
  return false;
}

class _SidebarBackdrop extends StatelessWidget {
  const _SidebarBackdrop({required this.theme});

  final ResumeTheme theme;

  @override
  Widget build(BuildContext context) {
    final bool hasImage =
        theme.sidebarImage.trim().isNotEmpty &&
        File(theme.sidebarImage).existsSync();
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ColoredBox(color: theme.sidebarBg),
        if (hasImage)
          Image.file(
            File(theme.sidebarImage),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox.shrink(),
          ),
        if (hasImage)
          ColoredBox(color: theme.sidebarBg.withValues(alpha: 0.55)),
      ],
    );
  }
}

class _ClassicLayout extends StatelessWidget {
  const _ClassicLayout({required this.doc, this.sectionKeys});

  final ResumeDoc doc;
  final Map<String, GlobalKey>? sectionKeys;

  @override
  Widget build(BuildContext context) {
    final theme = doc.theme;
    final base = doc.firstOf(SectionKind.baseInfo);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: theme.pagePadding,
        vertical: theme.pagePadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _ClassicHeader(doc: doc, base: base),
          const SizedBox(height: 22),
          for (final section in doc.sections)
            if (section.visible &&
                section.kind != SectionKind.baseInfo &&
                _hasContent(section))
              KeyedSubtree(
                key: sectionKeys?[section.id],
                child: Padding(
                  padding: EdgeInsets.only(bottom: theme.sectionGap),
                  child: _SectionView(
                    doc: doc,
                    section: section,
                    onSidebar: false,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _ClassicHeader extends StatelessWidget {
  const _ClassicHeader({required this.doc, required this.base});

  final ResumeDoc doc;
  final ResumeSection? base;

  @override
  Widget build(BuildContext context) {
    final theme = doc.theme;
    final ResumeSection? info = base;
    if (info == null) {
      return const SizedBox.shrink();
    }
    final name = info.field('name').trim();
    final role = info.field('role').trim();
    final summary = info.field('summary').trim();
    final avatar = info.field('avatar').trim();
    final AvatarCropData avatarCrop = AvatarCropData.fromSection(info);
    final contacts = _contactParts(info);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name.isEmpty ? '你的姓名' : name,
                    style: _textStyle(
                      theme,
                      fontSize: theme.nameSize,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      letterSpacing: 1,
                      color: name.isEmpty ? theme.mutedColor : theme.textColor,
                    ),
                  ),
                  if (role.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      role,
                      style: _textStyle(
                        theme,
                        fontSize: theme.bodySize + 1.5,
                        fontWeight: FontWeight.w600,
                        color: theme.accent,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                  if (contacts.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      contacts.join('   ·   '),
                      style: _textStyle(
                        theme,
                        fontSize: theme.bodySize - 0.5,
                        color: theme.mutedColor,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (avatar.isNotEmpty) ...<Widget>[
              const SizedBox(width: 20),
              _ClassicAvatarPhoto(info: info, name: name, crop: avatarCrop),
            ],
          ],
        ),
        if (summary.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            summary,
            style: _textStyle(
              theme,
              fontSize: theme.bodySize,
              color: theme.textColor,
              height: theme.lineHeight,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Container(width: 54, height: 3, color: theme.accent),
      ],
    );
  }
}

List<String> _contactParts(ResumeSection info) {
  final parts = <String>[
    info.field('phone').trim(),
    info.field('email').trim(),
    info.field('city').trim(),
    info.field('degree').trim(),
    info.field('years').trim(),
    info.field('website').trim(),
  ];
  return parts.where((part) => part.isNotEmpty).toList();
}

double _designNumber(ResumeSection section, String key, double fallback) {
  final Object? value = section.data[key];
  return value is num ? value.toDouble() : fallback;
}

class _ClassicAvatarPhoto extends StatelessWidget {
  const _ClassicAvatarPhoto({
    required this.info,
    required this.name,
    required this.crop,
  });

  final ResumeSection info;
  final String name;
  final AvatarCropData crop;

  @override
  Widget build(BuildContext context) {
    final double dx = _designNumber(
      info,
      'avatarDesignX',
      0,
    ).clamp(-140.0, 140.0).toDouble();
    final double dy = _designNumber(
      info,
      'avatarDesignY',
      0,
    ).clamp(-140.0, 140.0).toDouble();
    final double scale = _designNumber(
      info,
      'avatarDesignScale',
      1.0,
    ).clamp(0.5, 2.0).toDouble();
    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.scale(
        scale: scale,
        child: AvatarPhoto(
          path: info.field('avatar'),
          name: name,
          width: 82,
          crop: crop,
        ),
      ),
    );
  }
}

class _SidebarLayout extends StatelessWidget {
  const _SidebarLayout({required this.doc, this.sectionKeys});

  final ResumeDoc doc;
  final Map<String, GlobalKey>? sectionKeys;

  @override
  Widget build(BuildContext context) {
    final theme = doc.theme;
    final sidebarSections = <ResumeSection>[];
    final mainSections = <ResumeSection>[];
    for (final section in doc.sections) {
      if (!section.visible) continue;
      if (section.kind == SectionKind.baseInfo || section.side) {
        sidebarSections.add(section);
      } else {
        mainSections.add(section);
      }
    }

    final Widget sidebar = Padding(
      padding: const EdgeInsets.fromLTRB(26, 34, 26, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final section in sidebarSections)
            if (section.kind == SectionKind.baseInfo)
              _SidebarHeader(doc: doc, base: section)
            else if (_hasContent(section))
              KeyedSubtree(
                key: sectionKeys?[section.id],
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 22),
                  child: _SectionView(
                    doc: doc,
                    section: section,
                    onSidebar: true,
                  ),
                ),
              ),
        ],
      ),
    );

    final Widget main = Padding(
      padding: EdgeInsets.fromLTRB(
        theme.pagePadding,
        36,
        theme.pagePadding,
        36,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final section in mainSections)
            if (section.kind != SectionKind.baseInfo && _hasContent(section))
              KeyedSubtree(
                key: sectionKeys?[section.id],
                child: Padding(
                  padding: EdgeInsets.only(bottom: theme.sectionGap),
                  child: _SectionView(
                    doc: doc,
                    section: section,
                    onSidebar: false,
                  ),
                ),
              ),
        ],
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (theme.layout.sidebarOnLeft)
            SizedBox(width: theme.sidebarWidth, child: sidebar),
          Expanded(child: main),
          if (!theme.layout.sidebarOnLeft)
            SizedBox(width: theme.sidebarWidth, child: sidebar),
        ],
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({required this.doc, required this.base});

  final ResumeDoc doc;
  final ResumeSection base;

  @override
  Widget build(BuildContext context) {
    final theme = doc.theme;
    final name = base.field('name').trim();
    final role = base.field('role').trim();
    final summary = base.field('summary').trim();
    final avatar = base.field('avatar').trim();
    final AvatarCropData avatarCrop = AvatarCropData.fromSection(base);
    final rows = <Widget>[];
    void addContact(IconData icon, String value) {
      if (value.trim().isEmpty) return;
      rows.add(_SidebarContact(theme: theme, icon: icon, value: value));
    }

    addContact(Icons.phone_outlined, base.field('phone'));
    addContact(Icons.mail_outline, base.field('email'));
    addContact(Icons.location_on_outlined, base.field('city'));
    addContact(Icons.school_outlined, base.field('degree'));
    addContact(Icons.timelapse_outlined, base.field('years'));
    addContact(Icons.link_outlined, base.field('website'));

    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: AvatarPhoto(
              path: avatar,
              name: name,
              width: 88,
              crop: avatarCrop,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              name.isEmpty ? '你的姓名' : name,
              textAlign: TextAlign.center,
              style: _textStyle(
                theme,
                fontSize: theme.nameSize - 4,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
          ),
          if (role.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Center(
              child: Text(
                role,
                textAlign: TextAlign.center,
                style: _textStyle(
                  theme,
                  fontSize: theme.bodySize - 0.5,
                  color: Colors.white.withValues(alpha: 0.72),
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
          if (rows.isNotEmpty) ...<Widget>[const SizedBox(height: 22), ...rows],
          if (summary.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.16)),
            const SizedBox(height: 14),
            Text(
              summary,
              style: _textStyle(
                theme,
                fontSize: theme.bodySize - 1,
                color: Colors.white.withValues(alpha: 0.74),
                height: 1.7,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarContact extends StatelessWidget {
  const _SidebarContact({
    required this.theme,
    required this.icon,
    required this.value,
  });

  final ResumeTheme theme;
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              icon,
              size: 12,
              color: Colors.white.withValues(alpha: 0.58),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value.trim(),
              style: _textStyle(
                theme,
                fontSize: theme.bodySize - 1.5,
                color: Colors.white.withValues(alpha: 0.8),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({
    required this.doc,
    required this.section,
    required this.onSidebar,
  });

  final ResumeDoc doc;
  final ResumeSection section;
  final bool onSidebar;

  @override
  Widget build(BuildContext context) {
    final theme = doc.theme;
    final Color bodyColor = onSidebar
        ? Colors.white.withValues(alpha: 0.82)
        : theme.textColor;
    final Color mutedColor = onSidebar
        ? Colors.white.withValues(alpha: 0.6)
        : theme.mutedColor;
    final Color titleColor = onSidebar ? Colors.white : theme.accent;
    final Color accent = theme.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: titleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              section.title,
              style: _textStyle(
                theme,
                fontSize: theme.titleSize,
                fontWeight: FontWeight.w700,
                color: titleColor,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 1,
                color: titleColor.withValues(alpha: onSidebar ? 0.28 : 0.24),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SectionBody(
          doc: doc,
          section: section,
          onSidebar: onSidebar,
          bodyColor: bodyColor,
          mutedColor: mutedColor,
          accent: accent,
        ),
      ],
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({
    required this.doc,
    required this.section,
    required this.onSidebar,
    required this.bodyColor,
    required this.mutedColor,
    required this.accent,
  });

  final ResumeDoc doc;
  final ResumeSection section;
  final bool onSidebar;
  final Color bodyColor;
  final Color mutedColor;
  final Color accent;

  ResumeTheme get theme => doc.theme;

  @override
  Widget build(BuildContext context) {
    switch (section.kind) {
      case SectionKind.baseInfo:
        return const SizedBox.shrink();
      case SectionKind.jobIntention:
        return _JobIntentionBody(
          theme: theme,
          section: section,
          bodyColor: bodyColor,
          mutedColor: mutedColor,
        );
      case SectionKind.education:
        return _entryList(
          section,
          titleKey: 'school',
          subtitleKeys: const <String>['major', 'degree'],
        );
      case SectionKind.work:
      case SectionKind.internship:
        return _entryList(
          section,
          titleKey: 'company',
          subtitleKeys: const <String>['position'],
        );
      case SectionKind.project:
        return _entryList(
          section,
          titleKey: 'name',
          subtitleKeys: const <String>['role'],
        );
      case SectionKind.campus:
        return _entryList(
          section,
          titleKey: 'name',
          subtitleKeys: const <String>['role'],
        );
      case SectionKind.skills:
        return _skills(section);
      case SectionKind.awards:
        return _awards(section);
      case SectionKind.works:
        return _works(section);
      case SectionKind.hobbies:
      case SectionKind.selfEvaluation:
      case SectionKind.custom:
        return _paragraph(section.content);
    }
  }

  Widget _entryList(
    ResumeSection section, {
    required String titleKey,
    required List<String> subtitleKeys,
  }) {
    final items = section.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int index = 0; index < items.length; index++)
          Padding(
            padding: EdgeInsets.only(
              bottom: index == items.length - 1 ? 0 : 14,
            ),
            child: _Entry(
              theme: theme,
              item: items[index],
              titleKey: titleKey,
              subtitleKeys: subtitleKeys,
              bodyColor: bodyColor,
              mutedColor: mutedColor,
              accent: accent,
            ),
          ),
      ],
    );
  }

  Widget _skills(ResumeSection section) {
    final items = section.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      (item['name'] as String?) ?? '',
                      style: _textStyle(
                        theme,
                        fontSize: theme.bodySize,
                        fontWeight: FontWeight.w600,
                        color: bodyColor,
                      ),
                    ),
                    if (((item['level'] as String?) ?? '')
                        .trim()
                        .isNotEmpty) ...<Widget>[
                      const SizedBox(width: 8),
                      Text(
                        '· ${(item['level'] as String).trim()}',
                        style: _textStyle(
                          theme,
                          fontSize: theme.bodySize - 1,
                          color: onSidebar
                              ? Colors.white.withValues(alpha: 0.6)
                              : accent,
                        ),
                      ),
                    ],
                  ],
                ),
                if (((item['description'] as String?) ?? '').trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      (item['description'] as String).trim(),
                      style: _textStyle(
                        theme,
                        fontSize: theme.bodySize - 1,
                        color: mutedColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _awards(ResumeSection section) {
    final items = section.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        (item['name'] as String?) ?? '',
                        style: _textStyle(
                          theme,
                          fontSize: theme.bodySize,
                          fontWeight: FontWeight.w600,
                          color: bodyColor,
                        ),
                      ),
                      if (((item['grade'] as String?) ?? '').trim().isNotEmpty)
                        Text(
                          (item['grade'] as String).trim(),
                          style: _textStyle(
                            theme,
                            fontSize: theme.bodySize - 1,
                            color: mutedColor,
                          ),
                        ),
                    ],
                  ),
                ),
                if (((item['date'] as String?) ?? '').trim().isNotEmpty)
                  Text(
                    (item['date'] as String).trim(),
                    style: _textStyle(
                      theme,
                      fontSize: theme.bodySize - 1,
                      color: mutedColor,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _works(ResumeSection section) {
    final items = section.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  (item['name'] as String?) ?? '',
                  style: _textStyle(
                    theme,
                    fontSize: theme.bodySize,
                    fontWeight: FontWeight.w600,
                    color: bodyColor,
                  ),
                ),
                if (((item['link'] as String?) ?? '').trim().isNotEmpty)
                  Text(
                    (item['link'] as String).trim(),
                    style: _textStyle(
                      theme,
                      fontSize: theme.bodySize - 1.5,
                      color: onSidebar
                          ? Colors.white.withValues(alpha: 0.62)
                          : accent,
                    ),
                  ),
                if (((item['description'] as String?) ?? '').trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      (item['description'] as String).trim(),
                      style: _textStyle(
                        theme,
                        fontSize: theme.bodySize - 0.5,
                        color: bodyColor,
                        height: theme.lineHeight,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _paragraph(String content) {
    final lines = contentLines(content);
    if (lines.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              line,
              style: _textStyle(
                theme,
                fontSize: theme.bodySize,
                color: bodyColor,
                height: theme.lineHeight,
              ),
            ),
          ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.theme,
    required this.item,
    required this.titleKey,
    required this.subtitleKeys,
    required this.bodyColor,
    required this.mutedColor,
    required this.accent,
  });

  final ResumeTheme theme;
  final Map<String, dynamic> item;
  final String titleKey;
  final List<String> subtitleKeys;
  final Color bodyColor;
  final Color mutedColor;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final title = ((item[titleKey] as String?) ?? '').trim();
    final subtitle = subtitleKeys
        .map((key) => ((item[key] as String?) ?? '').trim())
        .where((part) => part.isNotEmpty)
        .join(' · ');
    final date = itemDate(item);
    final description = (item['description'] as String?) ?? '';
    final lines = contentLines(description);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: _textStyle(
                      theme,
                      fontSize: theme.bodySize + 1,
                      fontWeight: FontWeight.w600,
                      color: bodyColor,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle,
                        style: _textStyle(
                          theme,
                          fontSize: theme.bodySize - 0.5,
                          color: mutedColor,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (date.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 1),
                child: Text(
                  date,
                  style: _textStyle(
                    theme,
                    fontSize: theme.bodySize - 1,
                    color: mutedColor,
                  ),
                ),
              ),
          ],
        ),
        if (lines.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          margin: const EdgeInsets.only(top: 7),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: mutedColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            line,
                            style: _textStyle(
                              theme,
                              fontSize: theme.bodySize,
                              color: bodyColor,
                              height: theme.lineHeight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _JobIntentionBody extends StatelessWidget {
  const _JobIntentionBody({
    required this.theme,
    required this.section,
    required this.bodyColor,
    required this.mutedColor,
  });

  final ResumeTheme theme;
  final ResumeSection section;
  final Color bodyColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final entries = <MapEntry<String, String>>[
      MapEntry<String, String>('意向岗位', section.field('position')),
      MapEntry<String, String>('意向城市', section.field('city')),
      MapEntry<String, String>('期望薪资', section.field('salary')),
      MapEntry<String, String>('求职状态', section.field('status')),
      MapEntry<String, String>('求职类型', section.field('type')),
    ].where((entry) => entry.value.trim().isNotEmpty).toList();
    if (entries.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 22,
      runSpacing: 8,
      children: <Widget>[
        for (final entry in entries)
          Text.rich(
            TextSpan(
              children: <TextSpan>[
                TextSpan(
                  text: '${entry.key}：',
                  style: _textStyle(
                    theme,
                    fontSize: theme.bodySize - 0.5,
                    color: mutedColor,
                  ),
                ),
                TextSpan(
                  text: entry.value.trim(),
                  style: _textStyle(
                    theme,
                    fontSize: theme.bodySize,
                    color: bodyColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
