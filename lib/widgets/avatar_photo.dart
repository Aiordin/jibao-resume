import 'dart:io';

import 'package:flutter/material.dart';

import '../models/avatar_crop_data.dart';

/// 证件照比例（3:4）头像，按裁剪参数缩放与偏移。
class AvatarPhoto extends StatelessWidget {
  const AvatarPhoto({
    super.key,
    required this.path,
    required this.name,
    required this.width,
    this.crop = const AvatarCropData(),
    this.borderRadius,
    this.placeholderColor,
    this.placeholderTextColor,
  });

  final String path;
  final String name;
  final double width;
  final AvatarCropData crop;
  final double? borderRadius;
  final Color? placeholderColor;
  final Color? placeholderTextColor;

  static const double aspectRatio = 3 / 4;

  /// 当前裁剪比例（宽/高）。
  double get ratio => crop.ratio.clamp(0.4, 2.5).toDouble();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final double height = width / ratio;
    final String initial = name.trim().isEmpty
        ? '简'
        : name.trim().substring(0, 1);
    final Widget placeholder = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      color: placeholderColor ?? scheme.primaryContainer,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: width * 0.36,
          fontWeight: FontWeight.w700,
          color: placeholderTextColor ?? scheme.onPrimaryContainer,
        ),
      ),
    );

    final bool hasFile = path.trim().isNotEmpty && File(path).existsSync();
    final Widget image = hasFile
        ? Transform.translate(
            offset: Offset(crop.offsetX * width, crop.offsetY * height),
            child: Transform.scale(
              scale: crop.scale.clamp(1.0, 3.0).toDouble(),
              child: Image.file(
                File(path),
                width: width,
                height: height,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder,
              ),
            ),
          )
        : placeholder;

    final double radius = (borderRadius ?? crop.borderRadius)
        .clamp(0.0, 60.0)
        .toDouble();
    final double borderWidth = crop.borderWidth.clamp(0.0, 8.0).toDouble();
    Widget content = SizedBox(width: width, height: height, child: image);
    if (borderWidth > 0) {
      content = Stack(
        children: <Widget>[
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: crop.borderColor,
                    width: borderWidth,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: content,
    );
  }
}
