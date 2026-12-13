import 'models.dart';

// Writes bank files in one stable, tidy form so Git diffs stay small:
// fixed key order, optional fields left out, wrong answers as plain strings,
// multi-line text as `|` blocks, and quotes only where YAML needs them.

/// `bank.yaml`: the bank's details, topics, skills and section tree.
String writeBankYaml(
  BankMeta meta,
  List<SectionDef> sections, {
  List<TagDef> topics = const [],
  List<TagDef> skills = const [],
  List<BookEntry> book = const [],
  List<GuideRule> guide = const [],
}) {
  final b = StringBuffer()
    ..writeln('id: ${_inline(meta.id)}')
    ..writeln('title: ${_inline(meta.title)}');
  if (_has(meta.description)) b.writeln('description: ${_inline(meta.description!)}');
  b
    ..writeln('colour: ${_inline(meta.colour)}')
    ..writeln('icon: ${_inline(meta.icon)}');
  if (meta.authors.isNotEmpty) b.writeln('authors: ${_flowList(meta.authors)}');
  if (_has(meta.licence)) b.writeln('licence: ${_inline(meta.licence!)}');
  _writeTags(b, 'topics', topics, 0);
  _writeTags(b, 'skills', skills, 0);
  _writeBook(b, 'book', book, 0);
  if (guide.isNotEmpty) {
    b.writeln('guide:');
    for (final g in guide) {
      b.writeln('  - title: ${_inline(g.title)}');
      _field(b, 'text', g.text, 4);
      if (g.places.isNotEmpty) b.writeln('    places: ${_idFlowList(g.places)}');
    }
  }
  if (sections.isEmpty) {
    b.writeln('sections: []');
  } else {
    b.writeln('sections:');
    _writeSections(b, sections, 2);
  }
  return b.toString();
}

void _writeTags(StringBuffer b, String key, List<TagDef> tags, int indent) {
  if (tags.isEmpty) return;
  final pad = ' ' * indent;
  b.writeln('$pad$key:');
  for (final t in tags) {
    b
      ..writeln('$pad  - id: ${_inline(t.id)}')
      ..writeln('$pad    title: ${_inline(t.title)}');
    // A top-level 3 is the same as none; a smaller topic's 3 differs from taking its parent's.
    if (t.weight != null && (indent > 0 || t.weight != Bank.defaultWeight)) b.writeln('$pad    weight: ${t.weight}');
    _writeTags(b, 'children', t.children, indent + 4);
  }
}

void _writeBook(StringBuffer b, String key, List<BookEntry> entries, int indent) {
  if (entries.isEmpty) return;
  final pad = ' ' * indent;
  b.writeln('$pad$key:');
  for (final e in entries) {
    b
      ..writeln('$pad  - id: ${_quote(e.id)}')
      ..writeln('$pad    title: ${_inline(e.title)}');
    if (e.confusedWith.isNotEmpty) b.writeln('$pad    confused_with: ${_idFlowList(e.confusedWith)}');
    _writeBook(b, 'children', e.children, indent + 4);
  }
}

/// Place ids, always quoted so YAML keeps them as text.
String _idFlowList(List<String> ids) => '[${ids.map(_quote).join(', ')}]';

void _writeSections(StringBuffer b, List<SectionDef> sections, int indent) {
  final pad = ' ' * indent;
  for (final s in sections) {
    b
      ..writeln('$pad- id: ${_inline(s.id)}')
      ..writeln('$pad  title: ${_inline(s.title)}');
    if (_has(s.file)) b.writeln('$pad  file: ${_inline(s.file!)}');
    if (s.share != null) b.writeln('$pad  share: ${s.share}');
    if (s.children.isNotEmpty) {
      b.writeln('$pad  children:');
      _writeSections(b, s.children, indent + 4);
    }
  }
}

/// A section file: its id and its questions, in order.
String writeSectionYaml(String sectionId, List<Question> questions) {
  final b = StringBuffer()..writeln('section: ${_inline(sectionId)}');
  if (questions.isEmpty) {
    b.writeln('questions: []');
    return b.toString();
  }
  b.writeln('questions:');
  for (final q in questions) {
    b.writeln('  - id: ${_inline(q.id)}');
    _field(b, 'question', q.question, 4);
    if (_has(q.image)) b.writeln('    image: ${_inline(q.image!)}');
    b.writeln('    answers:');
    for (final a in q.answers) {
      if (a.correct) {
        b
          ..writeln('      - text: ${_inline(a.text)}')
          ..writeln('        correct: true');
      } else {
        b.writeln('      - ${_inline(a.text)}');
      }
    }
    if (q.keepOrder) b.writeln('    keep_order: true');
    if (_has(q.hint)) _field(b, 'hint', q.hint!, 4);
    if (_has(q.explanation)) _field(b, 'explanation', q.explanation!, 4);
    if (_has(q.reference)) _field(b, 'reference', q.reference!, 4);
    final find = q.find;
    if (find != null && !find.isEmpty) {
      b.writeln('    find:');
      if (find.keys.isNotEmpty) b.writeln('      keys: ${_flowList(find.keys)}');
      if (_has(find.why)) _field(b, 'why', find.why!, 6);
      if (_has(find.notHere)) b.writeln('      not_here: ${_quote(find.notHere!)}');
      if (_has(find.notHereWhy)) _field(b, 'not_here_why', find.notHereWhy!, 6);
      if (_has(find.index)) _field(b, 'index', find.index!, 6);
      if (_has(find.place)) b.writeln('      place: ${_quote(find.place!)}');
    }
    if (q.further.isNotEmpty) {
      b.writeln('    further:');
      for (final l in q.further) {
        b
          ..writeln('      - type: ${_inline(l.type)}')
          ..writeln('        title: ${_inline(l.title)}')
          ..writeln('        url: ${_inline(l.url)}');
      }
    }
    if (q.difficulty != null) b.writeln('    difficulty: ${q.difficulty}');
    if (q.tags.isNotEmpty) b.writeln('    tags: ${_flowList(q.tags)}');
    if (q.labels.isNotEmpty) b.writeln('    labels: ${_flowList(q.labels)}');
  }
  return b.toString();
}

