import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:path/path.dart' as p;

enum TagKind { topic, skill }

/// How many questions use the topic or skill [id], or anything inside it.
int tagUses(Bank bank, String id) {
  final tag = bank.tagById(id);
  final ids = {id, for (final c in tag?.children ?? const <TagDef>[]) c.id};
  return bank.allQuestions.where((q) => q.tags.any(ids.contains)).length;
}

/// How many different free-text tags a bank has. None once it lists its
/// topics or skills.
int oldTagCount(Bank bank) => bank.hasTagLists ? 0 : {for (final q in bank.allQuestions) ...q.tags}.length;

class SectionNotEmptyException implements Exception {
  const SectionNotEmptyException(this.sectionId);

  final String sectionId;

  @override
  String toString() => 'Section "$sectionId" still has questions';
}

/// A file the editor would change has a YAML or structure error. Writing it
/// would drop whatever couldn't be read, so the author must fix it first.
class BankFileBrokenException implements Exception {
  const BankFileBrokenException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Changes bank files in the author's local banks repo.
///
/// Every method reads the bank fresh from disk (so edits made outside the
/// app, by hand or by an AI assistant, are never lost), applies one change,
/// writes only the files that changed with the stable bank_format writer,
/// and returns the bank as reloaded.
class BankEditor {
  BankEditor(this.repoPath);

  final String repoPath;

  DirectorySource get _source => DirectorySource(repoPath);

  File _file(String folder, String rel) => File(p.joinAll([repoPath, ...folder.split('/'), ...rel.split('/')]));

  Future<LoadResult> load(String folder) => loadBank(_source, folder);

  /// Problems that mean a file was not fully read, so writing it would lose data.
  static const _unsafe = ['YAML error', 'Missing field', 'File is not UTF-8', 'Could not read file'];

  /// The last load of each bank, used to refuse writing over broken files.
  final _loaded = <String, LoadResult>{};

  Future<Bank> _bank(String folder) async {
    final r = await load(folder);
    _loaded[folder] = r;
    final bank = r.bank;
    if (bank == null) {
      final first = r.issues.isEmpty ? null : r.issues.first;
      throw BankFileBrokenException(first == null ? 'Fix bank.yaml in $folder first' : fixMessage(first));
    }
    return bank;
  }

  /// Throws if [rel] (relative to the bank folder) had a YAML or structure
  /// error when it was last read: writing it would drop the unreadable part.
  void _guard(String folder, String rel) {
    final path = '$folder/$rel';
    for (final i in _loaded[folder]?.issues ?? const <Issue>[]) {
      if (i.file == path && _unsafe.any(i.message.startsWith)) {
        throw BankFileBrokenException(fixMessage(i));
      }
    }
  }

  /// "Fix … first", pointing at the file and line of [i].
  static String fixMessage(Issue i) {
    final where = i.line == null ? i.file : '${i.file}:${i.line}';
    return i.message.startsWith('YAML error') ? 'Fix the YAML error in $where first' : 'Fix "${i.message}" in $where first';
  }

  /// Writes `bank.yaml` from [bank], with any of its parts replaced.
  Future<void> _writeBankYaml(
    String folder,
    Bank bank, {
    BankMeta? meta,
    List<SectionDef>? sections,
    List<TagDef>? topics,
    List<TagDef>? skills,
    List<BookEntry>? book,
    List<GuideRule>? guide,
  }) {
    _guard(folder, 'bank.yaml');
    return _file(folder, 'bank.yaml').writeAsString(
      writeBankYaml(
        meta ?? bank.meta,
        sections ?? bank.sections,
        topics: topics ?? bank.topics,
        skills: skills ?? bank.skills,
        book: book ?? bank.book,
        guide: guide ?? bank.guide,
      ),
    );
  }

  /// Checks every file a change to tags could write, before writing any.
  void _guardAll(String folder, Bank bank) {
    _guard(folder, 'bank.yaml');
    for (final s in bank.flatSections) {
      if (s.file != null) _guard(folder, s.file!);
    }
  }

