import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'author_controller.dart';
import 'bank_tree.dart';
import 'question_editor.dart';
import 'question_list.dart';

/// The Windows author area: banks and sections, questions, and the editor.
class AuthorShell extends ConsumerStatefulWidget {
  const AuthorShell({super.key});

  @override
  ConsumerState<AuthorShell> createState() => _AuthorShellState();
}

class _AuthorShellState extends ConsumerState<AuthorShell> {
  final _searchFocus = FocusNode();
  late final _errors = ref.read(authorControllerProvider.notifier).error;

  @override
  void initState() {
    super.initState();
    _errors.addListener(_showError);
  }

  void _showError() {
    final message = _errors.value;
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    _errors.value = null;
  }

  @override
  void dispose() {
    _errors.removeListener(_showError);
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authorControllerProvider);
    final c = ref.read(authorControllerProvider.notifier);
    final bank = state.current?.bank;
    final question = state.questionId == null ? null : bank?.questionById(state.questionId!);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): c.newQuestion,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _searchFocus.requestFocus,
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Author'),
          actions: [
            TextButton.icon(
              onPressed: () => context.push('/mcq/author/publish'),
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Publish'),
            ),
            IconButton(
              tooltip: 'Publishing settings',
              icon: const Icon(Icons.settings),
              onPressed: () => context.push('/mcq/author/publishing'),
            ),
          ],
        ),
        body: state.loading
            ? const Center(child: CircularProgressIndicator())
            : state.repoMissing
                ? _SetUpFirst(path: c.repoPath)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(width: 300, child: BankTree()),
                      const VerticalDivider(width: 1),
                      SizedBox(width: 340, child: QuestionList(searchFocus: _searchFocus)),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: bank == null || state.sectionId == null || (question == null && !state.creatingNew)
                            ? const Center(child: Text('Choose a question, or press Ctrl+N for a new one'))
                            : QuestionEditor(
                                key: ValueKey(state.editorSerial),
                                bank: bank,
                                sectionId: state.sectionId!,
                                question: question,
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _SetUpFirst extends StatelessWidget {
  const _SetUpFirst({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.folder_off_outlined, size: 48),
          const SizedBox(height: 12),
          const Text('Set up publishing first'),
          Text('No banks repo found at $path'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => context.push('/mcq/author/publishing'), child: const Text('Publishing settings')),
        ]),
      );
}
