// Renders every screen with real fonts and saves PNGs for a visual review.
// Skipped in normal test runs. Run with:
//   $env:SHOTS_DIR = '<folder>'; flutter test test/screenshots
import 'dart:io';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:bank_format/bank_format.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/clock.dart';
import 'package:lectrical_learn/core/router.dart';
import 'package:lectrical_learn/core/settings.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:lectrical_learn/core/palette.dart';
import 'package:lectrical_learn/core/themes.dart';
import 'package:lectrical_learn/modules/mcq/data/bank_store.dart';
import 'package:lectrical_learn/modules/mcq/data/progress_db.dart';
import 'package:lectrical_learn/modules/mcq/data/session_repository.dart';
import 'package:lectrical_learn/modules/mcq/engine/selection.dart';
import 'package:lectrical_learn/modules/mcq/learn/mcq_providers.dart';
import 'package:lectrical_learn/modules/registry.dart';
import 'package:lectrical_learn/modules/mcq/learn/widgets/answer_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../helpers/app_harness.dart';
import '../modules/mcq/learn/practice_setup_test.dart' show answered, practiceBank;

final shotsDir = Platform.environment['SHOTS_DIR'];
const fonts = 'C:/dev/flutter/bin/cache/artifacts/material_fonts';

Future<void> loadFonts() async {
  final roboto = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']) {
    roboto.addFont(Future.value(ByteData.sublistView(File('$fonts/$f').readAsBytesSync())));
  }
  await roboto.load();
  // forui's own font and icons, as the app bundles them.
  const pub = 'C:/Users/portal/AppData/Local/Pub/Cache/hosted/pub.dev';
  await (FontLoader('packages/forui/Inter')..addFont(
        Future.value(ByteData.sublistView(File('$pub/forui-0.28.0/assets/fonts/inter/Inter.ttf').readAsBytesSync())),
      ))
      .load();
  await (FontLoader('packages/forui_lucide/ForuiLucideIcons')..addFont(
        Future.value(ByteData.sublistView(File('$pub/forui_lucide-0.28.0/assets/lucide.ttf').readAsBytesSync())),
      ))
      .load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(File('$fonts/materialicons-regular.otf').readAsBytesSync())));
  await icons.load();
}

/// The starter bank unpacked to a temp folder (so images load).
Future<(String, Bank)> starterRepo() async {
  final dir = Directory.systemTemp.createTempSync('shots_repo_');
  for (final f in ZipDecoder().decodeBytes(File('assets/starter_banks.zip').readAsBytesSync()).files) {
    if (!f.isFile) continue;
    final out = File(p.joinAll([dir.path, ...f.name.split('/')]))..createSync(recursive: true);
    out.writeAsBytesSync(f.content);
  }
  final bank = (await loadBanksRepo(DirectorySource(dir.path))).single.bank!;
  return (dir.path, bank);
}