/// `tests.yaml`: the bank's mock test templates.
String writeTestsYaml(List<TestTemplate> tests) {
  final b = StringBuffer();
  if (tests.isEmpty) {
    b.writeln('tests: []');
    return b.toString();
  }
  b.writeln('tests:');
  for (final t in tests) {
    b
      ..writeln('  - id: ${_inline(t.id)}')
      ..writeln('    title: ${_inline(t.title)}')
      ..writeln('    time_limit_minutes: ${t.timeLimitMinutes}')
      ..writeln('    pass_mark_percent: ${t.passMarkPercent}');
    if (t.order == TestOrder.exam) b.writeln('    order: exam');
    if (_has(t.mixFrom)) b.writeln('    mix_from: ${_inline(t.mixFrom!)}');
    if (t.sections.isEmpty) {
      b.writeln('    sections: []');
    } else {
      b.writeln('    sections:');
      for (final s in t.sections) {
        b
          ..writeln('      - section: ${_inline(s.sectionId)}')
          ..writeln('        count: ${s.count}');
      }
    }
  }
  return b.toString();
}

bool _has(String? s) => s != null && s.isNotEmpty;

/// `key: value`, using a `|` block for multi-line text when that is safe.
void _field(StringBuffer b, String key, String value, int indent) {
  final pad = ' ' * indent;
  if (value.contains('\n') && _blockSafe(value)) {
    b.writeln('$pad$key: |');
    for (final line in value.split('\n')) {
      b.writeln(line.isEmpty ? '' : '$pad  $line');
    }
  } else {
    b.writeln('$pad$key: ${_inline(value)}');
  }
}

/// A `|` block keeps text exactly, except that it can't start with a space
/// and the parser drops trailing newlines.
bool _blockSafe(String s) =>
    !s.startsWith(' ') &&
    !s.startsWith('\t') &&
    !s.endsWith('\n') &&
    !s.contains('\r') &&
    !_hasControl(s, allowNewline: true);

String _flowList(List<String> items) => '[${items.map((s) => _inline(s, flow: true)).join(', ')}]';

const _indicators = '-?:,[]{}#&*!|>\'"%@`';
final _special = RegExp(r'^(true|false|null|yes|no|on|off|y|n|~)$', caseSensitive: false);

/// Whole strings YAML would read as a number, timestamp or special float.
final _numberLike = RegExp(
  r'^([-+]?(\d[\d_]*(\.\d*)?|\.\d+)([eE][-+]?\d+)?|0x[0-9a-f]+|0o[0-7]+|[-+]?\.(inf|nan)|\d{4}-\d\d-\d\d.*|\d+(:\d+)+)$',
  caseSensitive: false,
);

/// A single-line scalar, quoted with "…" only when plain YAML would be read
/// differently.
String _inline(String s, {bool flow = false}) => _needsQuotes(s, flow) ? _quote(s) : s;

bool _needsQuotes(String s, bool flow) {
  if (s.isEmpty) return true;
  if (s.startsWith(' ') || s.endsWith(' ') || s.startsWith('\t') || s.endsWith('\t')) return true;
  if (_indicators.contains(s[0])) return true;
  if (s.contains(': ') || s.contains(' #') || s.endsWith(':')) return true;
  if (s.contains('\n') || _hasControl(s, allowNewline: false)) return true;
  if (_special.hasMatch(s) || _numberLike.hasMatch(s)) return true;
  if (flow && RegExp(r'[,\[\]{}]').hasMatch(s)) return true;
  return false;
}

bool _hasControl(String s, {required bool allowNewline}) {
  for (final c in s.codeUnits) {
    if (c == 0x0A && allowNewline) continue;
    if (c < 0x20 || c == 0x7F) return true;
  }
  return false;
}

String _quote(String s) {
  final b = StringBuffer('"');
  for (final c in s.runes) {
    switch (c) {
      case 0x5C:
        b.write(r'\\');
      case 0x22:
        b.write(r'\"');
      case 0x0A:
        b.write(r'\n');
      case 0x09:
        b.write(r'\t');
      case 0x0D:
        b.write(r'\r');
      default:
        if (c < 0x20 || c == 0x7F) {
          b.write('\\x${c.toRadixString(16).padLeft(2, '0')}');
        } else {
          b.writeCharCode(c);
        }
    }
  }
  b.write('"');
  return b.toString();
}
