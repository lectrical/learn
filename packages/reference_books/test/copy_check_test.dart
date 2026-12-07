import 'package:reference_books/reference_books.dart';
import 'package:test/test.dart';

void main() {
  const book = 'Every made-up widget installed outdoors shall be protected by a trip device rated at 30 mA.';

  test('finds a run of eight words, ignoring case and punctuation', () {
    final runs = sharedRuns('Note: every made up widget installed outdoors, SHALL be protected (by law).', [book]);

    expect(runs, ['every made up widget installed outdoors shall be protected by']);
  });

  test('seven shared words are fine', () {
    expect(sharedRuns('Each made up widget installed outdoors shall be guarded.', [book]), isEmpty);
    expect(sharedRuns('made up widget installed outdoors shall be', [book]), isEmpty);
  });

  test('a target shorter than eight words never fails', () {
    expect(sharedRuns('A widget is a small made-up thing.', ['Widget. A small made-up thing.']), isEmpty);
  });

  test('each separate copied run is reported once', () {
    final runs = sharedRuns('one two three four five six seven eight X one two three four five six seven eight', [
      'one two three four five six seven eight nine',
    ]);

    expect(runs, ['one two three four five six seven eight']);
  });
}
