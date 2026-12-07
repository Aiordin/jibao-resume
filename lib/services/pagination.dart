import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../models/resume_models.dart';

/// 与预览 / PDF 一致的每页底部白边（逻辑像素）。
const double pageBottomMargin = 44;

/// A4 页面高度（逻辑像素）。
const double pageHeightLogical = 1123;

/// 一个模块在页面上的纵向区间。
class SectionSpan {
  const SectionSpan(this.id, this.top, this.bottom);

  final String id;
  final double top;
  final double bottom;
}

/// 分页方案：cuts 为每页内容起始 y（不含 0），breakBefore 为需要在页首断开的模块。
class PagePlan {
  const PagePlan({required this.cuts, required this.breakBefore});

  final List<double> cuts;
  final Set<String> breakBefore;

  int get pageCount => cuts.isEmpty ? 1 : cuts.length;
}

/// 依据模块实际高度计算分页点：优先在模块边界处断开，避免切断一行文字。
PagePlan buildPagePlan(
  List<SectionSpan> spans, {
  double pageHeight = pageHeightLogical,
  double bottomMargin = pageBottomMargin,
}) {
  final List<SectionSpan> sorted = List<SectionSpan>.of(spans)
    ..sort((a, b) => a.top.compareTo(b.top));
  final List<double> cuts = <double>[];
  final Set<String> breakBefore = <String>{};
  final double contentHeight = pageHeight - bottomMargin;
  double limit = contentHeight;
  for (final SectionSpan span in sorted) {
    if (span.bottom <= limit) continue;
    if (span.top >= limit) {
      cuts.add(span.top);
      breakBefore.add(span.id);
      limit = span.top + contentHeight;
      while (span.bottom > limit) {
        limit += contentHeight;
      }
      continue;
    }
    // 模块跨页且起点早已开始：在整页边界处切分。
    cuts.add(limit);
    limit += contentHeight;
    while (span.bottom > limit) {
      limit += contentHeight;
    }
  }
  return PagePlan(cuts: cuts, breakBefore: breakBefore);
}

/// 读取预览布局中每个可见模块的纵向区间。
List<SectionSpan> measureSectionSpans(
  GlobalKey sheetLayoutKey,
  Map<String, GlobalKey> sectionKeys,
  List<ResumeSection> sections,
) {
  final RenderObject? sheetObject = sheetLayoutKey.currentContext
      ?.findRenderObject();
  if (sheetObject is! RenderBox || !sheetObject.hasSize) {
    return const <SectionSpan>[];
  }
  final RenderBox sheetBox = sheetObject;
  final List<SectionSpan> spans = <SectionSpan>[];
  for (final ResumeSection section in sections) {
    if (!section.visible) continue;
    final GlobalKey? key = sectionKeys[section.id];
    final RenderObject? object = key?.currentContext?.findRenderObject();
    if (object is! RenderBox || !object.hasSize) continue;
    final double top = sheetBox
        .globalToLocal(object.localToGlobal(Offset.zero))
        .dy;
    spans.add(SectionSpan(section.id, top, top + object.size.height));
  }
  return spans;
}
