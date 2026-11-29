import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../module.dart';
import 'author/author_shell.dart';
import 'author/bank_settings_screen.dart';
import 'author/publish_screens.dart';
import 'author/tests_editor.dart';
import 'learn/bank_screen.dart';
import 'learn/mcq_home_screen.dart';
import 'learn/mcq_settings_screen.dart';
import 'learn/mock_setup_screen.dart';
import 'learn/practice_setup_screen.dart';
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
  IconData get icon => Icons.quiz;

  @override
  Color get colour => const Color(0xFFF5A623);

  @override
  List<RouteBase> get routes => [
        GoRoute(path: '/mcq', builder: (context, state) => const McqHomeScreen()),
        GoRoute(path: '/mcq/progress', builder: (context, state) => const ProgressScreen()),
        GoRoute(path: '/mcq/settings', builder: (context, state) => const McqSettingsScreen()),
        GoRoute(path: '/mcq/reports', builder: (context, state) => const ReportsScreen()),
        GoRoute(
          path: '/mcq/bank/:bankId',
          builder: (context, state) => BankScreen(bankId: state.pathParameters['bankId']!),
        ),
        GoRoute(
          path: '/mcq/bank/:bankId/practice',
          builder: (context, state) => PracticeSetupScreen(
            bankId: state.pathParameters['bankId']!,
            sectionIds: state.uri.queryParameters['sections']?.split(','),
            filter: state.uri.queryParameters['filter'],
          ),
        ),
        GoRoute(
          path: '/mcq/bank/:bankId/mock',
          builder: (context, state) => MockSetupScreen(bankId: state.pathParameters['bankId']!),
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
            only: int.tryParse(state.uri.queryParameters['q'] ?? ''),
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
            path: '/mcq/author/bank/:name',
            builder: (context, state) => BankSettingsScreen(folderName: state.pathParameters['name']!),
          ),
        ],
      ];

  @override
  Widget homeTile(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: colour, foregroundColor: Colors.black, child: Icon(icon)),
        title: Text(title),
        subtitle: Text('Practice and mock tests', style: TextStyle(color: scheme.onSurfaceVariant)),
        trailing: authorAvailable
            ? TextButton.icon(
                onPressed: () => context.go('/mcq/author'),
                icon: const Icon(Icons.edit_note),
                label: const Text('Author'),
              )
            : const Icon(Icons.chevron_right),
        onTap: () => context.go('/mcq'),
      ),
    );
  }
}
