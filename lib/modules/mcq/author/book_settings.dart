import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import 'author_controller.dart';

/// The book outline part of bank settings: the Parts, chapters and sections
/// learners choose between, and which places get mixed up. Each row is one
/// place; rows are indented by level and saved in book order, each under its
/// chapter or Part when that is in the outline too.
class BookSettings extends ConsumerStatefulWidget {
  const BookSettings({super.key, required this.bank});

  final Bank bank;

  @override
  ConsumerState<BookSettings> createState() => _BookSettingsState();
}

class _BookRow {
  _BookRow(BookEntry e)
    : id = TextEditingController(text: e.id),
      title = TextEditingController(text: e.title),
      confused = TextEditingController(text: e.confusedWith.join(', '));

  final TextEditingController id;
  final TextEditingController title;
  final TextEditingController confused;

  List<String> get confusedIds => _ids(confused.text);

  void dispose() {
    id.dispose();
    title.dispose();
    confused.dispose();
  }
}

List<String> _ids(String text) => [
  for (final s in text.split(','))
    if (s.trim().isNotEmpty) s.trim(),
];

List<BookEntry> _flat(List<BookEntry> entries) => [
  for (final e in entries) ...[e, ..._flat(e.children)],
];

class _BookSettingsState extends ConsumerState<BookSettings> {
  late final _rows = [for (final e in _flat(widget.bank.book)) _BookRow(e)];

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  List<String> _problems() {
    final ids = [for (final r in _rows) r.id.text.trim()];
    return [
      for (final (i, r) in _rows.indexed) ...[
        if (placeFromId(ids[i]) == null) 'Not a place in the book: ${ids[i]}',
        if (ids.indexOf(ids[i]) != i) 'Listed twice: ${ids[i]}',
        if (r.title.text.trim().isEmpty) 'No title for ${ids[i]}',
        for (final c in r.confusedIds)
          if (!ids.contains(c)) 'Confused with a place not in the outline: $c',
      ],
    ];
  }

  /// The rows as an outline: in book order, each under the nearest place above it.
  List<BookEntry> _outline() {
    final entries = [
      for (final r in _rows)
        BookEntry(id: r.id.text.trim(), title: r.title.text.trim(), confusedWith: r.confusedIds),
    ]..sort((a, b) => _bookOrder(a.id).compareTo(_bookOrder(b.id)));
    final byId = {for (final e in entries) e.id: e};
    String? parentOf(String id) {
      final p = placeFromId(id)!;
      for (final up in [if (p.section != null) p.chapter, p.part]) {
        if (up != null && up != id && byId.containsKey(up)) return up;
      }
      return null;
    }

    BookEntry build(BookEntry e) => BookEntry(
      id: e.id,
      title: e.title,
      confusedWith: e.confusedWith,
      children: [
        for (final child in entries)
          if (parentOf(child.id) == e.id) build(child),
      ],
    );
    return [
      for (final e in entries)
        if (parentOf(e.id) == null) build(e),
    ];
  }

  /// How far in a place sits: a Part 0, a chapter 1, a section 2. Part 7's
  /// sections stand in as chapters, so they sit at 1.
  static int _level(String id) {
    final p = placeFromId(id);
    return p == null ? 0 : (p.section != null ? 2 : (p.chapter != null ? 1 : 0));
  }

  /// Sorts "4" before "41" before "411" before "42".
  static String _bookOrder(String id) => id.padRight(3, ' ');

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final problems = _problems();
    return AreaBox(
      area: Area.pink,
      title: 'Book outline',
      children: [
        Text(
          'The places learners choose between: a Part (4), chapter (41) or section (411; in Part 7, 701). '
          '"Confused with" lists places that get mixed up with this one, separated by commas.',
          style: type.sm.copyWith(color: c.mutedText),
        ),
        const SizedBox(height: 8),
        for (final (i, r) in _rows.indexed)
          Padding(
            padding: EdgeInsets.only(left: 20.0 * _level(r.id.text.trim()), bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 90,
                  child: FTextField(key: Key('book-id-$i'), hint: 'Id', control: _field(r.id)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: FTextField(key: Key('book-title-$i'), hint: 'Title', control: _field(r.title)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: FTextField(key: Key('book-confused-$i'), hint: 'Confused with', control: _field(r.confused)),
                ),
                FButton.icon(
                  key: Key('remove-place-$i'),
                  variant: .ghost,
                  semanticsLabel: 'Remove ${r.id.text}',
                  onPress: () => setState(() => _rows.removeAt(i).dispose()),
                  child: const Icon(FLucideIcons.trash2),
                ),
              ],
            ),
          ),
        for (final p in problems) Text(p, style: type.sm.copyWith(color: c.wrongText)),
        const SizedBox(height: 8),
        Row(children: [
          FButton(
            variant: .ghost,
            mainAxisSize: MainAxisSize.min,
            onPress: () => setState(() => _rows.add(_BookRow(const BookEntry(id: '', title: '')))),
            prefix: const Icon(FLucideIcons.plus),
            child: const Text('Add place'),
          ),
          const SizedBox(width: 8),
          FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: problems.isNotEmpty ? null : _save,
            child: const Text('Save outline'),
          ),
        ]),
      ],
    );
  }

  FTextFieldControl _field(TextEditingController c) => .managed(controller: c, onChange: (_) => setState(() {}));

  Future<void> _save() async {
    final outline = _outline();
    await ref.read(authorControllerProvider.notifier).apply((e) => e.saveBook(widget.bank.folder, outline));
    if (mounted) showToast(context, 'Outline saved');
  }
}

