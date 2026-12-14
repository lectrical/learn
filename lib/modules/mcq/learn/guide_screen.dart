import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/palette.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/area_box.dart';
import '../data/session_repository.dart';
import '../engine/place_choices.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/practice_options.dart';

/// "How the book is laid out": the author's rules for telling places apart,
/// each with the places it's about and a button to practise them. With a
/// [part] (`4`), only the rules about that Part.
class GuideScreen extends ConsumerWidget {
  const GuideScreen({super.key, required this.bankId, this.part});

  final String bankId;
  final String? part;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(bankByIdProvider(bankId)).value;
    if (bank == null) return const LoadingPage();
    return AppPage(
      title: guideTitle(part),
      body: ListView(
        padding: pagePadding(context, top: 12),
        children: [
          for (final (i, rule) in guideRules(bank, part: part).indexed)
            _RuleBox(bank: bank, rule: rule, area: Area.values[i % Area.values.length]),
        ],
      ),
    );
  }
}

/// The guide's title: "How the book is laid out", or "How Part 4 is laid out".
String guideTitle(String? part) => part == null ? 'How the book is laid out' : 'How Part $part is laid out';

/// The bank's guide rules in book order, by the first place each is about
/// (rules about no place come last). With a [part] (`4`), only the rules
/// about a place in that Part.
List<GuideRule> guideRules(Bank bank, {String? part}) {
  // Place ids sort into book order as text: 4, 41, 411, 42, 5, 7, 701.
  String key(GuideRule r) => r.places.isEmpty ? '~' : r.places.first;
  final rules = [
    for (final (i, r) in bank.guide.indexed)
      if (part == null || r.places.any((p) => p.startsWith(part))) (i, r),
  ];
  rules.sort((a, b) {
    final byPlace = key(a.$2).compareTo(key(b.$2));
    return byPlace != 0 ? byPlace : a.$1.compareTo(b.$1);
  });
  return [for (final (_, r) in rules) r];
}

/// The questions whose place is in, or holds, one of [places].
Set<String> questionsAt(Bank bank, List<String> places) => {
  for (final q in bank.allQuestions)
    if (placeOfQuestion(q)?.deepest case final at? when places.any((p) => samePlace(p, at))) q.id,
};

/// Starts practice on [ids], with the drill on (the learner's choice, or
/// "chapter" when it's off): these screens are about finding the place.
Future<void> practiseQuestions(BuildContext context, WidgetRef ref, Bank bank, String title, Set<String> ids) async {
  final settings = ref.read(settingsProvider);
  final chosen = placeDrillOf(settings);
  final result = pickQuestions(
    bank,
    [SectionRequest(sectionIds: {for (final s in bank.flatSections) s.id}, count: settings.practiceCount)],
    only: ids,
    random: settings.practiceRandom,
  );
  await startSession(
    context,
    ref,
    mode: SessionMode.practice,
    bankId: bank.meta.id,
    title: 'Practice — $title',
    picked: result.picked,
    drill: chosen == PlaceDrill.off ? PlaceDrill.chapter : chosen,
  );
}

class _RuleBox extends ConsumerWidget {
  const _RuleBox({required this.bank, required this.rule, required this.area});

  final Bank bank;
  final GuideRule rule;
  final Area area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final ids = questionsAt(bank, rule.places);
    return AreaBox(
      area: area,
      title: rule.title,
      children: [
        Text(keepUnitsTogether(rule.text), style: type.md.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final p in rule.places)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: c.card,
                  border: Border.all(color: c.area(area)),
                  borderRadius: corners,
                ),
                child: Text(placeLabel(bank, p), style: type.sm.copyWith(color: c.text)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: ids.isEmpty ? null : () => practiseQuestions(context, ref, bank, rule.title, ids),
            prefix: const Icon(FLucideIcons.graduationCap),
            child: const Text('Practise these'),
          ),
        ),
        if (ids.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('No questions here yet', style: type.sm.copyWith(color: c.mutedText)),
          ),
      ],
    );
  }

}
