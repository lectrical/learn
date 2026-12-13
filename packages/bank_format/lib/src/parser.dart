import 'dart:io';

import 'package:yaml/yaml.dart';

import 'ids.dart';
import 'issue.dart';
import 'models.dart';
import 'places.dart';
import 'source.dart';
import 'validator.dart';

/// The result of loading one bank: the bank (when `bank.yaml` could be
/// read) and every problem found.
class LoadResult {
  const LoadResult({required this.folder, required this.bank, required this.issues});

  final String folder;
  final Bank? bank;
  final List<Issue> issues;

  bool get isValid => bank != null && issues.isEmpty;
}

const maxImageBytes = 1024 * 1024;
const _imageExtensions = {'png', 'jpg', 'jpeg', 'webp'};

/// Loads every bank under `banks/` in [repo].
Future<List<LoadResult>> loadBanksRepo(BankFileSource repo) async {
  final files = await repo.listFiles('banks');
  final folders = <String>{};
  for (final f in files) {
    final parts = f.split('/');
    if (parts.length == 3 && parts[2] == 'bank.yaml') folders.add('${parts[0]}/${parts[1]}');
  }
  final sorted = folders.toList()..sort();
  return [
    for (final folder in sorted)
      await loadBank(repo, folder).catchError(
        (Object e) => LoadResult(
          folder: folder,
          bank: null,
          issues: [Issue(file: '$folder/bank.yaml', message: 'Could not load this bank: $e')],
        ),
      ),
  ];
}

/// Loads and checks the bank in [folder] (e.g. `banks/bs7671`).
///
/// Returns `bank: null` only when `bank.yaml` can't be parsed at all.
/// Otherwise the bank is returned with every problem found.
Future<LoadResult> loadBank(BankFileSource repo, String folder) => _BankLoader(repo, folder).load();

class _BankLoader {
  _BankLoader(this.repo, this.folder);

  final BankFileSource repo;
  final String folder;
  final issues = <Issue>[];

  /// Question id -> repo-relative file it was first seen in.
  final _seenIds = <String, String>{};

  String _path(String rel) => '$folder/$rel';

  void _issue(String file, YamlNode? node, String message) =>
      issues.add(Issue(file: file, line: node == null ? null : node.span.start.line + 1, message: message));

  /// Parses [text]; on a syntax error records it and returns null.
  YamlNode? _parse(String file, String text) {
    try {
      return loadYamlNode(text, sourceUrl: Uri.file(file));
    } on YamlException catch (e) {
      issues.add(
        Issue(file: file, line: e.span == null ? null : e.span!.start.line + 1, message: 'YAML error: ${e.message}'),
      );
      return null;
    }
  }

  /// Set when the last [_read] found the file but couldn't read it.
  bool _unreadable = false;

  /// The file's text, or null when it is missing or unreadable (an
  /// unreadable file is recorded as an issue on that file).
  Future<String?> _read(String file) async {
    _unreadable = false;
    try {
      return await repo.readText(file);
    } on FormatException {
      issues.add(Issue(file: file, message: 'File is not UTF-8 text (save it as UTF-8)'));
    } on FileSystemException catch (e) {
      issues.add(Issue(file: file, message: 'Could not read file: ${e.osError?.message ?? e.message}'));
    }
    _unreadable = true;
    return null;
  }