/// The guide part of bank settings: rules for telling places apart, each with
/// the places it is about. Learners read them in "How the book is laid out".
class GuideSettings extends ConsumerStatefulWidget {
  const GuideSettings({super.key, required this.bank});

  final Bank bank;

  @override
  ConsumerState<GuideSettings> createState() => _GuideSettingsState();
}

class _RuleRow {
  _RuleRow(GuideRule r)
    : title = TextEditingController(text: r.title),
      text = TextEditingController(text: r.text),
      places = TextEditingController(text: r.places.join(', '));

  final TextEditingController title;
  final TextEditingController text;
  final TextEditingController places;

  GuideRule get rule => GuideRule(title: title.text.trim(), text: text.text.trim(), places: _ids(places.text));

  void dispose() {
    title.dispose();
    text.dispose();
    places.dispose();
  }
}

class _GuideSettingsState extends ConsumerState<GuideSettings> {
  late final _rows = [for (final r in widget.bank.guide) _RuleRow(r)];

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  List<String> _problems() => [
    for (final (i, r) in _rows.indexed) ...[
      if (r.rule.title.isEmpty) 'Rule ${i + 1} has no title',
      if (r.rule.text.isEmpty) 'Rule ${i + 1} has no text',
      for (final p in r.rule.places)
        if (placeFromId(p) == null) 'Rule ${i + 1}: not a place in the book: $p',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final problems = _problems();
    FTextFieldControl field(TextEditingController t) => .managed(controller: t, onChange: (_) => setState(() {}));
    return AreaBox(
      area: Area.violet,
      title: 'Guide',
      children: [
        Text(
          'Rules for telling places apart, such as "Part 4 or Part 5?". Places are ids separated by commas.',
          style: type.sm.copyWith(color: c.mutedText),
        ),
        const SizedBox(height: 8),
        for (final (i, r) in _rows.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(child: FTextField(key: Key('guide-title-$i'), hint: 'Title', control: field(r.title))),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 160,
                    child: FTextField(key: Key('guide-places-$i'), hint: 'Places', control: field(r.places)),
                  ),
                  FButton.icon(
                    key: Key('remove-rule-$i'),
                    variant: .ghost,
                    semanticsLabel: 'Remove rule ${i + 1}',
                    onPress: () => setState(() => _rows.removeAt(i).dispose()),
                    child: const Icon(FLucideIcons.trash2),
                  ),
                ]),
                const SizedBox(height: 6),
                FTextField.multiline(key: Key('guide-text-$i'), hint: 'What to tell the learner', minLines: 2, control: field(r.text)),
              ],
            ),
          ),
        for (final p in problems) Text(p, style: type.sm.copyWith(color: c.wrongText)),
        const SizedBox(height: 8),
        Row(children: [
          FButton(
            variant: .ghost,
            mainAxisSize: MainAxisSize.min,
            onPress: () => setState(() => _rows.add(_RuleRow(const GuideRule(title: '', text: '', places: [])))),
            prefix: const Icon(FLucideIcons.plus),
            child: const Text('Add rule'),
          ),
          const SizedBox(width: 8),
          FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: problems.isNotEmpty ? null : _save,
            child: const Text('Save guide'),
          ),
        ]),
      ],
    );
  }

  Future<void> _save() async {
    final guide = [for (final r in _rows) r.rule];
    await ref.read(authorControllerProvider.notifier).apply((e) => e.saveGuide(widget.bank.folder, guide));
    if (mounted) showToast(context, 'Guide saved');
  }
}
