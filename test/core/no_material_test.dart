import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Screens are built with forui. Material widgets are only allowed in files
/// still waiting to be converted (this list shrinks to nothing) and in
/// [allowedMaterial], where a reason is given.
const stillMaterial = <String>{
  'lib/core/home_screen.dart',
  'lib/main.dart',
  'lib/modules/mcq/author/author_shell.dart',
  'lib/modules/mcq/author/bank_settings_screen.dart',
  'lib/modules/mcq/author/bank_tree.dart',
  'lib/modules/mcq/author/publish_screens.dart',
  'lib/modules/mcq/author/question_editor.dart',
  'lib/modules/mcq/author/question_list.dart',
  'lib/modules/mcq/author/tests_editor.dart',
  'lib/modules/mcq/learn/bank_screen.dart',
  'lib/modules/mcq/learn/bank_source_settings.dart',
  'lib/modules/mcq/learn/mcq_home_screen.dart',
  'lib/modules/mcq/learn/mcq_settings_screen.dart',
  'lib/modules/mcq/learn/mock_setup_screen.dart',
  'lib/modules/mcq/learn/practice_setup_screen.dart',
  'lib/modules/mcq/learn/progress_screen.dart',
  'lib/modules/mcq/learn/results_screen.dart',
  'lib/modules/mcq/learn/session_screen.dart',
  'lib/modules/mcq/learn/start_session.dart',
  'lib/modules/mcq/learn/widgets/answer_card.dart',
  'lib/modules/mcq/learn/widgets/panels.dart',
  'lib/modules/mcq/learn/widgets/question_feedback.dart',
  'lib/modules/mcq/learn/widgets/question_grid.dart',
  'lib/modules/mcq/learn/widgets/question_image.dart',
  'lib/modules/mcq/learn/widgets/section_checklist.dart',
  'lib/modules/mcq/mcq_module.dart',
};

/// Files that keep a Material widget for good, with the reason.
const allowedMaterial = <String, String>{};

final _material = RegExp(
  r'\b(Scaffold|AppBar|ListTile|Card|FilledButton|OutlinedButton|TextButton|IconButton|TextField|TextFormField|'
  r'SwitchListTile|CheckboxListTile|SegmentedButton|FilterChip|ChoiceChip|Chip|AlertDialog|SnackBar|'
  r'LinearProgressIndicator|CircularProgressIndicator|PopupMenuButton|DropdownButtonFormField|Tooltip|InkWell)\(',
);

void main() {
  test('screens use forui, not Material widgets', () {
    final problems = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = f.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || path.endsWith('.g.dart')) continue;
      if (stillMaterial.contains(path) || allowedMaterial.containsKey(path)) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_material.hasMatch(lines[i])) {
          problems.add('$path:${i + 1}: ${lines[i].trim()}');
          break;
        }
      }
    }
    expect(problems, isEmpty, reason: 'Material widgets found:\n${problems.join('\n')}');
  });

  test('the waiting list only names files that still use Material', () {
    final stale = [
      for (final path in stillMaterial)
        if (!File(path).existsSync() || !_material.hasMatch(File(path).readAsStringSync())) path,
    ];
    expect(stale, isEmpty, reason: 'Already converted; remove from stillMaterial');
  });
}
