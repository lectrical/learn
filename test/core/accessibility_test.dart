// Flutter's accessibility checks on every learner screen, on a phone in each
// theme: big enough tap targets (48×48), a label on everything tappable, and
// readable text on the real rendered screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/place_choices.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixture_bank.dart';
import '../modules/mcq/learn/finding_your_way_test.dart' show drilled;
import '../modules/mcq/learn/mock_flow_test.dart' show startMock;
import '../modules/mcq/learn/mock_tab_test.dart' show satPaper;
import '../modules/mcq/learn/practice_flow_test.dart' show startPractice;
import '../modules/mcq/learn/place_steps_test.dart' show startDrill;
import '../modules/mcq/learn/practise_tab_test.dart' show answered, practiceBank, tapText;

const q1 = 'q-7f3a2c9e';
const q2 = 'q-aa11bb22';

/// Each screen: its name, and how to get its route (after seeding).
final screens = <(String, Future<String> Function(Harness h))>[
  ('home', (h) async => '/'),
  ('multiple choice home', (h) async => '/mcq'),
  ('bank', (h) async => '/mcq/bank/bs7671'),
  ('practice setup', (h) async => '/mcq/bank/bs7671/practice'),
  (
    'practise tab with a place chosen',
    (h) async {
      h.banks = [placedBank()];
      return '/mcq/bank/placed/practice?place=4';
    },
  ),
  (
    // Its path, Part 4 › Chapter 43, has a step to tap.
    'practise tab with a chapter chosen',
    (h) async {
      h.banks = [placedBank()];
      return '/mcq/bank/placed/practice?place=43';
    },
  ),
  ('mock setup', (h) async => '/mcq/bank/bs7671/mock'),
  ('practice question', (h) async => '/mcq/session/${await startPractice(h, [q1, q2])}'),
  ('mock question', (h) async => '/mcq/session/${await startMock(h, [q1, q2])}'),
  (
    'progress, finding your way',
    (h) async {
      h.banks = [placedBank()];
      await drilled(h);
      return '/mcq/progress';
    },
  ),
  (
    'guide',
    (h) async {
      h.banks = [placedBank()];
      return '/mcq/bank/placed/guide';
    },
  ),
  ('practice key words', (h) async => '/mcq/session/${await placed(h, 'q-50000000')}'),
  ('practice chapter step', (h) async => '/mcq/session/${await placed(h, 'q-50000001')}'),
  (
    'practice how to find it',
    (h) async {
      final id = await placed(h, 'q-50000000', drill: PlaceDrill.off);
      final item = (await h.sessions.load(id)).items.single;
      await h.sessions.answer(item.id, 0, timeMs: 1000);
      return '/mcq/session/$id';
    },
  ),
  (
    'practice section step',
    (h) async {
      final id = await placed(h, 'q-50000001');
      final item = (await h.sessions.load(id)).items.single;
      await h.sessions.pickChapter(item.id, '53');
      return '/mcq/session/$id';
    },
  ),
  (
    'paused',
    (h) async {
      final id = await startMock(h, [q1, q2]);
      await h.sessions.pause(id);
      return '/mcq/session/$id';
    },
  ),
  (
    'results',
    (h) async {
      final id = await startMock(h, [q1, q2]);
      await h.sessions.finish(id);
      return '/mcq/session/$id/results';
    },
  ),
  (
    // The amber "Time's up" box.
    'results, time up',
    (h) async {
      final id = await startMock(h, [q1, q2]);
      await h.sessions.finish(id);
      return '/mcq/session/$id/results?timeup=1';
    },
  ),
  (
    'review',
    (h) async {
      final id = await startPractice(h, [q1, q2]);
      await h.sessions.finish(id);
      return '/mcq/session/$id/review';
    },
  ),
  (
    // The green answer box, with Further learning in it.
    'review, answered right',
    (h) async {
      final id = await startPractice(h, [q1, q2]);
      final v = await h.sessions.load(id);
      await h.sessions.answer(v.items.first.id, v.snapshots.first.correctIndex, timeMs: 1000);
      await h.sessions.finish(id);
      return '/mcq/session/$id/review';
    },
  ),
  (
    'progress',
    (h) async {
      final id = await startPractice(h, [q1]);
      await h.sessions.finish(id);
      return '/mcq/progress';
    },
  ),
  (
    'mock history',
    (h) async {
      final id = await startMock(h, [q1, q2]);
      await h.sessions.finish(id);
      return '/mcq/history';
    },
  ),
  ('settings', (h) async => '/mcq/settings'),
  ('theme credits', (h) async => '/mcq/settings/theme-credits'),
  ('reported problems', (h) async => '/mcq/reports'),
  (
    'error log',
    (h) async {
      h.errorLog.record('A sample error', StackTrace.fromString('#0 main (main.dart:1)'), screen: '/mcq');
      return '/error-log';
    },
  ),
];