  Future<void> _writeSection(String folder, SectionDef section, List<Question> questions) async {
    _guard(folder, section.file!);
    final f = _file(folder, section.file!);
    await f.parent.create(recursive: true);
    await f.writeAsString(writeSectionYaml(section.id, questions));
  }

  // ---- Banks --------------------------------------------------------------

  Future<LoadResult> createBank(String title) async {
    final banksDir = Directory(p.join(repoPath, 'banks'));
    final taken = {
      if (await banksDir.exists())
        for (final d in banksDir.listSync().whereType<Directory>()) p.basename(d.path),
    };
    final id = slugify(title, taken);
    final folder = 'banks/$id';
    await Directory(p.join(repoPath, 'banks', id, 'sections')).create(recursive: true);
    await Directory(p.join(repoPath, 'banks', id, 'images')).create(recursive: true);
    final bank = Bank(
      meta: BankMeta(id: id, title: title),
      sections: const [],
      questionsBySection: const {},
      tests: const [],
      folder: folder,
    );
    await _writeBankYaml(folder, bank);
    await _file(folder, 'tests.yaml').writeAsString(writeTestsYaml(const []));
    return load(folder);
  }

  /// Saves the bank's details. The id never changes.
  Future<LoadResult> saveMeta(String folder, BankMeta meta) async {
    final bank = await _bank(folder);
    await _writeBankYaml(
      folder,
      bank,
      meta: BankMeta(
        id: bank.meta.id,
        title: meta.title,
        description: meta.description,
        colour: meta.colour,
        icon: meta.icon,
        authors: meta.authors,
        licence: meta.licence,
      ),
    );
    return load(folder);
  }

  /// Saves the book outline (where things are in the book, and which places get mixed up).
  Future<LoadResult> saveBook(String folder, List<BookEntry> book) async {
    await _writeBankYaml(folder, await _bank(folder), book: book);
    return load(folder);
  }

  /// Saves the guide's rules for telling places apart.
  Future<LoadResult> saveGuide(String folder, List<GuideRule> guide) async {
    await _writeBankYaml(folder, await _bank(folder), guide: guide);
    return load(folder);
  }

  // ---- Sections -----------------------------------------------------------

  Future<LoadResult> addSection(String folder, String title, {String? parentId}) async {
    final bank = await _bank(folder);
    final id = slugify(title, {for (final s in bank.flatSections) s.id});
    final section = SectionDef(id: id, title: title, file: 'sections/$id.yaml');
    final sections = parentId == null
        ? [...bank.sections, section]
        : _mapTree(bank.sections, (s) => s.id == parentId ? s.copyWith(children: [...s.children, section]) : s);
    await _writeSection(folder, section, const []);
    await _writeBankYaml(folder, bank, sections: sections);
    return load(folder);
  }

  /// Renames a section. Its id and file stay the same, so nothing else moves.
  Future<LoadResult> renameSection(String folder, String sectionId, String title) async {
    final bank = await _bank(folder);
    await _writeBankYaml(
      folder,
      bank,
      sections: _mapTree(bank.sections, (s) => s.id == sectionId ? s.copyWith(title: title) : s),
    );
    return load(folder);
  }

  /// Moves a section under [newParentId] (null = top level) at [index].
  Future<LoadResult> moveSection(String folder, String sectionId, {String? newParentId, required int index}) async {
    final bank = await _bank(folder);
    if (newParentId != null && bank.sectionAndDescendants(sectionId).contains(newParentId)) {
      throw ArgumentError('A section can\'t be moved inside itself');
    }
    final moving = bank.sectionById(sectionId)!;
    final without = _removeFromTree(bank.sections, sectionId);
    List<SectionDef> insert(List<SectionDef> list) {
      final out = [...list];
      out.insert(index.clamp(0, out.length), moving);
      return out;
    }

    final sections = newParentId == null
        ? insert(without)
        : _mapTree(without, (s) => s.id == newParentId ? s.copyWith(children: insert(s.children)) : s);
    await _writeBankYaml(folder, bank, sections: sections);
    return load(folder);
  }

