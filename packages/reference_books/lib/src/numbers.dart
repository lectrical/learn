// Comparing the numbers in two separate transcriptions of the same page.
import 'combine.dart';

/// A number that one transcription has and the other doesn't, or has differently.
class NumberMismatch {
  /// What the first transcription says, or '' when it has nothing there.
  final String first;

  /// What the second transcription says, or '' when it has nothing there.
  final String second;

  /// The line the number is on, from the first transcription if it has one.
  final String context;

  const NumberMismatch(this.first, this.second, this.context);
}

/// A number, with a minus sign when one stands just before it at the start of a line or
/// after a space or bracket (so the hyphens in `60000-3-4` are not signs).
final _number = RegExp(r'(?:(?<=^|[\s(])-)?\d+(?:[.,]\d+)*');
final _comment = RegExp(r'^<!--.*-->$');

/// Superscript and subscript digits and minus signs, and the minus sign `−`, as plain ones.
const _plain = {
  '⁰': '0',
  '¹': '1',
  '²': '2',
  '³': '3',
  '⁴': '4',
  '⁵': '5',
  '⁶': '6',
  '⁷': '7',
  '⁸': '8',
  '⁹': '9',
  '₀': '0',
  '₁': '1',
  '₂': '2',
  '₃': '3',
  '₄': '4',
  '₅': '5',
  '₆': '6',
  '₇': '7',
  '₈': '8',
  '₉': '9',
  '⁻': '-',
  '₋': '-',
  '−': '-',
};

String _plainDigits(String line) => line.split('').map((c) => _plain[c] ?? c).join();

/// Every number in [text], in order, with the line it is on. Comment lines are skipped.
List<(String, String)> _numbers(String text) => [
  for (final line in text.split('\n'))
    if (!_comment.hasMatch(line.trim()))
      for (final match in _number.allMatches(_plainDigits(line))) (match[0]!, line.trim()),
];

/// Lines up the numbers of two transcriptions in order and returns every one that
/// doesn't agree: different on both sides, or on one side only. Words are ignored.
List<NumberMismatch> compareNumbers(String first, String second) {
  final left = _numbers(first);
  final right = _numbers(second);
  final align = alignTokens([for (final (n, _) in left) n], [for (final (n, _) in right) n]);

  final mismatches = <NumberMismatch>[];
  final used = <int>{};
  for (var i = 0; i < left.length; i++) {
    final j = align[i];
    if (j != null) used.add(j);
    if (j == null) {
      mismatches.add(NumberMismatch(left[i].$1, '', left[i].$2));
    } else if (right[j].$1 != left[i].$1) {
      mismatches.add(NumberMismatch(left[i].$1, right[j].$1, left[i].$2));
    }
  }
  for (var j = 0; j < right.length; j++) {
    if (!used.contains(j)) mismatches.add(NumberMismatch('', right[j].$1, right[j].$2));
  }
  return mismatches;
}
