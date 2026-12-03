import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/layout.dart';
import '../../../../core/settings.dart';
import '../../../../core/widgets/app_page.dart';

/// The options in a few words, e.g. "Up to 20 · Random · No timer".
String practiceOptionsText(SettingsRepository s) => [
  s.practiceCount == null ? 'All questions' : 'Up to ${s.practiceCount}',
  s.practiceRandom ? 'Random' : 'In order',
  s.practiceTimer == null ? 'No timer' : '${s.practiceTimer} min',
].join(' · ');

/// Opens the popup with how many questions, their order and the timer.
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
                const SectionHeading('Order'),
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