  Future<LoadResult> load() async {
    final bankFile = _path('bank.yaml');
    final text = await _read(bankFile);
    if (_unreadable) return LoadResult(folder: folder, bank: null, issues: issues);
    if (text == null) {
      return LoadResult(
        folder: folder,
        bank: null,
        issues: [Issue(file: bankFile, message: 'Missing field: bank.yaml')],
      );
    }
    final root = _parse(bankFile, text);
    if (root == null) return LoadResult(folder: folder, bank: null, issues: issues);
    if (root is! YamlMap) {
      _issue(bankFile, root, 'Missing field: id');
      return LoadResult(folder: folder, bank: null, issues: issues);
    }

    final folderName = folder.split('/').last;
    var id = _string(root, 'id');
    if (id == null) {
      _issue(bankFile, root, 'Missing field: id');
      id = folderName;
    } else if (!isKebab(id)) {
      _issue(bankFile, root.nodes['id'], 'Bank id must be lowercase-kebab: $id');
    }
    var title = _string(root, 'title');
    if (title == null) {
      _issue(bankFile, root, 'Missing field: title');
      title = id;
    }
    final meta = BankMeta(
      id: id,
      title: title,
      description: _string(root, 'description'),
      colour: _string(root, 'colour') ?? BankMeta.defaultColour,
      icon: _string(root, 'icon') ?? BankMeta.defaultIcon,
      authors: _stringList(root['authors']),
      licence: _string(root, 'licence'),
    );

    final topics = _tagList(bankFile, root, 'topics');
    final skills = _tagList(bankFile, root, 'skills');
    final book = _book(bankFile, root);
    final guide = _guide(bankFile, root);

    final sectionIds = <String>{};
    final sectionsNode = root.nodes['sections'];
    final sections = sectionsNode is YamlList ? _sections(bankFile, sectionsNode, sectionIds) : <SectionDef>[];
    final shared = sections.where((s) => s.share != null);
    if (shared.isNotEmpty) {
      final total = shared.fold(0, (sum, s) => sum + s.share!);
      if (total != 100) _issue(bankFile, sectionsNode, 'Section shares must add up to 100, not $total');
      // Practice follows the shares only when every section has one, so a missing one would
      // quietly switch them all off.
      for (final s in sections.where((s) => s.share == null)) {
        _issue(bankFile, sectionsNode, 'Section needs a share, as the others have one: ${s.id}');
      }
    }

    final questionsBySection = <String, List<Question>>{};
    Future<void> loadQuestions(List<SectionDef> list) async {
      for (final s in list) {
        questionsBySection[s.id] = s.file == null ? [] : await _sectionFile(s);
        await loadQuestions(s.children);
      }
    }

    await loadQuestions(sections);

    final tests = await _tests(sectionIds);

    final bank = Bank(
      meta: meta,
      sections: sections,
      questionsBySection: questionsBySection,
      tests: tests,
      folder: folder,
      topics: topics,
      skills: skills,
      book: book,
      guide: guide,
    );
    return LoadResult(folder: folder, bank: bank, issues: issues);
  }

  /// The bank's `book` outline. Ids must be places and unique, and every
  /// confused place must be in the outline.
  List<BookEntry> _book(String file, YamlMap root) {
    final node = root.nodes['book'];
    if (node == null || node.value == null) return const [];
    if (node is! YamlList) {
      _issue(file, node, 'Missing field: book must be a list');
      return const [];
    }
    final seen = <String>{};
    final confusions = <(String, YamlNode)>[];
    List<BookEntry> entries(YamlList list) {
      final out = <BookEntry>[];
      for (final n in list.nodes) {
        final id = n is YamlMap ? n['id']?.toString() : null;
        if (n is! YamlMap || id == null) {
          _issue(file, n, 'Missing field: id');
          continue;
        }
        if (placeFromId(id) == null) _issue(file, n.nodes['id'], 'Not a place in the book: $id');
        if (!seen.add(id)) _issue(file, n.nodes['id'], 'Duplicate book id: $id');
        final title = _string(n, 'title');
        if (title == null || title.trim().isEmpty) _issue(file, n, 'Missing field: title');
        final confusedWith = _idList(n['confused_with']);
        for (final c in confusedWith) {
          confusions.add((c, n.nodes['confused_with']!));
        }
        final children = n.nodes['children'];
        if (children != null && children is! YamlList && !(children is YamlScalar && children.value == null)) {
          _issue(file, children, 'Missing field: children must be a list');
        }
        out.add(BookEntry(
          id: id,
          title: title ?? id,
          confusedWith: confusedWith,
          children: children is YamlList ? entries(children) : const [],
        ));
      }
      return out;
    }

    final book = entries(node);
    for (final (id, at) in confusions) {
      if (!seen.contains(id)) _issue(file, at, 'Confused with a place not in the outline: $id');
    }
    return book;
  }

