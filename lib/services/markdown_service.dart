import '../models/resume_models.dart';
import '../models/section_schema.dart';

/// 把简历转换为 Markdown，便于粘贴到笔记、邮件或 AI 工具中继续润色。
String buildMarkdown(ResumeDoc doc) {
  final buffer = StringBuffer();
  final base = doc.firstOf(SectionKind.baseInfo);

  final name = base?.field('name').trim() ?? '';
  buffer.writeln('# ${name.isEmpty ? doc.displayTitle : name}');
  final role = base?.field('role').trim() ?? '';
  if (role.isNotEmpty) buffer.writeln('**$role**');
  buffer.writeln();

  final contacts = <String>[];
  void addContact(String label, String value) {
    if (value.trim().isNotEmpty) contacts.add('$label：${value.trim()}');
  }

  if (base != null) {
    addContact('电话', base.field('phone'));
    addContact('邮箱', base.field('email'));
    addContact('城市', base.field('city'));
    addContact('学历', base.field('degree'));
    addContact('工作年限', base.field('years'));
    addContact('主页', base.field('website'));
  }
  if (contacts.isNotEmpty) {
    buffer.writeln(contacts.join(' | '));
    buffer.writeln();
  }

  final summary = base?.field('summary').trim() ?? '';
  if (summary.isNotEmpty) {
    buffer.writeln(summary);
    buffer.writeln();
  }

  for (final section in doc.sections) {
    if (!section.visible || section.kind == SectionKind.baseInfo) continue;
    buffer.writeln('## ${section.title}');
    buffer.writeln();
    switch (section.kind) {
      case SectionKind.jobIntention:
        {
          final values = <String>[];
          void add(String label, String key) {
            final value = section.field(key).trim();
            if (value.isNotEmpty) values.add('$label：$value');
          }

          add('意向岗位', 'position');
          add('意向城市', 'city');
          add('期望薪资', 'salary');
          add('求职状态', 'status');
          add('求职类型', 'type');
          buffer.writeln(values.join(' | '));
          break;
        }
      case SectionKind.hobbies:
      case SectionKind.selfEvaluation:
      case SectionKind.custom:
        buffer.writeln(section.content.trim());
        break;
      default:
        _writeListSection(buffer, section);
        break;
    }
    buffer.writeln();
  }
  return buffer.toString().trimRight();
}

void _writeListSection(StringBuffer buffer, ResumeSection section) {
  final schema = schemaOf(section.kind);
  for (final item in section.items) {
    final date = itemDate(item);
    String title = '';
    switch (section.kind) {
      case SectionKind.education:
        title = (item['school'] as String?) ?? '';
        break;
      case SectionKind.work:
      case SectionKind.internship:
        title = (item['company'] as String?) ?? '';
        break;
      case SectionKind.project:
      case SectionKind.campus:
      case SectionKind.works:
        title = (item['name'] as String?) ?? '';
        break;
      case SectionKind.awards:
      case SectionKind.skills:
        title = (item['name'] as String?) ?? '';
        break;
      default:
        break;
    }
    if (section.kind == SectionKind.skills) {
      final level = (item['level'] as String?) ?? '';
      final desc = (item['description'] as String?) ?? '';
      final tail = <String>[
        if (level.trim().isNotEmpty) '（${level.trim()}）',
        if (desc.trim().isNotEmpty) '：${desc.trim()}',
      ].join();
      buffer.writeln('- ${title.trim()}$tail');
      continue;
    }
    if (section.kind == SectionKind.awards) {
      final grade = (item['grade'] as String?) ?? '';
      final parts = <String>[
        if (date.isNotEmpty) date,
        title.trim(),
        if (grade.trim().isNotEmpty) grade.trim(),
      ].where((e) => e.isNotEmpty).join(' · ');
      buffer.writeln('- $parts');
      continue;
    }
    if (section.kind == SectionKind.works) {
      final link = (item['link'] as String?) ?? '';
      buffer.writeln('### ${title.trim()}${date.isNotEmpty ? '（$date）' : ''}');
      if (link.trim().isNotEmpty) buffer.writeln(link.trim());
      _writeDescription(buffer, item['description']);
      continue;
    }
    final subtitle = <String>[
      (item['major'] as String?) ?? '',
      (item['degree'] as String?) ?? '',
      (item['position'] as String?) ?? '',
      (item['role'] as String?) ?? '',
    ].where((e) => e.trim().isNotEmpty).join(' · ');
    buffer.writeln('### ${title.trim()}${date.isNotEmpty ? '（$date）' : ''}');
    if (subtitle.isNotEmpty) buffer.writeln('*$subtitle*');
    _writeDescription(buffer, item['description']);
  }
  if (schema.isList && section.items.isEmpty) {
    buffer.writeln('_暂无内容_');
  }
}

void _writeDescription(StringBuffer buffer, Object? raw) {
  final content = raw is String ? raw.trim() : '';
  if (content.isEmpty) return;
  for (final line in contentLines(content)) {
    buffer.writeln('- $line');
  }
}
