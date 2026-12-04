import 'tag.dart';

typedef _Key = (TagGroup, String);

/// What the learner has ticked, and the questions that leaves.
///
/// Unchangeable: every change returns a new one. Ticks in the same group add
/// together, and a question must match every group that has a tick.
class TagChoices {
  TagChoices(List<Tag> tags, {required Set<String> allIds, Set<String>? limit}) : this._(tags, allIds, limit, const {});

  TagChoices._(this.tags, this._allIds, this._limit, this._chosen);

  final List<Tag> tags;
  final Set<String> _allIds;

  /// Only these questions count (a section, say). Null means no limit.
  final Set<String>? _limit;

  /// Ticked smallest rows. A big topic is ticked by ticking its smaller ones.
  final Set<_Key> _chosen;

  /// The questions left after the limit and every choice.
  late final Set<String> matching = _matchingWithout(null);

  /// How many questions [tag] would give with the other groups' choices.
  int count(Tag tag) => tag.questionIds.intersection(_others[tag.group]!).length;

  late final Map<TagGroup, Set<String>> _others = {for (final g in TagGroup.values) g: _matchingWithout(g)};

  Set<String> _matchingWithout(TagGroup? skip) {
    var ids = _limit == null ? _allIds : _allIds.intersection(_limit);
    for (final group in TagGroup.values) {
      if (group == skip) continue;
      final on = _rows(group).where(_has);
      if (on.isNotEmpty) ids = ids.intersection({for (final t in on) ...t.questionIds});
    }
    return ids;
  }

  bool _has(Tag tag) => _chosen.contains((tag.group, tag.id));

  /// The rows that can be ticked in [group]: topics with no smaller ones, and so on.
  Iterable<Tag> _rows(TagGroup group) => tags.where((t) => t.group == group).expand(_smallest);

  Iterable<Tag> _smallest(Tag tag) => tag.children.isEmpty ? [tag] : tag.children.expand(_smallest);

  /// Whether [tag] is ticked. A big topic is ticked when all its smaller ones are.
  bool isOn(Tag tag) => _smallest(tag).every(_has);

  int chosenIn(TagGroup group) => _rows(group).where(_has).length;

  ({int on, int of}) childrenOn(Tag topic) {
    final rows = _smallest(topic);
    return (on: rows.where(_has).length, of: rows.length);
  }

  /// Ticks or unticks [tag]. Ticking a big topic ticks the smaller ones that
  /// have questions now, and unticks them all if those were already ticked.
  /// A row that would find nothing can't be ticked.
  TagChoices toggle(Tag tag) {
    final rows = _smallest(tag);
    final usable = rows.where((t) => count(t) > 0);
    final remove = rows.any(_has) && usable.every(_has);
    final changed = {for (final t in remove ? rows : usable) (t.group, t.id)};
    return TagChoices._(
      tags,
      _allIds,
      _limit,
      remove ? _chosen.difference(changed) : _chosen.union(changed),
    )._withoutEmpty(tag.group);
  }

  TagChoices clear() => TagChoices._(tags, _allIds, _limit, const {});

  TagChoices withoutLimit() => TagChoices._(tags, _allIds, null, _chosen)._withoutEmpty(null);

  /// The same ticks on new tags (the bank was updated, or there are new
  /// answers). Ticks on rows that have gone are dropped.
  TagChoices withTags(List<Tag> tags, Set<String> allIds, {Set<String>? limit}) {
    final still = TagChoices._(tags, allIds, limit, const {});
    final usable = still.matching;
    final rows = {
      for (final g in TagGroup.values)
        for (final t in still._rows(g))
          if (t.questionIds.any(usable.contains)) (g, t.id),
    };
    return TagChoices._(tags, allIds, limit, _chosen.intersection(rows))._withoutEmpty(null);
  }

  /// Drops choices that find nothing, so the learner never gets no questions.
  /// Topics always stay. The group that [justChanged] gives way last.
  TagChoices _withoutEmpty(TagGroup? justChanged) {
    const groups = [TagGroup.stats, TagGroup.difficulty, TagGroup.skills];
    final order = [...groups.where((g) => g != justChanged), if (groups.contains(justChanged)) justChanged!];
    for (final group in order) {
      for (final t in _rows(group)) {
        if (_has(t) && count(t) == 0) {
          return TagChoices._(tags, _allIds, _limit, _chosen.difference({(t.group, t.id)}))._withoutEmpty(justChanged);
        }
      }
    }
    return this;
  }

  /// What's ticked, in screen order. A topic with everything ticked goes by
  /// its own name.
  List<String> get chosenTitles => [
    for (final group in TagGroup.values)
      for (final t in tags)
        if (t.group == group) ..._titles(t),
  ];

  Iterable<String> _titles(Tag tag) => isOn(tag) ? [tag.title] : tag.children.expand(_titles);
}
