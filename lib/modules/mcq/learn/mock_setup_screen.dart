import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../engine/selection.dart';
import '../../../core/layout.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/section_checklist.dart';

/// Choosing a mock test: one of the bank's papers, or a custom mock.
class MockSetupScreen extends ConsumerStatefulWidget {
  const MockSetupScreen({super.key, required this.bankId});

  final String bankId;

  @override
  ConsumerState<MockSetupScreen> createState() => _MockSetupScreenState();
}

class _MockSetupScreenState extends ConsumerState<MockSetupScreen> {
  Set<String>? _sections;
  int _count = 20;
  int _minutes = 30;
  int _passMark = 60;

  List<SectionRequest> _requestsFor(Bank bank, TestTemplate t) => [
        for (final s in t.sections)
          SectionRequest(sectionId: s.sectionId, sectionIds: bank.sectionAndDescendants(s.sectionId), count: s.count),
      ];

  Future<void> _startTemplate(Bank bank, TestTemplate t) => startSession(
        context,
        ref,
        mode: SessionMode.mock,
        bankId: bank.meta.id,
        testId: t.id,
        title: t.title,
        picked: pickQuestions(bank, _requestsFor(bank, t)).picked,
        limitSeconds: t.timeLimitMinutes * 60,
        passMarkPercent: t.passMarkPercent,
      );

  Future<void> _startCustom(Bank bank) => startSession(
        context,
        ref,
        mode: SessionMode.mock,
        bankId: bank.meta.id,
        title: 'Custom mock — ${bank.meta.title}',
        picked: pickQuestions(bank, [SectionRequest(sectionIds: _sections!, count: _count)]).picked,
        limitSeconds: _minutes * 60,
        passMarkPercent: _passMark,
      );

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(bankByIdProvider(widget.bankId)).value;
    if (bank == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    _sections ??= {for (final s in bank.flatSections) s.id};
    final text = Theme.of(context).textTheme;
    final customAvailable = pickQuestions(bank, [SectionRequest(sectionIds: _sections!)], random: false).picked.length;
    Widget label(String s) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(s, style: text.labelLarge),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Mock test')),
      body: ListView(
        padding: pagePadding(context),
        children: [
          if (bank.tests.isNotEmpty) const SectionHeading('Papers', first: true),
          for (final t in bank.tests)
            Builder(builder: (context) {
              final available = pickQuestions(bank, _requestsFor(bank, t), random: false).picked.length;
              final total = t.questionCount;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(children: [
                    const Icon(Icons.assignment_outlined),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.title, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text('$total questions · ${t.timeLimitMinutes} min · pass ${t.passMarkPercent}%',
                            style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        if (available < total) ...[
                          const SizedBox(height: 4),
                          Text('Only $available of $total questions available — the test will have $available',
                              style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ]),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(onPressed: available == 0 ? null : () => _startTemplate(bank, t), child: const Text('Start')),
                  ]),
                ),
              );
            }),
          SectionHeading('Custom mock', first: bank.tests.isEmpty),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionChecklist(
                  bank: bank,
                  selected: _sections!,
                  onChanged: (id, on) => setState(() {
                    final ids = bank.sectionAndDescendants(id);
                    on ? _sections!.addAll(ids) : _sections!.removeAll(ids);
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    label('Questions'),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final c in const [10, 20, 30, 50])
                        ChoiceChip(label: Text('$c'), selected: _count == c, onSelected: (_) => setState(() => _count = c)),
                    ]),
                    label('Time limit'),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final m in const [15, 30, 45, 60, 90])
                        ChoiceChip(label: Text('$m min'), selected: _minutes == m, onSelected: (_) => setState(() => _minutes = m)),
                    ]),
                    label('Pass mark'),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final p in const [50, 60, 70, 80])
                        ChoiceChip(label: Text('$p%'), selected: _passMark == p, onSelected: (_) => setState(() => _passMark = p)),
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
                    FilledButton(onPressed: customAvailable == 0 ? null : () => _startCustom(bank), child: const Text('Start custom mock')),
                  ]),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
