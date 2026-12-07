import 'package:flutter/material.dart';

import '../models/export_kind.dart';
import '../models/resume_models.dart';
import '../widgets/resume_sheet.dart';

/// “预览”标签：按 A4 比例展示完整简历，并提供导出入口。
/// 内容超过一页时显示虚线分页提示；未超页不显示。
class PreviewPanel extends StatelessWidget {
  const PreviewPanel({
    super.key,
    required this.doc,
    required this.boundaryKey,
    required this.sheetLayoutKey,
    required this.sectionKeys,
    required this.onExport,
    required this.busy,
  });

  final ResumeDoc doc;
  final GlobalKey boundaryKey;
  final GlobalKey sheetLayoutKey;
  final Map<String, GlobalKey> sectionKeys;
  final ValueChanged<ExportKind> onExport;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: <Widget>[
        if (busy) const LinearProgressIndicator(minHeight: 2),
        SizedBox(
          height: 58,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: <Widget>[
                for (final kind in ExportKind.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                    child: FilledButton.tonalIcon(
                      onPressed: busy ? null : () => onExport(kind),
                      icon: Icon(kind.icon, size: 18),
                      label: Text('导出 ${kind.label}'),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            width: double.infinity,
            color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
            child: SingleChildScrollView(
              key: const PageStorageKey<String>('preview-panel-scroll'),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
              child: Column(
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.fitWidth,
                    child: Material(
                      color: Colors.white,
                      elevation: 7,
                      shadowColor: Colors.black.withValues(alpha: 0.25),
                      child: Stack(
                        children: <Widget>[
                          RepaintBoundary(
                            key: boundaryKey,
                            child: ResumeSheet(
                              doc: doc,
                              layoutKey: sheetLayoutKey,
                              sectionKeys: sectionKeys,
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _PageLinePainter(
                                  accent: doc.theme.accent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    busy ? '正在生成文件…' : 'A4 · 794 × 1123 · 超过一页会自动提示分页线',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 只在内容超过一页时绘制虚线分页提示（不进入导出截图）。
class _PageLinePainter extends CustomPainter {
  const _PageLinePainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height <= ResumeSheet.pageHeight + 0.5) return;
    final Paint linePaint = Paint()
      ..color = accent.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    final Paint background = Paint()
      ..color = Colors.white.withValues(alpha: 0.86);
    final TextStyle style = TextStyle(
      color: accent,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );
    for (
      double y = ResumeSheet.pageHeight;
      y < size.height;
      y += ResumeSheet.pageHeight
    ) {
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + 6).clamp(0.0, size.width).toDouble(), y),
          linePaint,
        );
        x += 11;
      }
      final int page = (y / ResumeSheet.pageHeight).round() + 1;
      final TextPainter painter = TextPainter(
        text: TextSpan(text: '第 $page 页', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final double left = size.width - painter.width - 26;
      final Rect rect = Rect.fromLTWH(
        left - 6,
        y + 8,
        painter.width + 12,
        painter.height + 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        background,
      );
      painter.paint(canvas, Offset(left, y + 10));
    }
  }

  @override
  bool shouldRepaint(_PageLinePainter oldDelegate) =>
      oldDelegate.accent != accent;
}