void main() {
  final skip = shotsDir == null;
  late String repo;
  late Bank bank;

  setUpAll(() async {
    if (skip) return;
    await loadFonts();
    (repo, bank) = await starterRepo();
  });

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    required String location,
    Size size = const Size(390, 844),
    AppPalette palette = auraLight,
    Future<void> Function(Harness h)? seed,
    Future<void> Function(WidgetTester tester)? act,
    Bank? useBank,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = (await tester.runAsync(() => Harness.create(banks: [useBank ?? bank])))!;
    await tester.runAsync(() async {
      await h.settings.setLocalBanksPath(repo);
      if (seed != null) await seed(h);
    });
    final key = GlobalKey();
    var loc = location;
    if (loc.contains('{session}')) {
      final id =
          (await tester.runAsync(() => h.sessions.findOpen(SessionMode.practice)))?.session.id ??
          (await tester.runAsync(() => h.sessions.findOpen(SessionMode.mock)))?.session.id ??
          (await tester.runAsync(() => h.sessions.watchFinished().first))!.first.id;
      loc = loc.replaceAll('{session}', id);
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            settingsProvider.overrideWithValue(h.settings),
            progressDbProvider.overrideWithValue(h.db),
            clockProvider.overrideWithValue(() => h.clock.now),
            sessionRepositoryProvider.overrideWithValue(h.sessions),
            banksProvider.overrideWith((ref) async => h.banks),
            imageRootProvider.overrideWith((ref) async => repo),
          ],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: materialTheme(palette, desktop: size.width >= 1000),
            builder: (context, child) => AppTheme(desktop: size.width >= 1000, child: child!),
            routerConfig: buildRouter(availableModules(), initialLocation: loc),
          ),
        ),
      ),
    );
    await settle(tester, rounds: 40);
    // Let real images decode.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    if (act != null) {
      await act(tester);
      await settle(tester, rounds: 40);
    }
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage();
      return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    File(p.join(shotsDir!, '$name.png'))
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<String> startSession(Harness h, SessionMode mode, {int? limit}) {
    final picked = pickQuestions(bank, [
      SectionRequest(sectionIds: {for (final s in bank.flatSections) s.id}),
    ], random: false).picked;
    return h.sessions.start(
      mode: mode,
      bankId: bank.meta.id,
      title: mode == SessionMode.mock ? 'Sample mock test' : 'Practice — ${bank.meta.title}',
      picked: picked.take(10).toList(),
      limitSeconds: limit,
      passMarkPercent: mode == SessionMode.mock ? 60 : null,
    );
  }

  Future<void> finishedSessions(Harness h) async {
    for (var round = 0; round < 3; round++) {
      final id = await startSession(h, SessionMode.mock, limit: 900);
      final v = await h.sessions.load(id);
      for (var i = 0; i < v.items.length; i++) {
        final right = (i + round) % 3 != 0;
        await h.sessions.answer(
          v.items[i].id,
          right ? v.snapshots[i].correctIndex : (v.snapshots[i].correctIndex + 1) % v.snapshots[i].answers.length,
          timeMs: 1000,
        );
      }
      await h.sessions.finish(id);
      h.clock.advance(const Duration(days: 1));
    }
  }

  Future<void> tapText(WidgetTester t, String text) async {
    final f = find.text(text);
    for (var i = 0; i < 8 && f.evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -250));
      await t.pump();
    }
    await t.ensureVisible(f.first);
    await t.pump();
    await t.tap(f.first, warnIfMissed: false);
  }

  const phone = Size(390, 844);
  const window = Size(1280, 800);

  for (final palette in [auraDark, auraSoft, auraLight]) {
    for (final (sizeName0, size) in [('phone', phone), ('window', window)]) {
      final sizeName = '${palette.id}-$sizeName0';
      testWidgets('$sizeName learner screens', skip: skip, (tester) async {
        await shoot(tester, '$sizeName-01-home', location: '/', size: size, palette: palette);
        await shoot(
          tester,
          '$sizeName-02-mcq-home',
          location: '/mcq',
          size: size,
          palette: palette,
          seed: (h) async {
            await finishedSessions(h);
            final id = await startSession(h, SessionMode.practice);
            await h.sessions.pause(id);
          },
        );
        await shoot(
          tester,
          '$sizeName-03-bank',
          location: '/mcq/bank/sample-electrical',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(
          tester,
          '$sizeName-04-practice-setup',
          location: '/mcq/bank/sample-electrical/practice',
          size: size,
          palette: palette,
        );
        for (final (name, taps) in [
          ('topics', ['Heat and fire', 'Earthing and bonding', 'Bonding', 'Colours']),
          ('skills', ['Skills', 'Tables']),
          ('stats', ['Your stats', 'Wrong last time']),
          ('options', ['Up to 20 · Random · Answers fixed · No timer']),
        ]) {
          await shoot(
            tester,
            '$sizeName-04-practise-$name',
            location: '/mcq/bank/b/practice${name == 'topics' ? '?sections=s' : ''}',
            size: size,
            palette: palette,
            useBank: practiceBank(difficulty: 1),
            seed: (h) async {
              for (var i = 0; i < 5; i++) {
                await answered(h, {'b1': false, 'b2': i == 0, 'c1': true, 'e1': i.isEven});
              }
            },
            act: (t) async {
              for (final text in taps) {
                await t.tap(find.text(text));
                await settle(t);
              }
            },
          );
        }
        await shoot(
          tester,
          '$sizeName-05-session-question',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) => startSession(h, SessionMode.practice),
        );
        await shoot(
          tester,
          '$sizeName-06-session-hint',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) => startSession(h, SessionMode.practice),
          act: (t) async {
            // A question with a place gives its hint step by step.
            for (var i = 0; i < 4 && find.text('Where to look').evaluate().isNotEmpty; i++) {
              await tapText(t, 'Where to look');
              await t.pumpAndSettle();
            }
            if (find.text('Hint').evaluate().isNotEmpty) await tapText(t, 'Hint');
          },
        );
        await shoot(
          tester,
          '$sizeName-07-session-wrong',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) => startSession(h, SessionMode.practice),
          act: (t) => tapText(t, '5${nbsp}s'),
        );
        await shoot(
          tester,
          '$sizeName-08-session-image',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) async {
            final q = bank.allQuestions.firstWhere((q) => q.image != null);
            await h.sessions.start(
              mode: SessionMode.practice,
              bankId: bank.meta.id,
              title: 'Practice',
              picked: [Picked(q, q.sectionId)],
            );
          },
        );
        await shoot(
          tester,
          '$sizeName-09-mock-question',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) => startSession(h, SessionMode.mock, limit: 900),
          act: (t) => tapText(t, '0.4${nbsp}s'),
        );
        await shoot(
          tester,
          '$sizeName-10-mock-grid',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) => startSession(h, SessionMode.mock, limit: 240),
          act: (t) => t.tap(find.bySemanticsLabel('All questions')),
        );
        await shoot(
          tester,
          '$sizeName-11-mock-submit',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) => startSession(h, SessionMode.mock, limit: 900),
          act: (t) => t.tap(find.bySemanticsLabel('Submit test')),
        );
        await shoot(
          tester,
          '$sizeName-12-paused',
          location: '/mcq/session/{session}',
          size: size,
          palette: palette,
          seed: (h) async {
            final id = await startSession(h, SessionMode.mock, limit: 900);
            h.clock.advance(const Duration(minutes: 3));
            await h.sessions.pause(id);
          },
        );
        await shoot(
          tester,
          '$sizeName-13-results',
          location: '/mcq/session/{session}/results',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(
          tester,
          '$sizeName-14-review',
          location: '/mcq/session/{session}/review',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(
          tester,
          '$sizeName-15-progress',
          location: '/mcq/progress',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(tester, '$sizeName-16-settings', location: '/mcq/settings', size: size, palette: palette);
        await shoot(
          tester,
          '$sizeName-17-mock-setup',
          location: '/mcq/bank/sample-electrical/mock',
          size: size,
          palette: palette,
        );
        await shoot(
          tester,
          '$sizeName-19-history',
          location: '/mcq/history',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(
          tester,
          '$sizeName-18-session-dark',
          location: '/mcq/session/{session}',
          size: size,
          palette: auraDark,
          seed: (h) => startSession(h, SessionMode.practice),
          act: (t) => tapText(t, '0.4${nbsp}s'),
        );
      });
    }
  }

  // Every theme on the phone: Settings (the theme list) and an answered question.
  for (final palette in allPalettes) {
    testWidgets('theme ${palette.id}', skip: skip, (tester) async {
      final theme = themes.firstWhere((t) => t.light == palette || t.dark == palette);
      await shoot(
        tester,
        'theme-${palette.id}-settings',
        location: '/mcq/settings',
        size: phone,
        palette: palette,
        seed: (h) async {
          await h.settings.setThemeMode(palette.isDark ? ThemeMode.dark : ThemeMode.light);
          await h.settings.setTheme(theme.id);
        },
        act: (t) async {
          await t.drag(find.byType(Scrollable).last, const Offset(0, -220));
        },
      );
      await shoot(
        tester,
        'theme-${palette.id}-question',
        location: '/mcq/session/{session}',
        size: phone,
        palette: palette,
        seed: (h) => startSession(h, SessionMode.practice),
        act: (t) => t.tap(find.byType(AnswerCard).first),
      );
    });
  }

  // The forui trial screens in every theme, for the owner to approve.
  for (final palette in [auraDark, auraSoft, auraLight]) {
    testWidgets('trial screens in ${palette.name}', skip: skip, (tester) async {
      for (final (sizeName, size) in [('phone', phone), ('window', window)]) {
        final name = 'trial-${palette.id}-$sizeName';
        await shoot(tester, '$name-01-home', location: '/', size: size, palette: palette);
        await shoot(
          tester,
          '$name-02-mcq-home',
          location: '/mcq',
          size: size,
          palette: palette,
          seed: (h) async {
            await finishedSessions(h);
            final id = await startSession(h, SessionMode.practice);
            await h.sessions.pause(id);
          },
        );
        await shoot(
          tester,
          '$name-03-bank',
          location: '/mcq/bank/sample-electrical',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(
          tester,
          '$name-13-results',
          location: '/mcq/session/{session}/results',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
        await shoot(
          tester,
          '$name-14-review',
          location: '/mcq/session/{session}/review',
          size: size,
          palette: palette,
          seed: finishedSessions,
        );
      }
    });
  }

  for (final palette in [auraDark, auraSoft, auraLight]) {
    testWidgets('window author screens in ${palette.name}', skip: skip, (tester) async {
      await shoot(
        tester,
        '${palette.id}-window-20-author',
        location: '/mcq/author',
        size: const Size(1500, 900),
        palette: palette,
        act: (t) async {
          await t.tap(find.text('Part 4 — Protection for safety'));
          await settle(t, rounds: 40);
          await t.tap(find.textContaining('maximum disconnection time for a 230 V').first);
        },
      );
      await shoot(
        tester,
        '${palette.id}-window-21-author-small',
        location: '/mcq/author',
        size: window,
        palette: palette,
        act: (t) async {
          await t.tap(find.text('Part 4 — Protection for safety'));
          await settle(t, rounds: 40);
          await t.tap(find.textContaining('maximum disconnection time for a 230 V').first);
        },
      );
      await shoot(
        tester,
        '${palette.id}-window-22-publishing-settings',
        location: '/mcq/author/publishing',
        size: window,
        palette: palette,
      );
      await shoot(
        tester,
        '${palette.id}-window-23-tests-editor',
        location: '/mcq/author/tests/sample-electrical',
        size: window,
        palette: palette,
      );
      await shoot(
        tester,
        '${palette.id}-window-24-bank-settings',
        location: '/mcq/author/bank/sample-electrical',
        size: window,
        palette: palette,
      );
    });
  }
}
