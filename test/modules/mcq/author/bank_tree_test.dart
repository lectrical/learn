import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:lectrical_learn/modules/mcq/author/bank_tree.dart';
import 'package:material_ui/material_ui.dart';

import 'author_tags_screen_test.dart' show answer, authorTest, bankOf, part4, part6, pump, tap;
import 'bank_editor_test.dart' show folder;

const bankTitle = 'BS 7671 Wiring Regulations';
const ads = 'Automatic disconnection';

double left(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dx;

Finder row(String id) => find.byKey(Key('tree-section-$id'));

Finder inRow(String id, Finder what) => find.descendant(of: row(id), matching: what);

/// How many guide lines run down beside the section [id].
int guides(WidgetTester tester, String id) => tester
    .widgetList<CustomPaint>(inRow(id, find.byType(CustomPaint)))
    .map((p) => p.painter)
    .whereType<TreeGuides>()
    .single
    .levels;

void main() {
  authorTest('bank, category and section are nested, each indented further', (tester) async {
    await pump(tester, '/mcq/author');
    expect(left(tester, part4) - left(tester, bankTitle), greaterThanOrEqualTo(16));
    expect(left(tester, ads) - left(tester, part4), greaterThanOrEqualTo(16));
    expect(left(tester, part6), left(tester, part4), reason: 'sections at the same level line up');

    // A category (a section holding others) is an open folder; the rest are pages.
    expect(inRow('part-4', find.byIcon(FLucideIcons.folderOpen)), findsOneWidget);
    expect(inRow('part-4-ads', find.byIcon(FLucideIcons.fileText)), findsOneWidget);
    expect(inRow('part-6', find.byIcon(FLucideIcons.fileText)), findsOneWidget);

    // Guide lines run down beside nested rows, one for each level above.
    expect(guides(tester, 'part-4'), 1);
    expect(guides(tester, 'part-4-ads'), 2);
    expect(guides(tester, 'part-6'), 1);
  });

  authorTest('each level looks like its own kind of item, with room around it', (tester) async {
    await pump(tester, '/mcq/author');
    TextStyle style(String text) => tester.widget<Text>(find.text(text)).style!;
    expect(style(bankTitle).fontWeight, FontWeight.w700);
    expect(style(bankTitle).fontSize, greaterThan(style(part6).fontSize!));
    expect(style(part4).fontWeight, FontWeight.w600, reason: 'a category stands out from its sections');
    expect(style(part6).fontWeight, isNot(FontWeight.w600));
    expect(style(ads).fontWeight, isNot(FontWeight.w600));

    expect(tester.getSize(find.byKey(const Key('tree-bank-bs7671'))).height, greaterThanOrEqualTo(48));
    for (final id in ['part-4', 'part-4-ads', 'part-6']) {
      expect(tester.getSize(row(id)).height, greaterThanOrEqualTo(40), reason: id);
    }
  });

  authorTest('counts and menus line up in one column', (tester) async {
    await pump(tester, '/mcq/author');
    final counts = {
      for (final k in ['bank-count-bs7671', 'count-part-4', 'count-part-4-ads', 'count-part-6'])
        k: tester.widget<Text>(find.descendant(of: find.byKey(Key(k)), matching: find.byType(Text))).data,
    };
    expect(counts.values, ['4', '3', '2', '1'], reason: 'a category counts the questions inside it too');
    final countEdges = {for (final k in counts.keys) tester.getTopRight(find.byKey(Key(k))).dx};
    expect(countEdges, hasLength(1));
    final menus = ['bank-menu-bs7671', 'section-menu-part-4', 'section-menu-part-4-ads', 'section-menu-part-6'];
    expect({for (final k in menus) tester.getTopRight(find.byKey(Key(k))).dx}, hasLength(1));
  });

  authorTest('a long title takes two lines at most, and shows in full on hover', (tester) async {
    const long = 'Understand the requirements for selection and erection of equipment for electrical installations';
    await pump(tester, '/mcq/author', prepare: (e) => e.addSection(folder, long));
    final text = tester.widget<Text>(find.text(long));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.ancestor(of: find.text(long), matching: find.byType(FTooltip)), findsOneWidget);
  });

  authorTest('a category folds away and opens again', (tester) async {
    await pump(tester, '/mcq/author');
    await tap(tester, find.byKey(const Key('fold-part-4')));
    expect(find.text(ads), findsNothing);
    expect(find.text(part6), findsOneWidget);
    expect(inRow('part-4', find.byIcon(FLucideIcons.folder)), findsOneWidget, reason: 'a closed folder');
    await tap(tester, find.byKey(const Key('fold-part-4')));
    expect(find.text(ads), findsOneWidget);
  });

  authorTest('a bank folds away to its heading', (tester) async {
    await pump(tester, '/mcq/author');
    await tap(tester, find.byKey(const Key('fold-bank-bs7671')));
    expect(find.text(bankTitle), findsOneWidget);
    expect(find.text(part4), findsNothing);
    expect(find.text(part6), findsNothing);
    await tap(tester, find.byKey(const Key('fold-bank-bs7671')));
    expect(find.text(part6), findsOneWidget);
  });

  authorTest('a section is added at the top level of a bank', (tester) async {
    final repo = await pump(tester, '/mcq/author');
    await tap(tester, find.byKey(const Key('add-section-bs7671')));
    expect(find.text('New section in $bankTitle'), findsOneWidget);
    await answer(tester, 'Part 7 — Special locations');
    final bank = await bankOf(tester, repo);
    expect(bank.sections.map((s) => s.title), [part4, part6, 'Part 7 — Special locations']);
    expect(left(tester, 'Part 7 — Special locations'), left(tester, part6));
  });

  authorTest('a section is added inside a category', (tester) async {
    final repo = await pump(tester, '/mcq/author');
    await tap(tester, find.byKey(const Key('add-inside-part-4')));
    expect(find.text('New section inside $part4'), findsOneWidget);
    await answer(tester, 'Additional protection');
    final bank = await bankOf(tester, repo);
    expect(bank.sections.first.children.map((s) => s.title), [ads, 'Additional protection']);
    expect(left(tester, 'Additional protection'), left(tester, ads));
  });

  authorTest('adding a section inside a plain section makes it a category', (tester) async {
    final repo = await pump(tester, '/mcq/author');
    expect(find.byKey(const Key('fold-part-6')), findsNothing);
    await tap(tester, find.byKey(const Key('section-menu-part-6')));
    await tap(tester, find.text('Add section inside'));
    expect(find.text('New section inside $part6'), findsOneWidget);
    await answer(tester, 'Safe isolation');
    final bank = await bankOf(tester, repo);
    expect(bank.sections.last.children.map((s) => s.title), ['Safe isolation']);
    expect(find.byKey(const Key('fold-part-6')), findsOneWidget);
    expect(inRow('part-6', find.byIcon(FLucideIcons.folderOpen)), findsOneWidget);
    expect(left(tester, 'Safe isolation'), left(tester, ads));
  });

  authorTest('the chosen section is marked by more than colour', (tester) async {
    await pump(tester, '/mcq/author');
    await tap(tester, find.text(part6));
    expect(inRow('part-6', find.byKey(const Key('chosen-marker'))), findsOneWidget);
    expect(inRow('part-4', find.byKey(const Key('chosen-marker'))), findsNothing);
  });

  authorTest('the banks column can be widened by dragging its edge', (tester) async {
    await pump(tester, '/mcq/author');
    final before = tester.getSize(find.byKey(const Key('pane-banks'))).width;
    await tester.drag(find.byKey(const Key('banks-edge')), const Offset(120, 0));
    await tester.pump();
    expect(tester.getSize(find.byKey(const Key('pane-banks'))).width, before + 120);
  });
}
