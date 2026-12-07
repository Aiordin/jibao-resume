import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/export_kind.dart';
import '../models/resume_models.dart';
import '../models/section_schema.dart';
import '../models/templates.dart';
import '../services/docx_service.dart';
import '../services/export_service.dart';
import '../services/markdown_service.dart';
import '../services/pagination.dart';
import '../state/app_state.dart';
import 'content_panel.dart';
import 'design_panel.dart';
import 'preview_panel.dart';
import 'section_editor_screen.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.doc, required this.state});

  final ResumeDoc doc;
  final AppState state;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final ResumeDoc _doc;
  final GlobalKey _previewKey = GlobalKey();
  final GlobalKey _sheetLayoutKey = GlobalKey();
  final Map<String, GlobalKey> _sectionKeys = <String, GlobalKey>{};
  bool _busy = false;

  GlobalKey _keyFor(ResumeSection section) {
    return _sectionKeys.putIfAbsent(section.id, () => GlobalKey());
  }

  @override
  void initState() {
    super.initState();
    _doc = widget.doc;
    _tabController = TabController(length: 3, vsync: this);
    for (final ResumeSection section in _doc.sections) {
      _keyFor(section);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _changed() {
    widget.state.touch(_doc);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final template = templateById(_doc.templateId);
    return PopScope<Object?>(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) widget.state.flush();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _doc.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${template?.name ?? '自由编辑'} · 自动保存',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          actions: <Widget>[
            IconButton(
              tooltip: '导出',
              onPressed: _busy ? null : _showExportSheet,
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.file_upload_outlined),
            ),
            PopupMenuButton<String>(
              tooltip: '更多',
              onSelected: _onMenu,
              itemBuilder: (context) => const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'rename',
                  child: ListTile(
                    leading: Icon(Icons.drive_file_rename_outline),
                    title: Text('重命名'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'duplicate',
                  child: ListTile(
                    leading: Icon(Icons.copy_all_outlined),
                    title: Text('复制一份'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuDivider(),
                PopupMenuItem<String>(
                  value: 'clear',
                  child: ListTile(
                    leading: Icon(Icons.cleaning_services_outlined),
                    title: Text('清空内容'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('删除简历'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: const <Tab>[
              Tab(icon: Icon(Icons.edit_note, size: 22), text: '内容'),
              Tab(icon: Icon(Icons.palette_outlined, size: 20), text: '设计'),
              Tab(icon: Icon(Icons.visibility_outlined, size: 20), text: '预览'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: <Widget>[
            ContentPanel(
              doc: _doc,
              onChanged: _changed,
              onAddSection: _addSection,
              onEditSection: _editSection,
            ),
            DesignPanel(doc: _doc, onChanged: _changed),
            PreviewPanel(
              doc: _doc,
              boundaryKey: _previewKey,
              sheetLayoutKey: _sheetLayoutKey,
              sectionKeys: _sectionKeys,
              onExport: _export,
              busy: _busy,
            ),
          ],
        ),
      ),
    );
  }

  void _addSection(SectionKind kind) {
    final section = ResumeSection(
      kind: kind,
      title: kind.label,
      side: defaultSideFor(_doc.theme.layout, kind),
      data: emptySectionData(kind),
    );
    _doc.sections.add(section);
    _keyFor(section);
    _changed();
    _editSection(_doc.sections.length - 1);
  }

  Future<void> _editSection(int index) async {
    if (index < 0 || index >= _doc.sections.length) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => SectionEditorScreen(
          doc: _doc,
          index: index,
          state: widget.state,
          onChanged: _changed,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _showExportSheet() async {
    final ExportKind? kind = await showModalBottomSheet<ExportKind>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '导出简历',
                      style: Theme.of(sheetContext).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                for (final kind in ExportKind.values)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(sheetContext)
                          .colorScheme
                          .secondaryContainer,
                      child: Icon(kind.icon, size: 20),
                    ),
                    title: Text('导出 ${kind.label}'),
                    subtitle: Text(kind.description),
                    onTap: () => Navigator.of(sheetContext).pop(kind),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (kind != null && mounted) {
      await _export(kind);
    }
  }

  Future<void> _export(ExportKind kind) async {
    if (_busy) return;
    if (kind == ExportKind.word) {
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Word 导出（实验性）'),
          content: const Text(
            'Word 是流式文档，侧栏布局、背景图片等复杂版式无法完全还原；字号、颜色、照片与分页会尽量匹配预览。仍要导出吗？',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('继续导出'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (kind == ExportKind.json || kind == ExportKind.markdown) {
        final String content = kind == ExportKind.json
            ? _doc.toPrettyJson()
            : buildMarkdown(_doc);
        final String path = await ExportService.writeTempFile(
          '${ExportService.safeFileName(_doc.displayTitle)}.${kind.extension}',
          utf8.encode(content),
        );
        await widget.state.flush();
        await ExportService.shareFile(
          path,
          subject: _doc.displayTitle,
          text: '${_doc.displayTitle} · 鸡煲简历',
          mimeType: kind.mimeType,
        );
      } else if (kind == ExportKind.word) {
        await _ensurePreviewBuilt();
        final PagePlan plan = buildPagePlan(
          measureSectionSpans(_sheetLayoutKey, _sectionKeys, _doc.sections),
        );
        final Uint8List content = buildDocx(
          _doc,
          pageBreakBefore: plan.breakBefore,
        );
        final String path = await ExportService.writeTempFile(
          '${ExportService.safeFileName(_doc.displayTitle)}.${kind.extension}',
          content,
        );
        await widget.state.flush();
        await ExportService.shareFile(
          path,
          subject: _doc.displayTitle,
          text: '${_doc.displayTitle} · 鸡煲简历',
          mimeType: kind.mimeType,
        );
      } else {
        await _ensurePreviewBuilt();
        await _waitForBoundary();
        final ui.Image image = await ExportService.capture(_previewKey);
        final List<int> bytes;
        if (kind == ExportKind.pdf) {
          final PagePlan plan = buildPagePlan(
            measureSectionSpans(_sheetLayoutKey, _sectionKeys, _doc.sections),
          );
          bytes = await ExportService.pdfBytes(image, cuts: plan.cuts);
        } else {
          bytes = await ExportService.pngBytes(image);
        }
        image.dispose();
        final String path = await ExportService.writeTempFile(
          '${ExportService.safeFileName(_doc.displayTitle)}.${kind.extension}',
          bytes,
        );
        await widget.state.flush();
        await ExportService.shareFile(
          path,
          subject: _doc.displayTitle,
          text: '${_doc.displayTitle} · 鸡煲简历',
          mimeType: kind.mimeType,
        );
      }
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('导出失败：$error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ensurePreviewBuilt() async {
    if (_tabController.index != 2) {
      _tabController.animateTo(2);
    }
    await _waitForPreview();
    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 60));
  }

  Future<void> _waitForPreview() async {
    for (int i = 0; i < 30; i++) {
      if (_sheetLayoutKey.currentContext != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> _waitForBoundary() async {
    for (int i = 0; i < 30; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (_previewKey.currentContext != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
  }

  Future<void> _onMenu(String value) async {
    switch (value) {
      case 'rename':
        await _rename();
        break;
      case 'duplicate':
        _duplicate();
        break;
      case 'clear':
        await _clearContent();
        break;
      case 'delete':
        await _delete();
        break;
    }
  }

  Future<void> _rename() async {
    final TextEditingController controller = TextEditingController(
      text: _doc.title,
    );
    final String? name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('重命名简历'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(
            labelText: '简历名称',
            border: OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _doc.title = trimmed;
    _changed();
  }

  void _duplicate() {
    final copy = _doc.copy(
      id: ResumeDoc.newId(),
      title: '${_doc.displayTitle} 副本',
      touchTime: true,
    );
    widget.state.add(copy);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已复制一份简历，可在“我的简历”中查看')));
    }
  }

  Future<void> _clearContent() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空所有内容？'),
        content: const Text('会保留模块结构与主题设置，但所有文字和照片会被清空。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final section in _doc.sections) {
      section.data
        ..clear()
        ..addAll(emptySectionData(section.kind));
    }
    _changed();
  }

  Future<void> _delete() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除这份简历？'),
        content: Text('“${_doc.displayTitle}” 删除后无法恢复。'),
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
    widget.state.delete(_doc.id);
    await widget.state.flush();
    if (mounted) Navigator.of(context).pop();
  }
}