  /// Deletes a section and its subsections. Refuses while any of them still
  /// has questions.
  Future<LoadResult> deleteSection(String folder, String sectionId) async {
    final bank = await _bank(folder);
    final ids = bank.sectionAndDescendants(sectionId);
    if (ids.any((id) => (bank.questionsBySection[id] ?? const []).isNotEmpty)) {
      throw SectionNotEmptyException(sectionId);
    }
    // A file that didn't parse only looks empty; never delete it.
    for (final id in ids) {
      final file = bank.sectionById(id)?.file;
      if (file != null) _guard(folder, file);
    }
    await _writeBankYaml(folder, bank, sections: _removeFromTree(bank.sections, sectionId));
    for (final id in ids) {
      final file = bank.sectionById(id)?.file;
      if (file != null) {
        final f = _file(folder, file);
        if (await f.exists()) await f.delete();
      }
    }
    return load(folder);
  }

  // ---- Questions ----------------------------------------------------------

  /// Adds or updates a question. A question with no id gets a new one; one
  /// whose section changed moves to the end of its new section.
  Future<LoadResult> saveQuestion(String folder, Question question) async {
    var bank = await _bank(folder);
    var q = question;
    if (q.id.isEmpty) {
      final taken = {for (final x in bank.allQuestions) x.id};
      var id = newQuestionId();
      while (taken.contains(id)) {
        id = newQuestionId();
      }
      q = q.copyWith(id: id);
    }
    bank = await _ensureFile(folder, bank, q.sectionId);
    final existing = bank.questionById(q.id);
    // Nothing changed: leave the file alone (autosave calls this often).
    if (existing == q) return load(folder);
    final changed = <String, List<Question>>{};
    if (existing != null && existing.sectionId == q.sectionId) {
      changed[q.sectionId] = [for (final x in bank.questionsBySection[q.sectionId]!) x.id == q.id ? q : x];
    } else {
      if (existing != null) {
        changed[existing.sectionId] = [...bank.questionsBySection[existing.sectionId]!.where((x) => x.id != q.id)];
      }
      changed[q.sectionId] = [...bank.questionsBySection[q.sectionId] ?? const [], q];
    }
    await _writeChanged(folder, bank, changed);
    return load(folder);
  }

  Future<LoadResult> deleteQuestions(String folder, Set<String> ids) =>
      _editQuestions(folder, (sectionId, qs) => [for (final q in qs) if (!ids.contains(q.id)) q]);

  Future<LoadResult> tagQuestions(String folder, Set<String> ids, String tag) => _editQuestions(
        folder,
        (sectionId, qs) => [
          for (final q in qs) ids.contains(q.id) && !q.tags.contains(tag) ? q.copyWith(tags: [...q.tags, tag]) : q,
        ],
      );

  /// Takes [label] off the questions in [ids], or off every question in the
  /// bank when [ids] is null. Other labels stay. Files with no change are not
  /// rewritten.
  Future<LoadResult> removeLabel(String folder, String label, {Set<String>? ids}) => _editQuestions(
        folder,
        (sectionId, qs) => [
          for (final q in qs)
            (ids == null || ids.contains(q.id)) && q.labels.contains(label)
                ? q.copyWith(labels: [for (final l in q.labels) if (l != label) l])
                : q,
        ],
      );