  /// The bank's `guide` rules.
  List<GuideRule> _guide(String file, YamlMap root) {
    final node = root.nodes['guide'];
    if (node == null || node.value == null) return const [];
    if (node is! YamlList) {
      _issue(file, node, 'Missing field: guide must be a list');
      return const [];
    }
    final out = <GuideRule>[];
    for (final n in node.nodes) {
      if (n is! YamlMap) {
        _issue(file, n, 'Missing field: title');
        continue;
      }
      final title = _string(n, 'title');
      final text = _string(n, 'text');
      if (title == null || title.trim().isEmpty) _issue(file, n, 'Missing field: title');
      if (text == null || text.trim().isEmpty) _issue(file, n, 'Missing field: text');
      final places = _idList(n['places']);
      for (final p in places) {
        if (placeFromId(p) == null) _issue(file, n.nodes['places'], 'Not a place in the book: $p');
      }
      out.add(GuideRule(title: title ?? '', text: text ?? '', places: places));
    }
    return out;
  }

  /// A question's `find` note, or null when it has none.
  FindNote? _find(String file, YamlMap node) {
    final f = node['find'];
    if (f == null) return null;
    // A note the app can't read would be lost on the next save: say so, so
    // the Author area refuses to write over it ("Missing field" guards the file).
    if (f is! YamlMap || (f['keys'] != null && f['keys'] is! List)) {
      _issue(file, node.nodes['find'], 'Missing field: find must be a map with keys as a list');
      return null;
    }
    String? text(String key) {
      final v = f[key]?.toString().trim();
      return v == null || v.isEmpty ? null : v;
    }

    final note = FindNote(
      keys: _stringList(f['keys']),
      why: text('why'),
      notHere: text('not_here'),
      notHereWhy: text('not_here_why'),
      index: text('index'),
      place: text('place'),
    );
    return note.isEmpty ? null : note;
  }

  /// A list of place ids, which YAML may have read as numbers.
  List<String> _idList(Object? value) => value is List ? [for (final v in value) v.toString()] : const [];

  /// Every topic and skill, at both levels, by id.
  final _tagDefs = <String, TagDef>{};

  /// The bank's `topics` or `skills`.
  List<TagDef> _tagList(String file, YamlMap root, String key) {
    final node = root.nodes[key];
    if (node == null || node.value == null) return const [];
    if (node is! YamlList) {
      _issue(file, node, 'Missing field: $key must be a list');
      return const [];
    }
    return _tags(file, node, key);
  }

  List<TagDef> _tags(String file, YamlList list, String key, {bool nested = false}) {
    final out = <TagDef>[];
    for (final node in list.nodes) {
      final id = node is YamlMap ? _string(node, 'id') : null;
      if (node is! YamlMap || id == null) {
        _issue(file, node, 'Missing field: id');
        continue;
      }
      if (!isKebab(id)) _issue(file, node.nodes['id'], 'Tag id must be lowercase-kebab: $id');
      if (_tagDefs.containsKey(id)) _issue(file, node.nodes['id'], 'Duplicate tag id: $id');
      final title = _string(node, 'title');
      if (title == null || title.trim().isEmpty) _issue(file, node, 'Missing field: title');
      final children = node.nodes['children'];
      if (children is YamlList && children.isNotEmpty) {
        if (key == 'skills') {
          _issue(file, children, "Skills can't have smaller skills: $id");
        } else if (nested) {
          _issue(file, children, 'Topics can only have one level of smaller topics: $id');
        }
      }
      int? weight;
      final weightNode = node.nodes['weight'];
      if (weightNode != null && weightNode.value != null) {
        if (key == 'skills') {
          _issue(file, weightNode, 'Skills have no weight: $id');
        } else {
          final value = weightNode.value;
          if (value is int && value >= 1 && value <= 5) {
            weight = value;
          } else {
            _issue(file, weightNode, 'Weight must be a whole number from 1 to 5: $id');
          }
        }
      }
      final tag = TagDef(
        id: id,
        title: title ?? id,
        children: children is YamlList ? _tags(file, children, key, nested: true) : const [],
        weight: weight,
      );
      _tagDefs[id] = tag;
      out.add(tag);
    }
    return out;
  }

