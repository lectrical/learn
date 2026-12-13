import 'tag.dart';

typedef _Key = (TagGroup, String);

/// What the learner has chosen, and the questions that leaves.
///
/// Unchangeable: every change returns a new one. Ticks in the same group add
/// together, and a question must match every group that has a choice. Places
/// in the book aren't ticked: one place at a time is chosen, and it gives its
/// own questions (a chapter keeps its questions that have no section).
class TagChoices {
  TagChoices(List<Tag> tags, {required Set<String> allIds}) : this._(tags, allIds, const {}, null);

  TagChoices._(this.tags, this._allIds, this._chosen, this._place);

  final List<Tag> tags;
  final Set<String> _allIds;

  /// Ticked smallest rows. A big topic is ticked by ticking its smaller ones.
  final Set<_Key> _chosen;

  final Tag? _place;

  /// The chosen place in the book, or null.
  Tag? get place => _place;

  /// The questions left after every choice.
  late final Set<String> matching = _matchingWithout(null);

  /// How many questions [tag] would give with the other groups' choices.
  int count(Tag tag) => idsFor(tag).length;

  /// The questions [tag] would give with the other groups' choices.
  Set<String> idsFor(Tag tag) => tag.questionIds.intersection(_others[tag.group]!);

  late final Map<TagGroup, Set<String>> _others = {for (final g in TagGroup.values) g: _matchingWithout(g)};

  Set<String> _matchingWithout(TagGroup? skip) {
    var ids = _allIds;
    for (final group in TagGroup.values) {
      if (group == skip) continue;
      final on = _rows(group).where(_has);
      if (on.isNotEmpty) ids = ids.intersection({for (final t in on) ...t.questionIds});
    }
    final place = _place;
    if (place != null && skip != TagGroup.book) ids = ids.intersection(place.questionIds);
    return ids;
  }

  bool _has(Tag tag) => _chosen.contains((tag.group, tag.id));

  /// The rows that can be ticked in [group]: topics with no smaller ones, and so on.
  Iterable<Tag> _rows(TagGroup group) => tags.where((t) => t.group == group).expand(_smallest);

  Iterable<Tag> _smallest(Tag tag) => tag.children.isEmpty ? [tag] : tag.children.expand(_smallest);

  /// Whether [tag] is ticked. A big topic is ticked when all its smaller ones
  /// are. A place is on when it is the chosen place.
  bool isOn(Tag tag) => tag.group == TagGroup.book ? _place?.id == tag.id : _smallest(tag).every(_has);

  int chosenIn(TagGroup group) => group == TagGroup.book ? (_place == null ? 0 : 1) : _rows(group).where(_has).length;

  ({int on, int of}) childrenOn(Tag topic) {
    final rows = _smallest(topic);
    return (on: rows.where(_has).length, of: rows.length);
  }

  /// The places just under [place] that have questions now.
  List<Tag> narrower(Tag place) => [
    for (final t in place.children)
      if (count(t) > 0) t,
  ];

  /// Whether choosing in [group] could narrow things down, or something in it
  /// is chosen. For places: two Parts have questions now. For the rest: a row
  /// would give fewer questions than there are now, but some.
  bool canNarrow(TagGroup group) {
    if (chosenIn(group) > 0) return true;
    if (group == TagGroup.book) return tags.where((t) => t.group == group && count(t) > 0).length >= 2;
    final now = _others[group]!.length;
    return _rows(group).any((t) => count(t) > 0 && count(t) < now);
  }

  /// Ticks or unticks [tag]. Ticking a big topic ticks the smaller ones that
  /// have questions now, and unticks them all if those were already ticked.
  /// A row that would find nothing can't be ticked.
  TagChoices toggle(Tag tag) {
    assert(tag.group != TagGroup.book, 'Places are chosen with choosePlace');
    final rows = _smallest(tag);
    final usable = rows.where((t) => count(t) > 0);
    final remove = rows.any(_has) && usable.every(_has);
    final changed = {for (final t in remove ? rows : usable) (t.group, t.id)};
    return TagChoices._(
      tags,
      _allIds,
      remove ? _chosen.difference(changed) : _chosen.union(changed),
      _place,
    )._withoutEmpty(tag.group);
  }

  /// Chooses [tag] as the place, in place of any other; null clears it.
  /// Topics with no questions in the new place are unticked first, then the
  /// other groups give way as usual.
  TagChoices choosePlace(Tag? tag) {
    assert(tag == null || tag.group == TagGroup.book);
    return TagChoices._(tags, _allIds, _chosen, tag)._outsidePlaceDropped()._withoutEmpty(TagGroup.book);
  }

  /// Unticks topics that have no questions in the chosen place.
  TagChoices _outsidePlaceDropped() {
    final place = _place;
    if (place == null) return this;
    final outside = {
      for (final t in _rows(TagGroup.topics))
        if (_has(t) && !t.questionIds.any(place.questionIds.contains)) (t.group, t.id),
    };
    return outside.isEmpty ? this : TagChoices._(tags, _allIds, _chosen.difference(outside), place);
  }

  TagChoices clear() => TagChoices._(tags, _allIds, const {}, null);

  /// The same choices on new tags (the bank was updated, or there are new
  /// answers). Ticks on rows that have gone are dropped, and so is a place
  /// that has gone or has no questions left.
  TagChoices withTags(List<Tag> tags, Set<String> allIds) {
    final still = TagChoices._(tags, allIds, const {}, null);
    final usable = still.matching;
    final rows = {
      for (final g in TagGroup.values)
        for (final t in still._rows(g))
          if (t.questionIds.any(usable.contains)) (g, t.id),
    };
    final place = _place == null ? null : _find(tags, _place.id);
    final keptPlace = place != null && place.questionIds.any(usable.contains) ? place : null;
    return TagChoices._(tags, allIds, _chosen.intersection(rows), keptPlace)._outsidePlaceDropped()._withoutEmpty(null);
  }

  static Tag? _find(List<Tag> tags, String id) {
    for (final t in tags) {
      if (t.group != TagGroup.book) continue;
      if (t.id == id) return t;
      final below = _find(t.children, id);
      if (below != null) return below;
    }
    return null;
  }

  /// Drops choices that find nothing, so the learner never gets no questions.
  /// Topics always stay. The group that [justChanged] gives way last.
  TagChoices _withoutEmpty(TagGroup? justChanged) {
    const groups = [TagGroup.stats, TagGroup.difficulty, TagGroup.skills];
    final order = [...groups.where((g) => g != justChanged), if (groups.contains(justChanged)) justChanged!];
    for (final group in order) {
      for (final t in _rows(group)) {
        if (_has(t) && count(t) == 0) {
          return TagChoices._(tags, _allIds, _chosen.difference({(t.group, t.id)}), _place)._withoutEmpty(justChanged);
        }
      }
    }
    return this;
  }

  /// What's chosen, in screen order: the place first, then the ticks. A topic
  /// with everything ticked goes by its own name.
  List<Tag> get chosenTags => [
    ?_place,
    for (final group in TagGroup.values)
      if (group != TagGroup.book)
        for (final t in tags)
          if (t.group == group) ..._chosenUnder(t),
  ];

  Iterable<Tag> _chosenUnder(Tag tag) => isOn(tag) ? [tag] : tag.children.expand(_chosenUnder);

  List<String> get chosenTitles => [for (final t in chosenTags) t.title];
}
