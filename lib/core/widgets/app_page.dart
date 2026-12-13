import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

/// A screen: a forui header with the title, a back (or close) button when
/// there is somewhere to go back to, and the body.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    this.titleLeading,
    this.actions = const [],
    this.onClose,
    this.up,
    this.footer,
    required this.body,
  });

  final String title;

  /// Shown before the title, such as a small answer ring.
  final Widget? titleLeading;

  /// Header buttons on the right, usually [FHeaderAction]s.
  final List<Widget> actions;

  /// When given, the header shows a close (✕) button that calls this
  /// instead of a back button.
  final VoidCallback? onClose;

  /// Where Back goes when no screen is beneath this one, such as home from a
  /// module's first screen. Without it, Back shows only when one is.
  final String? up;

  /// A bar fixed to the bottom of the screen.
  final Widget? footer;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final close = onClose;
    final up = this.up;
    // Asked of this screen's own route, not the router: the router can always
    // go back while another screen covers this one, so a screen redrawn then
    // would keep a Back button with nothing beneath it.
    final screenBeneath = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        title: titleLeading == null
            ? Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  titleLeading!,
                  const SizedBox(width: 8),
                  Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
        prefixes: [
          if (close != null)
            FHeaderAction.x(onPress: close, semanticsLabel: 'Done')
          else if (screenBeneath)
            FHeaderAction.back(onPress: () => context.pop(), semanticsLabel: 'Back')
          else if (up != null)
            FHeaderAction.back(onPress: () => context.go(up), semanticsLabel: 'Back'),
        ],
        suffixes: actions,
      ),
      footer: footer,
      // A transparent Material lets the few Material pieces that remain
      // (pull-to-refresh, markdown selection) find the ancestor they need.
      child: Material(type: MaterialType.transparency, child: body),
    );
  }
}

/// A page with nothing to show yet.
class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key, this.title = ''});

  final String title;

  @override
  Widget build(BuildContext context) =>
      AppPage(title: title, body: const Center(child: FCircularProgress()));
}

/// A forui card with padding and spacing, optionally tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onPress,
    this.semanticsLabel,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(vertical: 6),
  });

  final Widget child;
  final VoidCallback? onPress;
  final String? semanticsLabel;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final card = FCard(clipBehavior: Clip.antiAlias, child: Padding(padding: padding, child: child));
    return Padding(
      padding: margin,
      child: onPress == null ? card : FTappable(onPress: onPress, semanticsLabel: semanticsLabel, child: card),
    );
  }
}

/// A small filled circle, for a bank's own colour.
class ColourDot extends StatelessWidget {
  const ColourDot({super.key, required this.colour, this.size = 14});

  final Color colour;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(color: colour, shape: BoxShape.circle));
}

/// A rounded box tinted with a status colour (correct, wrong, flag, hint),
/// with a border in that colour. Text inside uses the normal text colour.
class StatusBox extends StatelessWidget {
  const StatusBox({super.key, required this.status, required this.child, this.padding = const EdgeInsets.all(14)});

  final Color status;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.tint(status),
        borderRadius: corners,
        border: Border.all(color: status, width: 1.5),
      ),
      child: Padding(
        padding: padding,
        child: DefaultTextStyle.merge(style: TextStyle(color: c.text), child: child),
      ),
    );
  }
}

/// A button label that shrinks (with "…") instead of overflowing on narrow
/// screens or with large text.
class ButtonLabel extends StatelessWidget {
  const ButtonLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis));
}

/// An on/off choice shown as a small button: filled when chosen. Used for
/// counts, timers, filters and similar options.
class ChoicePill extends StatelessWidget {
  const ChoicePill({super.key, required this.label, required this.selected, required this.onPress, this.icon});

  final String label;
  final bool selected;
  final VoidCallback onPress;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        child: FButton(
          variant: selected ? .primary : .outline,
          size: .sm,
          mainAxisSize: MainAxisSize.min,
          onPress: onPress,
          prefix: icon != null ? Icon(icon) : (selected ? const Icon(FLucideIcons.check) : null),
          child: ButtonLabel(label),
        ),
      );
}

/// A "⋮" button that opens a short menu of actions.
class ActionsMenu extends StatelessWidget {
  const ActionsMenu({super.key, required this.label, required this.actions, this.icon = FLucideIcons.ellipsisVertical});

  /// Read out by screen readers, e.g. "Section actions".
  final String label;
  final List<(String, VoidCallback)> actions;
  final IconData icon;

  @override
  Widget build(BuildContext context) => FPopoverMenu(
        menuAnchor: Alignment.topRight,
        childAnchor: Alignment.bottomRight,
        menuBuilder: (context, controller, _) => [
          FItemGroup(children: [
            for (final (title, action) in actions)
              FItem(
                title: Text(title),
                onPress: () {
                  controller.hide();
                  action();
                },
              ),
          ]),
        ],
        builder: (context, controller, _) => FButton.icon(
          variant: .ghost,
          size: .sm,
          semanticsLabel: label,
          onPress: controller.toggle,
          child: Icon(icon, size: 18),
        ),
      );
}

/// Makes a checkbox or switch row at least 48 px tall, so it is easy to tap
/// (Android's minimum for anything you tap).
class TapRow extends StatelessWidget {
  const TapRow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: child);
}
