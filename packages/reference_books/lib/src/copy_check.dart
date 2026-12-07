// Finding words a question copies from the book: questions must be in our own words.

final _notWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

List<String> _words(String text) => text.toLowerCase().split(_notWord).where((w) => w.isNotEmpty).toList();

/// Every run of [words] or more words in [ours] that also appears in one of [theirs], each run
/// once. Words are compared in lower case, with punctuation counted as a space.
List<String> sharedRuns(String ours, List<String> theirs, {int words = 8}) {
  final grams = <String>{};
  for (final text in theirs) {
    final w = _words(text);
    for (var i = 0; i + words <= w.length; i++) {
      grams.add(w.sublist(i, i + words).join(' '));
    }
  }
  final mine = _words(ours);
  final runs = <String>{};
  var i = 0;
  while (i + words <= mine.length) {
    if (!grams.contains(mine.sublist(i, i + words).join(' '))) {
      i++;
      continue;
    }
    // Grow the run while the next window is copied too.
    var end = i + words;
    while (end < mine.length && grams.contains(mine.sublist(end - words + 1, end + 1).join(' '))) {
      end++;
    }
    runs.add(mine.sublist(i, end).join(' '));
    i = end;
  }
  return runs.toList();
}
