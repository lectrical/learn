import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/app_page.dart';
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
    showToast(context, message);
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

    final colours = context.colours;
    Widget divider() => Container(width: 1, color: colours.border);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): c.newQuestion,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _searchFocus.requestFocus,
      },
      child: AppPage(
        title: 'Author',
        actions: [
          FButton(
            variant: .ghost,
            size: .sm,
            mainAxisSize: MainAxisSize.min,
            onPress: () => context.push('/mcq/author/publish'),
            prefix: const Icon(FLucideIcons.cloudUpload),
            child: const Text('Publish'),
          ),
          FHeaderAction(
            icon: const Icon(FLucideIcons.settings),
            semanticsLabel: 'Publishing settings',
            onPress: () => context.push('/mcq/author/publishing'),
          ),
        ],
        body: state.loading
            ? const Center(child: FCircularProgress())
            : state.repoMissing
                ? _SetUpFirst(path: c.repoPath)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 300,
                        child: ColoredBox(key: const Key('pane-banks'), color: colours.deepShade, child: const BankTree()),
                      ),
                      divider(),
                      SizedBox(
                        width: 340,
                        child: ColoredBox(
                          key: const Key('pane-questions'),
                          color: colours.midShade,
                          child: QuestionList(searchFocus: _searchFocus),
                        ),
                      ),
                      divider(),
                      Expanded(
                        child: bank == null || state.sectionId == null || (question == null && !state.creatingNew)
                            ? Center(
                                child: Text('Choose a question, or press Ctrl+N for a new one',
                                    style: TextStyle(color: colours.mutedText)),
                              )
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
  Widget build(BuildContext context) {
    final c = context.colours;
    return Center(
      child: DefaultTextStyle.merge(
        style: TextStyle(color: c.text),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(FLucideIcons.folderX, size: 48, color: c.mutedText),
          const SizedBox(height: 12),
          const Text('Set up publishing first'),
          Text('No banks repo found at $path', style: TextStyle(color: c.mutedText)),
          const SizedBox(height: 12),
          FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: () => context.push('/mcq/author/publishing'),
            child: const Text('Publishing settings'),
          ),
        ]),
      ),
    );
  }
}
