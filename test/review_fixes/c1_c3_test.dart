import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
import 'package:path/path.dart' as p;

import '../modules/mcq/author/bank_editor_test.dart' show copyRepo, newQ;

const folder = 'banks/bs7671';

void main() {
  test('C3: the release manifest allows internet access', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });

  group('C1: never write over a file that did not parse', () {
    late String repo;
    late File section;
    const broken = 'section: part-6\nquestions:\n  - id: q-11111111\n    question: One?\n    answers: [a, {text: b, correct: true}]\n'
        '  - id: q-22222222\n     question: bad indent\n';

    setUp(() {
      repo = copyRepo();
      section = File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml'))..writeAsStringSync(broken);
    });

    test('saving a question into a broken section file is refused and the file is untouched', () async {
      final editor = BankEditor(repo);
      await expectLater(
        editor.saveQuestion(folder, newQ),
        throwsA(isA<BankFileBrokenException>().having((e) => e.message, 'message', startsWith('Fix the YAML error in banks/bs7671/sections/part-6-inspection-testing.yaml:'))),
      );
      expect(section.readAsStringSync(), broken);
    });

    test('moving questions into a broken section file is refused', () async {
      final editor = BankEditor(repo);
      await expectLater(editor.moveQuestions(folder, {'q-aa11bb22'}, 'part-6'), throwsA(isA<BankFileBrokenException>()));
      expect(section.readAsStringSync(), broken);
    });

    test('saving tests over a broken tests.yaml is refused', () async {
      final tests = File(p.join(repo, 'banks', 'bs7671', 'tests.yaml'))..writeAsStringSync('tests:\n  - id: [oops\n');
      final editor = BankEditor(repo);
      await expectLater(editor.saveTests(folder, const []), throwsA(isA<BankFileBrokenException>()));
      expect(tests.readAsStringSync(), 'tests:\n  - id: [oops\n');
    });

    test('changing bank.yaml is refused while a section entry in it is broken', () async {
      final bankYaml = File(p.join(repo, 'banks', 'bs7671', 'bank.yaml'));
      final text = bankYaml.readAsStringSync().replaceFirst('  - id: part-6\n', '  - ident: part-6\n');
      bankYaml.writeAsStringSync(text);
      final editor = BankEditor(repo);
      final bank = (await loadBank(DirectorySource(repo), folder)).bank!;
      await expectLater(editor.saveMeta(folder, bank.meta.copyWith(title: 'New title')), throwsA(isA<BankFileBrokenException>()));
      expect(bankYaml.readAsStringSync(), text);
    });

    test('other sections can still be edited', () async {
      final editor = BankEditor(repo);
      final r = await editor.saveQuestion(folder, newQ.copyWith(sectionId: 'part-4'));
      expect(r.bank!.questionsBySection['part-4']!.length, 2);
    });
  });
}
