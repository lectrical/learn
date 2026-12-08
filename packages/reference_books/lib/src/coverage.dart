// Which targets a bank's questions already cover.
import 'package:bank_format/bank_format.dart';

import 'references.dart';
import 'targets.dart';

class Coverage {
  /// Covered targets, in target order, with the ids of the questions covering each.
  final Map<Target, List<String>> covered;

  /// Targets with no question and no skip, in target order.
  final List<Target> missing;

  /// Targets a helper skipped, with the reason given.
  final Map<Target, String> skipped;

  const Coverage(this.covered, this.missing, this.skipped);
}

/// Sorts [targets] into covered (some question's reference names them), skipped ([skipped]:
/// target id → reason) and missing.
Coverage coverageOf(List<Target> targets, Iterable<Question> questions, Map<String, String> skipped) {
  final references = [
    for (final q in questions)
      if (q.reference != null) (q.id, readReference(q.reference!)),
  ];
  final covered = <Target, List<String>>{};
  final missing = <Target>[];
  final skips = <Target, String>{};
  for (final t in targets) {
    final ids = [
      for (final (id, c) in references)
        if (covers(c, t)) id,
    ];
    if (ids.isNotEmpty) {
      covered[t] = ids;
    } else if (skipped.containsKey(t.id)) {
      skips[t] = skipped[t.id]!;
    } else {
      missing.add(t);
    }
  }
  return Coverage(covered, missing, skips);
}
