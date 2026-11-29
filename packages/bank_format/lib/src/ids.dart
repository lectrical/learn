final _questionId = RegExp(r'^q-[0-9a-f]{8}$');
final _kebab = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Whether [id] is a valid question id: `q-` followed by 8 lowercase hex.
bool isValidQuestionId(String id) => _questionId.hasMatch(id);

/// Whether [s] is lowercase-kebab, e.g. `part-4-ads`.
bool isKebab(String s) => _kebab.hasMatch(s);
