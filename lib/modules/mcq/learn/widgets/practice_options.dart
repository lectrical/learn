import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/layout.dart';
import '../../../../core/settings.dart';
import '../../../../core/widgets/app_page.dart';
import '../../engine/place_choices.dart';

/// The options in a few words, e.g. "Up to 20 · Random · Answers fixed · No timer".
String practiceOptionsText(SettingsRepository s) => [
  s.practiceCount == null ? 'All questions' : 'Up to ${s.practiceCount}',
  s.practiceRandom ? 'Random' : 'In order',
  s.shuffleAnswers ? 'Answers shuffled' : 'Answers fixed',
  s.practiceTimer == null ? 'No timer' : '${s.practiceTimer} min',
  ?switch (placeDrillOf(s)) {
    PlaceDrill.off => null,
    PlaceDrill.chapter => 'Where to look: chapter',
    PlaceDrill.chapterAndSection => 'Where to look: chapter and section',
  },
].join(' · ');

/// The saved "Where would you look?" choice.
PlaceDrill placeDrillOf(SettingsRepository s) =>
    PlaceDrill.values.where((d) => d.name == s.placeDrill).firstOrNull ?? PlaceDrill.off;

/// Opens the popup with how many questions, their order, the answer order and the timer.
Future<void> showPracticeOptions(BuildContext context, SettingsRepository settings) => showFSheet<void>(
  context: context,
  side: .btt,
  mainAxisMaxRatio: 0.8,
  builder: (_) => _PracticeOptions(settings: settings),
);

class _PracticeOptions extends StatelessWidget {
  const _PracticeOptions({required this.settings});

  final SettingsRepository settings;

  static const counts = <int?>[10, 20, 30, 50, null];
  static const timers = <int?>[null, 10, 20, 30];

  @override
  Widget build(BuildContext context) {
    Widget pills(List<Widget> children) => Wrap(spacing: 8, runSpacing: 8, children: children);
    return ColoredBox(
      color: context.colours.card,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeading('How many', first: true),
                pills([
                  for (final n in counts)
                    ChoicePill(
                      label: n == null ? 'All' : '$n',
                      selected: settings.practiceCount == n,
                      onPress: () => settings.setPracticeCount(n),
                    ),
                ]),
                const SectionHeading('Question order'),
                pills([
                  ChoicePill(
                    label: 'Random',
                    icon: FLucideIcons.shuffle,
                    selected: settings.practiceRandom,
                    onPress: () => settings.setPracticeRandom(true),
                  ),
                  ChoicePill(
                    label: 'In order',
                    icon: FLucideIcons.listOrdered,
                    selected: !settings.practiceRandom,
                    onPress: () => settings.setPracticeRandom(false),
                  ),
                ]),
                const SectionHeading('Answer order'),
                AnswerOrderPills(settings: settings),
                const SizedBox(height: 16),
                FSwitch(
                  label: const Text('Ask where to look first'),
                  semanticsLabel: 'Ask where to look first',
                  value: placeDrillOf(settings) != PlaceDrill.off,
                  onChange: (on) => settings.setPlaceDrill((on ? PlaceDrill.chapter : PlaceDrill.off).name),
                ),
                if (placeDrillOf(settings) != PlaceDrill.off) ...[
                  const SizedBox(height: 12),
                  FSwitch(
                    label: const Text('Ask the section too'),
                    semanticsLabel: 'Ask the section too',
                    value: placeDrillOf(settings) == PlaceDrill.chapterAndSection,
                    onChange: (on) =>
                        settings.setPlaceDrill((on ? PlaceDrill.chapterAndSection : PlaceDrill.chapter).name),
                  ),
                ],
                const SectionHeading('Timer'),
                pills([
                  for (final m in timers)
                    ChoicePill(
                      label: m == null ? 'Off' : '$m min',
                      selected: settings.practiceTimer == m,
                      onPress: () => settings.setPracticeTimer(m),
                    ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Fixed or Shuffled answers: one saved choice, shown on the Practise options
/// and on the mock test setup.
class AnswerOrderPills extends StatelessWidget {
  const AnswerOrderPills({super.key, required this.settings});

  final SettingsRepository settings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoicePill(
          label: 'Fixed',
          icon: FLucideIcons.lock,
          selected: !settings.shuffleAnswers,
          onPress: () => settings.setShuffleAnswers(false),
        ),
        ChoicePill(
          label: 'Shuffled',
          icon: FLucideIcons.shuffle,
          selected: settings.shuffleAnswers,
          onPress: () => settings.setShuffleAnswers(true),
        ),
      ],
    ),
  );
}
