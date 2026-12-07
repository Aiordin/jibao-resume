import 'dart:convert';

import 'package:flutter/material.dart';

/// 简历版面布局。
enum ResumeLayout { classic, sidebarLeft, sidebarRight }

extension ResumeLayoutInfo on ResumeLayout {
  String get label {
    switch (this) {
      case ResumeLayout.classic:
        return '单栏经典';
      case ResumeLayout.sidebarLeft:
        return '左侧栏';
      case ResumeLayout.sidebarRight:
        return '右侧栏';
    }
  }

  bool get hasSidebar => this != ResumeLayout.classic;

  bool get sidebarOnLeft => this == ResumeLayout.sidebarLeft;
}

ResumeLayout resumeLayoutFromName(String? name) {
  for (final layout in ResumeLayout.values) {
    if (layout.name == name) return layout;
  }
  return ResumeLayout.classic;
}

/// 简历模块类型。
enum SectionKind {
  baseInfo,
  jobIntention,
  education,
  work,
  project,
  campus,
  internship,
  skills,
  awards,
  hobbies,
  selfEvaluation,
  works,
  custom,
}

extension SectionKindInfo on SectionKind {
  String get label {
    switch (this) {
      case SectionKind.baseInfo:
        return '基础信息';
      case SectionKind.jobIntention:
        return '求职意向';
      case SectionKind.education:
        return '教育背景';
      case SectionKind.work:
        return '工作经历';
      case SectionKind.project:
        return '项目经历';
      case SectionKind.campus:
        return '校园经历';
      case SectionKind.internship:
        return '实习经历';
      case SectionKind.skills:
        return '技能特长';
      case SectionKind.awards:
        return '所获奖项';
      case SectionKind.hobbies:
        return '兴趣爱好';
      case SectionKind.selfEvaluation:
        return '自我评价';
      case SectionKind.works:
        return '作品展示';
      case SectionKind.custom:
        return '自定义模块';
    }
  }

  IconData get icon {
    switch (this) {
      case SectionKind.baseInfo:
        return Icons.person_outline;
      case SectionKind.jobIntention:
        return Icons.flag_outlined;
      case SectionKind.education:
        return Icons.school_outlined;
      case SectionKind.work:
        return Icons.work_outline;
      case SectionKind.project:
        return Icons.folder_special_outlined;
      case SectionKind.campus:
        return Icons.groups_outlined;
      case SectionKind.internship:
        return Icons.badge_outlined;
      case SectionKind.skills:
        return Icons.auto_awesome_outlined;
      case SectionKind.awards:
        return Icons.emoji_events_outlined;
      case SectionKind.hobbies:
        return Icons.favorite_border;
      case SectionKind.selfEvaluation:
        return Icons.psychology_outlined;
      case SectionKind.works:
        return Icons.collections_outlined;
      case SectionKind.custom:
        return Icons.dashboard_customize_outlined;
    }
  }

  /// 是否为“列表型”模块（包含多条经历/技能）。
  bool get isList {
    switch (this) {
      case SectionKind.education:
      case SectionKind.work:
      case SectionKind.project:
      case SectionKind.campus:
      case SectionKind.internship:
      case SectionKind.skills:
      case SectionKind.awards:
      case SectionKind.works:
        return true;
      default:
        return false;
    }
  }

  /// 是否为“纯文本”模块。
  bool get isContent =>
      this == SectionKind.hobbies ||
      this == SectionKind.selfEvaluation ||
      this == SectionKind.custom;

  /// 是否为“单对象”模块。
  bool get isSingle =>
      this == SectionKind.baseInfo || this == SectionKind.jobIntention;
}

SectionKind sectionKindFromName(String? name) {
  for (final kind in SectionKind.values) {
    if (kind.name == name) return kind;
  }
  return SectionKind.custom;
}

Color colorFromJson(Object? value, Color fallback) {
  if (value is int) return Color(value);
  return fallback;
}

/// 简历主题：版面、配色、字号与间距。
class ResumeTheme {
  ResumeTheme({
    this.layout = ResumeLayout.classic,
    this.accent = const Color(0xFF2F5BFF),
    this.sidebarBg = const Color(0xFF10243E),
    this.textColor = const Color(0xFF1F2430),
    this.mutedColor = const Color(0xFF6B7280),
    this.nameSize = 32,
    this.titleSize = 16,
    this.bodySize = 13,
    this.lineHeight = 1.6,
    this.sectionGap = 26,
    this.pagePadding = 46,
    this.sidebarWidth = 266,
    this.fontFamily = '',
    this.backgroundImage = '',
    this.backgroundOpacity = 0.15,
    this.sidebarImage = '',
  });

  ResumeLayout layout;
  Color accent;
  Color sidebarBg;
  Color textColor;
  Color mutedColor;
  double nameSize;
  double titleSize;
  double bodySize;
  double lineHeight;
  double sectionGap;
  double pagePadding;
  double sidebarWidth;
  String fontFamily;

  /// 页面背景图片（应用私有目录下的文件路径）。
  String backgroundImage;

