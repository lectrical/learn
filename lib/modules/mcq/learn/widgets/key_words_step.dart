import 'package:bank_format/bank_format.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_theme.dart';
import '../../../../core/layout.dart';

/// The positions in [words] that hold part of one of [keys], matched the same
/// way the validator matches them ([keyTokens]): whole words, whatever the
/// case and punctuation, with or without a trailing 's.
Set<int> keyWordIndexes(List<String> words, List<String> keys) {
  // Each plain token, with the word on screen it came from.
  final tokens = <String>[];
  final owner = <int>[];
  for (final (i, w) in words.indexed) {
    for (final t in keyTokens(w)) {
      tokens.add(t);
      owner.add(i);
    }
  }
  final out = <int>{};
  for (final key in keys) {
    final parts = keyTokens(key);
    if (parts.isEmpty) continue;
    for (var i = 0; i + parts.length <= tokens.length; i++) {
      var match = true;
      for (var j = 0; j < parts.length && match; j++) {
        match = tokens[i + j] == parts[j];
      }
      if (match) out.addAll([for (var j = 0; j < parts.length; j++) owner[i + j]]);
    }
  }
  return out;
}

/// Reading the question: the learner taps the words that say where to look,
/// then checks them against the author's key words. Not scored.
class KeyWordsStep extends StatefulWidget {
  const KeyWordsStep({
    super.key,
    required this.itemId,
    required this.question,
    required this.keys,
    required this.checked,
    required this.onCheck,
  });

  /// The session question these words belong to: the words marked are kept
  /// by it, so they're still marked after a pause (until the app closes).
  final String itemId;
  final String question;
  final List<String> keys;

  /// Whether the learner has checked: the author's key words are then shown.
  final bool checked;
  final VoidCallback onCheck;

  @override
  State<KeyWordsStep> createState() => _KeyWordsStepState();
}

class _KeyWordsStepState extends State<KeyWordsStep> {
  static final _markedByItem = <String, Set<int>>{};

  Set<int> get _marked => _markedByItem.putIfAbsent(widget.itemId, () => {});

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final words = keepUnitsTogether(widget.question).split(' ');
    final keys = keyWordIndexes(words, widget.keys);
    final style = type.xl.copyWith(fontWeight: FontWeight.w600, color: c.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          children: [
            for (final (i, w) in words.indexed)
              _Word(
                word: w,
                style: style,
                marked: _marked.contains(i),
                isKey: widget.checked && keys.contains(i),
                onTap: widget.checked
                    ? null
                    : () => setState(() => _marked.contains(i) ? _marked.remove(i) : _marked.add(i)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (!widget.checked) ...[
          Text('Tap the words that tell you where to look, then check.', style: type.sm.copyWith(color: c.mutedText)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FButton(
              mainAxisSize: MainAxisSize.min,
              onPress: widget.onCheck,
              prefix: const Icon(FLucideIcons.search),
              child: const Text('Check'),
            ),
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(FLucideIcons.search, size: 18, color: c.hint),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Key words: ${widget.keys.join(', ')}', style: type.sm.copyWith(color: c.text)),
              ),
            ],
          ),
      ],
    );
  }
}

class _Word extends StatelessWidget {
  const _Word({required this.word, required this.style, required this.marked, required this.isKey, this.onTap});

  final String word;
  final TextStyle style;
  final bool marked;
  final bool isKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colours;
    final text = Container(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: isKey ? c.tint(c.hint) : null, borderRadius: corners),
      child: Text(
        word,
        style: style.copyWith(
          decoration: marked || isKey ? TextDecoration.underline : null,
          decorationThickness: isKey ? 3 : 2,
          decorationColor: isKey ? c.hint : c.primaryText,
        ),
      ),
    );
    if (onTap == null) return text;
    return Semantics(
      selected: marked,
      child: FTappable(semanticsLabel: 'Mark $word', onPress: onTap, child: text),
    );
  }
}
