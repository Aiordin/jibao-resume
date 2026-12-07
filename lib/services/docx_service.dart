import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/resume_models.dart';

/// 生成兼容 Microsoft Word / WPS / LibreOffice 的 .docx 文件。
/// [pageBreakBefore] 中列出的模块会在其标题前插入分页符，与预览/PDF 分页保持一致。
Uint8List buildDocx(
  ResumeDoc doc, {
  Set<String> pageBreakBefore = const <String>{},
}) {
  final ResumeTheme theme = doc.theme;
  final ResumeSection? base = doc.firstOf(SectionKind.baseInfo);
  final String accent = _hex(theme.accent.toARGB32());
  final String textColor = _hex(theme.textColor.toARGB32());
  final String muted = _hex(theme.mutedColor.toARGB32());
  final String sidebarBg = _hex(theme.sidebarBg.toARGB32());
  final bool sidebar = theme.layout.hasSidebar;
  final String fontFamily = switch (theme.fontFamily) {
    'serif' => '宋体',
    'monospace' => 'Consolas',
    _ => 'Microsoft YaHei',
  };
  final int bodyHalf = (theme.bodySize * 1.5).round().clamp(16, 32);
  final int titleHalf = (theme.titleSize * 1.5).round().clamp(18, 36);
  final int nameHalf = (theme.nameSize * 1.5).round().clamp(30, 72);
  final int roleHalf = (theme.bodySize * 1.5 + 6).round();
  final int contactHalf = (theme.bodySize * 1.5 - 2).round().clamp(14, 28);
  final int lineTwips = (theme.lineHeight * 240).round().clamp(240, 600);
  final int marginTwips = (theme.pagePadding * 15).round().clamp(480, 1440);
  final String headerColor = sidebar ? 'FFFFFF' : textColor;
  final String headerMuted = sidebar ? 'E8E8E8' : muted;
  final StringBuffer body = StringBuffer();

  String runProps({
    required int size,
    bool bold = false,
    String color = '333333',
  }) {
    return '<w:rPr><w:rFonts w:ascii="$fontFamily" w:hAnsi="$fontFamily" w:eastAsia="$fontFamily"/>'
        '${bold ? '<w:b/>' : ''}<w:color w:val="$color"/>'
        '<w:sz w:val="$size"/><w:szCs w:val="$size"/></w:rPr>';
  }

  String para(
    String text, {
    int size = 21,
    bool bold = false,
    String color = '333333',
    bool center = false,
    bool bullet = false,
    int before = 0,
    int after = 80,
    String? borderColor,
  }) {
    final StringBuffer pPr = StringBuffer('<w:pPr>');
    if (borderColor != null) {
      pPr.write(
        '<w:pBdr><w:bottom w:val="single" w:sz="6" w:space="4" w:color="$borderColor"/></w:pBdr>',
      );
    }
    pPr.write(
      '<w:spacing w:before="$before" w:after="$after" w:line="$lineTwips" w:lineRule="auto"/>',
    );
    if (bullet) {
      pPr.write('<w:ind w:left="240" w:hanging="120"/>');
    }
    if (center) {
      pPr.write('<w:jc w:val="center"/>');
    }
    pPr.write('</w:pPr>');
    return '<w:p>$pPr<w:r>${runProps(size: size, bold: bold, color: color)}'
        '<w:t xml:space="preserve">${_escape(text)}</w:t></w:r></w:p>';
  }

  String twoPart(String left, String right, {int size = 21}) {
    if (right.trim().isEmpty) {
      return para(left, size: size, bold: true, color: textColor, after: 40);
    }
    final String pPr =
        '<w:pPr><w:tabs><w:tab w:val="right" w:pos="9000"/></w:tabs>'
        '<w:spacing w:before="0" w:after="40" w:line="$lineTwips" w:lineRule="auto"/>'
        '</w:pPr>';
    return '<w:p>$pPr<w:r>${runProps(size: size, bold: true, color: textColor)}'
        '<w:t xml:space="preserve">${_escape(left)}</w:t></w:r>'
        '<w:r>${runProps(size: bodyHalf - 1, color: muted)}<w:tab/>'
        '<w:t xml:space="preserve">${_escape(right)}</w:t></w:r></w:p>';
  }

  void paragraphs(String content, {int size = 21, String color = '333333'}) {
    for (final String line in content.split('\n')) {
      final String trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      body.write(para(trimmed, size: size, color: color));
    }
  }

  void bullets(String content) {
    for (final String line in contentLines(content)) {
      body.write(
        para(
          '• $line',
          size: bodyHalf,
          color: textColor,
          bullet: true,
          after: 40,
        ),
      );
    }
  }

  // 抬头
  final String name = base?.field('name').trim() ?? '';
  final String role = base?.field('role').trim() ?? '';
  final List<String> contacts = <String>[];
  if (base != null) {
    for (final String key in <String>[
      'phone',
      'email',
      'city',
      'degree',
      'years',
      'website',
    ]) {
      final String value = base.field(key).trim();
      if (value.isNotEmpty) contacts.add(value);
    }
  }
  final String summary = base?.field('summary').trim() ?? '';

  String headerParagraphs({bool center = false}) {
    final StringBuffer sb = StringBuffer();
    if (name.isNotEmpty) {
      sb.write(
        para(
          name,
          size: nameHalf,
          bold: true,
          color: headerColor,
          center: center,
          after: 40,
        ),
      );
    }
    if (role.isNotEmpty) {
      sb.write(
        para(
          role,
          size: roleHalf,
          bold: true,
          color: sidebar ? 'FFFFFF' : accent,
          center: center,
          after: 80,
        ),
      );
    }
    if (contacts.isNotEmpty) {
      sb.write(
        para(
          contacts.join('  |  '),
          size: contactHalf,
          color: headerMuted,
          center: center,
          after: 100,
        ),
      );
    }
    if (summary.isNotEmpty) {
      sb.write(
        para(
          summary,
          size: bodyHalf,
          color: headerColor,
          center: center,
          after: 120,
        ),
      );
    }
    return sb.toString();
  }

  // 照片
  Uint8List? photoBytes;
  String photoExt = 'jpg';
  final String avatarPath = base?.field('avatar').trim() ?? '';
  if (avatarPath.isNotEmpty) {
    final File avatarFile = File(avatarPath);
    if (avatarFile.existsSync()) {
      photoBytes = avatarFile.readAsBytesSync();
      photoExt = avatarPath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    }
  }

  String imageParagraph({String align = 'right'}) {
    const int widthEmu = 1371600; // 1.5 英寸
    const int heightEmu = 1828800; // 2 英寸（3:4）
    return '<w:p><w:pPr><w:jc w:val="$align"/></w:pPr><w:r><w:drawing>'
        '<wp:inline distT="0" distB="0" distL="0" distR="0">'
        '<wp:extent cx="$widthEmu" cy="$heightEmu"/>'
        '<wp:effectExtent l="0" t="0" r="0" b="0"/>'
        '<wp:docPr id="1" name="avatar" descr="头像"/>'
        '<wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1"/></wp:cNvGraphicFramePr>'
        '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:pic>'
        '<pic:nvPicPr><pic:cNvPr id="2" name="avatar.$photoExt"/><pic:cNvPicPr/></pic:nvPicPr>'
        '<pic:blipFill><a:blip r:embed="rIdImage1"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
        '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$widthEmu" cy="$heightEmu"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>'
        '</pic:pic>'
        '</a:graphicData></a:graphic>'
        '</wp:inline></w:drawing></w:r></w:p>';
  }

  const String tableBorders =
      '<w:tblBorders>'
      '<w:top w:val="none" w:sz="0" w:space="0" w:color="auto"/>'
      '<w:left w:val="none" w:sz="0" w:space="0" w:color="auto"/>'
      '<w:bottom w:val="none" w:sz="0" w:space="0" w:color="auto"/>'
      '<w:right w:val="none" w:sz="0" w:space="0" w:color="auto"/>'
      '<w:insideH w:val="none" w:sz="0" w:space="0" w:color="auto"/>'
      '<w:insideV w:val="none" w:sz="0" w:space="0" w:color="auto"/>'
      '</w:tblBorders>';

  if (sidebar) {
    // 侧栏布局：用侧栏色块还原抬头，照片居中置顶
    body.write(
      '<w:tbl><w:tblPr><w:tblW w:w="5000" w:type="pct"/><w:tblLayout w:type="fixed"/>$tableBorders</w:tblPr>'
      '<w:tblGrid><w:gridCol w:w="10526"/></w:tblGrid>'
      '<w:tr><w:tc><w:tcPr><w:tcW w:w="10526" w:type="dxa"/>'
      '<w:shd w:val="clear" w:color="auto" w:fill="$sidebarBg"/></w:tcPr>',
    );
    if (photoBytes != null) {
      body.write(imageParagraph(align: 'center'));
    }
    body.write('${headerParagraphs(center: true)}</w:tc></w:tr></w:tbl>');
  } else if (photoBytes != null) {
    body.write(
      '<w:tbl><w:tblPr><w:tblW w:w="0" w:type="auto"/>$tableBorders</w:tblPr>'
      '<w:tblGrid><w:gridCol w:w="6400"/><w:gridCol w:w="2600"/></w:tblGrid>'
      '<w:tr>'
      '<w:tc><w:tcPr><w:tcW w:w="6400" w:type="dxa"/></w:tcPr>'
      '${headerParagraphs()}'
      '</w:tc>'
      '<w:tc><w:tcPr><w:tcW w:w="2600" w:type="dxa"/><w:vAlign w:val="center"/></w:tcPr>'
      '${imageParagraph()}'
      '</w:tc>'
      '</w:tr></w:tbl>',
    );
  } else {
    body.write(headerParagraphs());
  }

  // 各模块
  for (final ResumeSection section in doc.sections) {
    if (!section.visible || section.kind == SectionKind.baseInfo) continue;
    if (!_hasContent(section)) continue;
    if (pageBreakBefore.contains(section.id)) {
      body.write('<w:p><w:r><w:br w:type="page"/></w:r></w:p>');
    }
    body.write(
      para(
        section.title,
        size: titleHalf,
        bold: true,
        color: accent,
        before: 160,
        after: 100,
        borderColor: accent,
      ),
    );
    switch (section.kind) {
      case SectionKind.jobIntention:
        final List<String> values = <String>[];
        void add(String label, String key) {
          final String value = section.field(key).trim();
          if (value.isNotEmpty) values.add('$label：$value');
        }

        add('意向岗位', 'position');
        add('意向城市', 'city');
        add('期望薪资', 'salary');
        add('求职状态', 'status');
        add('求职类型', 'type');
        body.write(para(values.join('    '), size: bodyHalf, color: textColor));
        break;
      case SectionKind.hobbies:
      case SectionKind.selfEvaluation:
      case SectionKind.custom:
        paragraphs(section.content, size: bodyHalf, color: textColor);
        break;
      default:
        _writeEntries(
          section,
          body: body,
          para: para,
          twoPart: twoPart,
          bullets: bullets,
          bodyHalf: bodyHalf,
          muted: muted,
          textColor: textColor,
        );
        break;
    }
  }

  final String documentXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
      'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
      '<w:body>${body.toString()}'
      '<w:sectPr>'
      '<w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="$marginTwips" w:right="$marginTwips" w:bottom="$marginTwips" w:left="$marginTwips" w:header="708" w:footer="708" w:gutter="0"/>'
      '</w:sectPr>'
      '</w:body></w:document>';

  final String contentTypes =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Default Extension="png" ContentType="image/png"/>'
      '<Default Extension="jpg" ContentType="image/jpeg"/>'
      '<Default Extension="jpeg" ContentType="image/jpeg"/>'
      '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
      '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
      '</Types>';

  const String rootRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
      '</Relationships>';

  final String documentRels =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '${photoBytes != null ? '<Relationship Id="rIdImage1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/image1.$photoExt"/>' : ''}'
      '</Relationships>';

  final String stylesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:docDefaults><w:rPrDefault><w:rPr>'
      '<w:rFonts w:ascii="$fontFamily" w:hAnsi="$fontFamily" w:eastAsia="$fontFamily"/>'
      '<w:sz w:val="$bodyHalf"/><w:szCs w:val="$bodyHalf"/>'
      '</w:rPr></w:rPrDefault></w:docDefaults>'
      '</w:styles>';

  final Archive archive = Archive();
  archive.add(ArchiveFile.string('[Content_Types].xml', contentTypes));
  archive.add(ArchiveFile.string('_rels/.rels', rootRels));
  archive.add(ArchiveFile.string('word/document.xml', documentXml));
  archive.add(ArchiveFile.string('word/_rels/document.xml.rels', documentRels));
  archive.add(ArchiveFile.string('word/styles.xml', stylesXml));
  if (photoBytes != null) {
    archive.add(ArchiveFile.bytes('word/media/image1.$photoExt', photoBytes));
  }
  return ZipEncoder().encodeBytes(archive);
}

