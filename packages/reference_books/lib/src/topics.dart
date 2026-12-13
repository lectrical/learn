// Which topic each target goes under, from `tool/topics.yaml`.
import 'package:yaml/yaml.dart';

import 'targets.dart';

final _quotes = RegExp(r'''^["']|["']$''');

/// Topic id → its keys, from a `topics.yaml` of `topic-id: [key, key]` lines.
Map<String, List<String>> readTopicKeys(String yaml) {
  final root = loadYaml(yaml);
  if (root is! YamlMap) return {};
  return {
    for (final MapEntry(:key, :value) in root.entries)
      // Each key as written, so `643.10` isn't read as the number 643.1.
      key as String: [for (final k in (value as YamlList).nodes) k.span.text.replaceAll(_quotes, '')],
  };
}

/// The topic [target] goes under, or null when no key matches. The longest matching key wins.
///
/// - One or two digits is a part or chapter: `7` is every regulation numbered 7xx, `41` is 410–419.
/// - Three digits or more is a regulation and everything under it: `411.3.3`, `643`.
/// - `Appendix N` is that appendix's tables, `Appendix` any appendix table, `Part 2` the definitions.
String? topicFor(Target target, Map<String, List<String>> keys) {
  String? best;
  var bestLength = 0;
  keys.forEach((topic, list) {
    for (final key in list) {
      if (key.length > bestLength && _matches(target, key)) {
        best = topic;
        bestLength = key.length;
      }
    }
  });
  return best;
}

bool _matches(Target target, String key) => switch (target.kind) {
  TargetKind.definition => key == 'Part 2',
  TargetKind.table => key == 'Appendix' || key == target.group,
  TargetKind.regulation =>
    RegExp(r'^\d{1,2}$').hasMatch(key)
        ? target.id.split('.').first.startsWith(key)
        : target.id == key || target.id.startsWith('$key.'),
};
