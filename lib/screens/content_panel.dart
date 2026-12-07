import 'package:flutter/material.dart';

import '../models/resume_models.dart';

/// “内容”标签：模块排序、显隐、进入编辑、添加模块。
class ContentPanel extends StatelessWidget {
  const ContentPanel({
    super.key,
    required this.doc,
    required this.onChanged,
    required this.onAddSection,
    required this.onEditSection,
  });

  final ResumeDoc doc;
  final VoidCallback onChanged;
  final ValueChanged<SectionKind> onAddSection;
  final ValueChanged<int> onEditSection;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Expanded(
          child: doc.sections.isEmpty
              ? _EmptySections(onAdd: () => _showAddSheet(context))
              : ReorderableListView.builder(
                  key: const PageStorageKey<String>('content-panel-list'),
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  itemCount: doc.sections.length,
                  onReorder: (oldIndex, newIndex) {
                    int target = newIndex;
                    if (target > oldIndex) target -= 1;
                    final section = doc.sections.removeAt(oldIndex);
                    doc.sections.insert(target, section);
                    onChanged();
                  },
                  itemBuilder: (context, index) {
                    final section = doc.sections[index];
                    return _SectionTile(
                      key: ValueKey<String>(section.id),
                      section: section,
                      index: index,
                      showSide: doc.theme.layout.hasSidebar,
                      onChanged: onChanged,
                      onEdit: () => onEditSection(index),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () => _showAddSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('添加模块'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddSheet(BuildContext context) {
    final Set<SectionKind> existing = doc.sections
        .map((section) => section.kind)
        .toSet();
    final List<SectionKind> available = SectionKind.values
        .where((kind) => kind == SectionKind.custom || !existing.contains(kind))
        .toList();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '添加模块',
                  style: Theme.of(sheetContext).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '已有模块不会重复出现，自定义模块可添加多个。',
                  style: Theme.of(sheetContext).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    for (final kind in available)
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onAddSection(kind);
                        },
                        icon: Icon(kind.icon, size: 18),
                        label: Text(kind.label),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({
    super.key,
    required this.section,
    required this.index,
    required this.showSide,
    required this.onChanged,
    required this.onEdit,
  });

  final ResumeSection section;
  final int index;
  final bool showSide;
  final VoidCallback onChanged;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sideLabel = showSide && section.kind != SectionKind.baseInfo
        ? '${section.side ? '侧栏' : '主栏'} · '
        : '';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: section.visible
          ? scheme.surfaceContainerLow
          : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: ListTile(
        onTap: onEdit,
        contentPadding: const EdgeInsets.only(left: 4, right: 8),
        leading: ReorderableDragStartListener(
          index: index,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Icon(Icons.drag_indicator, color: scheme.onSurfaceVariant),
          ),
        ),
        title: Text(
          section.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: section.visible ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
        subtitle: Text(
          '$sideLabel${_summary(section)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: section.visible ? '在简历中隐藏' : '在简历中显示',
              icon: Icon(
                section.visible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () {
                section.visible = !section.visible;
                onChanged();
              },
            ),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant, size: 20),
          ],
        ),
      ),
    );
  }

  String _summary(ResumeSection section) {
    switch (section.kind) {
      case SectionKind.baseInfo:
        final name = section.field('name').trim();
        return name.isEmpty ? '未填写姓名' : name;
      case SectionKind.jobIntention:
        final position = section.field('position').trim();
        return position.isEmpty ? '未填写意向岗位' : position;
      case SectionKind.hobbies:
      case SectionKind.selfEvaluation:
      case SectionKind.custom:
        final content = section.content.trim().replaceAll('\n', ' ');
        return content.isEmpty ? '未填写内容' : content;
      default:
        final count = section.items.length;
        return count == 0 ? '暂无条目' : '$count 条内容';
    }
  }
}

class _EmptySections extends StatelessWidget {
  const _EmptySections({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.widgets_outlined, size: 56, color: scheme.primary),
            const SizedBox(height: 12),
            Text(
              '还没有模块',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '添加“基础信息”“工作经历”等模块，开始填写简历。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('添加模块'),
            ),
          ],
        ),
      ),
    );
  }
}
