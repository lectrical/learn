import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/practice_options.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';

import '../../../helpers/app_harness.dart';
import '../../../helpers/fixture_bank.dart';

Future<Harness> openOptions(WidgetTester tester) async {
  usePhoneScreen(tester);
  final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
  await tester.pumpWidget(h.app('/mcq/bank/placed/practice'));
  await settle(tester);
  await tester.tap(find.byKey(const Key('practice-options')));
  await settle(tester);
  return h;
}

void main() {
  testWidgets('the switches turn the drill on, then the section too', (tester) async {
    final h = await openOptions(tester);
    expect(find.text('Ask the section too'), findsNothing);
    await tapVisible(tester, find.text('Ask where to look first'));
    await settle(tester);
    expect(placeDrillOf(h.settings), PlaceDrill.chapter);
    await tapVisible(tester, find.text('Ask the section too'));
    await settle(tester);
    expect(placeDrillOf(h.settings), PlaceDrill.chapterAndSection);
    await unmount(tester);
  });

  testWidgets('the options line says where to look when on', (tester) async {
    final h = (await tester.runAsync(Harness.create))!;
    expect(practiceOptionsText(h.settings), isNot(contains('Where to look')));
    await tester.runAsync(() => h.settings.setPlaceDrill(PlaceDrill.chapter.name));
    expect(practiceOptionsText(h.settings), contains('Where to look: chapter'));
    await tester.runAsync(() => h.settings.setPlaceDrill(PlaceDrill.chapterAndSection.name));
    expect(practiceOptionsText(h.settings), contains('Where to look: chapter and section'));
  });

  testWidgets('a practice session started with the drill on has place steps', (tester) async {
    final h = await openOptions(tester);
    await tapVisible(tester, find.text('Ask where to look first'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tapVisible(tester, find.byKey(const Key('start-practice')));
    await settle(tester);
    final open = (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))!;
    expect(open.snapshots.any((s) => s.chapterStep != null), isTrue);
    await unmount(tester);
  });
}
