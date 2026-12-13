import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings.dart';
import '../../../core/widgets/dialogs.dart';

import '../data/session_repository.dart';
import '../engine/place_choices.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'widgets/practice_options.dart';

/// Starts a session and opens it. If one is already open for [mode], asks
/// first: a practice session is ended and its answers kept, and a mock test is
/// discarded.
Future<void> startSession(
  BuildContext context,
  WidgetRef ref, {
  required SessionMode mode,
  required String bankId,
  String? testId,
  required String title,
  required List<Picked> picked,
  int? limitSeconds,
  int? passMarkPercent,
  PlaceDrill? drill,
}) async {
  // Practice asks where to look when the learner has chosen it.
  final steps = drill ?? (mode == SessionMode.practice ? placeDrillOf(ref.read(settingsProvider)) : PlaceDrill.off);
  final repo = ref.read(sessionRepositoryProvider);
  final open = await repo.findOpen(mode);
  if (open != null) {
    if (!context.mounted) return;
    if (mode == SessionMode.practice) {
      final answered = open.items.any((i) => i.chosenIndex != null);
      final end = await confirmDialog(
        context,
        title: 'Unfinished practice session',
        body: 'You have a paused practice session. End it and start a new one?'
            '${answered ? ' Your answers so far will count.' : ''}',
        cancel: 'Keep it',
        confirm: 'End it',
      );
      if (!end) return;
      await repo.endEarly(open.session.id);
    } else {
      final discard = await confirmDialog(
        context,
        title: 'Unfinished mock test',
        body: 'You have a paused mock test. Discard it and start a new one?',
        cancel: 'Keep it',
        confirm: 'Discard',
        destructive: true,
      );
      if (!discard) return;
      await repo.discard(open.session.id);
    }
  }
  final id = await repo.start(
    mode: mode,
    bankId: bankId,
    testId: testId,
    title: title,
    picked: picked,
    limitSeconds: limitSeconds,
    passMarkPercent: passMarkPercent,
    shuffleAnswers: ref.read(settingsProvider).shuffleAnswers,
    bank: steps == PlaceDrill.off ? null : await ref.read(bankByIdProvider(bankId).future),
    drill: steps,
  );
  ref.invalidate(openSessionProvider);
  if (context.mounted) context.go('/mcq/session/$id');
}
