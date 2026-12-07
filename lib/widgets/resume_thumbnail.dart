import 'package:flutter/material.dart';

import '../models/resume_models.dart';

/// 模板 / 简历的缩略示意图，用色块表达版面结构。
class ResumeThumbnail extends StatelessWidget {
  const ResumeThumbnail({
    super.key,
    required this.theme,
    this.borderRadius = 12,
  });

  final ResumeTheme theme;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: 794 / 1123,
        child: CustomPaint(
          painter: _ThumbPainter(theme: theme),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  const _ThumbPainter({required this.theme});

  final ResumeTheme theme;

  static const double _w = 794;
  static const double _h = 1123;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / _w;
    canvas.save();
    canvas.scale(scale);

    final Paint background = Paint()..color = Colors.white;
    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), background);

    final bool hasSidebar = theme.layout.hasSidebar;
    final double sidebarWidth = hasSidebar ? 300 : 0;
    final bool sidebarLeft = theme.layout.sidebarOnLeft;

    void bar(double x, double y, double w, double h, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(h / 2),
        ),
        Paint()..color = color,
      );
    }

    final Color line = const Color(0xFFE3E5EA);
    final Color lineDark = const Color(0xFFF0F1F4);

    if (hasSidebar) {
      final double sx = sidebarLeft ? 0 : _w - sidebarWidth;
      canvas.drawRect(
        Rect.fromLTWH(sx, 0, sidebarWidth, _h),
        Paint()..color = theme.sidebarBg,
      );
      final Color white = Colors.white;
      final double pad = 40;
      final double x = sx + pad;
      canvas.drawCircle(
        Offset(x + 70, 130),
        70,
        Paint()..color = white.withValues(alpha: 0.22),
      );
      bar(x + 10, 230, 120, 18, white.withValues(alpha: 0.9));
      bar(x, 266, 150, 10, white.withValues(alpha: 0.45));
      for (int i = 0; i < 4; i++) {
        bar(x, 320 + i * 28.0, 180 - i * 20.0, 9, white.withValues(alpha: 0.4));
      }
      for (int s = 0; s < 2; s++) {
        bar(x, 480 + s * 190.0, 90, 13, white.withValues(alpha: 0.85));
        for (int i = 0; i < 3; i++) {
          bar(
            x,
            508 + s * 190.0 + i * 22.0,
            170 - i * 25.0,
            8,
            white.withValues(alpha: 0.35),
          );
        }
      }
    }

    final double contentX = hasSidebar && sidebarLeft ? sidebarWidth + 46 : 46;
    final double contentW = hasSidebar ? _w - sidebarWidth - 92 : _w - 92;

    bar(contentX, 60, 240, 30, theme.textColor.withValues(alpha: 0.85));
    bar(contentX, 104, 150, 13, theme.accent.withValues(alpha: 0.9));
    bar(contentX, 136, contentW * 0.7, 8, line);
    bar(contentX, 156, contentW * 0.55, 8, line);

    double y = 210;
    for (int s = 0; s < 3; s++) {
      bar(contentX, y, 4, 16, theme.accent);
      bar(
        contentX + 12,
        y + 2,
        110,
        12,
        theme.textColor.withValues(alpha: 0.75),
      );
      y += 42;
      for (int i = 0; i < 3; i++) {
        bar(contentX, y, 180, 9, line);
        bar(contentX + 190, y - 1, 80, 7, lineDark);
        y += 20;
      }
      y += 44;
    }

    bar(contentX, y, 4, 16, theme.accent);
    bar(contentX + 12, y + 2, 90, 12, theme.textColor.withValues(alpha: 0.75));
    for (int i = 0; i < 2; i++) {
      bar(contentX, y + 36 + i * 22.0, contentW * 0.8, 9, line);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbPainter oldDelegate) =>
      oldDelegate.theme.accent != theme.accent ||
      oldDelegate.theme.sidebarBg != theme.sidebarBg ||
      oldDelegate.theme.layout != theme.layout ||
      oldDelegate.theme.textColor != theme.textColor;
}
