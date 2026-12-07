import 'package:flutter/material.dart';

import 'resume_models.dart';

/// 内置简历模板。
class ResumeTemplate {
  const ResumeTemplate({
    required this.id,
    required this.name,
    required this.tagline,
    required this.layout,
    required this.accent,
    this.sidebarBg = const Color(0xFF0F2439),
    this.fontFamily = '',
    this.nameSize,
    this.sectionGap,
  });

  final String id;
  final String name;
  final String tagline;
  final ResumeLayout layout;
  final Color accent;
  final Color sidebarBg;
  final String fontFamily;
  final double? nameSize;
  final double? sectionGap;

  ResumeTheme buildTheme() {
    return ResumeTheme(
      layout: layout,
      accent: accent,
      sidebarBg: sidebarBg,
      fontFamily: fontFamily,
      nameSize: nameSize ?? 32,
      sectionGap: sectionGap ?? 26,
    );
  }

  ResumeDoc createDoc({String? title}) {
    return ResumeDoc(
      id: ResumeDoc.newId(),
      title: title ?? '我的简历',
      templateId: id,
      theme: buildTheme(),
      sections: demoDocSections(layout),
    );
  }
}

ResumeTemplate? templateById(String id) {
  for (final template in kTemplates) {
    if (template.id == id) return template;
  }
  return null;
}

const List<ResumeTemplate> kTemplates = <ResumeTemplate>[
  ResumeTemplate(
    id: 'classic-blue',
    name: '蓝调经典',
    tagline: '干净利落的单栏排版',
    layout: ResumeLayout.classic,
    accent: Color(0xFF2F5BFF),
  ),
  ResumeTemplate(
    id: 'navy-sidebar',
    name: '深海侧栏',
    tagline: '深色侧栏，信息层次分明',
    layout: ResumeLayout.sidebarLeft,
    accent: Color(0xFF2E74B5),
    sidebarBg: Color(0xFF0F2439),
  ),
  ResumeTemplate(
    id: 'forest-sidebar',
    name: '墨绿侧栏',
    tagline: '沉稳的右栏布局',
    layout: ResumeLayout.sidebarRight,
    accent: Color(0xFF2F8F6B),
    sidebarBg: Color(0xFF14352D),
  ),
  ResumeTemplate(
    id: 'mono-serif',
    name: '极简黑白',
    tagline: '衬线字体，克制优雅',
    layout: ResumeLayout.classic,
    accent: Color(0xFF111827),
    fontFamily: 'serif',
    nameSize: 38,
  ),
  ResumeTemplate(
    id: 'sunrise',
    name: '暖阳橙',
    tagline: '温暖的强调色，突出亮点',
    layout: ResumeLayout.classic,
    accent: Color(0xFFD9772B),
    nameSize: 34,
  ),
  ResumeTemplate(
    id: 'violet',
    name: '紫罗兰',
    tagline: '高对比侧栏，个性鲜明',
    layout: ResumeLayout.sidebarLeft,
    accent: Color(0xFF7C5CFF),
    sidebarBg: Color(0xFF241542),
  ),
];

const List<Color> kAccentPalette = <Color>[
  Color(0xFF2F5BFF),
  Color(0xFF0F766E),
  Color(0xFF0284C7),
  Color(0xFF7C3AED),
  Color(0xFFB91C1C),
  Color(0xFFD9772B),
  Color(0xFFDB2777),
  Color(0xFF4D7C0F),
  Color(0xFF0F172A),
  Color(0xFF6B7280),
];

const List<Color> kSidebarPalette = <Color>[
  Color(0xFF1B4E8A),
  Color(0xFF1E6B52),
  Color(0xFF5A3C8C),
  Color(0xFF8C3C4A),
  Color(0xFF8A5A22),
  Color(0xFF3A4149),
];

const List<String> kFontOptions = <String>['系统字体', '衬线字体', '等宽字体'];

String fontFamilyToLabel(String family) {
  switch (family) {
    case 'serif':
      return '衬线字体';
    case 'monospace':
      return '等宽字体';
    default:
      return '系统字体';
  }
}

String labelToFontFamily(String label) {
  switch (label) {
    case '衬线字体':
      return 'serif';
    case '等宽字体':
      return 'monospace';
    default:
      return '';
  }
}

/// 是否在侧栏展示，取决于版面。
bool defaultSideFor(ResumeLayout layout, SectionKind kind) {
  if (!layout.hasSidebar) return false;
  switch (kind) {
    case SectionKind.baseInfo:
    case SectionKind.skills:
    case SectionKind.awards:
    case SectionKind.hobbies:
      return true;
    default:
      return false;
  }
}