  List<SectionDef> _sections(String file, YamlList list, Set<String> seen, {bool nested = false}) {
    final out = <SectionDef>[];
    for (final node in list.nodes) {
      if (node is! YamlMap) {
        _issue(file, node, 'Missing field: id');
        continue;
      }
      final id = _string(node, 'id');
      if (id == null) {
        _issue(file, node, 'Missing field: id');
        continue;
      }
      if (!isKebab(id)) _issue(file, node.nodes['id'], 'Section id must be lowercase-kebab: $id');
      if (!seen.add(id)) _issue(file, node.nodes['id'], 'Duplicate section id: $id');
      final title = _string(node, 'title');
      if (title == null) _issue(file, node, 'Missing field: title');
      final children = node.nodes['children'];
      int? share;
      final shareNode = node.nodes['share'];
      if (shareNode != null && shareNode.value != null) {
        final value = shareNode.value;
        if (nested) {
          _issue(file, shareNode, 'Only top-level sections can have a share: $id');
        } else if (value is int && value >= 1 && value <= 100) {
          share = value;
        } else {
          _issue(file, shareNode, 'Share must be a whole number from 1 to 100: $id');
        }
      }
      out.add(
        SectionDef(
          id: id,
          title: title ?? id,
          file: _string(node, 'file'),
          children: children is YamlList ? _sections(file, children, seen, nested: true) : const [],
          share: share,
        ),
      );
    }
    return out;
  }

  Future<List<Question>> _sectionFile(SectionDef section) async {
    final rel = section.file!;
    final file = _path(rel);
    final text = await _read(file);
    if (_unreadable) return [];
    if (text == null) {
      _issue(_path('bank.yaml'), null, 'Section file not found: $rel');
      return [];
    }
    final root = _parse(file, text);
    if (root == null) return [];
    if (root is! YamlMap) {
      _issue(file, root, 'Missing field: section');
      return [];
    }
    final declared = _string(root, 'section');
    if (declared == null) {
      _issue(file, root, 'Missing field: section');
    } else if (declared != section.id) {
      _issue(file, root.nodes['section'], 'Section file says "$declared" but bank.yaml expects "${section.id}"');
    }
    final list = root.nodes['questions'];
    if (list is! YamlList) return [];
    final out = <Question>[];
    for (final node in list.nodes) {
      final q = await _question(file, section.id, node);
      if (q != null) out.add(q);
    }
    return out;
  }

  Future<Question?> _question(String file, String sectionId, YamlNode node) async {
    if (node is! YamlMap) {
      _issue(file, node, 'Question text is empty');
      return null;
    }
    final id = _string(node, 'id') ?? '';
    if (id.isEmpty) {
      _issue(file, node, 'Question has no id (run with --fix-ids)');
    } else if (!isValidQuestionId(id)) {
      _issue(file, node.nodes['id'], 'Invalid question id: $id');
    } else if (_seenIds.containsKey(id)) {
      _issue(file, node.nodes['id'], 'Duplicate question id $id (also in ${_seenIds[id]})');
    } else {
      _seenIds[id] = file;
    }

    final answers = <Answer>[];
    final answersNode = node.nodes['answers'];
    if (answersNode is YamlList) {
      for (final a in answersNode.nodes) {
        if (a is YamlMap) {
          answers.add(Answer(text: _string(a, 'text') ?? '', correct: a['correct'] == true));
        } else {
          answers.add(Answer(text: _scalarText(a.value)));
        }
      }
    }

    final difficultyValue = node['difficulty'];
    final q = Question(
      id: id,
      sectionId: sectionId,
      question: _string(node, 'question') ?? '',
      image: _string(node, 'image'),
      answers: answers,
      keepOrder: node['keep_order'] == true,
      hint: _string(node, 'hint'),
      explanation: _string(node, 'explanation'),
      reference: _string(node, 'reference'),
      find: _find(file, node),
      further: _further(file, node),
      difficulty: difficultyValue is int ? difficultyValue : (difficultyValue == null ? null : 0),
      tags: _stringList(node['tags']),
      labels: _stringList(node['labels']),
    );
    _checkTags(file, node, q.tags);
    for (final m in questionProblems(q)) {
      _issue(file, node, m);
    }

    final image = q.image;
    if (image != null) {
      final ext = image.split('.').last.toLowerCase();
      final imageNode = node.nodes['image'];
      if (!_imageExtensions.contains(ext)) {
        _issue(file, imageNode, 'Image must be PNG, JPG or WebP: $image');
      } else {
        final size = await repo.sizeOf(_path(image));
        if (size == null) {
          _issue(file, imageNode, 'Image not found: $image');
        } else if (size > maxImageBytes) {
          _issue(file, imageNode, 'Image is over 1 MB: $image');
        }
      }
    }
    return q;
  }

