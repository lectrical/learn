import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/modules/mcq/engine/scoring.dart';

void main() {
  test('unanswered counts wrong, pass mark inclusive', () {
    final s = score([
      (isCorrect: true, sectionId: 'a', hintUsed: false),
      (isCorrect: null, sectionId: 'a', hintUsed: false),
    ], passMarkPercent: 50);
    expect(s.correct, 1);
    expect(s.total, 2);
    expect(s.percent, 50.0);
    expect(s.passed, isTrue);
  });

  test('below pass mark fails; no pass mark gives null', () {
    final items = [
      (isCorrect: true, sectionId: 'a', hintUsed: false),
      (isCorrect: false, sectionId: 'b', hintUsed: true),
      (isCorrect: false, sectionId: 'b', hintUsed: true),
    ];
    expect(score(items, passMarkPercent: 60).passed, isFalse);
    final s = score(items);
    expect(s.passed, isNull);
    expect(s.percent, 33.3);
    expect(s.hintsUsed, 2);
    expect(s.bySection['a']!.correct, 1);
    expect(s.bySection['b']!.total, 2);
    expect(s.bySection['b']!.percent, 0);
  });

  test('empty score is zero', () {
    final s = score(const []);
    expect(s.total, 0);
    expect(s.percent, 0);
  });
}
