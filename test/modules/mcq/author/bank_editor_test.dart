import 'dart:io';
import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
import 'package:lectrical_learn/modules/mcq/author/csv_import.dart';
import 'package:lectrical_learn/modules/mcq/author/image_import.dart';
import 'package:path/path.dart' as p;

import '../../../helpers/fixture_bank.dart';

const folder = 'banks/bs7671';

/// A temp copy of the fixture repo.
String copyRepo() {
  final dir = Directory.systemTemp.createTempSync('bank_editor_test_');
  addTearDown(() => dir.deleteSync(recursive: true));
  for (final f in Directory(fixtureRepoPath).listSync(recursive: true).whereType<File>()) {
    final target = File(p.join(dir.path, p.relative(f.path, from: fixtureRepoPath)));
    target.parent.createSync(recursive: true);
    f.copySync(target.path);
  }
  return dir.path;
}

/// Snapshot of every file's text in the bank, to check saves are stable.
Map<String, String> bankTexts(String repo) => {
      for (final f in Directory(p.join(repo, 'banks', 'bs7671')).listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.yaml')) p.relative(f.path, from: repo): f.readAsStringSync(),
    };

const newQ = Question(
  id: '',
  sectionId: 'part-6',
  question: 'Which instrument measures insulation resistance?',
  answers: [Answer(text: 'Insulation resistance tester', correct: true), Answer(text: 'Clamp meter')],
);

void main() {
  test('saveQuestion new gets id and appends', () async {
    final editor = BankEditor(copyRepo());
    final r = await editor.saveQuestion(folder, newQ);
    final qs = r.bank!.questionsBySection['part-6']!;
    expect(qs.length, 2);
    expect(isValidQuestionId(qs.last.id), isTrue);
    expect(qs.last.question, newQ.question);
    expect(r.issues, isEmpty);
  });

  test('saveQuestion edits in place and keeps the id', () async {
    final editor = BankEditor(copyRepo());
    final bank = (await editor.load(folder)).bank!;
    final q = bank.questionById('q-7f3a2c9e')!;
    final r = await editor.saveQuestion(folder, q.copyWith(question: 'Reworded?'));
    expect(r.bank!.questionById('q-7f3a2c9e')!.question, 'Reworded?');
    expect(r.bank!.questionsBySection['part-4-ads']!.first.id, 'q-7f3a2c9e');
  });

  test('saveQuestion moves between sections', () async {
    final editor = BankEditor(copyRepo());
    final q = (await editor.load(folder)).bank!.questionById('q-7f3a2c9e')!;
    final r = await editor.saveQuestion(folder, q.copyWith(sectionId: 'part-6'));
    expect(r.bank!.questionsBySection['part-4-ads']!.map((x) => x.id), isNot(contains('q-7f3a2c9e')));
    expect(r.bank!.questionsBySection['part-6']!.last.id, 'q-7f3a2c9e');
  });

  test('addSection, rename and delete an empty section', () async {
    final editor = BankEditor(copyRepo());
    var r = await editor.addSection(folder, 'Safe isolation', parentId: 'part-6');
    final section = r.bank!.sectionById('safe-isolation')!;
    expect(section.file, 'sections/safe-isolation.yaml');
    expect(r.bank!.sectionAndDescendants('part-6'), contains('safe-isolation'));
    r = await editor.renameSection(folder, 'safe-isolation', 'Safe isolation procedure');
    expect(r.bank!.sectionById('safe-isolation')!.title, 'Safe isolation procedure');
    r = await editor.deleteSection(folder, 'safe-isolation');
    expect(r.bank!.sectionById('safe-isolation'), isNull);
    expect(File(p.join(editor.repoPath, 'banks', 'bs7671', 'sections', 'safe-isolation.yaml')).existsSync(), isFalse);
    expect(r.issues, isEmpty);
  });

  test('deleteSection non-empty throws', () async {
    final editor = BankEditor(copyRepo());
    expect(() => editor.deleteSection(folder, 'part-4'), throwsA(isA<SectionNotEmptyException>()));
  });

  test('moveSection into descendant throws; to root works', () async {
    final editor = BankEditor(copyRepo());
    expect(() => editor.moveSection(folder, 'part-4', newParentId: 'part-4-ads', index: 0), throwsArgumentError);
    final r = await editor.moveSection(folder, 'part-4-ads', index: 0);
    expect(r.bank!.sections.map((s) => s.id), ['part-4-ads', 'part-4', 'part-6']);
    expect(r.issues, isEmpty);
  });

  test('delete, move, tag and reorder questions', () async {
    final editor = BankEditor(copyRepo());
    var r = await editor.tagQuestions(folder, {'q-aa11bb22', 'q-cc33dd44'}, 'revision');
    expect(r.bank!.questionById('q-cc33dd44')!.tags, ['testing', 'revision']);
    r = await editor.moveQuestions(folder, {'q-aa11bb22'}, 'part-6');
    expect(r.bank!.questionsBySection['part-6']!.map((q) => q.id), ['q-cc33dd44', 'q-aa11bb22']);
    r = await editor.reorderQuestion(folder, 'part-6', 'q-aa11bb22', 0);
    expect(r.bank!.questionsBySection['part-6']!.map((q) => q.id), ['q-aa11bb22', 'q-cc33dd44']);
    r = await editor.deleteQuestions(folder, {'q-aa11bb22'});
    expect(r.bank!.questionById('q-aa11bb22'), isNull);
    expect(r.issues, isEmpty);
  });

  group('removeLabel', () {
    /// A repo where three questions carry the draft label and one other label.
    Future<BankEditor> draftRepo() async {
      final editor = BankEditor(copyRepo());
      final bank = (await editor.load(folder)).bank!;
      for (final id in ['q-7f3a2c9e', 'q-aa11bb22', 'q-cc33dd44']) {
        await editor.saveQuestion(folder, bank.questionById(id)!.copyWith(labels: ['claude-draft', 'source: book']));
      }
      return editor;
    }

    test('takes the label off only the chosen questions and keeps other labels', () async {
      final editor = await draftRepo();
      final r = await editor.removeLabel(folder, 'claude-draft', ids: {'q-aa11bb22'});
      expect(r.bank!.questionById('q-aa11bb22')!.labels, ['source: book']);
      expect(r.bank!.questionById('q-7f3a2c9e')!.labels, ['claude-draft', 'source: book']);
      expect(r.bank!.questionById('q-cc33dd44')!.labels, ['claude-draft', 'source: book']);
      expect(r.issues, isEmpty);
    });

    test('with no ids takes the label off every question in the bank', () async {
      final editor = await draftRepo();
      final r = await editor.removeLabel(folder, 'claude-draft');
      expect([for (final q in r.bank!.allQuestions) ...q.labels.where((l) => l == 'claude-draft')], isEmpty);
      expect(r.bank!.questionById('q-7f3a2c9e')!.labels, ['source: book']);
      expect(r.issues, isEmpty);
    });

    test('leaves files alone when no question has the label', () async {
      final editor = BankEditor(copyRepo());
      final before = bankTexts(editor.repoPath);
      await editor.removeLabel(folder, 'claude-draft');
      expect(bankTexts(editor.repoPath), before);
    });
  });

  test('createBank and saveMeta', () async {
    final editor = BankEditor(copyRepo());
    var r = await editor.createBank('Inspection & Testing');
    expect(r.folder, 'banks/inspection-testing');
    expect(r.bank!.meta.title, 'Inspection & Testing');
    expect(r.issues, isEmpty);
    r = await editor.saveMeta(r.folder, r.bank!.meta.copyWith(colour: '#2E7D32', description: () => 'Testing questions'));
    expect(r.bank!.meta.colour, '#2E7D32');
    expect(r.bank!.meta.description, 'Testing questions');
  });

  test('saving bank details keeps the book outline and guide', () async {
    final repo = copyRepo();
    final yaml = File(p.join(repo, folder, 'bank.yaml'));
    yaml.writeAsStringSync(yaml.readAsStringSync().replaceFirst(
          'sections:',
          'book:\n  - id: "4"\n    title: Protection for safety\n    confused_with: ["5"]\n'
              '  - id: "5"\n    title: Selection and erection\n'
              'guide:\n  - title: Part 4 or Part 5?\n    text: Part 4 first.\n    places: ["4"]\n'
              'sections:',
        ));
    final editor = BankEditor(repo);
    final before = (await editor.load(folder)).bank!;
    expect(before.book, hasLength(2));
    final r = await editor.saveMeta(folder, before.meta.copyWith(colour: '#2E7D32'));
    expect(r.issues, isEmpty);
    expect(r.bank!.book, before.book);
    expect(r.bank!.guide, before.guide);
  });

  test('saveTests writes templates', () async {
    final editor = BankEditor(copyRepo());
    final r = await editor.saveTests(folder, const [
      TestTemplate(id: 'quick', title: 'Quick', timeLimitMinutes: 10, passMarkPercent: 70, sections: [TestSection(sectionId: 'part-6', count: 1)]),
    ]);
    expect(r.bank!.tests.single.title, 'Quick');
  });

  test('edited files stay valid and stable', () async {
    final repo = copyRepo();
    final editor = BankEditor(repo);
    await editor.saveQuestion(folder, newQ);
    expect(await validateBank(DirectorySource(repo), folder), isEmpty);
    final once = bankTexts(repo);
    final bank = (await editor.load(folder)).bank!;
    await editor.saveQuestion(folder, bank.questionById('q-7f3a2c9e')!);
    expect(bankTexts(repo), once);
  });

  test('csv imports valid rows and reports bad ones', () async {
    final editor = BankEditor(copyRepo());
    const csvText = 'section,question,a,b,c,d,e,f,correct,hint,explanation,reference,tags,image\n'
        'part-6,What is tested first?,Continuity,Insulation,,,,,a,Dead before live,Continuity first,Section 643,testing;order,\n'
        'Part 6 — Inspection and testing,Bad row?,One,Two,,,,,e,,,,,\n'
        'nowhere,Lost?,One,Two,,,,,a,,,,,\n';
    final result = await importCsv(editor, folder, csvText);
    expect(result.added, 1);
    expect(result.errors, ['Row 3: correct answer "e" is blank', 'Row 4: unknown section "nowhere"']);
    final q = (await editor.load(folder)).bank!.questionsBySection['part-6']!.last;
    expect(q.question, 'What is tested first?');
    expect(q.correctAnswer.text, 'Continuity');
    expect(q.hint, 'Dead before live');
    expect(q.tags, ['testing', 'order']);
  });

  test('csv with the wrong header is refused', () async {
    final editor = BankEditor(copyRepo());
    final result = await importCsv(editor, folder, 'question,answer\nQ,A\n');
    expect(result.added, 0);
    expect(result.errors.single, startsWith('The first row must be:'));
  });

  test('large image is resized under 1 MB', () async {
    final repo = copyRepo();
    final noise = img.Image(width: 2400, height: 2400);
    final rnd = Random(1);
    for (final px in noise) {
      px.setRgb(rnd.nextInt(256), rnd.nextInt(256), rnd.nextInt(256));
    }
    final source = File(p.join(repo, 'Big Photo.png'))..writeAsBytesSync(img.encodePng(noise));
    expect(source.lengthSync(), greaterThan(1024 * 1024));
    final bankDir = p.join(repo, 'banks', 'bs7671');
    final rel = await importImage(bankDir, source.path);
    expect(rel, 'images/big-photo.jpg');
    final out = File(p.join(bankDir, 'images', 'big-photo.jpg'));
    expect(out.lengthSync(), lessThanOrEqualTo(1024 * 1024));
    final decoded = img.decodeJpg(out.readAsBytesSync())!;
    expect(max(decoded.width, decoded.height), lessThanOrEqualTo(1600));
  });

  test('small image is copied as is, with a unique name', () async {
    final repo = copyRepo();
    final bankDir = p.join(repo, 'banks', 'bs7671');
    final source = File(p.join(bankDir, 'images', 'table-41-1.png'));
    final rel = await importImage(bankDir, source.path);
    expect(rel, 'images/table-41-1-2.png');
    expect(File(p.join(bankDir, 'images', 'table-41-1-2.png')).readAsBytesSync(), source.readAsBytesSync());
  });

  test('unsupported image type is refused', () async {
    final repo = copyRepo();
    final source = File(p.join(repo, 'anim.gif'))..writeAsBytesSync([0x47, 0x49, 0x46]);
    expect(() => importImage(p.join(repo, 'banks', 'bs7671'), source.path),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Image must be PNG, JPG or WebP')));
  });
}
