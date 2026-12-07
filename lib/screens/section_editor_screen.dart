import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/avatar_crop_data.dart';
import '../models/resume_models.dart';
import '../models/section_schema.dart';
import '../state/app_state.dart';
import '../widgets/avatar_photo.dart';
import 'avatar_crop_screen.dart';
import 'item_editor_screen.dart';

class SectionEditorScreen extends StatefulWidget {
  const SectionEditorScreen({
    super.key,
    required this.doc,
    required this.index,
    required this.state,
    required this.onChanged,
  });

  final ResumeDoc doc;
  final int index;
  final AppState state;
  final VoidCallback onChanged;

  @override
  State<SectionEditorScreen> createState() => _SectionEditorScreenState();
}

class _SectionEditorScreenState extends State<SectionEditorScreen> {
  late ResumeSection _section;
  late final TextEditingController _titleController;
  final Map<String, TextEditingController> _fieldControllers =
      <String, TextEditingController>{};
  TextEditingController? _contentController;
  bool _pickBusy = false;

  @override
  void initState() {
    super.initState();
    _section = widget.doc.sections[widget.index];
    _titleController = TextEditingController(text: _section.title);
    final schema = schemaOf(_section.kind);
    for (final field in schema.fields) {
      _fieldControllers[field.key] = TextEditingController(
        text: _section.field(field.key),
      );
    }
    if (_section.kind.isContent) {
      _contentController = TextEditingController(text: _section.content);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (final controller in _fieldControllers.values) {
      controller.dispose();
    }
    _contentController?.dispose();
    super.dispose();
  }

  void _changedLocal() {
    widget.onChanged();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope<Object?>(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) widget.state.flush();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_section.title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          children: <Widget>[
            _card(
              child: TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: '模块标题',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  _section.title = value;
                  _changedLocal();
                },
              ),
            ),
            _sideSwitch(),
            if (_section.kind == SectionKind.baseInfo) _avatarCard(),
            if (_section.kind.isContent) _contentCard(),
            if (_section.kind.isSingle) ..._singleFieldCards(),
            if (_section.kind.isList) _itemsCard(),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _deleteSection,
              style: OutlinedButton.styleFrom(
                foregroundColor: scheme.error,
                side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('删除这个模块'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  Widget _sideSwitch() {
    if (!widget.doc.theme.layout.hasSidebar) return const SizedBox.shrink();
    if (_section.kind == SectionKind.baseInfo) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: SwitchListTile(
        value: _section.side,
        onChanged: (value) {
          setState(() => _section.side = value);
          widget.onChanged();
        },
        title: const Text('显示在侧栏'),
        subtitle: const Text('侧栏布局下生效，关闭后显示在主栏'),
        secondary: const Icon(Icons.view_sidebar_outlined),
      ),
    );
  }

  Widget _avatarCard() {
    final scheme = Theme.of(context).colorScheme;
    final String path = _section.field('avatar').trim();
    final bool hasAvatar = path.isNotEmpty && File(path).existsSync();
    final AvatarCropData crop = AvatarCropData.fromSection(_section);
    final String name = _section.field('name').trim();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AvatarPhoto(path: path, name: name, width: 64, crop: crop),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '个人照片',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          FilledButton.tonalIcon(
                            onPressed: _pickBusy ? null : _pickAvatar,
                            icon: _pickBusy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    hasAvatar
                                        ? Icons.photo_library_outlined
                                        : Icons.add_a_photo_outlined,
                                    size: 18,
                                  ),
                            label: Text(hasAvatar ? '更换照片' : '选择照片'),
                          ),
                          if (hasAvatar)
                            OutlinedButton.icon(
                              onPressed: _pickBusy ? null : _adjustAvatar,
                              icon: const Icon(Icons.crop, size: 18),
                              label: const Text('调整'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (hasAvatar) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _pickBusy
                    ? null
                    : () {
                        _section.setField('avatar', '');
                        _changedLocal();
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  minimumSize: const Size.fromHeight(42),
                  side: BorderSide(
                    color: scheme.error.withValues(alpha: 0.4),
                  ),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('移除照片'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _contentCard() {
    return _card(
      child: TextField(
        controller: _contentController,
        minLines: 6,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        decoration: InputDecoration(
          labelText: '内容',
          hintText: _section.kind == SectionKind.hobbies
              ? '例如：摄影、长跑、阅读'
              : '支持多行，每行会单独成段',
          border: const OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
        onChanged: (value) {
          _section.content = value;
          widget.onChanged();
        },
      ),
    );
  }

  List<Widget> _singleFieldCards() {
    final schema = schemaOf(_section.kind);
    return <Widget>[
      _card(
        child: Column(
          children: <Widget>[
            for (final field in schema.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _textField(field),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _textField(FieldSpec field, {TextEditingController? controller}) {
    final control = controller ?? _fieldControllers[field.key];
    return TextField(
      controller: control,
      minLines: field.multiline ? 3 : 1,
      maxLines: field.multiline ? null : 1,
      keyboardType: field.key == 'phone'
          ? TextInputType.phone
          : field.key == 'email'
          ? TextInputType.emailAddress
          : field.multiline
          ? TextInputType.multiline
          : TextInputType.text,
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
        _section.setField(field.key, value);
        widget.onChanged();
      },
    );
  }

  Widget _itemsCard() {
    final scheme = Theme.of(context).colorScheme;
    final items = _section.items;
    final schema = schemaOf(_section.kind);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '条目（${items.length}）',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '拖拽排序暂不支持，可用菜单上下移动',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '还没有内容，点击下方按钮添加。',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          for (int index = 0; index < items.length; index++)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: scheme.secondaryContainer,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
                title: Text(
                  itemSummary(_section, items[index]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_itemSubtitle(items[index], schema)),
                onTap: () => _editItem(index),
                trailing: PopupMenuButton<String>(
                  tooltip: '条目操作',
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) {
                    switch (value) {
                      case 'up':
                        _section.moveItem(index, index - 1);
                        _changedLocal();
                        break;
                      case 'down':
                        _section.moveItem(index, index + 1);
                        _changedLocal();
                        break;
                      case 'delete':
                        _section.removeItemAt(index);
                        _changedLocal();
                        break;
                    }
                  },
                  itemBuilder: (context) => const <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(value: 'up', child: Text('上移')),
                    PopupMenuItem<String>(value: 'down', child: Text('下移')),
                    PopupMenuItem<String>(value: 'delete', child: Text('删除')),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: _addItem,
            icon: const Icon(Icons.add),
            label: const Text('添加条目'),
          ),
        ],
      ),
    );
  }

  String _itemSubtitle(Map<String, dynamic> item, SectionSchema schema) {
    final parts = <String>[
      if (schema.summaryKey != null) '',
      for (final field in schema.itemFields)
        if (field.key != schema.summaryKey)
          (item[field.key] as String?)?.trim() ?? '',
    ].where((part) => part.isNotEmpty).toList();
    return parts.isEmpty ? '点击编辑' : parts.first;
  }

  Future<void> _addItem() async {
    _section.addItem();
    _changedLocal();
    await _editItem(_section.items.length - 1);
  }

  Future<void> _editItem(int index) async {
    final section = _section;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => ItemEditorScreen(
          section: section,
          index: index,
          onChanged: _changedLocal,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _pickDate(FieldSpec field) async {
    final controller = _fieldControllers[field.key];
    if (controller == null) return;
    DateTime initial = _parseYearMonth(controller.text) ?? DateTime.now();
    final DateTime now = DateTime.now();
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
    _section.setField(field.key, text);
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

  Future<void> _pickAvatar() async {
    setState(() => _pickBusy = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 92,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final String extension = picked.path.toLowerCase().endsWith('.png')
          ? 'png'
          : 'jpg';
      final path = await widget.state.saveAvatar(widget.doc, bytes, extension);
      if (!mounted) return;
      final AvatarCropData? crop = await Navigator.of(context)
          .push<AvatarCropData>(
            MaterialPageRoute<AvatarCropData>(
              builder: (context) => AvatarCropScreen(
                imagePath: path,
                name: _section.field('name'),
                initial: AvatarCropData.fromSection(_section),
              ),
            ),
          );
      if (crop == null) return;
      _section.setField('avatar', path);
      crop.applyTo(_section);
      _changedLocal();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('选择照片失败：$error')));
      }
    } finally {
      if (mounted) setState(() => _pickBusy = false);
    }
  }

  Future<void> _adjustAvatar() async {
    final String path = _section.field('avatar').trim();
    if (path.isEmpty) return;
    final AvatarCropData? crop = await Navigator.of(context)
        .push<AvatarCropData>(
          MaterialPageRoute<AvatarCropData>(
            builder: (context) => AvatarCropScreen(
              imagePath: path,
              name: _section.field('name'),
              initial: AvatarCropData.fromSection(_section),
            ),
          ),
        );
    if (crop == null || !mounted) return;
    crop.applyTo(_section);
    _changedLocal();
  }

  Future<void> _deleteSection() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除模块？'),
        content: Text('“${_section.title}” 中的所有内容会被删除。'),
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
    if (widget.index < widget.doc.sections.length) {
      widget.doc.sections.removeAt(widget.index);
    }
    widget.onChanged();
    if (mounted) Navigator.of(context).pop();
  }
}
