import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

/// Asks a yes/no question. Escape (or tapping outside) cancels; Enter
/// confirms. Returns true only when [confirm] is chosen.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  Widget? content,
  String cancel = 'Cancel',
  required String confirm,
  bool destructive = false,
}) async {
  final result = await showFDialog<bool>(
    context: context,
    builder: (context, style, animation) => AppDialog(
      animation: animation,
      title: title,
      content: content ?? (body == null ? null : Text(body)),
      onConfirm: () => Navigator.pop(context, true),
      actions: [
        FButton(
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          onPress: () => Navigator.pop(context, false),
          child: Text(cancel),
        ),
        if (destructive)
          DangerButton(label: confirm, onPress: () => Navigator.pop(context, true))
        else
          FButton(mainAxisSize: MainAxisSize.min, onPress: () => Navigator.pop(context, true), child: Text(confirm)),
      ],
    ),
  );
  return result ?? false;
}

/// Asks for a line (or, with [maxLines] above 1, a few lines) of text.
/// Returns the trimmed text, or null when cancelled.
Future<String?> textDialog(
  BuildContext context, {
  required String title,
  String? body,
  String? hint,
  String initial = '',
  String cancel = 'Cancel',
  required String confirm,
  int maxLines = 1,
}) {
  return showFDialog<String>(
    context: context,
    builder: (context, style, animation) => _TextDialog(
      animation: animation,
      title: title,
      body: body,
      hint: hint,
      initial: initial,
      cancel: cancel,
      confirm: confirm,
      maxLines: maxLines,
    ),
  );
}

/// Owns its text, so the text lasts until the dialog has finished closing.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.animation,
    required this.title,
    required this.body,
    required this.hint,
    required this.initial,
    required this.cancel,
    required this.confirm,
    required this.maxLines,
  });

  final Animation<double> animation;
  final String title;
  final String? body;
  final String? hint;
  final String initial;
  final String cancel;
  final String confirm;
  final int maxLines;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _done() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) => AppDialog(
    animation: widget.animation,
    title: widget.title,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.body != null) ...[Text(widget.body!), const SizedBox(height: 12)],
        widget.maxLines == 1
            ? FTextField(
                control: .managed(controller: _controller),
                hint: widget.hint,
                autofocus: true,
                onSubmit: (_) => _done(),
              )
            : FTextField.multiline(
                control: .managed(controller: _controller),
                hint: widget.hint,
                autofocus: true,
                minLines: widget.maxLines,
                maxLines: widget.maxLines,
              ),
      ],
    ),
    actions: [
      FButton(
        variant: .outline,
        mainAxisSize: MainAxisSize.min,
        onPress: () => Navigator.pop(context),
        child: Text(widget.cancel),
      ),
      FButton(mainAxisSize: MainAxisSize.min, onPress: _done, child: Text(widget.confirm)),
    ],
  );
}

/// A button for actions that delete or replace something: solid red with
/// dark (or, in Aura Light, white) text. forui's own destructive button is a
/// faint red wash with red text, which is too hard to read in the dark themes.
class DangerButton extends StatelessWidget {
  const DangerButton({super.key, required this.label, required this.onPress});

  final String label;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return FTappable(
      onPress: onPress,
      semanticsLabel: label,
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.wrong, borderRadius: corners),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: context.theme.typography.body.sm.copyWith(color: c.onStatus, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// The layout of every dialog: title, content, then buttons on the right.
/// When [onConfirm] is given, Enter runs it.
class AppDialog extends StatelessWidget {
  const AppDialog({super.key, required this.animation, required this.title, this.content, required this.actions, this.onConfirm});

  final Animation<double> animation;
  final String title;
  final Widget? content;
  final List<Widget> actions;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    Widget dialog = FDialog(
      animation: animation,
      semanticsLabel: title,
      builder: (context, style) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: type.lg.copyWith(fontWeight: FontWeight.w600, color: c.text)),
            if (content != null) ...[
              const SizedBox(height: 8),
              DefaultTextStyle.merge(style: type.md.copyWith(color: c.mutedText), child: content!),
            ],
            const SizedBox(height: 20),
            Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions),
          ],
        ),
      ),
    );
    final confirm = onConfirm;
    if (confirm != null) {
      dialog = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): confirm,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): confirm,
        },
        child: Focus(autofocus: true, child: dialog),
      );
    }
    return dialog;
  }
}
