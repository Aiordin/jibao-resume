import 'package:flutter/material.dart';

enum ExportKind { pdf, png, word, json, markdown }

extension ExportKindInfo on ExportKind {
  String get label {
    switch (this) {
      case ExportKind.pdf:
        return 'PDF';
      case ExportKind.png:
        return '长图';
      case ExportKind.word:
        return 'Word';
      case ExportKind.json:
        return 'JSON';
      case ExportKind.markdown:
        return 'Markdown';
    }
  }

  String get description {
    switch (this) {
      case ExportKind.pdf:
        return 'A4 多页，适合直接投递';
      case ExportKind.png:
        return '高清长图，适合聊天与社交分享';
      case ExportKind.word:
        return '实验性功能：可继续编辑，复杂版式可能与预览有差异';
      case ExportKind.json:
        return '完整数据，可备份或再次导入';
      case ExportKind.markdown:
        return '纯文本结构，便于继续润色';
    }
  }

  IconData get icon {
    switch (this) {
      case ExportKind.pdf:
        return Icons.picture_as_pdf_outlined;
      case ExportKind.png:
        return Icons.image_outlined;
      case ExportKind.word:
        return Icons.description_outlined;
      case ExportKind.json:
        return Icons.data_object;
      case ExportKind.markdown:
        return Icons.notes_outlined;
    }
  }

  String get extension {
    switch (this) {
      case ExportKind.pdf:
        return 'pdf';
      case ExportKind.png:
        return 'png';
      case ExportKind.word:
        return 'docx';
      case ExportKind.json:
        return 'json';
      case ExportKind.markdown:
        return 'md';
    }
  }

  String get mimeType {
    switch (this) {
      case ExportKind.pdf:
        return 'application/pdf';
      case ExportKind.png:
        return 'image/png';
      case ExportKind.word:
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case ExportKind.json:
        return 'application/json';
      case ExportKind.markdown:
        return 'text/markdown';
    }
  }
}
