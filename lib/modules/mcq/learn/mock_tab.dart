import 'dart:math';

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
import '../data/progress_db.dart';
import '../data/session_repository.dart';
import '../engine/exam_order.dart';
import '../engine/selection.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/place_box.dart';
import 'widgets/practice_options.dart';
import 'widgets/section_checklist.dart';

/// A paper's size in a few words: "60 questions · 2 h · pass 60%".
String paperLine(TestTemplate t) =>
    '${t.questionCount} questions · ${_duration(t.timeLimitMinutes)} · pass ${t.passMarkPercent}%';

/// "45 min", "2 h" or "1 h 30 min".
String _duration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

/// What a custom mock is made of.
typedef CustomMock = ({Set<String> sections, int count, int minutes, int passMark});

/// Choosing a mock test: the bank's practice papers first, then a mock of
/// your own, made in a sheet.
class MockTab extends ConsumerStatefulWidget {
  const MockTab({super.key, required this.bankId});

  final String bankId;

  @override
  ConsumerState<MockTab> createState() => _MockTabState();
}

class _MockTabState extends ConsumerState<MockTab> with AutomaticKeepAliveClientMixin {
  // Kept while the other tab is shown, so a visit there loses nothing.
  @override
  bool get wantKeepAlive => true;

  /// The last custom mock made here, so the sheet opens with it.
  CustomMock? _custom;

  /// A paper in exam order comes in book order first, then mixed.
  List<Picked> _ordered(Bank bank, TestTemplate t, List<Picked> picked) =>
      t.order == TestOrder.exam && t.mixFrom != null ? examOrder(bank, picked, t.mixFrom!, Random()) : picked;

  Future<void> _startPaper(Bank bank, TestTemplate t) => startSession(
    context,
    ref,
    mode: SessionMode.mock,
    bankId: bank.meta.id,
    testId: t.id,
    title: t.title,
    picked: _ordered(bank, t, pickQuestions(bank, _requestsFor(bank, t)).picked),
    limitSeconds: t.timeLimitMinutes * 60,
    passMarkPercent: t.passMarkPercent,
  );

  Future<void> _makeYourOwn(Bank bank) async {
    final chosen = await showFSheet<CustomMock>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.9,
      builder: (_) => _CustomMockSheet(
        bank: bank,
        initial: _custom ?? (sections: {for (final s in bank.flatSections) s.id}, count: 20, minutes: 30, passMark: 60),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() => _custom = chosen);
    await startSession(
      context,
      ref,
      mode: SessionMode.mock,
      bankId: bank.meta.id,
      title: 'Custom mock — ${bank.meta.title}',
      picked: pickQuestions(bank, [SectionRequest(sectionIds: chosen.sections, count: chosen.count)]).picked,
      limitSeconds: chosen.minutes * 60,
      passMarkPercent: chosen.passMark,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bank = ref.watch(bankByIdProvider(widget.bankId)).value;
    if (bank == null) return const Center(child: FCircularProgress());
    final c = context.colours;
    final type = context.theme.typography.body;
    final finished = ref.watch(finishedSessionsProvider).value ?? const <Session>[];

    return ListView(
      padding: pagePadding(context),
      children: [
        if (bank.tests.isNotEmpty)
          AreaBox(
            area: Area.pink,
            title: 'Practice papers',
            children: [
              RowCard(
                rows: [
                  for (final t in bank.tests)
                    _PaperRow(
                      paper: t,
                      available: pickQuestions(bank, _requestsFor(bank, t), random: false).picked.length,
                      last: finished
                          .where((s) => s.bankId == bank.meta.id && s.mode == SessionMode.mock.name && s.testId == t.id)
                          .firstOrNull,
                      onStart: () => _startPaper(bank, t),
                    ),
                ],
              ),
            ],
          ),
        const SectionHeading('Answer order', first: true),
        AnswerOrderPills(settings: ref.watch(settingsProvider)),
        const SizedBox(height: 16),
        AppCard(
          onPress: () => _makeYourOwn(bank),
          semanticsLabel: 'Make your own mock test',
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Make your own',
                  style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text),
                ),
              ),
              Icon(FLucideIcons.chevronRight, size: 18, color: c.mutedText),
            ],
          ),
        ),
      ],
    );
  }
}

