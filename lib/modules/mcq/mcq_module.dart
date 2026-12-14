import 'dart:io';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/theme_credits_screen.dart';
import '../../core/widgets/app_page.dart';
import '../module.dart';
import 'author/author_shell.dart';
import 'author/bank_settings_screen.dart';
import 'author/coverage_screen.dart';
import 'author/publish_screens.dart';
import 'author/tests_editor.dart';
import 'learn/bank_page.dart';
import 'learn/guide_screen.dart';
import 'learn/history_screen.dart';
import 'learn/mcq_home_screen.dart';
import 'learn/mcq_settings_screen.dart';
import 'learn/progress_screen.dart';
import 'learn/results_screen.dart';
import 'learn/session_screen.dart';

/// The multiple-choice module: practice, mock tests, progress, and (on
/// Windows) the author area.
class McqModule extends LearningModule {
  const McqModule();

  /// The author area (editing and publishing banks) is Windows-only.
  static bool get authorAvailable => Platform.isWindows;

  @override
  String get id => 'mcq';

  @override
  String get title => 'Multiple choice';

  @override
  IconData get icon => FLucideIcons.listChecks;

  @override
  Color get colour => const Color(0xFFF5A623);

  @override
  List<RouteBase> get routes => [
        GoRoute(path: '/mcq', builder: (context, state) => const McqHomeScreen()),
        GoRoute(path: '/mcq/progress', builder: (context, state) => const ProgressScreen()),
        GoRoute(
          path: '/mcq/history',
          builder: (context, state) => MockHistoryScreen(bankId: state.uri.queryParameters['bank']),
        ),
        GoRoute(path: '/mcq/settings', builder: (context, state) => const McqSettingsScreen()),
        GoRoute(path: '/mcq/settings/theme-credits', builder: (context, state) => const ThemeCreditsScreen()),
        GoRoute(path: '/mcq/reports', builder: (context, state) => const ReportsScreen()),
        GoRoute(
          path: '/mcq/bank/:bankId',
          builder: (context, state) => BankPage(bankId: state.pathParameters['bankId']!),
        ),
        GoRoute(
          path: '/mcq/bank/:bankId/guide',
          builder: (context, state) =>
              GuideScreen(bankId: state.pathParameters['bankId']!, part: state.uri.queryParameters['part']),
        ),
        GoRoute(
          path: '/mcq/bank/:bankId/practice',
          builder: (context, state) => BankPage(
            bankId: state.pathParameters['bankId']!,
            place: state.uri.queryParameters['place'],
            filter: state.uri.queryParameters['filter'],
          ),
        ),
        GoRoute(
          path: '/mcq/bank/:bankId/mock',
          builder: (context, state) => BankPage(bankId: state.pathParameters['bankId']!, tab: BankTab.mock),
        ),
        GoRoute(
          path: '/mcq/session/:id',
          builder: (context, state) => SessionScreen(sessionId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/mcq/session/:id/results',
          builder: (context, state) => ResultsScreen(
            sessionId: state.pathParameters['id']!,
            timeUp: state.uri.queryParameters['timeup'] == '1',
          ),
        ),
        GoRoute(
          path: '/mcq/session/:id/review',
          builder: (context, state) => ReviewScreen(
            sessionId: state.pathParameters['id']!,
            wrongOnly: state.uri.queryParameters['wrong'] == '1',
            start: int.tryParse(state.uri.queryParameters['q'] ?? ''),
          ),
        ),
        if (authorAvailable) ...[
          GoRoute(path: '/mcq/author', builder: (context, state) => const AuthorShell()),
          GoRoute(path: '/mcq/author/publish', builder: (context, state) => const PublishScreen()),
          GoRoute(path: '/mcq/author/publishing', builder: (context, state) => const PublishingSettingsScreen()),
          GoRoute(
            path: '/mcq/author/tests/:name',
            builder: (context, state) => TestsEditor(folderName: state.pathParameters['name']!),
          ),
          GoRoute(
            path: '/mcq/author/coverage/:name',
            builder: (context, state) => CoverageScreen(folderName: state.pathParameters['name']!),
          ),
          GoRoute(
            path: '/mcq/author/bank/:name',
            builder: (context, state) => BankSettingsScreen(folderName: state.pathParameters['name']!),
          ),
        ],
      ];

  @override
  Widget homeTile(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return AppCard(
      onPress: () => context.go('/mcq'),
      semanticsLabel: title,
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: c.flag, shape: BoxShape.circle),
          child: Icon(icon, color: c.onStatus),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            Text('Practice and mock tests', style: type.sm.copyWith(color: c.mutedText)),
          ]),
        ),
        if (authorAvailable)
          FButton(
            variant: .ghost,
            mainAxisSize: MainAxisSize.min,
            onPress: () => context.go('/mcq/author'),
            prefix: const Icon(FLucideIcons.squarePen),
            child: const Text('Author'),
          )
        else
          Icon(FLucideIcons.chevronRight, color: c.mutedText),
      ]),
    );
  }
}
