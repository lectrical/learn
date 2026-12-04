import 'package:bank_format/bank_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_harness.dart';
import '../../../core/accessibility_test.dart' show setTheme;
import 'practice_flow_test.dart' show startPractice;

const video = 'Disconnection times explained';
const website = 'Automatic disconnection in practice';

/// Opens a practice session on [ids] and answers the first question.
Future<Harness> answerFirst(WidgetTester tester, List<String> ids, String answer) async {
  final h = (await tester.runAsync(Harness.create))!;
  final id = await tester.runAsync(() => startPractice(h, ids));
  await tester.pumpWidget(h.app('/mcq/session/$id'));
  await settle(tester);
  await tapVisible(tester, find.text(answer));
  await settle(tester);
  return h;
}

void main() {
  testWidgets('the reg comes before the explanation', (tester) async {
    usePhoneScreen(tester);
    await answerFirst(tester, ['q-7f3a2c9e'], '0.4${nbsp}s');
    final reg = tester.getTopLeft(find.text('Reg 411.3.2.2, Table 41.1'));
    final why = tester.getTopLeft(find.textContaining('Table 41.1 sets'));
    expect(reg.dy, lessThan(why.dy));
    await unmount(tester);
  });

  testWidgets('further learning is closed until tapped, then shows each link and its site', (tester) async {
    usePhoneScreen(tester);
    await answerFirst(tester, ['q-7f3a2c9e'], '0.2${nbsp}s');
    expect(find.text('Further learning (2)'), findsOneWidget);
    expect(find.text(video), findsNothing);
    await tapVisible(tester, find.text('Further learning (2)'));
    await settle(tester);
    expect(find.text(video), findsOneWidget);
    expect(find.text(website), findsOneWidget);
    expect(find.text('youtube.com'), findsOneWidget);
    expect(find.text('electrical.theiet.org'), findsOneWidget);
    expect(find.bySemanticsLabel('$video, video, youtube.com'), findsOneWidget);
    expect(find.bySemanticsLabel('$website, website, electrical.theiet.org'), findsOneWidget);
    await tapVisible(tester, find.text('Further learning (2)'));
    await settle(tester);
    expect(find.text(video), findsNothing);
    await unmount(tester);
  });

  testWidgets('tapping a link opens it outside the app', (tester) async {
    usePhoneScreen(tester);
    final h = await answerFirst(tester, ['q-7f3a2c9e'], '0.4${nbsp}s');
    await tapVisible(tester, find.text('Further learning (2)'));
    await settle(tester);
    await tapVisible(tester, find.text(video));
    await settle(tester);
    expect(h.opened, [Uri.parse('https://www.youtube.com/watch?v=abc123')]);
    await unmount(tester);
  });

  for (final palette in allPalettes) {
    testWidgets('the heading is readable on the green and red boxes in ${palette.name} ${palette.brightness.name}',
        (tester) async {
      usePhoneScreen(tester);
      final h = (await tester.runAsync(Harness.create))!;
      final id = await tester.runAsync(() async {
        await setTheme(h, palette);
        return startPractice(h, ['q-7f3a2c9e']);
      });
      await tester.pumpWidget(h.app('/mcq/session/$id'));
      await settle(tester);
      await tapVisible(tester, find.text('0.4${nbsp}s'));
      await settle(tester);
      final colour = tester.widget<Text>(find.text('Further learning (2)')).style!.color!;
      for (final status in [palette.correct, palette.wrong]) {
        expect(contrast(colour, palette.tint(status)), greaterThanOrEqualTo(4.5));
      }
      await unmount(tester);
    });
  }

  testWidgets('a question without links has no further learning', (tester) async {
    usePhoneScreen(tester);
    await answerFirst(tester, ['q-1b2c3d4e'], 'Reduced low voltage');
    expect(find.textContaining('Further learning'), findsNothing);
    await unmount(tester);
  });

  testWidgets('long titles and addresses fit a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = (await tester.runAsync(Harness.create))!;
    final q = h.banks.first.questionById('q-7f3a2c9e')!;
    final long = q.copyWith(further: [
      for (final type in ['video', 'website'])
        FurtherLink(type: type, title: 'A very long title ' * 12, url: 'https://${'very-long-sub-domain.' * 4}example.com/x'),
    ]);
    final id = await tester.runAsync(() => h.sessions.start(
          mode: SessionMode.practice,
          bankId: 'bs7671',
          title: 'Practice',
          picked: [Picked(long, long.sectionId)],
        ));
    await tester.pumpWidget(h.app('/mcq/session/$id'));
    await settle(tester);
    await tapVisible(tester, find.text('0.4${nbsp}s'));
    await settle(tester);
    await tapVisible(tester, find.text('Further learning (2)'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  testWidgets('opened further learning meets the tap target and label guidelines', (tester) async {
    usePhoneScreen(tester);
    final handle = tester.ensureSemantics();
    await answerFirst(tester, ['q-7f3a2c9e'], '0.4${nbsp}s');
    await tapVisible(tester, find.text('Further learning (2)'));
    await settle(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await unmount(tester);
  });
}
