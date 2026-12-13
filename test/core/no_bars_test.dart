import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Progress is always shown as the answer ring (`AnswerRing`), or a spinner
/// while something loads, never as a bar.
final _bar = RegExp(r'\b(ProgressBar|FProgress|LinearProgressIndicator)\(');

void main() {
  test('there are no progress bars', () {
    final problems = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.endsWith('.g.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_bar.hasMatch(lines[i])) problems.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(problems, isEmpty, reason: 'Progress bars found:\n${problems.join('\n')}');
  });
}