typedef _ParaWriter = String Function(
  String text, {
  int size,
  bool bold,
  String color,
  bool center,
  bool bullet,
  int before,
  int after,
  String? borderColor,
});

typedef _TwoPartWriter = String Function(String left, String right, {int size});

void _writeEntries(
  ResumeSection section, {
  required StringBuffer body,
  required _ParaWriter para,
  required _TwoPartWriter twoPart,
  required void Function(String) bullets,
  required int bodyHalf,
  required String muted,
  required String textColor,
}) {
  for (final Map<String, dynamic> item in section.items) {
    final String date = itemDate(item);
    String title = '';
    String subtitle = '';
    switch (section.kind) {
      case SectionKind.education:
        title = (item['school'] as String?)?.trim() ?? '';
        subtitle = <String>[
          (item['major'] as String?)?.trim() ?? '',
          (item['degree'] as String?)?.trim() ?? '',
        ].where((value) => value.isNotEmpty).join(' · ');
        break;
      case SectionKind.work:
      case SectionKind.internship:
        title = (item['company'] as String?)?.trim() ?? '';
        subtitle = (item['position'] as String?)?.trim() ?? '';
        break;
      case SectionKind.project:
      case SectionKind.campus:
        title = (item['name'] as String?)?.trim() ?? '';
        subtitle = (item['role'] as String?)?.trim() ?? '';
        break;
      case SectionKind.skills:
        title = (item['name'] as String?)?.trim() ?? '';
        final String level = (item['level'] as String?)?.trim() ?? '';
        final String description =
            (item['description'] as String?)?.trim() ?? '';
        final String suffix = <String>[
          if (level.isNotEmpty) '（$level）',
          if (description.isNotEmpty) '：$description',
        ].join();
        body.write(
          para(
            '• $title$suffix',
            size: bodyHalf,
            color: textColor,
            bullet: true,
            after: 40,
          ),
        );
        continue;
      case SectionKind.awards:
        final String grade = (item['grade'] as String?)?.trim() ?? '';
        final String parts = <String>[
          if (date.isNotEmpty) date,
          (item['name'] as String?)?.trim() ?? '',
          if (grade.isNotEmpty) grade,
        ].where((value) => value.isNotEmpty).join(' · ');
        body.write(
          para(
            '• $parts',
            size: bodyHalf,
            color: textColor,
            bullet: true,
            after: 40,
          ),
        );
        continue;
      case SectionKind.works:
        title = (item['name'] as String?)?.trim() ?? '';
        final String link = (item['link'] as String?)?.trim() ?? '';
        if (link.isNotEmpty) subtitle = link;
        break;
      default:
        break;
    }
    if (title.isEmpty && subtitle.isEmpty) continue;
    body.write(twoPart(title, date, size: bodyHalf));
    if (subtitle.isNotEmpty) {
      body.write(para(subtitle, size: bodyHalf - 2, color: muted, after: 60));
    }
    final String description = (item['description'] as String?)?.trim() ?? '';
    if (description.isNotEmpty) {
      bullets(description);
    }
  }
}

bool _hasContent(ResumeSection section) {
  if (section.kind.isContent) return section.content.trim().isNotEmpty;
  if (section.kind.isList) return section.items.isNotEmpty;
  if (section.kind == SectionKind.jobIntention) {
    for (final String key in <String>[
      'position',
      'city',
      'salary',
      'status',
      'type',
    ]) {
      if (section.field(key).trim().isNotEmpty) return true;
    }
    return false;
  }
  return false;
}

String _hex(int argb) =>
    argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase();

String _escape(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