List<ResumeSection> demoDocSections(ResumeLayout layout) {
  final side = layout.hasSidebar;
  final sections = <ResumeSection>[
    ResumeSection(
      kind: SectionKind.baseInfo,
      title: SectionKind.baseInfo.label,
      side: side,
      data: <String, dynamic>{
        'name': '张明',
        'role': '互联网产品经理',
        'phone': '138 0000 1234',
        'email': 'zhangming@example.com',
        'city': '上海',
        'degree': '本科',
        'years': '5 年',
        'website': 'zhangming.me',
        'summary': '5 年互联网产品经验，主导 3 款产品从 0 到 1，擅长需求分析、数据驱动迭代与跨团队协作。',
        'avatar': '',
        'avatarScale': 1.0,
        'avatarOffsetX': 0.0,
        'avatarOffsetY': 0.0,
        'avatarRatio': 0.75,
        'avatarPanX': 0.0,
        'avatarPanY': 0.0,
        'avatarDesignX': 0.0,
        'avatarDesignY': 0.0,
        'avatarDesignScale': 1.0,
      },
    ),
    ResumeSection(
      kind: SectionKind.jobIntention,
      title: SectionKind.jobIntention.label,
      data: <String, dynamic>{
        'position': '高级产品经理',
        'city': '上海',
        'salary': '25-35K',
        'status': '在职，考虑机会',
        'type': '全职',
      },
    ),
    ResumeSection(
      kind: SectionKind.education,
      title: SectionKind.education.label,
      data: <String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'school': '华东师范大学',
            'major': '计算机科学与技术',
            'degree': '本科',
            'start': '2014.09',
            'end': '2018.06',
            'description': '主修课程：数据结构、操作系统、数据库原理。\n校级优秀毕业生，连续三年获得一等奖学金。',
          },
        ],
      },
    ),
    ResumeSection(
      kind: SectionKind.work,
      title: SectionKind.work.label,
      data: <String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'company': '云帆数据科技',
            'position': '高级产品经理',
            'start': '2021.03',
            'end': '至今',
            'description': '负责 B 端数据分析产品线，从 0 搭建指标体系，两年完成 20+ 个版本迭代。\n主导销售、研发、客成跨团队协作，年度 ARR 增长 120%。\n建立用户调研与 NPS 机制，核心客户续约率提升 18%。',
          },
          <String, dynamic>{
            'company': '星河网络',
            'position': '产品经理',
            'start': '2018.07',
            'end': '2021.02',
            'description': '负责 App 增长模块，设计拉新、召回与分享策略，月活提升 30%。\n主导会员体系改版，付费转化率提升 2.1 个百分点。',
          },
        ],
      },
    ),
    ResumeSection(
      kind: SectionKind.project,
      title: SectionKind.project.label,
      data: <String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': '数据洞察平台',
            'role': '产品负责人',
            'start': '2022.05',
            'end': '2023.10',
            'description': '从 0 到 1 设计自助分析平台，覆盖 12 条业务线、300+ 指标。\n推动埋点治理与实时计算，报表产出时间由 2 天缩短至 10 分钟。',
          },
        ],
      },
    ),
    ResumeSection(
      kind: SectionKind.skills,
      title: SectionKind.skills.label,
      side: side,
      data: <String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': '产品设计',
            'level': '精通',
            'description': '需求分析 / 原型 / PRD',
          },
          <String, dynamic>{
            'name': '数据分析',
            'level': '熟练',
            'description': 'SQL / 指标体系 / A-B 测试',
          },
          <String, dynamic>{
            'name': '项目管理',
            'level': '熟练',
            'description': '敏捷协作 / 跨团队沟通',
          },
          <String, dynamic>{
            'name': '英文',
            'level': 'CET-6',
            'description': '可无障碍阅读与邮件沟通',
          },
        ],
      },
    ),
    ResumeSection(
      kind: SectionKind.awards,
      title: SectionKind.awards.label,
      side: side,
      data: <String, dynamic>{
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': '年度优秀员工',
            'grade': '公司级',
            'date': '2023.01',
          },
          <String, dynamic>{'name': '产品创新奖', 'grade': '二等奖', 'date': '2022.12'},
        ],
      },
    ),
    ResumeSection(
      kind: SectionKind.hobbies,
      title: SectionKind.hobbies.label,
      side: side,
      data: <String, dynamic>{'content': '摄影、长跑、阅读商业与设计类书籍。'},
    ),
    ResumeSection(
      kind: SectionKind.selfEvaluation,
      title: SectionKind.selfEvaluation.label,
      data: <String, dynamic>{
        'content': '逻辑清晰、结果导向，习惯用数据验证判断；抗压能力强，能在多目标并行时保持交付节奏。',
      },
    ),
  ];
  return sections;
}
