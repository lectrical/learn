import 'package:bank_format/bank_format.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/palette.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/widgets/fold_box.dart';
import '../data/answer_log.dart';
import '../data/bank_store.dart';
import '../data/place_scores.dart';
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import '../engine/place_choices.dart';
import '../tags/book_tags.dart';
import '../tags/tag.dart';
import 'guide_screen.dart';
import 'mcq_providers.dart';
import 'practise_tab.dart';
import 'widgets/answer_ring.dart';
import 'widgets/place_box.dart';

final _finishedProvider = StreamProvider.autoDispose<List<Session>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchFinished(),
);

/// Progress for one bank: its ring, the book's Parts and chapters to practise,
/// mock scores over time, and how well the learner finds their way in the book.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String? _bankId;

  /// The Part whose chapters are listed, or null to list the Parts.
  String? _part;

  bool _findingOpen = false;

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
    final log = ref.watch(answerLogProvider(bank.meta.id)).value;
    // Newest first. History lists every bank's mock tests.
    final mocks = [
      for (final s in ref.watch(_finishedProvider).value ?? const <Session>[])
        if (s.mode == SessionMode.mock.name) s,
    ];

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
                      onPress: () => setState(() {
                        _bankId = b.meta.id;
                        _part = null;
                        _findingOpen = false;
                      }),
                    ),
                ],
              ),
            ),
          if (log != null) ...[
            _BankCard(bank: bank, tally: log.tally({for (final q in bank.allQuestions) q.id})),
            const SizedBox(height: 12),
            _where(bank, log),
          ],
          AreaBox(
            area: Area.pink,
            title: 'Mock tests',
            children: [
              _MockChart(
                sessions: [
                  for (final s in mocks.reversed)
                    if (s.bankId == bank.meta.id) s,
                ],
              ),
              if (mocks.isNotEmpty)
                _LinkRow(
                  label: mocks.length == 1 ? '1 test ›' : 'All ${mocks.length} tests ›',
                  onTap: () => context.push('/mcq/history'),
                ),
            ],
          ),
          if (log != null)
            _FindingYourWay(
              bank: bank,
              log: log,
              open: _findingOpen,
              onOpen: () => setState(() => _findingOpen = true),
            ),
        ],
      ),
    );
  }

  /// The Parts with questions, or one Part's chapters; a chapter opens Practise
  /// on it. Nothing when the bank's questions have no places.
  Widget _where(Bank bank, AnswerLog log) {
    final parts = const BookTags().tags(bank, log, const {});
    if (parts.isEmpty) return const SizedBox.shrink();
    final open = parts.where((t) => placeIdOf(t) == _part).firstOrNull;
    void practise(Tag tag) => openPractice(context, bank.meta.id, place: placeIdOf(tag));
    Widget row(Tag tag, VoidCallback onTap) => PlaceRow(
      bank: bank,
      tag: tag,
      count: tag.questionIds.length,
      tally: log.tally(tag.questionIds),
      onTap: onTap,
    );
    return AreaBox(
      area: Area.slate,
      title: 'Where in the book',
      children: [
        RowCard(
          rows: [
            if (open == null)
              for (final part in parts)
                row(part, part.children.isEmpty ? () => practise(part) : () => setState(() => _part = placeIdOf(part)))
            else ...[
              _LinkRow(label: '‹ All Parts', onTap: () => setState(() => _part = null)),
              for (final chapter in open.children) row(chapter, () => practise(chapter)),
            ],
          ],
        ),
      ],
    );
  }
}

/// The bank's ring and how its questions went last time.
class _BankCard extends StatelessWidget {
  const _BankCard({required this.bank, required this.tally});

  final Bank bank;
  final AnswerTally tally;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return AppCard(
      child: Row(
        children: [
          AnswerRing(tally: tally, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bank.meta.title, style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
                const SizedBox(height: 4),
                Text(tally.words(), style: type.md.copyWith(color: c.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A row of text that goes somewhere: "‹ All Parts", "All 4 tests ›".
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return FTappable(
      behavior: HitTestBehavior.opaque,
      onPress: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: double.infinity),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Text(
            label,
            style: context.theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600, color: c.text),
          ),
        ),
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
/// starts practice on those places. Folded until tapped, and hidden until
/// there are picks.
class _FindingYourWay extends ConsumerWidget {
  const _FindingYourWay({required this.bank, required this.log, required this.open, required this.onOpen});

  final Bank bank;
  final AnswerLog log;
  final bool open;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlaps = overlapScores(bank, log);
    final chapters = chapterScores(log);
    if (overlaps.isEmpty && chapters.isEmpty) return const SizedBox.shrink();
    final c = context.colours;
    final right = chapters.fold(0, (n, ch) => n + ch.right);
    final total = chapters.fold(0, (n, ch) => n + ch.total);
    FTile row(String label, int right, int total, List<String> places) {
      final ids = questionsAt(bank, places);
      return FTile(
        prefix: Icon(FLucideIcons.map, color: c.primaryText),
        title: Text('$label · right $right of $total'),
        suffix: const Icon(FLucideIcons.play),
        onPress: ids.isEmpty ? null : () => practiseQuestions(context, ref, bank, label, ids),
      );
    }

    return FoldBox(
      area: Area.slate,
      title: 'Finding your way',
      open: open,
      onOpen: onOpen,
      folded: Text(
        'Right place $right of $total times',
        style: context.theme.typography.body.sm.copyWith(color: c.mutedText),
      ),
      children: [
        FTileGroup(
          children: [
            for (final o in overlaps) row(o.places.map(placeName).join(' or '), o.right, o.total, o.places),
            for (final ch in chapters) row(placeName(ch.chapter), ch.right, ch.total, [ch.chapter]),
          ],
        ),
      ],
    );
  }
}
