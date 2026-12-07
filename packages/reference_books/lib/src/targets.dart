// The things a question can be written about: every regulation with text, every Part 2
// definition and every appendix table of the checked book, read from its `.regs` folder.
import 'dart:convert';

import 'references.dart';

enum TargetKind { regulation, definition, table }

/// One regulation, definition or table that should have a question.
class Target {
  final TargetKind kind;

  /// `411.3.2.2`, `Table 4D1A` or a definition's term, like `Earthing`.
  final String id;
  final String title;

  /// The bank section (learning outcome) its question goes in.
  final String section;

  /// The topic its question is tagged with, or '' before [topicFor] is applied.
  final String topic;

  /// What it is batched with: its chapter file (`41`, or `701` for Part 7), `definitions`, or its
  /// appendix (`Appendix 4`).
  final String group;

  /// The checked text: never committed, never in a bank.
  final List<String> text;

  const Target(this.kind, this.id, this.title, this.section, this.topic, this.group, this.text);

  Target withTopic(String topic) => Target(kind, id, title, section, topic, group, text);

  Map<String, Object> toJson() => {
    'kind': kind.name,
    'id': id,
    'title': title,
    'section': section,
    'topic': topic,
    'group': group,
    'text': text,
  };

  factory Target.fromJson(Map<String, dynamic> json) => Target(
    TargetKind.values.byName(json['kind'] as String),
    json['id'] as String,
    json['title'] as String,
    json['section'] as String,
    json['topic'] as String,
    json['group'] as String,
    (json['text'] as List).cast<String>(),
  );
}

String targetsToJson(List<Target> targets) =>
    '${const JsonEncoder.withIndent('  ').convert([for (final t in targets) t.toJson()])}\n';

List<Target> targetsFromJson(String json) => [
  for (final t in jsonDecode(json) as List) Target.fromJson(t as Map<String, dynamic>),
];

const _sections = {
  '1': 'lo1-scope-principles',
  '2': 'lo2-definitions',
  '3': 'lo3-general-characteristics',
  '4': 'lo4-protection-for-safety',
  '5': 'lo5-selection-erection',
  '6': 'lo6-inspection-testing',
  '7': 'lo7-special-locations',
  '8': 'lo8-part-8-appendices',
};

/// The learning-outcome section for a regulation: its Part, with Part 8 in LO8.
String sectionFor(String regNumber) => _sections[regNumber[0]]!;

final _heading = RegExp(r'^## (\d{3}(?:\.\d+)*)(?: (.*?))?  \([^)]*\)\s*$');
final _nothing = RegExp(r'^(?:\(?not used\)?\.?|deleted\b.*|reserved\b.*)$', caseSensitive: false);
final _chapterFile = RegExp(r'^\d{2,3}\.md$');
final _definition = RegExp(r'^([A-Z][^.]*?)(?:,?\s*\{[\d,\s]+\})?\.\s');
final _pageHeading = RegExp(r'^## ');
final _comment = RegExp(r'^<!--.*-->$');

/// Every target in a `.regs` folder ([files]: file name → content). Tables take their text from
/// the checked [pages] that fall inside their appendix.
List<Target> findTargets(Map<String, String> files, {Map<int, List<String>> pages = const {}}) {
  final out = <Target>[];
  final chapters = files.keys.where(_chapterFile.hasMatch).toList()
    ..sort((a, b) => _chapterOrder(a).compareTo(_chapterOrder(b)));
  for (final file in chapters) {
    out.addAll(_regulations(files[file]!, file.substring(0, file.length - '.md'.length)));
  }
  final definitions = files['part-2-definitions.md'];
  if (definitions != null) out.addAll(_definitions(definitions));
  final index = files['index.json'];
  if (index != null) out.addAll(_tables(jsonDecode(index) as Map<String, dynamic>, pages));
  return out;
}

// Chapters in book order: 11 … 65, then Part 7's sections, then 82.
String _chapterOrder(String file) => file.padRight(6, '0');

List<Target> _regulations(String content, String group) {
  final found = <(String, String, List<String>)>[];
  for (final line in const LineSplitter().convert(content)) {
    final heading = _heading.firstMatch(line);
    if (heading != null) {
      found.add((heading.group(1)!, (heading.group(2) ?? '').trim(), []));
    } else if (found.isNotEmpty && line.trim().isNotEmpty) {
      found.last.$3.add(line);
    }
  }
  final numbers = found.map((f) => f.$1).toList();
  return [
    for (final (number, title, text) in found)
      if (_saysSomething(number, title, text, numbers))
        Target(TargetKind.regulation, number, title, sectionFor(number), '', group, text),
  ];
}

