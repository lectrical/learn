import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';

import '../engine/exam_order.dart';
import '../engine/selection.dart';
import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/practice_options.dart';
import 'widgets/section_checklist.dart';

/// Choosing a mock test: one of the bank's papers, or a custom mock.
class MockTab extends ConsumerStatefulWidget {
  const MockTab({super.key, required this.bankId});

  final String bankId;

  @override
  ConsumerState<MockTab> createState() => _MockTabState();
}

class _MockTabState extends ConsumerState<MockTab> {
  Set<String>? _sections;
  int _count = 20;
  int _minutes = 30;
  int _passMark = 60;

  List<SectionRequest> _requestsFor(Bank bank, TestTemplate t) => [
    for (final s in t.sections)
      SectionRequest(
        sectionId: s.sectionId,
        sectionIds: bank.sectionAndDescendants(s.sectionId),
        count: s.count,
      ),
  ];

  /// A paper in exam order comes in book order first, then mixed.
  List<Picked> _ordered(Bank bank, TestTemplate t, List<Picked> picked) =>
      t.order == TestOrder.exam && t.mixFrom != null
      ? examOrder(bank, picked, t.mixFrom!, Random())
      : picked;

  Future<void> _startTemplate(Bank bank, TestTemplate t) => startSession(
    context,
    ref,
    mode: SessionMode.mock,
    bankId: bank.meta.id,
    testId: t.id,
    title: t.title,
    picked: _ordered(
      bank,
      t,
      pickQuestions(bank, _requestsFor(bank, t)).picked,
    ),
    limitSeconds: t.timeLimitMinutes * 60,
    passMarkPercent: t.passMarkPercent,
  );

  Future<void> _startCustom(Bank bank) => startSession(
    context,
    ref,
    mode: SessionMode.mock,
    bankId: bank.meta.id,
    title: 'Custom mock — ${bank.meta.title}',
    picked: pickQuestions(bank, [
      SectionRequest(sectionIds: _sections!, count: _count),
    ]).picked,
    limitSeconds: _minutes * 60,
    passMarkPercent: _passMark,
  );

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(bankByIdProvider(widget.bankId)).value;
    if (bank == null) return const Center(child: FCircularProgress());
    _sections ??= {for (final s in bank.flatSections) s.id};
    final c = context.colours;
    final type = context.theme.typography.body;
    final customAvailable = pickQuestions(bank, [
      SectionRequest(sectionIds: _sections!),
    ], random: false).picked.length;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        s,
        style: type.sm.copyWith(fontWeight: FontWeight.w600, color: c.text),
      ),
    );
    Widget pills(List<Widget> children) =>
        Wrap(spacing: 8, runSpacing: 8, children: children);

    return ListView(
      padding: pagePadding(context),
      children: [
        const SectionHeading('Answer order', first: true),
        AnswerOrderPills(settings: ref.watch(settingsProvider)),
        if (bank.tests.isNotEmpty) const SectionHeading('Papers'),
        for (final t in bank.tests)
          Builder(
            builder: (context) {
              final available = pickQuestions(
                bank,
                _requestsFor(bank, t),
                random: false,
              ).picked.length;
              final total = t.questionCount;
              return AppCard(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  children: [
                    Icon(FLucideIcons.clipboardList, color: c.primaryText),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title,
                            style: type.lg.copyWith(
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$total questions · ${t.timeLimitMinutes} min · pass ${t.passMarkPercent}%',
                            style: type.sm.copyWith(color: c.mutedText),
                          ),
                          if (available < total) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Only $available of $total questions available — the test will have $available',
                              style: type.xs.copyWith(color: c.mutedText),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FButton(
                      mainAxisSize: MainAxisSize.min,
                      onPress: available == 0
                          ? null
                          : () => _startTemplate(bank, t),
                      child: const Text('Start'),
                    ),
                  ],
                ),
              );
            },
          ),
        const SectionHeading('Custom mock'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionChecklist(
                bank: bank,
                selected: _sections!,
                onChanged: (id, on) => setState(() {
                  final ids = bank.sectionAndDescendants(id);
                  on ? _sections!.addAll(ids) : _sections!.removeAll(ids);
                }),
              ),
              label('Questions'),
              pills([
                for (final n in const [10, 20, 30, 50])
                  ChoicePill(
                    label: '$n',
                    selected: _count == n,
                    onPress: () => setState(() => _count = n),
                  ),
              ]),
              label('Time limit'),
              pills([
                for (final m in const [15, 30, 45, 60, 90])
                  ChoicePill(
                    label: '$m min',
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
              if (customAvailable < _count) ...[
                AvailabilityNote(
                  text: customAvailable == 0
                      ? 'No questions match these choices'
                      : 'Only $customAvailable available — the test will have $customAvailable questions',
                  blocking: customAvailable == 0,
                ),
                const SizedBox(height: 12),
              ],
              FButton(
                onPress: customAvailable == 0 ? null : () => _startCustom(bank),
                child: const Text('Start custom mock'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
