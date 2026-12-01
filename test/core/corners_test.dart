// House rule: corners are very slightly rounded — never sharp, never round.
// One radius (`cornerRadius` in lib/core/app_theme.dart) is used everywhere.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lectrical_learn/core/app_theme.dart';
import 'package:lectrical_learn/core/aura.dart';
import 'package:material_ui/material_ui.dart';

/// Files allowed their own corners, with the reason.
const ownCorners = {
  'lib/core/app_theme.dart': 'defines the one radius',
  'lib/modules/mcq/author/phone_preview.dart': 'the frame imitates a real phone',
};

void main() {
  test('the corner radius is very slight', () {
    expect(cornerRadius, inInclusiveRange(2, 4));
  });

  test('every forui corner uses the one radius, on phones and on Windows', () {
    for (final desktop in [false, true]) {
      final r = foruiTheme(auraDark, desktop: desktop).style.borderRadius;
      for (final corner in [r.xs2, r.xs, r.sm, r.md, r.lg, r.xl, r.xl2, r.xl3, r.pill]) {
        expect(corner, BorderRadius.circular(cornerRadius), reason: desktop ? 'desktop' : 'touch');
      }
      final focusRing = foruiTheme(auraDark, desktop: desktop).style.focusedOutlineStyle.borderRadius;
      expect(focusRing, BorderRadius.circular(cornerRadius), reason: 'keyboard focus ring');
    }
  });

  test('screens use the one radius instead of their own', () {
    final own = RegExp(r'(Radius|BorderRadius)\.circular\(');
    final problems = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.endsWith('.g.dart') || ownCorners.containsKey(path)) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (own.hasMatch(lines[i])) problems.add('$path:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(problems, isEmpty, reason: 'Use `corners` from app_theme.dart:\n${problems.join('\n')}');
  });
}
