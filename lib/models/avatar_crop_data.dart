import 'package:flutter/material.dart';

import 'resume_models.dart';

/// 证件照裁剪参数：缩放、平移（相对画框尺寸）、比例。
class AvatarCropData {
  const AvatarCropData({
    this.scale = 1.0,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.ratio = 3 / 4,
    this.borderRadius = 12,
    this.borderWidth = 0,
    this.borderColor = const Color(0xFFBDBDBD),
  });

  final double scale;
  final double offsetX;
  final double offsetY;

  /// 裁剪比例：宽 / 高，如 3/4 表示证件照。
  final double ratio;

  /// 照片圆角与边框样式。
  final double borderRadius;
  final double borderWidth;
  final Color borderColor;

  static double _readNumber(
    ResumeSection section,
    String key,
    double fallback,
  ) {
    final Object? value = section.data[key];
    if (value is num) return value.toDouble();
    return fallback;
  }

  static AvatarCropData fromSection(ResumeSection section) {
    return AvatarCropData(
      scale: _readNumber(
        section,
        'avatarScale',
        1.0,
      ).clamp(1.0, 3.0).toDouble(),
      offsetX: _readNumber(
        section,
        'avatarPanX',
        0.0,
      ).clamp(-2.0, 2.0).toDouble(),
      offsetY: _readNumber(
        section,
        'avatarPanY',
        0.0,
      ).clamp(-2.0, 2.0).toDouble(),
      ratio: _readNumber(
        section,
        'avatarRatio',
        3 / 4,
      ).clamp(0.4, 2.5).toDouble(),
      borderRadius: _readNumber(
        section,
        'avatarRadius',
        12,
      ).clamp(0.0, 60.0).toDouble(),
      borderWidth: _readNumber(
        section,
        'avatarBorderWidth',
        0,
      ).clamp(0.0, 8.0).toDouble(),
      borderColor: Color(
        (section.data['avatarBorderColor'] as num?)?.toInt() ?? 0xFFBDBDBD,
      ),
    );
  }

  void applyTo(ResumeSection section) {
    section.data['avatarScale'] = scale;
    section.data['avatarPanX'] = offsetX;
    section.data['avatarPanY'] = offsetY;
    section.data['avatarRatio'] = ratio;
    section.data['avatarRadius'] = borderRadius;
    section.data['avatarBorderWidth'] = borderWidth;
    section.data['avatarBorderColor'] = borderColor.toARGB32();
  }

  AvatarCropData copyWith({
    double? scale,
    double? offsetX,
    double? offsetY,
    double? ratio,
    double? borderRadius,
    double? borderWidth,
    Color? borderColor,
  }) {
    return AvatarCropData(
      scale: scale ?? this.scale,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
      ratio: ratio ?? this.ratio,
      borderRadius: borderRadius ?? this.borderRadius,
      borderWidth: borderWidth ?? this.borderWidth,
      borderColor: borderColor ?? this.borderColor,
    );
  }
}