  Future<LoadResult> moveQuestions(String folder, Set<String> ids, String toSectionId) async {
    var bank = await _bank(folder);
    bank = await _ensureFile(folder, bank, toSectionId);
    final moving = [for (final q in bank.allQuestions) if (ids.contains(q.id)) q.copyWith(sectionId: toSectionId)];
    final changed = <String, List<Question>>{};
    for (final s in bank.flatSections) {
      final qs = bank.questionsBySection[s.id] ?? const <Question>[];
      if (s.id == toSectionId) {
        changed[s.id] = [...qs.where((q) => !ids.contains(q.id)), ...moving];
      } else if (qs.any((q) => ids.contains(q.id))) {
        changed[s.id] = [...qs.where((q) => !ids.contains(q.id))];
      }
    }
    await _writeChanged(folder, bank, changed);
    return load(folder);
  }

  Future<LoadResult> reorderQuestion(String folder, String sectionId, String id, int newIndex) async {
    final bank = await _bank(folder);
    final qs = [...bank.questionsBySection[sectionId]!];
    final q = qs.firstWhere((x) => x.id == id);
    qs.remove(q);
    qs.insert(newIndex.clamp(0, qs.length), q);
    await _writeChanged(folder, bank, {sectionId: qs});
    return load(folder);
  }

  // ---- Topics and skills ---------------------------------------------------

  /// Adds a topic (inside [parentId] when given) or a skill. Its id comes from
  /// the title and never changes.
  ///
  /// The first one in a bank turns the questions' free-text tags into labels.
  /// The first smaller topic inside a topic takes over that topic's questions.
  Future<LoadResult> addTag(String folder, TagKind kind, String title, {String? parentId}) async {
    final bank = await _bank(folder);
    _guardAll(folder, bank);
    final taken = {
      for (final t in [...bank.topics, ...bank.skills]) ...[t.id, for (final c in t.children) c.id],
    };
    final tag = TagDef(id: slugify(title, taken), title: title);
    if (!bank.hasTagLists) {
      await _writeQuestions(
        folder,
        bank,
        (q) => q.tags.isEmpty
            ? q
            : q.copyWith(
                tags: const [],
                labels: [
                  ...q.labels,
                  for (final t in q.tags)
                    if (!q.labels.contains(t)) t,
                ],
              ),
      );
    }
    if (parentId != null) {
      final first = bank.tagById(parentId)!.children.isEmpty;
      await _writeBankYaml(folder, bank, topics: [
        for (final t in bank.topics) t.id == parentId ? t.copyWith(children: [...t.children, tag]) : t,
      ]);
      if (first) {
        await _writeQuestions(
          folder,
          bank,
          (q) => q.copyWith(tags: [for (final t in q.tags) t == parentId ? tag.id : t]),
        );
      }
    } else if (kind == TagKind.topic) {
      await _writeBankYaml(folder, bank, topics: [...bank.topics, tag]);
    } else {
      await _writeBankYaml(folder, bank, skills: [...bank.skills, tag]);
    }
    return load(folder);
  }

  Future<LoadResult> renameTag(String folder, String id, String title) =>
      _editTags(folder, (list) => [for (final t in list) t.id == id ? t.copyWith(title: title) : t]);

  /// Sets how likely a topic is to be examined, 1 to 5, or clears it with null.
  Future<LoadResult> setTopicWeight(String folder, String id, int? weight) =>
      _editTags(folder, (list) => [for (final t in list) t.id == id ? t.copyWith(weight: () => weight) : t]);

  /// Sets a top-level section's share of the exam, as a percentage, or clears it with null.
  Future<LoadResult> setSectionShare(String folder, String sectionId, int? share) async {
    final bank = await _bank(folder);
    await _writeBankYaml(folder, bank, sections: [
      for (final s in bank.sections) s.id == sectionId ? s.copyWith(share: () => share) : s,
    ]);
    return load(folder);
  }

  /// Moves a topic or skill to [index] inside its own list.
  Future<LoadResult> moveTag(String folder, String id, int index) => _editTags(folder, (list) {
        final moving = list.where((t) => t.id == id).firstOrNull;
        if (moving == null) return list;
        final out = [for (final t in list) if (t.id != id) t];
        return out..insert(index.clamp(0, out.length), moving);
      });