  /// 背景浓度 0.05–1.0，越小越接近纯白。
  double backgroundOpacity;

  /// 侧栏背景图片（应用私有目录下的文件路径）。
  String sidebarImage;

  ResumeTheme copy() => ResumeTheme.fromJson(toJson());

  ResumeTheme copyWith({
    ResumeLayout? layout,
    Color? accent,
    Color? sidebarBg,
    Color? textColor,
    Color? mutedColor,
    double? nameSize,
    double? titleSize,
    double? bodySize,
    double? lineHeight,
    double? sectionGap,
    double? pagePadding,
    double? sidebarWidth,
    String? fontFamily,
    String? backgroundImage,
    double? backgroundOpacity,
    String? sidebarImage,
  }) {
    return ResumeTheme(
      layout: layout ?? this.layout,
      accent: accent ?? this.accent,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      textColor: textColor ?? this.textColor,
      mutedColor: mutedColor ?? this.mutedColor,
      nameSize: nameSize ?? this.nameSize,
      titleSize: titleSize ?? this.titleSize,
      bodySize: bodySize ?? this.bodySize,
      lineHeight: lineHeight ?? this.lineHeight,
      sectionGap: sectionGap ?? this.sectionGap,
      pagePadding: pagePadding ?? this.pagePadding,
      sidebarWidth: sidebarWidth ?? this.sidebarWidth,
      fontFamily: fontFamily ?? this.fontFamily,
      backgroundImage: backgroundImage ?? this.backgroundImage,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      sidebarImage: sidebarImage ?? this.sidebarImage,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'layout': layout.name,
    'accent': accent.toARGB32(),
    'sidebarBg': sidebarBg.toARGB32(),
    'textColor': textColor.toARGB32(),
    'mutedColor': mutedColor.toARGB32(),
    'nameSize': nameSize,
    'titleSize': titleSize,
    'bodySize': bodySize,
    'lineHeight': lineHeight,
    'sectionGap': sectionGap,
    'pagePadding': pagePadding,
    'sidebarWidth': sidebarWidth,
    'fontFamily': fontFamily,
    'backgroundImage': backgroundImage,
    'backgroundOpacity': backgroundOpacity,
    'sidebarImage': sidebarImage,
  };

  factory ResumeTheme.fromJson(Map<String, dynamic> json) {
    final base = ResumeTheme();
    double readDouble(String key, double fallback) {
      final value = json[key];
      if (value is num) return value.toDouble();
      return fallback;
    }

    return ResumeTheme(
      layout: resumeLayoutFromName(json['layout'] as String?),
      accent: colorFromJson(json['accent'], base.accent),
      sidebarBg: colorFromJson(json['sidebarBg'], base.sidebarBg),
      textColor: colorFromJson(json['textColor'], base.textColor),
      mutedColor: colorFromJson(json['mutedColor'], base.mutedColor),
      nameSize: readDouble('nameSize', base.nameSize),
      titleSize: readDouble('titleSize', base.titleSize),
      bodySize: readDouble('bodySize', base.bodySize),
      lineHeight: readDouble('lineHeight', base.lineHeight),
      sectionGap: readDouble('sectionGap', base.sectionGap),
      pagePadding: readDouble('pagePadding', base.pagePadding),
      sidebarWidth: readDouble('sidebarWidth', base.sidebarWidth),
      fontFamily: json['fontFamily'] as String? ?? base.fontFamily,
      backgroundImage: json['backgroundImage'] as String? ?? '',
      backgroundOpacity: readDouble(
        'backgroundOpacity',
        0.15,
      ).clamp(0.05, 1.0).toDouble(),
      sidebarImage: json['sidebarImage'] as String? ?? '',
    );
  }
}

String _stringValue(Object? value) => value is String ? value : '';

/// 简历中的一行日期，如 “2021.09 - 2023.06”。
String itemDate(Map<String, dynamic> item) {
  final start = _stringValue(item['start']).trim();
  final end = _stringValue(item['end']).trim();
  if (start.isEmpty && end.isEmpty) return '';
  if (end.isEmpty) return start;
  if (start.isEmpty) return end;
  return '$start - $end';
}

/// 去掉每条要点前的符号，返回纯文本列表。
List<String> contentLines(String content) {
  return content
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .map((line) => line.replaceFirst(RegExp(r'^[-•*·]\s*'), ''))
      .toList();
}

/// 简历模块。
class ResumeSection {
  ResumeSection({
    String? id,
    required this.kind,
    required this.title,
    this.visible = true,
    this.side = false,
    Map<String, dynamic>? data,
  }) : id = id ?? newSectionId(),
       data = data ?? <String, dynamic>{};

  final String id;
  final SectionKind kind;
  String title;
  bool visible;
  bool side;
  final Map<String, dynamic> data;

  static int _counter = 0;

  static String newSectionId() {
    _counter++;
    return '${DateTime.now().microsecondsSinceEpoch}_$_counter';
  }

  String get content => _stringValue(data['content']);

