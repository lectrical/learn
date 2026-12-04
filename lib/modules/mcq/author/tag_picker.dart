import 'package:bank_format/bank_format.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import 'bank_editor.dart';

/// The topics or skills on one question: what's on it, and a button to add
/// another from the bank's list.
class TagPicker extends StatelessWidget {
  const TagPicker({super.key, required this.bank, required this.kind, required this.selected, required this.onChanged});

  final Bank bank;
  final TagKind kind;

  /// Every tag on the question, of both kinds.
  final List<String> selected;
  final void Function(List<String>) onChanged;

  /// Whether [id] is shown here. Topics also shows any that aren't in the
  /// bank's lists, so they can be taken off.
  bool _shows(String id) {
    final isSkill = bank.skills.any((s) => s.id == id);
    return kind == TagKind.skill ? isSkill : !isSkill;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final isTopic = kind == TagKind.topic;
    final label = context.theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600, color: c.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(isTopic ? 'Topics' : 'Skills', style: label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in selected)
              if (_shows(id))
                FButton(
                  variant: .secondary,
                  size: .sm,
                  mainAxisSize: MainAxisSize.min,
                  semanticsLabel: 'Remove ${bank.tagById(id)?.title ?? id}',
                  onPress: () => onChanged([...selected]..remove(id)),
                  suffix: const Icon(FLucideIcons.x),
                  child: Text(bank.tagById(id)?.title ?? id),
                ),
            FButton(
              variant: .outline,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.plus),
              onPress: () async {
                final id = await pickTag(context, bank, kinds: {kind}, exclude: selected.toSet());
                if (id != null) onChanged([...selected, id]);
              },
              child: Text(isTopic ? 'Add topic' : 'Add skill'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Asks for one of the bank's topics or skills. A topic with smaller topics
/// is shown as a heading and can't be picked.
Future<String?> pickTag(
  BuildContext context,
  Bank bank, {
  Set<TagKind> kinds = const {TagKind.topic, TagKind.skill},
  Set<String> exclude = const {},
}) => showFDialog<String>(
  context: context,
  builder: (context, style, animation) {
    FItem item(TagDef t, {bool inside = false}) => FItem(
      title: Padding(
        padding: EdgeInsets.only(left: inside ? 18 : 0),
        child: Text(t.title),
      ),
      onPress: () => Navigator.pop(context, t.id),
    );
    final muted = TextStyle(color: context.colours.mutedText);
    return AppDialog(
      animation: animation,
      title: kinds.length > 1
          ? 'Add a tag'
          : kinds.single == TagKind.topic
          ? 'Choose a topic'
          : 'Choose a skill',
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 420),
        child: SingleChildScrollView(
          child: FItemGroup(
            children: [
              if (kinds.contains(TagKind.topic))
                for (final t in bank.topics)
                  if (t.children.isNotEmpty) ...[
                    FItem(title: Text(t.title, style: muted)),
                    for (final c in t.children)
                      if (!exclude.contains(c.id)) item(c, inside: true),
                  ] else if (!exclude.contains(t.id))
                    item(t),
              if (kinds.contains(TagKind.skill)) ...[
                if (kinds.length > 1 && bank.skills.isNotEmpty) FItem(title: Text('Skills', style: muted)),
                for (final s in bank.skills)
                  if (!exclude.contains(s.id)) item(s, inside: kinds.length > 1),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FButton(
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          onPress: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  },
);