List<SectionRequest> _requestsFor(Bank bank, TestTemplate t) => [
  for (final s in t.sections)
    SectionRequest(sectionId: s.sectionId, sectionIds: bank.sectionAndDescendants(s.sectionId), count: s.count),
];

/// One practice paper: its title and size, how it went last time, and Start.
class _PaperRow extends StatelessWidget {
  const _PaperRow({required this.paper, required this.available, required this.last, required this.onStart});

  final TestTemplate paper;

  /// How many of its questions the bank has.
  final int available;

  /// The latest finished sitting of this paper, if any.
  final Session? last;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final total = paper.questionCount;
    final sat = last;
    final score = sat?.scorePercent;
    final passMark = sat?.passMarkPercent;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paper.title,
                  style: type.md.copyWith(fontWeight: FontWeight.w700, color: c.text),
                ),
                const SizedBox(height: 2),
                Text(paperLine(paper), style: type.sm.copyWith(color: c.mutedText)),
                if (score != null)
                  Text(
                    'Last time: ${score.floor()}%'
                    '${passMark == null
                        ? ''
                        : score >= passMark
                        ? ' · passed'
                        : ' · failed'}',
                    style: type.sm.copyWith(color: c.text),
                  ),
                if (available < total)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Only $available of $total questions available — the test will have $available',
                      style: type.xs.copyWith(color: c.mutedText),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FButton(mainAxisSize: MainAxisSize.min, onPress: available == 0 ? null : onStart, child: const Text('Start')),
        ],
      ),
    );
  }
}

/// The sheet for a mock of your own: which learning outcomes, how many
/// questions, the time limit and the pass mark. Start closes it with the choice.
class _CustomMockSheet extends StatefulWidget {
  const _CustomMockSheet({required this.bank, required this.initial});

  final Bank bank;
  final CustomMock initial;

  @override
  State<_CustomMockSheet> createState() => _CustomMockSheetState();
}

class _CustomMockSheetState extends State<_CustomMockSheet> {
  late final Set<String> _sections = {...widget.initial.sections};
  late int _count = widget.initial.count;
  late int _minutes = widget.initial.minutes;
  late int _passMark = widget.initial.passMark;

  @override
  Widget build(BuildContext context) {
    final bank = widget.bank;
    final c = context.colours;
    final type = context.theme.typography.body;
    final available = pickQuestions(bank, [SectionRequest(sectionIds: _sections)], random: false).picked.length;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        s,
        style: type.sm.copyWith(fontWeight: FontWeight.w600, color: c.text),
      ),
    );
    Widget pills(List<Widget> children) => Wrap(spacing: 8, runSpacing: 8, children: children);
    // The heading stays put above the list, so a swipe down on it closes the
    // sheet even when the list scrolls.
    return ColoredBox(
      color: c.card,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: SectionHeading('Your own mock', first: true),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionChecklist(
                      bank: bank,
                      selected: _sections,
                      onChanged: (id, on) => setState(() {
                        final ids = bank.sectionAndDescendants(id);
                        on ? _sections.addAll(ids) : _sections.removeAll(ids);
                      }),
                    ),
                    label('Questions'),
                    pills([
                      for (final n in const [10, 20, 30, 50])
                        ChoicePill(label: '$n', selected: _count == n, onPress: () => setState(() => _count = n)),
                    ]),
                    label('Time limit'),
                    pills([
                      for (final m in const [15, 30, 45, 60, 90])
                        ChoicePill(
                          label: _duration(m),
                          selected: _minutes == m,
                          onPress: () => setState(() => _minutes = m),
                        ),
                    ]),
                    label('Pass mark'),
                    pills([
                      for (final p in const [50, 60, 70, 80])
                        ChoicePill(
                          label: '$p%',
                          selected: _passMark == p,
                          onPress: () => setState(() => _passMark = p),
                        ),
                    ]),
                    const SizedBox(height: 16),
                    if (available < _count) ...[
                      AvailabilityNote(
                        text: available == 0
                            ? 'No questions match these choices'
                            : 'Only $available available — the test will have $available questions',
                        blocking: available == 0,
                      ),
                      const SizedBox(height: 12),
                    ],
                    FButton(
                      onPress: available == 0
                          ? null
                          : () => Navigator.pop<CustomMock>(context, (
                              sections: {..._sections},
                              count: _count,
                              minutes: _minutes,
                              passMark: _passMark,
                            )),
                      child: const Text('Start custom mock'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
