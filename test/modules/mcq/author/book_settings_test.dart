import 'package:bank_format/bank_format.dart';
import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';

import 'author_tags_screen_test.dart' show authorTest, bankOf, pumpSettings, tap, wait;

Future<void> type(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await wait(tester);
}

List<BookEntry> flat(List<BookEntry> entries) => [for (final e in entries) ...[e, ...flat(e.children)]];

void main() {
  authorTest('adding a confusion saves it to bank.yaml', (tester) async {
    final repo = await pumpSettings(tester);
    for (final (i, id, title) in [(0, '43', 'Overcurrent'), (1, '433', 'Overload'), (2, '533', 'Devices')]) {
      await tap(tester, find.text('Add place'));
      await type(tester, 'book-id-$i', id);
      await type(tester, 'book-title-$i', title);
    }
    await type(tester, 'book-confused-1', '533');
    await tap(tester, find.text('Save outline'));
    final book = (await bankOf(tester, repo)).book;
    expect(book.map((e) => e.id), ['43', '533']);
    expect(book.first.children.single.id, '433');
    expect(flat(book).firstWhere((e) => e.id == '433').confusedWith, ['533']);
  });

  authorTest('an unknown id is shown as a problem', (tester) async {
    final repo = await pumpSettings(tester);
    await tap(tester, find.text('Add place'));
    await type(tester, 'book-id-0', 'abc');
    await type(tester, 'book-title-0', 'Nowhere');
    expect(find.text('Not a place in the book: abc'), findsOneWidget);
    await tap(tester, find.text('Save outline'));
    expect((await bankOf(tester, repo)).book, isEmpty);
  });

  authorTest('guide rules save and reload', (tester) async {
    final repo = await pumpSettings(tester);
    await tap(tester, find.text('Add rule'));
    await type(tester, 'guide-title-0', 'Part 4 or Part 5?');
    await type(tester, 'guide-text-0', 'Made-up advice.');
    await type(tester, 'guide-places-0', '43, 53');
    await tap(tester, find.text('Save guide'));
    expect((await bankOf(tester, repo)).guide, const [
      GuideRule(title: 'Part 4 or Part 5?', text: 'Made-up advice.', places: ['43', '53']),
    ]);
    await tap(tester, find.text('Save outline'));
    expect((await bankOf(tester, repo)).guide, hasLength(1), reason: 'saving the outline keeps the guide');
  });

  authorTest('removing a place keeps the next one as it was, and editable', (tester) async {
    final repo = await pumpSettings(tester);
    for (final (i, id) in [(0, '41'), (1, '43')]) {
      await tap(tester, find.text('Add place'));
      await type(tester, 'book-id-$i', id);
      await type(tester, 'book-title-$i', 'Title $id');
    }
    await tap(tester, find.byKey(const Key('remove-place-0')));
    await type(tester, 'book-title-0', 'Overcurrent');
    await tap(tester, find.text('Save outline'));
    final book = (await bankOf(tester, repo)).book;
    expect(book.map((e) => (e.id, e.title)), [('43', 'Overcurrent')]);
  });

  authorTest('Part 7 sections sit at chapter level in the outline', (tester) async {
    await pumpSettings(tester);
    for (final (i, id) in [(0, '41'), (1, '411'), (2, '701')]) {
      await tap(tester, find.text('Add place'));
      await type(tester, 'book-id-$i', id);
    }
    double left(int i) => tester.getTopLeft(find.byKey(Key('book-id-$i'))).dx;
    expect(left(2), left(0));
    expect(left(1), greaterThan(left(0)));
  });
}
