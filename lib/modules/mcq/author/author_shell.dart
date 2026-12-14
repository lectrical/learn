import 'package:bank_format/bank_format.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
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

  /// The width of the banks column, changed by dragging its edge.
  double _banksWidth = 340;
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): c.newQuestion,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): _searchFocus.requestFocus,
      },
      child: AppPage(
        title: 'Author',
        // Opened from the home screen in place of it, so Back goes there.
        up: '/',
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
                : Stack(children: [_columns(state, bank, question), _banksEdge()]),
      ),
    );
  }

  /// Banks and sections, the questions in the chosen one, and the editor.
  Widget _columns(AuthorState state, Bank? bank, Question? question) {
    final colours = context.colours;
    Widget divider() => Container(width: 1, color: colours.border);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: _banksWidth,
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
                  child: Text(
                    'Choose a question, or press Ctrl+N for a new one',
                    style: TextStyle(color: colours.mutedText),
                  ),
                )
              : QuestionEditor(
                  key: ValueKey(state.editorSerial),
                  bank: bank,
                  sectionId: state.sectionId!,
                  question: question,
                ),
        ),
      ],
    );
  }

  /// The edge of the banks column: drag it to make room for long titles.
  Widget _banksEdge() => Positioned(
    left: _banksWidth - 4,
    top: 0,
    bottom: 0,
    width: 9,
    child: MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        key: const Key('banks-edge'),
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragUpdate: (d) => setState(() => _banksWidth = (_banksWidth + d.delta.dx).clamp(260.0, 640.0)),
        child: const SizedBox.expand(),
      ),
    ),
  );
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
