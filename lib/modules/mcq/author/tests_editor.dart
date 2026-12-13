import 'package:bank_format/bank_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/palette.dart';
import '../../../core/widgets/area_box.dart';
import '../../../core/layout.dart';
import '../../../core/widgets/app_page.dart';
import '../learn/mcq_providers.dart';
import 'author_controller.dart';

/// Edits a bank's mock test papers (`tests.yaml`).
class TestsEditor extends ConsumerStatefulWidget {
  const TestsEditor({super.key, required this.folderName});

  final String folderName;

  @override
  ConsumerState<TestsEditor> createState() => _TestsEditorState();
}

class _TestsEditorState extends ConsumerState<TestsEditor> {
  List<TestTemplate>? _tests;

  /// A text field that starts with [text] and reports every change.
  static FTextFieldControl _field(String text, ValueChanged<String> onChange) =>
      .managed(initial: TextEditingValue(text: text), onChange: (v) => onChange(v.text));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authorControllerProvider);
    final result = state.banks.where((b) => b.folder == 'banks/${widget.folderName}').firstOrNull;
    final bank = result?.bank;
    if (bank == null) return const LoadingPage();
    final tests = _tests ??= [...bank.tests];
    final issues = result!.issues.where((i) => i.file.endsWith('tests.yaml')).toList();
    final c = context.colours;
    final numbers = [FilteringTextInputFormatter.digitsOnly];

    int available(String sectionId) =>
        bank.sectionAndDescendants(sectionId).fold(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));

    void update(int i, TestTemplate t) => setState(() => tests[i] = t);

    return AppPage(
      title: 'Mock test papers — ${bank.meta.title}',
      actions: [
        FButton(
          size: .sm,
          mainAxisSize: MainAxisSize.min,
          onPress: () async {
            await ref.read(authorControllerProvider.notifier).apply((e) => e.saveTests(bank.folder, tests));
            if (context.mounted) showToast(context, 'Saved');
          },
          child: const Text('Save'),
        ),
      ],
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          for (final i in issues) Text(i.toString(), style: TextStyle(color: c.wrongText)),
          for (var i = 0; i < tests.length; i++)
            AreaBox(
              key: ValueKey('paper-${tests[i].id}'),
              // Taking turns, so neighbouring papers never share a colour.
              area: Area.values[i % Area.values.length],
              title: 'Paper ${i + 1}',
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: FTextField(
                      label: const Text('Title'),
                      control: _field(tests[i].title, (v) => update(i, _copy(tests[i], title: v))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 120,
                    child: FTextField(
                      label: const Text('Minutes'),
                      keyboardType: TextInputType.number,
                      inputFormatters: numbers,
                      control: _field('${tests[i].timeLimitMinutes}', (v) => update(i, _copy(tests[i], time: int.tryParse(v) ?? 0))),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 120,
                    child: FTextField(
                      label: const Text('Pass mark %'),
                      keyboardType: TextInputType.number,
                      inputFormatters: numbers,
                      control: _field('${tests[i].passMarkPercent}', (v) => update(i, _copy(tests[i], pass: int.tryParse(v) ?? 0))),
                    ),
                  ),
                  FButton.icon(
                    variant: .ghost,
                    semanticsLabel: 'Delete paper',
                    onPress: () => setState(() => tests.removeAt(i)),
                    child: const Icon(FLucideIcons.trash2),
                  ),
                ]),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  const Text('Order'),
                  ChoicePill(
                    label: 'Random',
                    selected: tests[i].order == TestOrder.random,
                    onPress: () => update(i, _copy(tests[i], order: TestOrder.random, mixFrom: () => null)),
                  ),
                  ChoicePill(
                    label: 'Like the exam',
                    selected: tests[i].order == TestOrder.exam,
                    onPress: () => update(i, _copy(tests[i], order: TestOrder.exam, mixFrom: () => _defaultMixFrom(tests[i]))),
                  ),
                ]),
                if (tests[i].order == TestOrder.exam) ...[
                  const SizedBox(height: 8),
                  FSelect<String>(
                    label: const Text('Mixed from'),
                    description: const Text('Sections before this come in book order; from here on they are mixed.'),
                    hint: 'Choose a section',
                    items: {for (final t in tests[i].sections) bank.sectionById(t.sectionId)?.title ?? t.sectionId: t.sectionId},
                    control: .lifted(
                      value: tests[i].mixFrom,
                      onChange: (v) => update(i, _copy(tests[i], mixFrom: () => v)),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                for (var s = 0; s < tests[i].sections.length; s++)
                  Padding(
                    key: ValueKey('paper-${tests[i].id}-$s-${tests[i].sections[s].sectionId}'),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(
                        child: FSelect<String>(
                          hint: 'Choose a section',
                          items: sectionChoices(bank, indent: true),
                          control: .lifted(
                            value: bank.sectionById(tests[i].sections[s].sectionId) == null ? null : tests[i].sections[s].sectionId,
                            onChange: (v) {
                              if (v == null) return;
                              update(i, _withSection(tests[i], s, TestSection(sectionId: v, count: tests[i].sections[s].count)));
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 90,
                        child: FTextField(
                          hint: 'Count',
                          keyboardType: TextInputType.number,
                          inputFormatters: numbers,
                          control: _field(
                            '${tests[i].sections[s].count}',
                            (v) => update(
                              i,
                              _withSection(tests[i], s, TestSection(sectionId: tests[i].sections[s].sectionId, count: int.tryParse(v) ?? 0)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Builder(builder: (context) {
                        final n = available(tests[i].sections[s].sectionId);
                        final short = n < tests[i].sections[s].count;
                        return Text('$n available', style: TextStyle(color: short ? c.wrongText : c.mutedText));
                      }),
                      FButton.icon(
                        variant: .ghost,
                        semanticsLabel: 'Remove section',
                        onPress: () => update(i, _copy(tests[i], sections: [...tests[i].sections]..removeAt(s))),
                        child: const Icon(FLucideIcons.x),
                      ),
                    ]),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FButton(
                    variant: .ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: bank.flatSections.isEmpty
                        ? null
                        : () => update(
                              i,
                              _copy(tests[i], sections: [
                                ...tests[i].sections,
                                TestSection(sectionId: bank.flatSections.first.id, count: 10),
                              ]),
                            ),
                    prefix: const Icon(FLucideIcons.plus),
                    child: const Text('Add section'),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: () => setState(() {
              final id = slugify('Mock paper ${tests.length + 1}', {for (final t in tests) t.id});
              tests.add(TestTemplate(id: id, title: 'Mock paper ${tests.length + 1}', timeLimitMinutes: 30, passMarkPercent: 60, sections: const []));
            }),
            prefix: const Icon(FLucideIcons.plus),
            child: const Text('New paper'),
          ),
        ],
      ),
    );
  }

  static TestTemplate _copy(
    TestTemplate t, {
    String? title,
    int? time,
    int? pass,
    List<TestSection>? sections,
    TestOrder? order,
    String? Function()? mixFrom,
  }) {
    final next = TestTemplate(
      id: t.id,
      title: title ?? t.title,
      timeLimitMinutes: time ?? t.timeLimitMinutes,
      passMarkPercent: pass ?? t.passMarkPercent,
      sections: sections ?? t.sections,
      order: order ?? t.order,
      mixFrom: mixFrom != null ? mixFrom() : t.mixFrom,
    );
    // An exam-order paper always mixes from one of its own sections, even
    // after that section is removed or changed, or when sections come later.
    if (next.order != TestOrder.exam || next.sections.any((s) => s.sectionId == next.mixFrom)) return next;
    return TestTemplate(
      id: next.id,
      title: next.title,
      timeLimitMinutes: next.timeLimitMinutes,
      passMarkPercent: next.passMarkPercent,
      sections: next.sections,
      order: next.order,
      mixFrom: _defaultMixFrom(TestTemplate(id: next.id, title: next.title, timeLimitMinutes: 0, passMarkPercent: 0, sections: next.sections)),
    );
  }

  /// Where an exam-order paper starts mixing, until the author chooses: its
  /// second section, or its first if it has only one.
  static String? _defaultMixFrom(TestTemplate t) =>
      t.mixFrom ?? (t.sections.length > 1 ? t.sections[1].sectionId : t.sections.firstOrNull?.sectionId);

  static TestTemplate _withSection(TestTemplate t, int index, TestSection s) =>
      _copy(t, sections: [...t.sections]..[index] = s);
}