  /// Deletes a topic (with its smaller topics) or a skill, and takes them off
  /// every question.
  Future<LoadResult> deleteTag(String folder, String id) async {
    final bank = await _bank(folder);
    _guardAll(folder, bank);
    final gone = {id, for (final c in bank.tagById(id)?.children ?? const <TagDef>[]) c.id};
    await _writeQuestions(
      folder,
      bank,
      (q) => q.tags.any(gone.contains) ? q.copyWith(tags: [for (final t in q.tags) if (!gone.contains(t)) t]) : q,
    );
    return _editTags(folder, (list) => [for (final t in list) if (t.id != id) t]);
  }

  /// Applies [edit] to the topics, to each topic's smaller topics, and to the
  /// skills.
  Future<LoadResult> _editTags(String folder, List<TagDef> Function(List<TagDef>) edit) async {
    final bank = await _bank(folder);
    List<TagDef> apply(List<TagDef> list) => [for (final t in edit(list)) t.copyWith(children: edit(t.children))];
    await _writeBankYaml(folder, bank, topics: apply(bank.topics), skills: apply(bank.skills));
    return load(folder);
  }

  /// Applies [edit] to every question, writing only the sections that changed.
  Future<void> _writeQuestions(String folder, Bank bank, Question Function(Question) edit) async {
    final changed = <String, List<Question>>{};
    for (final s in bank.flatSections) {
      final before = bank.questionsBySection[s.id] ?? const <Question>[];
      final after = [for (final q in before) edit(q)];
      if (!_sameList(before, after)) changed[s.id] = after;
    }
    await _writeChanged(folder, bank, changed);
  }

  // ---- Tests --------------------------------------------------------------

  Future<LoadResult> saveTests(String folder, List<TestTemplate> tests) async {
    await _bank(folder);
    _guard(folder, 'tests.yaml');
    await _file(folder, 'tests.yaml').writeAsString(writeTestsYaml(tests));
    return load(folder);
  }

  // ---- Helpers ------------------------------------------------------------

  /// Applies [edit] to every section's questions, writing only sections that
  /// changed.
  Future<LoadResult> _editQuestions(String folder, List<Question> Function(String, List<Question>) edit) async {
    final bank = await _bank(folder);
    final changed = <String, List<Question>>{};
    for (final s in bank.flatSections) {
      final before = bank.questionsBySection[s.id] ?? const <Question>[];
      final after = edit(s.id, before);
      if (!_sameList(before, after)) changed[s.id] = after;
    }
    await _writeChanged(folder, bank, changed);
    return load(folder);
  }

  Future<void> _writeChanged(String folder, Bank bank, Map<String, List<Question>> changed) async {
    for (final e in changed.entries) {
      await _writeSection(folder, bank.sectionById(e.key)!, [for (final q in e.value) q.copyWith(sectionId: e.key)]);
    }
  }

  /// A group-only section has no questions file; give it one before adding
  /// questions to it.
  Future<Bank> _ensureFile(String folder, Bank bank, String sectionId) async {
    final section = bank.sectionById(sectionId);
    if (section == null) throw ArgumentError('Unknown section "$sectionId"');
    if (section.file != null) return bank;
    final file = 'sections/$sectionId.yaml';
    final sections = _mapTree(bank.sections, (s) => s.id == sectionId ? s.copyWith(file: () => file) : s);
    await _writeBankYaml(folder, bank, sections: sections);
    await _writeSection(folder, section.copyWith(file: () => file), const []);
    return _bank(folder);
  }

  static List<SectionDef> _mapTree(List<SectionDef> list, SectionDef Function(SectionDef) f) => [
        for (final s in list) f(s.copyWith(children: _mapTree(s.children, f))),
      ];

  static List<SectionDef> _removeFromTree(List<SectionDef> list, String id) => [
        for (final s in list)
          if (s.id != id) s.copyWith(children: _removeFromTree(s.children, id)),
      ];

  static bool _sameList(List<Question> a, List<Question> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
