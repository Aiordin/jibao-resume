import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'pagination.dart';

/// 导出：把预览区渲染成高清图片，再生成 PNG / 多页 PDF 并调用系统分享。
class ExportService {
  /// A4 在 96 DPI 下的逻辑尺寸。
  static const double a4Width = 794;
  static const double a4Height = 1123;

  /// 渲染预览组件为位图，自动控制分辨率，避免超大内存占用。
  static Future<ui.Image> capture(GlobalKey boundaryKey) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('预览尚未准备好，请稍后重试');
    }
    final size = renderObject.size;
    double ratio = 2.5;
    const double maxPixels = 30e6;
    final double area = size.width * size.height;
    if (area > 0) {
      final double maxRatio = math.sqrt(maxPixels / area);
      ratio = math.min(ratio, maxRatio).toDouble();
    }
    ratio = ratio.clamp(1.1, 3.0).toDouble();
    return renderObject.toImage(pixelRatio: ratio);
  }

  static Future<Uint8List> pngBytes(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('生成图片失败');
    }
    return data.buffer.asUint8List();
  }

  /// 把整张长图按分页方案切分成多页，再生成 PDF。
  /// [cuts] 为每页内容起始 y（逻辑像素）；每页底部保留与预览一致的白边，
  /// 源切片按宽度等比缩放，避免纵向拉伸。
  static Future<Uint8List> pdfBytes(
    ui.Image image, {
    List<double>? cuts,
  }) async {
    final doc = pw.Document();
    final double scale = image.width / a4Width;
    final int pagePixelHeight = (image.width * a4Height / a4Width).round();
    final int bottomMarginPx = math.max(1, (pageBottomMargin * scale).round());
    final int contentPixelHeight = math.max(
      1,
      pagePixelHeight - bottomMarginPx,
    );
    final double logicalHeight = image.height / scale;

    final List<double> effective = <double>[];
    if (cuts != null) {
      for (final double cut in cuts) {
        if (cut > 0 && cut < logicalHeight - 1) effective.add(cut);
      }
      effective.sort();
    }

    final List<(double, double)> segments = <(double, double)>[];
    if (effective.isEmpty) {
      if (logicalHeight <= a4Height) {
        segments.add((0, logicalHeight));
      } else {
        final double step = contentPixelHeight / scale;
        for (double top = 0; top < logicalHeight - 0.5; top += step) {
          segments.add((top, math.min(logicalHeight, top + step)));
        }
      }
    } else {
      double start = 0;
      for (final double cut in effective) {
        segments.add((start, cut));
        start = cut;
      }
      segments.add((start, logicalHeight));
    }

    for (final (double segStart, double segEnd) in segments) {
      final int srcTop = (segStart * scale).round();
      final int segPx = math.min(
        contentPixelHeight,
        math.max(1, ((segEnd - segStart) * scale).round()),
      );
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final ui.Canvas canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Rect.fromLTWH(
          0,
          0,
          image.width.toDouble(),
          pagePixelHeight.toDouble(),
        ),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
      canvas.drawImageRect(
        image,
        ui.Rect.fromLTWH(
          0,
          srcTop.toDouble(),
          image.width.toDouble(),
          segPx.toDouble(),
        ),
        ui.Rect.fromLTWH(0, 0, image.width.toDouble(), segPx.toDouble()),
        ui.Paint(),
      );
      final ui.Picture picture = recorder.endRecording();
      final ui.Image pageImage = await picture.toImage(
        image.width,
        pagePixelHeight,
      );
      final ByteData? data = await pageImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      picture.dispose();
      pageImage.dispose();
      if (data == null) continue;
      final Uint8List bytes = data.buffer.asUint8List();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (pw.Context context) =>
              pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.fill),
        ),
      );
    }
    return doc.save();
  }

  static String safeFileName(String input, {String fallback = '简历'}) {
    final cleaned = input
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  static Future<String> writeTempFile(String fileName, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static Future<void> shareFile(
    String path, {
    String? subject,
    String? text,
    String? mimeType,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(path, mimeType: mimeType)],
        subject: subject,
        text: text,
      ),
    );
  }
}
