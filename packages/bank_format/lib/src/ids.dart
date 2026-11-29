import 'dart:math';

final _questionId = RegExp(r'^q-[0-9a-f]{8}$');
final _kebab = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Whether [id] is a valid question id: `q-` followed by 8 lowercase hex.
bool isValidQuestionId(String id) => _questionId.hasMatch(id);

/// Whether [s] is lowercase-kebab, e.g. `part-4-ads`.
bool isKebab(String s) => _kebab.hasMatch(s);

/// A new random question id, e.g. `q-7f3a2c9e`.
String newQuestionId([Random? random]) {
  final r = random ?? Random.secure();
  final hex = List.generate(8, (_) => r.nextInt(16).toRadixString(16)).join();
  return 'q-$hex';
}

/// A lowercase-kebab id made from [title], with `-2`, `-3`, … added if the
/// result is already in [taken]. Falls back to `section` for titles with no
/// letters or digits.
String slugify(String title, Set<String> taken) {
  var base = title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  if (base.isEmpty) base = 'section';
  if (!taken.contains(base)) return base;
  for (var n = 2; ; n++) {
    final candidate = '$base-$n';
    if (!taken.contains(candidate)) return candidate;
  }
}