/// Whether a regulation holds something to ask about. Its text may be on its heading line (a
/// one-line regulation) or below it. "Not used", "Deleted" and "Reserved" ones don't, and nor does
/// a heading: a title with nothing below it, over smaller regulations or numbered like a section
/// (`410`), unless that title is a long sentence.
bool _saysSomething(String number, String title, List<String> text, List<String> numbers) {
  if (_nothing.hasMatch(title) || _nothing.hasMatch(text.join(' ').trim())) return false;
  if (text.isNotEmpty) return true;
  if (title.isEmpty) return false;
  final heading = !number.contains('.') || numbers.any((n) => n.startsWith('$number.'));
  return !heading || wordsIn(title) > 15;
}

List<Target> _definitions(String content) {
  final out = <Target>[];
  String? term;
  var text = <String>[];
  void finish() {
    final done = term;
    if (done != null) out.add(Target(TargetKind.definition, done, done, 'lo2-definitions', '', 'definitions', text));
    term = null;
  }

  for (final line in const LineSplitter().convert(content)) {
    if (line.startsWith('# ') || _pageHeading.hasMatch(line)) continue;
    final match = line.startsWith('NOTE') ? null : _definition.firstMatch(line);
    final candidate = match?.group(1)!.trim();
    if (candidate != null && wordsIn(candidate) <= 8) {
      finish();
      term = candidate;
      text = [line];
    } else if (term != null && line.trim().isNotEmpty) {
      text.add(line);
    }
  }
  finish();
  // A term defined twice (an amendment's new wording) keeps the last.
  final byTerm = <String, Target>{for (final t in out) t.id: t};
  return byTerm.values.toList();
}

int wordsIn(String text) => text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

List<Target> _tables(Map<String, dynamic> index, Map<int, List<String>> pages) {
  final appendices = {
    for (final MapEntry(:key, :value) in (index['appendices'] as Map<String, dynamic>? ?? {}).entries)
      key: ((value as Map<String, dynamic>)['pages'] as List).cast<int>().toSet(),
  };
  final out = <Target>[];
  for (final MapEntry(:key, :value) in (index['tables'] as Map<String, dynamic>? ?? {}).entries) {
    final table = value as Map<String, dynamic>;
    final tablePages = (table['pages'] as List).cast<int>();
    if (tablePages.isEmpty) continue;
    for (final MapEntry(key: appendix, value: inAppendix) in appendices.entries) {
      if (!inAppendix.contains(tablePages.first)) continue;
      final text = [
        for (final page in tablePages.where(inAppendix.contains))
          ...?pages[page]?.where((l) => l.trim().isNotEmpty && !_comment.hasMatch(l.trim())),
      ];
      out.add(Target(TargetKind.table, key, table['title'] as String, 'lo8-part-8-appendices', '', appendix, text));
    }
  }
  return out;
}

/// [targets] in batches of about [size], in order, each from one group only. A group is split
/// into batches of nearly equal size, so no batch is a small leftover.
List<List<Target>> batchTargets(List<Target> targets, {int size = 25}) {
  final batches = <List<Target>>[];
  var start = 0;
  while (start < targets.length) {
    var end = start;
    while (end < targets.length && targets[end].group == targets[start].group) {
      end++;
    }
    final group = targets.sublist(start, end);
    final count = (group.length / size).ceil();
    for (var i = 0; i < count; i++) {
      batches.add(group.sublist(group.length * i ~/ count, group.length * (i + 1) ~/ count));
    }
    start = end;
  }
  return batches;
}

/// Whether [covered] names [target]: a regulation by its own number or a parent's, a table or a
/// definition by its id.
bool covers(Covered covered, Target target) => switch (target.kind) {
  TargetKind.regulation => covered.regs.any((r) => target.id == r || target.id.startsWith('$r.')),
  TargetKind.table => covered.tables.contains(target.id),
  TargetKind.definition => covered.definitions.contains(target.id),
};

/// The `reference` a question about [target] gives, which [readReference] reads back as covering it.
String referenceFor(Target target) => switch (target.kind) {
  TargetKind.regulation => 'BS 7671 Reg ${target.id}',
  TargetKind.table => 'BS 7671 ${target.id}',
  TargetKind.definition => 'BS 7671 Part 2 (Definitions): ${target.id}',
};