  /// The `further` list. Anything that isn't a list of maps is reported and
  /// left out; the links themselves are checked by [questionProblems].
  List<FurtherLink> _further(String file, YamlMap node) {
    if (!node.containsKey('further') || node['further'] == null) return const [];
    final list = node.nodes['further'];
    if (list is! YamlList || list.nodes.any((n) => n is! YamlMap)) {
      _issue(file, list, 'Further learning must be a list of links');
    }
    if (list is! YamlList) return const [];
    return [
      for (final n in list.nodes)
        if (n is YamlMap)
          FurtherLink(type: _string(n, 'type') ?? '', title: _string(n, 'title') ?? '', url: _string(n, 'url') ?? ''),
    ];
  }

  /// Tags must be in the bank's lists, when it has any.
  void _checkTags(String file, YamlMap node, List<String> tags) {
    if (_tagDefs.isEmpty) return;
    for (final m in tagProblems(tags, (id) => _tagDefs[id])) {
      _issue(file, node.nodes['tags'], m);
    }
  }

  Future<List<TestTemplate>> _tests(Set<String> sectionIds) async {
    final file = _path('tests.yaml');
    final text = await _read(file);
    if (text == null) return [];
    final root = _parse(file, text);
    if (root is! YamlMap) return [];
    final list = root.nodes['tests'];
    if (list is! YamlList) return [];
    final out = <TestTemplate>[];
    for (final node in list.nodes) {
      if (node is! YamlMap) continue;
      final id = _string(node, 'id');
      if (id == null) {
        _issue(file, node, 'Missing field: id');
        continue;
      }
      final title = _string(node, 'title');
      if (title == null) _issue(file, node, 'Missing field: title');
      final time = node['time_limit_minutes'];
      final pass = node['pass_mark_percent'];
      if (time is! int || time < 1 || time > 600) {
        _issue(file, node.nodes['time_limit_minutes'] ?? node, 'Test "$id": time limit must be 1–600 minutes');
      }
      if (pass is! int || pass < 1 || pass > 100) {
        _issue(file, node.nodes['pass_mark_percent'] ?? node, 'Test "$id": pass mark must be 1–100%');
      }
      final sections = <TestSection>[];
      final sNode = node.nodes['sections'];
      if (sNode is YamlList) {
        for (final s in sNode.nodes) {
          if (s is! YamlMap) continue;
          final sectionId = _string(s, 'section') ?? '';
          final count = s['count'];
          if (!sectionIds.contains(sectionId)) {
            _issue(file, s.nodes['section'] ?? s, 'Test "$id": unknown section "$sectionId"');
          }
          if (count is! int || count < 1) {
            _issue(file, s.nodes['count'] ?? s, 'Test "$id": count must be at least 1');
          }
          sections.add(TestSection(sectionId: sectionId, count: count is int ? count : 0));
        }
      }
      final orderText = _string(node, 'order');
      final order = orderText == 'exam' ? TestOrder.exam : TestOrder.random;
      if (orderText != null && orderText != 'exam' && orderText != 'random') {
        _issue(file, node.nodes['order']!, 'Test "$id": order must be random or exam');
      }
      final mixFrom = _string(node, 'mix_from');
      if (order == TestOrder.exam && mixFrom == null) _issue(file, node, 'Test "$id": exam order needs mix_from');
      if (mixFrom != null && !sections.any((s) => s.sectionId == mixFrom)) {
        _issue(file, node.nodes['mix_from']!, 'Test "$id": mix_from must be one of its sections');
      }
      out.add(
        TestTemplate(
          id: id,
          title: title ?? id,
          timeLimitMinutes: time is int ? time : 0,
          passMarkPercent: pass is int ? pass : 0,
          sections: sections,
          order: order,
          mixFrom: mixFrom,
        ),
      );
    }
    return out;
  }
}

/// A string field, with trailing newlines from `|` blocks removed.
/// Numbers and booleans written without quotes are read as their text.
String? _string(YamlMap map, String key) {
  if (!map.containsKey(key)) return null;
  final v = map[key];
  if (v == null) return null;
  return _scalarText(v);
}

String _scalarText(Object? v) {
  final s = v?.toString() ?? '';
  return s.replaceFirst(RegExp(r'\n+$'), '');
}

List<String> _stringList(Object? v) => v is List ? [for (final e in v) _scalarText(e)] : const [];