  set content(String value) => data['content'] = value;

  String field(String key) => _stringValue(data[key]);

  void setField(String key, String value) => data[key] = value;

  List<Map<String, dynamic>> get items {
    final raw = data['items'];
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList();
  }

  void setItems(List<Map<String, dynamic>> value) => data['items'] = value;

  List<dynamic> _ensureItemList() {
    final raw = data['items'];
    if (raw is List) return raw;
    final list = <dynamic>[];
    data['items'] = list;
    return list;
  }

  /// 返回真实引用（而非副本）的条目标，用于直接编辑。
  Map<String, dynamic> itemAt(int index) {
    final list = _ensureItemList();
    if (index < 0 || index >= list.length) {
      throw RangeError.index(index, list, 'index');
    }
    final entry = list[index];
    if (entry is Map<String, dynamic>) return entry;
    final map = entry is Map
        ? entry.cast<String, dynamic>()
        : <String, dynamic>{};
    list[index] = map;
    return map;
  }

  void addItem([Map<String, dynamic>? item]) {
    _ensureItemList().add(item ?? <String, dynamic>{});
  }

  void removeItemAt(int index) {
    final list = _ensureItemList();
    if (index >= 0 && index < list.length) list.removeAt(index);
  }

  void moveItem(int from, int to) {
    final list = _ensureItemList();
    if (from < 0 || from >= list.length) return;
    final int target = to.clamp(0, list.length - 1).toInt();
    if (target == from) return;
    final item = list.removeAt(from);
    list.insert(target, item);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'kind': kind.name,
    'title': title,
    'visible': visible,
    'side': side,
    'data': data,
  };

  factory ResumeSection.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    return ResumeSection(
      id: json['id'] is String && (json['id'] as String).isNotEmpty
          ? json['id'] as String
          : newSectionId(),
      kind: sectionKindFromName(json['kind'] as String?),
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'] as String
          : sectionKindFromName(json['kind'] as String?).label,
      visible: json['visible'] is bool ? json['visible'] as bool : true,
      side: json['side'] is bool ? json['side'] as bool : false,
      data: rawData is Map
          ? rawData.cast<String, dynamic>()
          : <String, dynamic>{},
    );
  }

  ResumeSection copy() {
    return ResumeSection.fromJson(
      (jsonDecode(jsonEncode(toJson())) as Map).cast<String, dynamic>(),
    );
  }
}

/// 一份简历。
class ResumeDoc {
  ResumeDoc({
    required this.id,
    required this.title,
    this.templateId = '',
    DateTime? updatedAt,
    ResumeTheme? theme,
    List<ResumeSection>? sections,
  }) : updatedAt = updatedAt ?? DateTime.now(),
       theme = theme ?? ResumeTheme(),
       sections = sections ?? <ResumeSection>[];

  final String id;
  String title;
  String templateId;
  DateTime updatedAt;
  ResumeTheme theme;
  List<ResumeSection> sections;

  static int _counter = 0;

  static String newId() {
    _counter++;
    return 'r${DateTime.now().microsecondsSinceEpoch}_$_counter';
  }

  String get displayTitle => title.trim().isEmpty ? '未命名简历' : title.trim();

  ResumeSection? firstOf(SectionKind kind) {
    for (final section in sections) {
      if (section.kind == kind) return section;
    }
    return null;
  }

  ResumeDoc copy({String? id, String? title, bool touchTime = false}) {
    return ResumeDoc(
      id: id ?? this.id,
      title: title ?? this.title,
      templateId: templateId,
      updatedAt: touchTime ? DateTime.now() : updatedAt,
      theme: theme.copy(),
      sections: sections.map((section) => section.copy()).toList(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'format': 'maobu-resume',
    'version': 1,
    'id': id,
    'title': title,
    'templateId': templateId,
    'updatedAt': updatedAt.toIso8601String(),
    'theme': theme.toJson(),
    'sections': sections.map((section) => section.toJson()).toList(),
  };

  factory ResumeDoc.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final rawTheme = json['theme'];
    final rawUpdatedAt = json['updatedAt'];
    DateTime updatedAt = DateTime.now();
    if (rawUpdatedAt is String) {
      updatedAt = DateTime.tryParse(rawUpdatedAt) ?? updatedAt;
    }
    return ResumeDoc(
      id: json['id'] is String && (json['id'] as String).isNotEmpty
          ? json['id'] as String
          : newId(),
      title: json['title'] as String? ?? '我的简历',
      templateId: json['templateId'] as String? ?? '',
      updatedAt: updatedAt,
      theme: rawTheme is Map
          ? ResumeTheme.fromJson(rawTheme.cast<String, dynamic>())
          : ResumeTheme(),
      sections: rawSections is List
          ? rawSections
                .whereType<Map>()
                .map(
                  (item) =>
                      ResumeSection.fromJson(item.cast<String, dynamic>()),
                )
                .toList()
          : <ResumeSection>[],
    );
  }

  String toPrettyJson() => JsonEncoder.withIndent('  ').convert(toJson());
}
