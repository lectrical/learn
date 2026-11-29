import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/layout.dart';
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authorControllerProvider);
    final result = state.banks.where((b) => b.folder == 'banks/${widget.folderName}').firstOrNull;
    final bank = result?.bank;
    if (bank == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final tests = _tests ??= [...bank.tests];
    final issues = result!.issues.where((i) => i.file.endsWith('tests.yaml')).toList();

    int available(String sectionId) =>
        bank.sectionAndDescendants(sectionId).fold(0, (n, id) => n + (bank.questionsBySection[id]?.length ?? 0));

    void update(int i, TestTemplate t) => setState(() => tests[i] = t);

    return Scaffold(
      appBar: AppBar(
        title: Text('Mock test papers — ${bank.meta.title}'),
        actions: [
          FilledButton(
            onPressed: () async {
              await ref.read(authorControllerProvider.notifier).apply((e) => e.saveTests(bank.folder, tests));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
            },
            child: const Text('Save'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: pagePadding(context, maxWidth: formWidth),
        children: [
          for (final i in issues) Text(i.toString(), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          for (var i = 0; i < tests.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: tests[i].title,
                        decoration: const InputDecoration(labelText: 'Title'),
                        onChanged: (v) => update(i, _copy(tests[i], title: v)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: TextFormField(
                        initialValue: '${tests[i].timeLimitMinutes}',
                        decoration: const InputDecoration(labelText: 'Minutes'),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => update(i, _copy(tests[i], time: int.tryParse(v) ?? 0)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: TextFormField(
                        initialValue: '${tests[i].passMarkPercent}',
                        decoration: const InputDecoration(labelText: 'Pass mark %'),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => update(i, _copy(tests[i], pass: int.tryParse(v) ?? 0)),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete paper',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => setState(() => tests.removeAt(i)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  for (var s = 0; s < tests[i].sections.length; s++)
                    Row(children: [
                      Expanded(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: bank.sectionById(tests[i].sections[s].sectionId) == null ? null : tests[i].sections[s].sectionId,
                          items: [
                            for (final (sec, depth) in sectionsWithDepth(bank))
                              DropdownMenuItem(value: sec.id, child: Text('${'   ' * depth}${sec.title}')),
                          ],
                          onChanged: (v) => update(i, _withSection(tests[i], s, TestSection(sectionId: v!, count: tests[i].sections[s].count))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 80,
                        child: TextFormField(
                          initialValue: '${tests[i].sections[s].count}',
                          decoration: const InputDecoration(labelText: 'Count'),
                          onChanged: (v) => update(
                            i,
                            _withSection(tests[i], s, TestSection(sectionId: tests[i].sections[s].sectionId, count: int.tryParse(v) ?? 0)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Builder(builder: (context) {
                        final n = available(tests[i].sections[s].sectionId);
                        final short = n < tests[i].sections[s].count;
                        return Text('$n available',
                            style: TextStyle(color: short ? Theme.of(context).colorScheme.error : null));
                      }),
                      IconButton(
                        tooltip: 'Remove section',
                        icon: const Icon(Icons.close),
                        onPressed: () => update(i, _copy(tests[i], sections: [...tests[i].sections]..removeAt(s))),
                      ),
                    ]),
                  TextButton.icon(
                    onPressed: bank.flatSections.isEmpty
                        ? null
                        : () => update(
                              i,
                              _copy(tests[i], sections: [
                                ...tests[i].sections,
                                TestSection(sectionId: bank.flatSections.first.id, count: 10),
                              ]),
                            ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add section'),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => setState(() {
              final id = slugify('Mock paper ${tests.length + 1}', {for (final t in tests) t.id});
              tests.add(TestTemplate(id: id, title: 'Mock paper ${tests.length + 1}', timeLimitMinutes: 30, passMarkPercent: 60, sections: const []));
            }),
            icon: const Icon(Icons.add),
            label: const Text('New paper'),
          ),
        ],
      ),
    );
  }

  static TestTemplate _copy(TestTemplate t, {String? title, int? time, int? pass, List<TestSection>? sections}) => TestTemplate(
        id: t.id,
        title: title ?? t.title,
        timeLimitMinutes: time ?? t.timeLimitMinutes,
        passMarkPercent: pass ?? t.passMarkPercent,
        sections: sections ?? t.sections,
      );

  static TestTemplate _withSection(TestTemplate t, int index, TestSection s) =>
      _copy(t, sections: [...t.sections]..[index] = s);
}