/// A drill session on the placed bank's question [id], asking chapter and section.
Future<String> placed(Harness h, String id, {PlaceDrill drill = PlaceDrill.chapterAndSection}) {
  h.banks = [placedBank()];
  return startDrill(h, [id], drill: drill);
}

/// The Practise screen in different states: its name, and what to tap first.
final practiseScreens = <(String, List<String>)>[
  ('topic open', ['Earthing and bonding', 'Bonding']),
  ('skill ticked', ['Tables']),
  ('your stats', ['Your stats', 'Not seen yet']),
  ('options', ['Up to 20 · Random · Answers fixed · No timer']),
];

/// The Progress screen with boxes opened: its name, and what to tap first.
final progressScreens = <(String, List<String>)>[
  ('a Part and finding your way open', ['Part 4', 'Finding your way']),
];

/// A finished mock on the first bank's first two questions, for the chart.
Future<void> finishedMock(Harness h) async {
  final bank = h.banks.first;
  final id = await h.sessions.start(
    mode: SessionMode.mock,
    bankId: bank.meta.id,
    title: 'Mock',
    picked: [for (final q in bank.allQuestions.take(2)) Picked(q, q.sectionId)],
    limitSeconds: 600,
    passMarkPercent: 60,
  );
  await h.sessions.finish(id);
}

Future<void> setTheme(Harness h, AppPalette palette) async {
  await h.settings.setThemeMode(palette.isDark ? ThemeMode.dark : ThemeMode.light);
  await h.settings.setTheme(themes.firstWhere((t) => t.light == palette || t.dark == palette).id);
}

Future<void> check(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  for (final palette in allPalettes) {
    for (final (name, taps) in practiseScreens) {
      testWidgets('practise: $name is accessible in ${palette.name} ${palette.brightness.name}', (tester) async {
        usePhoneScreen(tester);
        final semantics = tester.ensureSemantics();
        final h = (await tester.runAsync(() => Harness.create(banks: [practiceBank(difficulty: 1)])))!;
        await tester.runAsync(() async {
          await setTheme(h, palette);
          for (var i = 0; i < 5; i++) {
            await answered(h, {'b1': false, 'c1': true});
          }
        });
        await tester.pumpWidget(h.app('/mcq/bank/b/practice'));
        await settle(tester);
        for (final t in taps) {
          await tapText(tester, t);
        }
        await check(tester);
        await unmount(tester);
        semantics.dispose();
      });
    }
    for (final (name, taps) in progressScreens) {
      testWidgets('progress: $name is accessible in ${palette.name} ${palette.brightness.name}', (tester) async {
        usePhoneScreen(tester);
        final semantics = tester.ensureSemantics();
        final h = (await tester.runAsync(() => Harness.create(banks: [placedBank()])))!;
        await tester.runAsync(() async {
          await setTheme(h, palette);
          await drilled(h);
          await finishedMock(h);
        });
        await tester.pumpWidget(h.app('/mcq/progress'));
        await settle(tester);
        for (final t in taps) {
          await tapVisible(tester, find.text(t));
          await settle(tester);
        }
        await check(tester);
        await unmount(tester);
        semantics.dispose();
      });
    }
    testWidgets('mock tab: a paper sat before, and make your own, is accessible in ${palette.name} ${palette.brightness.name}', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final semantics = tester.ensureSemantics();
      final h = (await tester.runAsync(Harness.create))!;
      await tester.runAsync(() async {
        await setTheme(h, palette);
        await satPaper(h, right: 3);
      });
      await tester.pumpWidget(h.app('/mcq/bank/bs7671/mock'));
      await settle(tester);
      expect(find.textContaining('Last time'), findsOneWidget);
      await check(tester);
      await tapVisible(tester, find.text('Make your own'));
      await settle(tester);
      await check(tester);
      await unmount(tester);
      semantics.dispose();
    });
    for (final (name, route) in screens) {
      testWidgets('$name is accessible in ${palette.name} ${palette.brightness.name}', (tester) async {
        usePhoneScreen(tester);
        final semantics = tester.ensureSemantics();
        final h = (await tester.runAsync(Harness.create))!;
        final location = (await tester.runAsync(() async {
          await setTheme(h, palette);
          return route(h);
        }))!;
        await tester.pumpWidget(h.app(location));
        await settle(tester);
        await check(tester);
        await unmount(tester);
        semantics.dispose();
      });
    }
  }
}
