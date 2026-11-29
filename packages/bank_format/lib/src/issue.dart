/// A problem found in a bank file.
class Issue {
  const Issue({required this.file, this.line, required this.message});

  /// Repo-relative path, e.g. `banks/bs7671/sections/part-4.yaml`.
  final String file;

  /// 1-based line number, when known.
  final int? line;
  final String message;

  @override
  String toString() => line == null ? '$file — $message' : '$file:$line — $message';

  @override
  bool operator ==(Object other) =>
      other is Issue && other.file == file && other.line == line && other.message == message;

  @override
  int get hashCode => Object.hash(file, line, message);
}
