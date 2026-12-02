// Flutter's accessibility checks on every learner screen, on a phone in each
// theme: big enough tap targets (48×48), a label on everything tappable, and
// readable text on the real rendered screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../modules/mcq/learn/mock_flow_test.dart' show startMock;
import '../modules/mcq/learn/practice_flow_test.dart' show startPractice;

const q1 = 'q-7f3a2c9e';
const q2 = 'q-aa11bb22';

/// Each screen: its name, and how to get its route (after seeding).
final screens = <(String, Future<String> Function(Harness h))>[
  ('home', (h) async => '/'),
  ('multiple choice home', (h) async => '/mcq'),
  ('bank', (h) async => '/mcq/bank/bs7671'),
  ('practice setup', (h) async => '/mcq/bank/bs7671/practice'),
  ('mock setup', (h) async => '/mcq/bank/bs7671/mock'),
  ('practice question', (h) async => '/mcq/session/${await startPractice(h, [q1, q2])}'),
  ('mock question', (h) async => '/mcq/session/${await startMock(h, [q1, q2])}'),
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
    'review',
    (h) async {
      final id = await startPractice(h, [q1, q2]);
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
];

void main() {
  for (final palette in allPalettes) {
    for (final (name, route) in screens) {
      testWidgets('$name is accessible in ${palette.name} ${palette.brightness.name}', (tester) async {
        usePhoneScreen(tester);
        final semantics = tester.ensureSemantics();
        final h = (await tester.runAsync(Harness.create))!;
        final location = (await tester.runAsync(() async {
          await h.settings.setThemeMode(palette.isDark ? ThemeMode.dark : ThemeMode.light);
          await h.settings.setTheme(themes.firstWhere((t) => t.light == palette || t.dark == palette).id);
          return route(h);
        }))!;
        await tester.pumpWidget(h.app(location));
        await settle(tester);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await unmount(tester);
        semantics.dispose();
      });
    }
  }
}
