// Regulation numbers such as 411.3.2.2, 701.411.3.3 or 722.531.3.101.

/// Three digits, then one to four groups of `.digits`, then a space or the end of the line.
final _regAtStart = RegExp(r'^\s*(\d{3}(?:\.\d+){1,4})(?=\s|$)');

/// The regulation number a line starts with, or null when it doesn't start with one.
String? regAtStart(String line) => _regAtStart.firstMatch(line)?.group(1);

/// Compares two regulation numbers number by number, so 411.3.2.9 comes before
/// 411.3.2.10 and 411.3 comes before 411.3.1.
int compareRegs(String a, String b) {
  final left = a.split('.').map(int.parse).toList();
  final right = b.split('.').map(int.parse).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    if (left[i] != right[i]) return left[i].compareTo(right[i]);
  }
  return left.length.compareTo(right.length);
}

/// The chapter file a regulation belongs in: `41.md` for 411.3.2.2. Part 7 is split by
/// section instead, because each section is its own special installation: `701.md`.
String chapterFile(String reg) {
  final section = reg.split('.').first;
  return section.startsWith('7') ? '$section.md' : '${section.substring(0, 2)}.md';
}

/// How many words a piece of text has, counting anything between spaces as a word.
int wordCount(String text) => text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
