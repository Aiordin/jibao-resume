import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/avatar_crop_data.dart';
import '../widgets/avatar_photo.dart';

/// 证件照裁剪页：可选比例，拖动 / 双指缩放调整构图。
class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({
    super.key,
    required this.imagePath,
    required this.name,
    this.initial = const AvatarCropData(),
  });

  final String imagePath;
  final String name;
  final AvatarCropData initial;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  static const List<double> _ratios = <double>[1.0, 3 / 4, 2 / 3, 4 / 3];

  late double _scale;
  late double _offsetX;
  late double _offsetY;
  late double _ratio;
  late double _startScale;
  double _boxWidth = 280;
  double _imageAspect = 3 / 4;
  int _pointers = 0;

  @override
  void initState() {
    super.initState();
    _scale = widget.initial.scale.clamp(1.0, 3.0).toDouble();
    _offsetX = widget.initial.offsetX.clamp(-2.0, 2.0).toDouble();
    _offsetY = widget.initial.offsetY.clamp(-2.0, 2.0).toDouble();
    _ratio = widget.initial.ratio.clamp(0.4, 2.5).toDouble();
    _startScale = _scale;
    _loadImageAspect();
  }

  Future<void> _loadImageAspect() async {
    try {
      final bytes = await File(widget.imagePath).readAsBytes();
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      final double aspect = frame.image.width / frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (mounted) setState(() => _imageAspect = aspect);
    } catch (_) {
      // 读取失败时按 3:4 处理，拖动仍可使用。
    }
  }

  AvatarCropData get _crop => AvatarCropData(
    scale: _scale,
    offsetX: _offsetX,
    offsetY: _offsetY,
    ratio: _ratio,
    borderRadius: widget.initial.borderRadius,
    borderWidth: widget.initial.borderWidth,
    borderColor: widget.initial.borderColor,
  );

  void _pan(Offset delta) {
    if (delta == Offset.zero) return;
    final double boxHeight = _boxWidth / _ratio;
    final double displayWidth =
        math.max(_boxWidth, boxHeight * _imageAspect) * _scale;
    final double displayHeight =
        math.max(boxHeight, _boxWidth / _imageAspect) * _scale;
    final double maxDx = math.max(0.0, (displayWidth - _boxWidth) / 2);
    final double maxDy = math.max(0.0, (displayHeight - boxHeight) / 2);
    setState(() {
      _offsetX =
          ((_offsetX * _boxWidth + delta.dx).clamp(-maxDx, maxDx) / _boxWidth)
              .toDouble();
      _offsetY =
          ((_offsetY * boxHeight + delta.dy).clamp(-maxDy, maxDy) / boxHeight)
              .toDouble();
    });
  }

  void _clampOffsets() {
    final double boxHeight = _boxWidth / _ratio;
    final double displayWidth =
        math.max(_boxWidth, boxHeight * _imageAspect) * _scale;
    final double displayHeight =
        math.max(boxHeight, _boxWidth / _imageAspect) * _scale;
    final double maxDx = math.max(0.0, (displayWidth - _boxWidth) / 2);
    final double maxDy = math.max(0.0, (displayHeight - boxHeight) / 2);
    _offsetX = ((_offsetX * _boxWidth).clamp(-maxDx, maxDx) / _boxWidth)
        .toDouble();
    _offsetY = ((_offsetY * boxHeight).clamp(-maxDy, maxDy) / boxHeight)
        .toDouble();
  }

  void _reset() {
    setState(() {
      _scale = 1;
      _offsetX = 0;
      _offsetY = 0;
    });
  }

  void _done() {
    Navigator.of(context).pop(_crop);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFF101318),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('裁剪照片'),
        actions: <Widget>[
          TextButton(
            onPressed: _done,
            child: const Text(
              '完成',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double maxWidth = constraints.maxWidth - 48;
                  final double maxHeight = constraints.maxHeight - 24;
                  final double byWidth = maxWidth;
                  final double byHeight = maxHeight * _ratio;
                  _boxWidth = byWidth < byHeight ? byWidth : byHeight;
                  _boxWidth = _boxWidth.clamp(120.0, 340.0).toDouble();
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Listener(
                          onPointerDown: (_) => _pointers++,
                          onPointerUp: (_) =>
                              _pointers = math.max(0, _pointers - 1),
                          onPointerCancel: (_) =>
                              _pointers = math.max(0, _pointers - 1),
                          onPointerMove: (event) {
                            if (_pointers <= 1) _pan(event.delta);
                          },
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onScaleStart: (_) => _startScale = _scale,
                            onScaleUpdate: (details) {
                              final double next = (_startScale * details.scale)
                                  .clamp(1.0, 3.0)
                                  .toDouble();
                              if ((next - _scale).abs() < 0.0001) return;
                              setState(() {
                                _scale = next;
                                _clampOffsets();
                              });
                            },
                            child: Stack(
                              children: <Widget>[
                                AvatarPhoto(
                                  path: widget.imagePath,
                                  name: widget.name,
                                  width: _boxWidth,
                                  crop: _crop,
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _CropGridPainter(
                                        color: Colors.white.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF1A1F27),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Text(
                        '比例',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          children: <Widget>[
                            for (final double value in _ratios)
                              ChoiceChip(
                                label: Text(
                                  value == 1.0
                                      ? '1:1'
                                      : value == 3 / 4
                                      ? '3:4'
                                      : value == 2 / 3
                                      ? '2:3'
                                      : '4:3',
                                ),
                                selected: (_ratio - value).abs() < 0.001,
                                onSelected: (_) =>
                                    setState(() => _ratio = value),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _slider(
                    label: '缩放',
                    value: _scale,
                    min: 1.0,
                    max: 3.0,
                    divisions: 20,
                    display: '${_scale.toStringAsFixed(1)}x',
                    onChanged: (value) => setState(() {
                      _scale = value;
                      _clampOffsets();
                    }),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _reset,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white70,
                            side: const BorderSide(color: Colors.white24),
                          ),
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('重置'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _done,
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                          ),
                          icon: const Icon(Icons.check),
                          label: const Text('使用这张照片'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String display,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(
            display,
            textAlign: TextAlign.end,
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _CropGridPainter extends CustomPainter {
  const _CropGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (int i = 1; i < 3; i++) {
      final double x = size.width * i / 3;
      final double y = size.height * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_CropGridPainter oldDelegate) =>
      oldDelegate.color != color;
}
