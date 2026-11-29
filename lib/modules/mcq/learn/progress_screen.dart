import 'package:bank_format/bank_format.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/theme.dart';
import '../data/bank_store.dart';
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import '../data/stats_repository.dart';
import 'mcq_providers.dart';
import 'practice_setup_screen.dart';
import 'widgets/panels.dart';

final _finishedProvider = StreamProvider.autoDispose<List<Session>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchFinished(),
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
      return Scaffold(
        appBar: AppBar(title: const Text('Progress')),
        body: const Center(child: Text('No banks yet.')),
      );
    }
    final bank = banks.firstWhere((b) => b.meta.id == _bankId, orElse: () => banks.first);
    final stats = ref.watch(bankStatsProvider(bank.meta.id)).value;
    final sessions = [
      for (final s in ref.watch(_finishedProvider).value ?? const <Session>[])
        if (s.bankId == bank.meta.id) s,
    ];
    final colour = bankColour(bank.meta.colour);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: ListView(
        padding: pagePadding(context),
        children: [
          if (banks.length > 1)
            DropdownButton<String>(
              value: bank.meta.id,
              isExpanded: true,
              items: [for (final b in banks) DropdownMenuItem(value: b.meta.id, child: Text(b.meta.title))],
              onChanged: (v) => setState(() => _bankId = v),
            ),
          if (stats != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ProgressRing(value: stats.coverage, colour: colour, size: 72),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(bank.meta.title, style: text.titleMedium),
                          const SizedBox(height: 4),
                          Text('${stats.everCorrect} of ${stats.total} questions answered correctly at least once'),
                          Text(
                            '${stats.seen} seen',
                            style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SectionHeading('Weakest sections'),
            if (stats.weakest.isEmpty)
              const Text('Answer at least ${StatsRepository.weakestMinAnswers} questions in a section to see it here.'),
            if (stats.weakest.isNotEmpty)
              Card(
                child: Column(
                  children: [
                    for (final (i, s) in stats.weakest.indexed) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.trending_down),
                        title: Text(s.title),
                        subtitle: Text('${s.percent.round()}% correct from ${s.answered} answers'),
                        trailing: TextButton(
                          onPressed: () => openPractice(context, bank.meta.id, section: s.sectionId),
                          child: const Text('Practise'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SectionHeading('Mock test scores'),
            _MockChart(
              sessions: [
                for (final s in sessions.reversed)
                  if (s.mode == SessionMode.mock.name) s,
              ],
            ),
            const SectionHeading('By section'),
            for (final s in stats.sections.where((s) => s.answered > 0)) _AccuracyRow(stat: s),
            if (stats.sections.every((s) => s.answered == 0)) const Text('No answers yet.'),
          ],
          const SectionHeading('History'),
          if (sessions.isEmpty) const Text('No finished sessions yet.'),
          if (sessions.isNotEmpty)
            Card(
              child: Column(
                children: [
                  for (final (i, s) in sessions.indexed) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(s.mode == SessionMode.mock.name ? Icons.timer_outlined : Icons.school_outlined),
                      title: Text(s.title),
                      subtitle: Text(_date(s.finishedAt)),
                      trailing: Text('${s.scorePercent?.toStringAsFixed(1) ?? '–'}%', style: text.titleSmall),
                      onTap: () => context.push('/mcq/session/${s.id}/results'),
                    ),
                  ],
                ],
              ),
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

class _AccuracyRow extends StatelessWidget {
  const _AccuracyRow({required this.stat});

  final SectionStat stat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(stat.title)),
              Text('${stat.percent.round()}%'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: stat.percent / 100,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: stat.percent >= 60 ? scheme.correct : scheme.wrong,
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
    if (sessions.isEmpty) return const Text('Sit a mock test to see your scores here.');
    final scheme = Theme.of(context).colorScheme;
    final passMark = sessions.last.passMarkPercent?.toDouble();
    final muted = scheme.onSurfaceVariant;
    return Card(
      child: Padding(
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
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: scheme.outlineVariant.withValues(alpha: 0.5), strokeWidth: 1),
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
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${sessions[s.x.toInt()].title}\n${s.y.toStringAsFixed(1)}%',
                        TextStyle(color: scheme.onInverseSurface),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < sessions.length; i++) FlSpot(i.toDouble(), sessions[i].scorePercent ?? 0),
                  ],
                  color: scheme.primary,
                  barWidth: 2,
                  dotData: FlDotData(
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 4,
                      color: scheme.primary,
                      strokeWidth: 2,
                      strokeColor: scheme.surface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
