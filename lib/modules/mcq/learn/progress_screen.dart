import 'package:bank_format/bank_format.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
import '../data/bank_store.dart';
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import '../data/stats_repository.dart';
import 'mcq_providers.dart';
import 'practice_setup_screen.dart';
import 'widgets/panels.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../data/place_scores.dart';
import '../engine/place_choices.dart';
import 'guide_screen.dart';

final _finishedProvider = StreamProvider.autoDispose<List<Session>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchFinished(),
);

final _tallyProvider = FutureProvider.autoDispose.family<({int right, int total}), String>(
  (ref, sessionId) => ref.watch(sessionRepositoryProvider).tally(sessionId),
);

/// Progress for one bank: coverage, weakest sections, accuracy by section,
/// mock scores over time and session history.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String? _bankId;

  @override
  Widget build(BuildContext context) {
    final hidden = ref.watch(settingsProvider).hiddenBankIds;
    final banks = [
      for (final b in ref.watch(banksProvider).value ?? const <Bank>[])
        if (!hidden.contains(b.meta.id)) b,
    ];
    if (banks.isEmpty) {
      return AppPage(
        title: 'Progress',
        body: Center(
          child: Text('No banks yet.', style: TextStyle(color: context.colours.text)),
        ),
      );
    }
    final bank = banks.firstWhere((b) => b.meta.id == _bankId, orElse: () => banks.first);
    final stats = ref.watch(bankStatsProvider(bank.meta.id)).value;
    final sessions = [
      for (final s in ref.watch(_finishedProvider).value ?? const <Session>[])
        if (s.bankId == bank.meta.id) s,
    ];
    final colour = bankColour(bank.meta.colour);
    final c = context.colours;
    final type = context.theme.typography.body;
    Widget note(String text) => Text(text, style: type.md.copyWith(color: c.mutedText));

    return AppPage(
      title: 'Progress',
      body: ListView(
        padding: pagePadding(context),
        children: [
          if (banks.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b in banks)
                    ChoicePill(
                      label: b.meta.title,
                      selected: b.meta.id == bank.meta.id,
                      onPress: () => setState(() => _bankId = b.meta.id),
                    ),
                ],
              ),
            ),
          if (stats != null) ...[
            AppCard(
              child: Row(
                children: [
                  ProgressRing(value: stats.coverage, colour: colour, size: 72),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bank.meta.title,
                          style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${stats.everCorrect} of ${stats.total} questions answered correctly at least once',
                          style: type.md.copyWith(color: c.text),
                        ),
                        Text('${stats.seen} seen', style: type.sm.copyWith(color: c.mutedText)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SectionHeading('Weakest sections'),
            if (stats.weakest.isEmpty)
              note('Answer at least ${StatsRepository.weakestMinAnswers} questions in a section to see it here.'),
            if (stats.weakest.isNotEmpty)
              FTileGroup(
                children: [
                  for (final s in stats.weakest)
                    FTile(
                      prefix: Icon(FLucideIcons.trendingDown, color: c.wrong),
                      title: Text(s.title),
                      subtitle: Text('${s.percent.round()}% correct from ${s.answered} answers'),
                      suffix: const Icon(FLucideIcons.play),
                      onPress: () => openPractice(context, bank.meta.id, section: s.sectionId),
                    ),
                ],
              ),
            _FindingYourWay(bank: bank),
            const SectionHeading('Mock test scores'),
            _MockChart(
              sessions: [
                for (final s in sessions.reversed)
                  if (s.mode == SessionMode.mock.name) s,
              ],
            ),
            const SectionHeading('By section'),
            for (final s in stats.sections.where((s) => s.answered > 0)) _AccuracyRow(stat: s),
            if (stats.sections.every((s) => s.answered == 0)) note('No answers yet.'),
          ],
          const SectionHeading('History'),
          if (sessions.isEmpty) note('No finished sessions yet.'),
          if (sessions.isNotEmpty)
            FTileGroup(
              children: [
                for (final s in sessions)
                  FTile(
                    prefix: Icon(s.mode == SessionMode.mock.name ? FLucideIcons.timer : FLucideIcons.graduationCap),
                    title: Text(s.title),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(_date(s.finishedAt)), if (s.endedEarly == true) _EndedEarly(sessionId: s.id)],
                    ),
                    details: Text('${s.scorePercent?.toStringAsFixed(1) ?? '–'}%'),
                    suffix: const Icon(FLucideIcons.chevronRight),
                    onPress: () => context.push('/mcq/session/${s.id}/results'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _date(DateTime? d) {
    if (d == null) return '';
    final l = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
  }
}

/// How a practice session ended early went, e.g. "Ended early · 5 of 8 right".
class _EndedEarly extends ConsumerWidget {
  const _EndedEarly({required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tally = ref.watch(_tallyProvider(sessionId)).value;
    return Text(tally == null ? 'Ended early' : 'Ended early · ${tally.right} of ${tally.total} right');
  }
}

class _AccuracyRow extends StatelessWidget {
  const _AccuracyRow({required this.stat});

  final SectionStat stat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DefaultTextStyle.merge(
            style: TextStyle(color: context.colours.text),
            child: Row(
              children: [
                Expanded(child: Text(stat.title)),
                Text('${stat.percent.round()}%'),
              ],
            ),
          ),
          const SizedBox(height: 4),
          ProgressBar(
            value: stat.percent / 100,
            height: 8,
            colour: stat.percent >= 60 ? context.colours.correct : context.colours.wrong,
          ),
        ],
      ),
    );
  }
}

/// Mock scores over time (one series), with the pass mark as a dashed line.
class _MockChart extends StatelessWidget {
  const _MockChart({required this.sessions});

  /// Oldest first.
  final List<Session> sessions;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    if (sessions.isEmpty) return Text('Sit a mock test to see your scores here.', style: TextStyle(color: c.mutedText));
    final passMark = sessions.last.passMarkPercent?.toDouble();
    final muted = c.mutedText;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 20, 8),
      child: SizedBox(
        height: 200,
        child: LineChart(
          LineChartData(
            clipData: const FlClipData.none(),
            minX: 0,
            maxX: (sessions.length - 1).toDouble().clamp(1, double.infinity),
            minY: 0,
            maxY: 100,
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: 25,
              getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 1,
                  getTitlesWidget: (v, _) => Text('${v.toInt() + 1}', style: TextStyle(color: muted, fontSize: 11)),
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: 25,
                  reservedSize: 36,
                  getTitlesWidget: (v, _) => Text('${v.toInt()}%', style: TextStyle(color: muted, fontSize: 11)),
                ),
              ),
            ),
            extraLinesData: ExtraLinesData(
              horizontalLines: [
                if (passMark != null)
                  HorizontalLine(
                    y: passMark,
                    color: muted,
                    strokeWidth: 1,
                    dashArray: [6, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.topLeft,
                      style: TextStyle(color: muted, fontSize: 11),
                      labelResolver: (_) => 'Pass ${passMark.toInt()}%',
                    ),
                  ),
              ],
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => c.text,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      '${sessions[s.x.toInt()].title}\n${s.y.toStringAsFixed(1)}%',
                      TextStyle(color: c.background),
                    ),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [for (var i = 0; i < sessions.length; i++) FlSpot(i.toDouble(), sessions[i].scorePercent ?? 0)],
                color: c.primary,
                barWidth: 2,
                dotData: FlDotData(
                  getDotPainter: (_, _, _, _) =>
                      FlDotCirclePainter(radius: 4, color: c.primary, strokeWidth: 2, strokeColor: c.card),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Finding your way": how often the learner picked the right place, first
/// between places that get mixed up, then by chapter, weakest first. Each row
/// starts practice on those places. Hidden until there are picks.
class _FindingYourWay extends ConsumerWidget {
  const _FindingYourWay({required this.bank});

  final Bank bank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(answerLogProvider(bank.meta.id)).value;
    if (log == null) return const SizedBox.shrink();
    final overlaps = overlapScores(bank, log);
    final chapters = chapterScores(log);
    if (overlaps.isEmpty && chapters.isEmpty) return const SizedBox.shrink();
    final c = context.colours;
    FTile row(String label, int right, int total, List<String> places) {
      final ids = questionsAt(bank, places);
      return FTile(
        prefix: Icon(FLucideIcons.map, color: c.primaryText),
        title: Text('$label · right $right of $total'),
        suffix: const Icon(FLucideIcons.play),
        onPress: ids.isEmpty ? null : () => practiseQuestions(context, ref, bank, label, ids),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: AreaBox(
        area: Area.slate,
        title: 'Finding your way',
        children: [
          FTileGroup(
            children: [
              for (final o in overlaps) row(o.places.map(placeName).join(' or '), o.right, o.total, o.places),
              for (final ch in chapters) row(placeName(ch.chapter), ch.right, ch.total, [ch.chapter]),
            ],
          ),
        ],
      ),
    );
  }
}
