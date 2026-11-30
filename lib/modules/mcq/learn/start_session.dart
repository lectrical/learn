import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/dialogs.dart';

import '../data/session_repository.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';

/// Starts a session and opens it. If one is already open for [mode], asks
/// before discarding it.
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
}) async {
  final repo = ref.read(sessionRepositoryProvider);
  final open = await repo.findOpen(mode);
  if (open != null) {
    if (!context.mounted) return;
    final what = mode == SessionMode.practice ? 'practice session' : 'mock test';
    final discard = await confirmDialog(
      context,
      title: 'Unfinished $what',
      body: 'You have a paused $what. Discard it and start a new one?',
      cancel: 'Keep it',
      confirm: 'Discard',
      destructive: true,
    );
    if (!discard) return;
    await repo.discard(open.session.id);
  }
  final id = await repo.start(
    mode: mode,
    bankId: bankId,
    testId: testId,
    title: title,
    picked: picked,
    limitSeconds: limitSeconds,
    passMarkPercent: passMarkPercent,
  );
  ref.invalidate(openSessionProvider);
  if (context.mounted) context.go('/mcq/session/$id');
}
