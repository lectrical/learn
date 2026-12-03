import 'dart:io';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_editor.dart';
import 'package:lectrical_learn/modules/mcq/author/csv_import.dart';
import 'package:path/path.dart' as p;

import 'bank_editor_test.dart' show bankTexts, copyRepo, folder, newQ;

// Fixture tags: q-7f3a2c9e has [ads, earthing], q-cc33dd44 has [testing].

void main() {
  test('addTag makes an id from the title', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing and bonding');
    var r = await editor.addTag(folder, TagKind.topic, 'Earthing and bonding');
    expect(r.bank!.topics.map((t) => t.id), ['earthing-and-bonding', 'earthing-and-bonding-2']);
    r = await editor.addTag(folder, TagKind.skill, 'Earthing and bonding');
    expect(r.bank!.skills.single.id, 'earthing-and-bonding-3');
    r = await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing-and-bonding');
    expect(r.bank!.tagById('earthing-and-bonding')!.children.single.id, 'bonding');
    expect(r.issues, isEmpty);
  });

  test('renameTag keeps the id', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing');
    await editor.renameTag(folder, 'earthing', 'Earthing systems');
    final r = await editor.renameTag(folder, 'bonding', 'Main bonding');
    expect(r.bank!.tagById('earthing')!.title, 'Earthing systems');
    expect(r.bank!.tagById('bonding')!.title, 'Main bonding');
  });

  test('the first tag turns old tags into labels', () async {
    final editor = BankEditor(copyRepo());
    var bank = (await editor.load(folder)).bank!;
    expect(oldTagCount(bank), 3);
    await editor.saveQuestion(folder, bank.questionById('q-7f3a2c9e')!.copyWith(labels: ['x', 'ads']));
    final r = await editor.addTag(folder, TagKind.skill, 'Tables');
    bank = r.bank!;
    expect(r.issues, isEmpty);
    expect(bank.questionById('q-7f3a2c9e')!.tags, isEmpty);
    expect(bank.questionById('q-7f3a2c9e')!.labels, ['x', 'ads', 'earthing']);
    expect(bank.questionById('q-cc33dd44')!.labels, ['testing']);
    expect(oldTagCount(bank), 0);
  });

  test('a first smaller topic takes the questions over', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.tagQuestions(folder, {'q-7f3a2c9e', 'q-aa11bb22'}, 'earthing');
    var r = await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing');
    expect(r.issues, isEmpty);
    expect(r.bank!.questionById('q-7f3a2c9e')!.tags, ['bonding']);
    r = await editor.addTag(folder, TagKind.topic, 'PME', parentId: 'earthing');
    expect(r.bank!.questionById('q-7f3a2c9e')!.tags, ['bonding']);
    expect(r.issues, isEmpty);
  });

  test('tagUses counts questions using it or anything inside it, once each', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing');
    await editor.addTag(folder, TagKind.topic, 'PME', parentId: 'earthing');
    await editor.tagQuestions(folder, {'q-7f3a2c9e', 'q-aa11bb22'}, 'bonding');
    final r = await editor.tagQuestions(folder, {'q-7f3a2c9e'}, 'pme');
    expect(tagUses(r.bank!, 'bonding'), 2);
    expect(tagUses(r.bank!, 'earthing'), 2);
    expect(tagUses(r.bank!, 'nope'), 0);
  });

  test('deleteTag takes it off questions, with its smaller topics', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.skill, 'Tables');
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing');
    await editor.tagQuestions(folder, {'q-7f3a2c9e'}, 'bonding');
    await editor.tagQuestions(folder, {'q-7f3a2c9e'}, 'tables');
    final r = await editor.deleteTag(folder, 'earthing');
    expect(r.issues, isEmpty);
    expect(r.bank!.topics, isEmpty);
    expect(r.bank!.questionById('q-7f3a2c9e')!.tags, ['tables']);
  });

  test('deleting the last smaller topic leaves the big one usable', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing');
    await editor.deleteTag(folder, 'bonding');
    final r = await editor.tagQuestions(folder, {'q-7f3a2c9e'}, 'earthing');
    expect(r.issues, isEmpty);
  });

  test('moveTag reorders inside its own list', () async {
    final editor = BankEditor(copyRepo());
    for (final t in ['A', 'B', 'C']) {
      await editor.addTag(folder, TagKind.topic, t);
    }
    await editor.addTag(folder, TagKind.topic, 'A1', parentId: 'a');
    await editor.addTag(folder, TagKind.topic, 'A2', parentId: 'a');
    var r = await editor.moveTag(folder, 'c', 0);
    expect(r.bank!.topics.map((t) => t.id), ['c', 'a', 'b']);
    r = await editor.moveTag(folder, 'a1', 1);
    expect(r.bank!.tagById('a')!.children.map((t) => t.id), ['a2', 'a1']);
  });

  test('other edits keep topics, skills and labels', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.addTag(folder, TagKind.skill, 'Tables');
    await editor.renameSection(folder, 'part-6', 'Testing');
    await editor.addSection(folder, 'Extra');
    await editor.moveSection(folder, 'extra', index: 0);
    await editor.deleteSection(folder, 'extra');
    final meta = (await editor.load(folder)).bank!.meta;
    await editor.saveMeta(folder, meta.copyWith(title: 'New title'));
    final r = await editor.saveQuestion(folder, newQ);
    expect(r.bank!.meta.title, 'New title');
    expect(r.bank!.topics.single.id, 'earthing');
    expect(r.bank!.skills.single.id, 'tables');
    expect(r.bank!.questionById('q-cc33dd44')!.labels, ['testing']);
  });

  test('nothing is written when a section file is broken', () async {
    final repo = copyRepo();
    final editor = BankEditor(repo);
    // The last file, so a careless edit would already have written the others.
    File(p.join(repo, 'banks', 'bs7671', 'sections', 'part-6-inspection-testing.yaml')).writeAsStringSync('section: [oops');
    final before = bankTexts(repo);
    await expectLater(editor.addTag(folder, TagKind.topic, 'Earthing'), throwsA(isA<BankFileBrokenException>()));
    expect(bankTexts(repo), before);
  });

  test('csv: an unknown tag is a row error', () async {
    final editor = BankEditor(copyRepo());
    await editor.addTag(folder, TagKind.topic, 'Earthing');
    await editor.addTag(folder, TagKind.topic, 'Bonding', parentId: 'earthing');
    const csvText = 'section,question,a,b,c,d,e,f,correct,hint,explanation,reference,tags,image\n'
        'part-6,One?,A,B,,,,,a,,,,x,\n'
        'part-6,Two?,A,B,,,,,a,,,,bonding,\n'
        'part-6,Three?,A,B,,,,,a,,,,earthing,\n';
    final r = await importCsv(editor, folder, csvText);
    expect(r.added, 1);
    expect(r.errors, ['Row 2: unknown tag "x"', 'Row 4: tag "earthing" has smaller topics: use one of those']);
    expect(await validateBank(DirectorySource(editor.repoPath), folder), isEmpty);
  });

  test('csv: the labels column is optional', () async {
    final editor = BankEditor(copyRepo());
    const head = 'section,question,a,b,c,d,e,f,correct,hint,explanation,reference,tags,image';
    var r = await importCsv(editor, folder, '$head,labels\npart-6,One?,A,B,,,,,a,,,,,,paper-q01; check\n');
    expect(r.errors, isEmpty);
    expect(r.added, 1);
    expect((await editor.load(folder)).bank!.questionsBySection['part-6']!.last.labels, ['paper-q01', 'check']);
    r = await importCsv(editor, folder, '$head\npart-6,Two?,A,B,,,,,a,,,,,\n');
    expect(r.errors, isEmpty);
    expect(r.added, 1);
  });
}
