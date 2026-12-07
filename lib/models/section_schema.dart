import 'resume_models.dart';

/// 表单字段描述。
class FieldSpec {
  const FieldSpec(
    this.key,
    this.label, {
    this.hint = '',
    this.multiline = false,
    this.date = false,
  });

  final String key;
  final String label;
  final String hint;
  final bool multiline;
  final bool date;
}

/// 各模块的字段结构。
class SectionSchema {
  const SectionSchema({
    required this.kind,
    this.fields = const <FieldSpec>[],
    this.itemFields = const <FieldSpec>[],
    this.summaryKey,
  });

  final SectionKind kind;

  /// 单对象模块的字段（基础信息、求职意向）。
  final List<FieldSpec> fields;

  /// 列表模块每一条记录的字段。
  final List<FieldSpec> itemFields;

  /// 列表项在列表中展示时使用的字段。
  final String? summaryKey;

  bool get isList => itemFields.isNotEmpty;
}

const List<FieldSpec> _baseInfoFields = <FieldSpec>[
  FieldSpec('name', '姓名', hint: '张明'),
  FieldSpec('role', '头衔 / 方向', hint: '产品经理'),
  FieldSpec('phone', '手机号', hint: '138 0000 1234'),
  FieldSpec('email', '邮箱', hint: 'name@example.com'),
  FieldSpec('city', '所在城市', hint: '上海'),
  FieldSpec('degree', '学历', hint: '本科'),
  FieldSpec('years', '工作年限', hint: '5 年'),
  FieldSpec('website', '个人主页 / 作品链接', hint: 'https://'),
  FieldSpec('summary', '个人简介', hint: '一句话概括你的优势与经历', multiline: true),
];

const List<FieldSpec> _jobIntentionFields = <FieldSpec>[
  FieldSpec('position', '意向岗位', hint: '高级产品经理'),
  FieldSpec('city', '意向城市', hint: '上海'),
  FieldSpec('salary', '期望薪资', hint: '25-35K'),
  FieldSpec('status', '求职状态', hint: '在职，考虑机会'),
  FieldSpec('type', '求职类型', hint: '全职'),
];

const List<FieldSpec> _experienceFields = <FieldSpec>[
  FieldSpec('start', '开始时间', hint: '2021.03', date: true),
  FieldSpec('end', '结束时间', hint: '2023.06 / 至今', date: true),
  FieldSpec('description', '内容描述', hint: '每行一条要点，会自动添加圆点', multiline: true),
];

const Map<SectionKind, SectionSchema> sectionSchemas =
    <SectionKind, SectionSchema>{
      SectionKind.baseInfo: SectionSchema(
        kind: SectionKind.baseInfo,
        fields: _baseInfoFields,
      ),
      SectionKind.jobIntention: SectionSchema(
        kind: SectionKind.jobIntention,
        fields: _jobIntentionFields,
      ),
      SectionKind.education: SectionSchema(
        kind: SectionKind.education,
        itemFields: <FieldSpec>[
          FieldSpec('school', '学校名称', hint: '华东师范大学'),
          FieldSpec('major', '专业', hint: '计算机科学与技术'),
          FieldSpec('degree', '学历', hint: '本科'),
          ..._experienceFields,
        ],
        summaryKey: 'school',
      ),
      SectionKind.work: SectionSchema(
        kind: SectionKind.work,
        itemFields: <FieldSpec>[
          FieldSpec('company', '公司名称', hint: '云帆科技'),
          FieldSpec('position', '职位', hint: '高级产品经理'),
          ..._experienceFields,
        ],
        summaryKey: 'company',
      ),
      SectionKind.internship: SectionSchema(
        kind: SectionKind.internship,
        itemFields: <FieldSpec>[
          FieldSpec('company', '公司名称', hint: '云帆科技'),
          FieldSpec('position', '职位', hint: '产品实习生'),
          ..._experienceFields,
        ],
        summaryKey: 'company',
      ),
      SectionKind.project: SectionSchema(
        kind: SectionKind.project,
        itemFields: <FieldSpec>[
          FieldSpec('name', '项目名称', hint: '数据洞察平台'),
          FieldSpec('role', '担任角色', hint: '产品负责人'),
          ..._experienceFields,
        ],
        summaryKey: 'name',
      ),
      SectionKind.campus: SectionSchema(
        kind: SectionKind.campus,
        itemFields: <FieldSpec>[
          FieldSpec('name', '组织 / 活动名称', hint: '学生会'),
          FieldSpec('role', '担任角色', hint: '副主席'),
          ..._experienceFields,
        ],
        summaryKey: 'name',
      ),
      SectionKind.skills: SectionSchema(
        kind: SectionKind.skills,
        itemFields: <FieldSpec>[
          FieldSpec('name', '技能名称', hint: '产品设计'),
          FieldSpec('level', '掌握程度', hint: '精通 / 熟练 / 了解'),
          FieldSpec('description', '补充说明', hint: '需求分析 / 原型 / PRD'),
        ],
        summaryKey: 'name',
      ),
      SectionKind.awards: SectionSchema(
        kind: SectionKind.awards,
        itemFields: <FieldSpec>[
          FieldSpec('name', '奖项名称', hint: '年度优秀员工'),
          FieldSpec('grade', '等级 / 名次', hint: '公司级 / 一等奖'),
          FieldSpec('date', '获奖时间', hint: '2023.01', date: true),
        ],
        summaryKey: 'name',
      ),
      SectionKind.works: SectionSchema(
        kind: SectionKind.works,
        itemFields: <FieldSpec>[
          FieldSpec('name', '作品名称', hint: '个人作品集'),
          FieldSpec('link', '作品链接', hint: 'https://'),
          FieldSpec('description', '作品简介', hint: '一句话介绍作品', multiline: true),
        ],
        summaryKey: 'name',
      ),
      SectionKind.hobbies: SectionSchema(kind: SectionKind.hobbies),
      SectionKind.selfEvaluation: SectionSchema(
        kind: SectionKind.selfEvaluation,
      ),
      SectionKind.custom: SectionSchema(kind: SectionKind.custom),
    };

SectionSchema schemaOf(SectionKind kind) =>
    sectionSchemas[kind] ?? SectionSchema(kind: kind);

/// 新建模块时的空白数据。
Map<String, dynamic> emptySectionData(SectionKind kind) {
  final schema = schemaOf(kind);
  if (schema.isList) {
    return <String, dynamic>{'items': <Map<String, dynamic>>[]};
  }
  if (kind.isContent) {
    return <String, dynamic>{'content': ''};
  }
  final data = <String, dynamic>{};
  for (final field in schema.fields) {
    data[field.key] = '';
  }
  return data;
}

/// 列表项在列表里的摘要文字。
String itemSummary(ResumeSection section, Map<String, dynamic> item) {
  final schema = schemaOf(section.kind);
  final key = schema.summaryKey;
  if (key != null) {
    final value = (item[key] as String?)?.trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  for (final field in schema.itemFields) {
    final value = (item[field.key] as String?)?.trim() ?? '';
    if (value.isNotEmpty) return value;
  }
  return '未命名条目';
}
