import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maobu_resume/models/resume_models.dart';
import 'package:maobu_resume/models/section_schema.dart';
import 'package:maobu_resume/models/templates.dart';
import 'package:maobu_resume/services/docx_service.dart';
import 'package:maobu_resume/services/markdown_service.dart';

void main() {
  group('ResumeDoc JSON', () {
    test('round-trip preserves sections and theme', () {
      final doc = kTemplates.first.createDoc(title: '测试简历');
      final restored = ResumeDoc.fromJson(
        jsonDecode(doc.toPrettyJson()) as Map<String, dynamic>,
      );

      expect(restored.title, '测试简历');
      expect(restored.sections.length, doc.sections.length);
      expect(
        restored.sections.map((section) => section.kind).toList(),
        doc.sections.map((section) => section.kind).toList(),
      );
      expect(restored.theme.layout, doc.theme.layout);
      expect(restored.theme.accent.toARGB32(), doc.theme.accent.toARGB32());
    });

    test('copy is independent from the source', () {
      final doc = kTemplates.first.createDoc();
      final copy = doc.copy(
        id: ResumeDoc.newId(),
        title: '副本',
        touchTime: true,
      );
      copy.sections.first.setField('name', '李四');
      expect(doc.sections.first.field('name'), isNot('李四'));
      expect(copy.title, '副本');
    });
  });

  group('Section helpers', () {
    test('empty list section starts with an empty items list', () {
      final data = emptySectionData(SectionKind.education);
      expect(data['items'], isA<List<dynamic>>());
      expect((data['items'] as List<dynamic>).length, 0);
    });

    test('add / move / remove items', () {
      final section = ResumeSection(
        kind: SectionKind.work,
        title: '工作经历',
        data: emptySectionData(SectionKind.work),
      );
      section.addItem(<String, dynamic>{'company': 'A'});
      section.addItem(<String, dynamic>{'company': 'B'});
      expect(section.items.length, 2);

      section.moveItem(0, 1);
      expect(section.items.first['company'], 'B');

      section.removeItemAt(0);
      expect(section.items.length, 1);
      expect(section.items.first['company'], 'A');
    });

    test('item summary falls back to the first non-empty field', () {
      final section = ResumeSection(
        kind: SectionKind.education,
        title: '教育背景',
        data: emptySectionData(SectionKind.education),
      );
      section.addItem(<String, dynamic>{'school': '华东师范大学'});
      expect(itemSummary(section, section.items.first), '华东师范大学');
    });
  });

  test('docx export produces a valid zip with document.xml', () {
    final doc = kTemplates.first.createDoc();
    final bytes = buildDocx(doc);
    expect(bytes, isNotEmpty);
    final archive = ZipDecoder().decodeBytes(bytes);
    expect(
      archive.files.map((file) => file.name),
      containsAll(<String>[
        '[Content_Types].xml',
        '_rels/.rels',
        'word/document.xml',
        'word/styles.xml',
      ]),
    );
  });

  test('markdown export contains headings and content', () {
    final doc = kTemplates.first.createDoc();
    final markdown = buildMarkdown(doc);

    expect(markdown, contains('# 张明'));
    expect(markdown, contains('## 工作经历'));
    expect(markdown, contains('云帆数据科技'));
    expect(markdown, contains('## 技能特长'));
  });
}
