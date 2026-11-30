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
}) async {
  final controller = TextEditingController(text: initial);
  try {
    return await showFDialog<String>(
      context: context,
      builder: (context, style, animation) {
        void done() => Navigator.pop(context, controller.text.trim());
        return AppDialog(
          animation: animation,
          title: title,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (body != null) ...[Text(body), const SizedBox(height: 12)],
              maxLines == 1
                  ? FTextField(
                      control: .managed(controller: controller),
                      hint: hint,
                      autofocus: true,
                      onSubmit: (_) => done(),
                    )
                  : FTextField.multiline(
                      control: .managed(controller: controller),
                      hint: hint,
                      autofocus: true,
                      minLines: maxLines,
                      maxLines: maxLines,
                    ),
            ],
          ),
          actions: [
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: () => Navigator.pop(context),
              child: Text(cancel),
            ),
            FButton(mainAxisSize: MainAxisSize.min, onPress: done, child: Text(confirm)),
          ],
        );
      },
    );
  } finally {
    controller.dispose();
  }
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
        decoration: BoxDecoration(color: c.wrong, borderRadius: BorderRadius.circular(8)),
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
