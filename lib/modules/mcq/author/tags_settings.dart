import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/dialogs.dart';
import 'author_controller.dart';
import 'bank_editor.dart';
import 'bank_tree.dart';

/// The "Topics and skills" part of bank settings. Every change saves at once.
class TagsSettings extends ConsumerWidget {
  const TagsSettings({super.key, required this.bank});

  final Bank bank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final label = type.sm.copyWith(fontWeight: FontWeight.w600, color: c.text);
    Widget rows(List<TagDef> tags, {TagDef? parent, TagKind kind = TagKind.topic}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, t) in tags.indexed) ...[
          _row(context, ref, t, i, tags.length, kind: kind, inside: parent != null),
          if (t.children.isNotEmpty) rows(t.children, parent: t),
        ],
      ],
    );
    Widget add(TagKind kind) => FButton(
      variant: .outline,
      size: .sm,
      mainAxisSize: MainAxisSize.min,
      prefix: const Icon(FLucideIcons.plus),
      onPress: () => _add(context, ref, kind),
      child: Text(kind == TagKind.topic ? 'Add topic' : 'Add skill'),
    );
    return AreaBox(
      area: Area.slate,
      title: 'Topics and skills',
      children: [
        Text(
          'Learners use these to find questions. Changes here save straight away.',
          style: type.sm.copyWith(color: c.mutedText),
        ),
        const SizedBox(height: 12),
        Text('Topics', style: label),
        rows(bank.topics),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: add(TagKind.topic)),
        const SizedBox(height: 16),
        Text('Skills', style: label),
        rows(bank.skills, kind: TagKind.skill),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: add(TagKind.skill)),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    TagDef tag,
    int index,
    int count, {
    required TagKind kind,
    required bool inside,
  }) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final controller = ref.read(authorControllerProvider.notifier);
    void move(int to) => controller.apply((e) => e.moveTag(bank.folder, tag.id, to));
    return Padding(
      padding: EdgeInsets.only(left: inside ? 24 : 0),
      child: Row(
        children: [
          Expanded(
            child: Text(tag.title, style: type.md.copyWith(color: c.text)),
          ),
          if (tag.weight != null) ...[
            Text('Weight ${tag.weight}', style: type.sm.copyWith(color: c.mutedText)),
            const SizedBox(width: 16),
          ],
          Text(_questions(tagUses(bank, tag.id)), style: type.sm.copyWith(color: c.mutedText)),
          ActionsMenu(
            key: Key('tag-menu-${tag.id}'),
            label: '${tag.title} actions',
            actions: [
              ('Rename', () => _rename(context, ref, tag)),
              if (kind == TagKind.topic) ('Set weight', () => _weight(context, ref, tag)),
              if (kind == TagKind.topic && !inside) ('Add smaller topic', () => _add(context, ref, kind, parent: tag)),
              if (index > 0) ('Move up', () => move(index - 1)),
              if (index < count - 1) ('Move down', () => move(index + 1)),
              ('Delete', () => _delete(context, ref, tag)),
            ],
          ),
        ],
      ),
    );
  }

  static String _questions(int n) => n == 1 ? '1 question' : '$n questions';

  Future<void> _add(BuildContext context, WidgetRef ref, TagKind kind, {TagDef? parent}) async {
    final title = await askText(
      context,
      title: parent != null
          ? 'Add a smaller topic to ${parent.title}'
          : kind == TagKind.topic
          ? 'Add topic'
          : 'Add skill',
      label: kind == TagKind.topic ? 'Topic' : 'Skill',
    );
    if (title == null || !context.mounted) return;
    final old = oldTagCount(bank);
    if (old > 0) {
      final ok = await confirmDialog(
        context,
        title: 'Turn $old old ${old == 1 ? 'tag' : 'tags'} into labels?',
        body: "Learners won't see labels. Nothing is lost.",
        confirm: 'Turn into labels',
      );
      if (!ok) return;
    }
    await ref
        .read(authorControllerProvider.notifier)
        .apply((e) => e.addTag(bank.folder, kind, title, parentId: parent?.id));
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, TagDef tag) async {
    final title = await askText(context, title: 'Rename', label: 'Name', initial: tag.title);
    if (title == null) return;
    await ref.read(authorControllerProvider.notifier).apply((e) => e.renameTag(bank.folder, tag.id, title));
  }

  Future<void> _weight(BuildContext context, WidgetRef ref, TagDef tag) async {
    final text = await textDialog(
      context,
      title: 'Weight for ${tag.title}',
      body: 'How likely it is to be examined: 1 for rarely, up to 5 for most. Leave it empty for the usual 3.',
      hint: 'Weight',
      initial: tag.weight?.toString() ?? '',
      confirm: 'OK',
    );
    if (text == null || !context.mounted) return;
    final weight = int.tryParse(text);
    if (text.isNotEmpty && (weight == null || weight < 1 || weight > 5)) {
      showToast(context, 'A weight is a whole number from 1 to 5');
      return;
    }
    await ref
        .read(authorControllerProvider.notifier)
        .apply((e) => e.setTopicWeight(bank.folder, tag.id, text.isEmpty ? null : weight));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, TagDef tag) async {
    final uses = tagUses(bank, tag.id);
    final body = [
      if (uses > 0) 'It will be taken off ${_questions(uses)}.',
      if (tag.children.isNotEmpty) 'The smaller topics inside it will be deleted too.',
    ].join(' ');
    final ok = await confirmDialog(
      context,
      title: 'Delete "${tag.title}"?',
      body: body.isEmpty ? null : body,
      confirm: 'Delete',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(authorControllerProvider.notifier).apply((e) => e.deleteTag(bank.folder, tag.id));
  }
}
