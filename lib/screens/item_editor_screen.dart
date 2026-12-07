import 'package:flutter/material.dart';

import '../models/resume_models.dart';
import '../models/section_schema.dart';

class ItemEditorScreen extends StatefulWidget {
  const ItemEditorScreen({
    super.key,
    required this.section,
    required this.index,
    required this.onChanged,
  });

  final ResumeSection section;
  final int index;
  final VoidCallback onChanged;

  @override
  State<ItemEditorScreen> createState() => _ItemEditorScreenState();
}

class _ItemEditorScreenState extends State<ItemEditorScreen> {
  late final Map<String, dynamic> _item;
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  late final SectionSchema _schema;

  @override
  void initState() {
    super.initState();
    _schema = schemaOf(widget.section.kind);
    _item = widget.section.itemAt(widget.index);
    for (final field in _schema.itemFields) {
      _controllers[field.key] = TextEditingController(
        text: (itemValue(field.key)).trim(),
      );
    }
  }

  String itemValue(String key) {
    final value = _item[key];
    return value is String ? value : '';
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('编辑 · ${widget.section.title}'),
        actions: <Widget>[
          IconButton(
            tooltip: '删除条目',
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: <Widget>[
          Text(
            '填写完成后返回，内容会自动保存。',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          for (final field in _schema.itemFields)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _controllers[field.key],
                minLines: field.multiline ? 3 : 1,
                maxLines: field.multiline ? null : 1,
                keyboardType: field.multiline
                    ? TextInputType.multiline
                    : (field.key == 'link'
                          ? TextInputType.url
                          : TextInputType.text),
                decoration: InputDecoration(
                  labelText: field.label,
                  hintText: field.hint,
                  border: const OutlineInputBorder(),
                  alignLabelWithHint: field.multiline,
                  suffixIcon: field.date
                      ? IconButton(
                          tooltip: '选择日期',
                          icon: const Icon(Icons.event_outlined),
                          onPressed: () => _pickDate(field),
                        )
                      : null,
                ),
                onChanged: (value) {
                  _item[field.key] = value;
                  widget.onChanged();
                },
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _delete,
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('删除这条内容'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(FieldSpec field) async {
    final controller = _controllers[field.key];
    if (controller == null) return;
    final DateTime now = DateTime.now();
    DateTime initial = _parseYearMonth(controller.text) ?? now;
    if (initial.isBefore(DateTime(1950))) initial = now;
    if (initial.isAfter(DateTime(now.year + 10))) initial = now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: '选择${field.label}',
    );
    if (picked == null) return;
    final text = '${picked.year}.${picked.month.toString().padLeft(2, '0')}';
    controller.text = text;
    _item[field.key] = text;
    widget.onChanged();
  }

  DateTime? _parseYearMonth(String value) {
    final match = RegExp(r'(\d{4})\D+(\d{1,2})').firstMatch(value);
    if (match != null) {
      final year = int.tryParse(match.group(1)!);
      final month = int.tryParse(match.group(2)!);
      if (year != null && month != null && month >= 1 && month <= 12) {
        return DateTime(year, month);
      }
    }
    final year = int.tryParse(value.trim());
    if (year != null) return DateTime(year);
    return null;
  }

  Future<void> _delete() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除这条内容？'),
        content: const Text('删除后无法恢复。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    widget.section.removeItemAt(widget.index);
    widget.onChanged();
    if (mounted) Navigator.of(context).pop();
  }
}
