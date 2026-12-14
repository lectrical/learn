import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/palette.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/fold_box.dart';
import '../data/answer_log.dart';
import '../data/session_repository.dart';
import '../engine/place_choices.dart';
import '../engine/selection.dart';
import '../tags/book_tags.dart';
import '../tags/stats_tags.dart';
import '../tags/tag.dart';
import '../tags/tag_choices.dart';
import 'guide_screen.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/answer_ring.dart';
import 'widgets/place_box.dart';
import 'widgets/practice_options.dart';
import 'widgets/section_checklist.dart';
import 'widgets/tag_row.dart';

/// Which box on the Practise tab is open. At most one is.
enum _Box { where, topic, stats }

/// Choosing what to practise, on one page whose boxes fold away: where in the
/// book, then topic (and skill), then the learner's own stats.
class PractiseTab extends ConsumerStatefulWidget {
  const PractiseTab({super.key, required this.bankId, this.place, this.filter});

  final String bankId;

  /// A place id (`41`) to start with chosen.
  final String? place;

  /// `wrong` or `bookmarked` to start with that choice ticked.
  final String? filter;

  @override
  ConsumerState<PractiseTab> createState() => _PractiseTabState();
}

class _PractiseTabState extends ConsumerState<PractiseTab> with AutomaticKeepAliveClientMixin {
  // Kept while the other tab is shown, so a visit there loses nothing.
  @override
  bool get wantKeepAlive => true;

  PracticeData? _data;
  late TagChoices _choices;
  _Box? _open;

  /// The Where box is open on the chosen place's smaller places.
  var _narrowing = false;

  /// The id of the big topic that is open.
  String? _openTopic;

  /// Why the link that opened this tab ticked nothing.
  String? _message;

  List<Tag> get _parts => [
    for (final t in _data!.tags)
      if (t.group == TagGroup.book) t,
  ];

  bool get _whereShown => _parts.isNotEmpty;

  bool get _topicShown =>
      _choices.canNarrow(TagGroup.topics) ||
      _choices.canNarrow(TagGroup.skills) ||
      _choices.canNarrow(TagGroup.difficulty);

  /// The first box shown, top to bottom.
  _Box get _firstBox => _whereShown
      ? _Box.where
      : _topicShown
      ? _Box.topic
      : _Box.stats;

  /// Takes new [data]: the first time, a bank update, or new answers.
  void _load(PracticeData data) {
    // A bank with no questions yet starts afresh when they come.
    final first = _data == null || _data!.bank.allQuestions.isEmpty;
    _data = data;
    final ids = {for (final q in data.bank.allQuestions) q.id};
    if (first) {
      _choices = TagChoices(data.tags, allIds: ids);
      _start();
    } else {
      final hadPlace = _choices.place != null;
      _choices = _choices.withTags(data.tags, ids);
      if (hadPlace && _choices.place == null) {
        _open = _whereShown ? _Box.where : _open;
        _narrowing = false;
      }
    }
    if (_open == _Box.where && !_whereShown) _open = _firstBox;
    if (_open == _Box.topic && !_topicShown) _open = null;
  }

  /// What a link asked for, and which box opens first.
  void _start() {
    final path = widget.place == null ? const <Tag>[] : tagPath(_parts, 'book-${widget.place}');
    final place = path.isEmpty || _choices.count(path.last) == 0 ? null : path.last;
    if (place != null) _choices = _choices.choosePlace(place);
    if (_applyFilter()) {
      _open = _Box.stats;
    } else if (place != null) {
      _open = _topicShown ? _Box.topic : null;
    } else {
      _open = _firstBox;
    }
  }

  /// Ticks the stats choice a `filter` link asks for. False if there is none.
  bool _applyFilter() {
    final (id, none) = switch (widget.filter) {
      'wrong' => (wrongLastTimeId, 'Nothing wrong last time.'),
      'bookmarked' => (bookmarkedId, 'No bookmarks yet.'),
      _ => (null, null),
    };
    if (id == null) return false;
    final tag = _data!.tags.firstWhere((t) => t.group == TagGroup.stats && t.id == id);
    if (_choices.count(tag) == 0) {
      _message = none;
      return false;
    }
    _choices = _choices.toggle(tag);
    return true;
  }

  void _toggle(Tag tag) => setState(() {
    _choices = _choices.toggle(tag);
    _message = null;
  });

  void _choosePlace(Tag? tag) => setState(() {
    _choices = _choices.choosePlace(tag);
    _narrowing = false;
    _message = null;
    _open = tag == null ? _Box.where : (_topicShown ? _Box.topic : null);
  });

  /// Removes one choice: the place, or a tick.
  void _remove(Tag tag) => tag.group == TagGroup.book ? _choosePlace(null) : _untick(tag);

  void _untick(Tag tag) {
    if (_choices.isOn(tag) || _choices.childrenOn(tag).on > 0) _toggle(tag);
  }

  void _openBox(_Box box) => setState(() {
    _open = box;
    _narrowing = false;
  });

  Future<void> _startPractice() async {
    final settings = ref.read(settingsProvider);
    final bank = _data!.bank;
    final minutes = settings.practiceTimer;
    final result = pickQuestions(
      bank,
      [
        SectionRequest(sectionIds: {for (final s in bank.flatSections) s.id}, count: settings.practiceCount),
      ],
      only: _choices.matching,
      random: settings.practiceRandom,
    );
    await startSession(
      context,
      ref,
      mode: SessionMode.practice,
      bankId: bank.meta.id,
      title: practiceTitle(bank, _choices),
      picked: result.picked,
      limitSeconds: minutes == null ? null : minutes * 60,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final async = ref.watch(practiceDataProvider(widget.bankId));
    final data = async.value;
    final c = context.colours;
    if (data == null) {
      return Center(
        child: async.isLoading
            ? const FCircularProgress()
            : Text('This bank is not available.', style: TextStyle(color: c.text)),
      );
    }
    if (!identical(data, _data)) _load(data);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: pagePadding(context, top: 4),
            children: [
              if (_message != null) _info(_message!),
              if (data.bank.allQuestions.isEmpty)
                _info('No questions in this bank.')
              else ...[
                if (_whereShown) _where(data),
                if (_topicShown) _topic(data),
                _stats(data),
              ],
            ],
          ),
        ),
        _footer(data),
      ],
    );
  }

  Widget _info(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AvailabilityNote(text: text),
  );

  /// Rows on a solid card inside a box, with lines between them.
  Widget _card(List<Widget> rows) => RowCard(rows: rows);

  AnswerTally _tallyOf(Tag tag) => _data!.log.tally(_choices.idsFor(tag));

  // Parts: where in the book.

  Widget _where(PracticeData data) {
    final place = _choices.place;
    final bank = data.bank;
    final list = _narrowing && place != null
        ? _choices.narrower(place)
        : [
            for (final p in _parts)
              if (_choices.count(p) > 0 || _choices.isOn(p)) p,
          ];
    // With a place chosen, the guide shows only its Part.
    final part = place == null ? null : placeIdOf(place)[0];
    final guide = Uri(path: '/mcq/bank/${bank.meta.id}/guide', queryParameters: part == null ? null : {'part': part});
    return FoldBox(
      area: Area.slate,
      title: 'Parts',
      open: _open == _Box.where,
      onOpen: () => _openBox(_Box.where),
      action: guideRules(bank, part: part).isEmpty
          ? null
          : FButton.icon(
              variant: .ghost,
              semanticsLabel: guideTitle(part),
              onPress: () => context.push(guide.toString()),
              child: const Icon(FLucideIcons.circleQuestionMark),
            ),
      folded: place == null ? null : _chosenPlace(bank, place),
      children: [
        if (list.isEmpty)
          Text(_nothingHere, style: context.theme.typography.body.sm.copyWith(color: context.colours.mutedText))
        else
          _card([
            // Says which place the smaller ones are in, and goes back to all of it.
            if (_narrowing && place != null)
              LinkRow(label: '‹ All of ${placeName(placeIdOf(place))}', onTap: () => _choosePlace(place)),
            for (final t in list)
              PlaceRow(
                bank: bank,
                tag: t,
                count: _choices.count(t),
                tally: _tallyOf(t),
                chosen: _choices.isOn(t),
                onTap: () => _choosePlace(t),
              ),
          ]),
      ],
    );
  }

  /// The chosen place, folded: ring, the way to it (each step goes back to
  /// it), ✕, and "Narrow to a chapter ›" when there is more than one.
  Widget _chosenPlace(Bank bank, Tag place) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final path = tagPath(_parts, place.id);
    final title = bank.bookEntry(placeIdOf(place))?.title;
    final narrower = _choices.narrower(place);
    final smaller = narrower.isEmpty ? '' : placeName(placeIdOf(narrower.first)).split(' ').first.toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AnswerRing(tally: _tallyOf(place)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (i, step) in path.indexed) ...[
                        if (i > 0) Text(' › ', style: type.md.copyWith(color: c.mutedText)),
                        if (step == place)
                          Text(
                            placeName(placeIdOf(step)),
                            style: type.md.copyWith(fontWeight: FontWeight.w600, color: c.text),
                          )
                        else
                          FTappable(
                            behavior: HitTestBehavior.opaque,
                            semanticsLabel: 'Back to all of ${placeName(placeIdOf(step))}',
                            excludeSemantics: true,
                            onPress: () => _choosePlace(step),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                              child: Center(
                                widthFactor: 1,
                                child: Text(
                                  placeName(placeIdOf(step)),
                                  style: type.md.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: c.primaryText,
                                    decoration: TextDecoration.underline,
                                    decorationColor: c.primaryText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                  if (title != null) Text(title, style: type.sm.copyWith(color: c.mutedText)),
                ],
              ),
            ),
            FTappable(
              behavior: HitTestBehavior.opaque,
              semanticsLabel: 'Clear place',
              excludeSemantics: true,
              onPress: () => _choosePlace(null),
              child: SizedBox.square(dimension: 48, child: Icon(FLucideIcons.x, size: 18, color: c.text)),
            ),
          ],
        ),
        if (narrower.length >= 2)
          FTappable(
            behavior: HitTestBehavior.opaque,
            semanticsLabel: 'Narrow to a $smaller',
            excludeSemantics: true,
            onPress: () => setState(() {
              _open = _Box.where;
              _narrowing = true;
            }),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Flexible(child: Text('Narrow to a $smaller', style: type.sm.copyWith(color: c.primaryText))),
                  const SizedBox(width: 4),
                  Icon(FLucideIcons.chevronRight, size: 16, color: c.primaryText),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // Topic and skill.

  Widget _topic(PracticeData data) {
    final ticked = [
      for (final t in _choices.chosenTags)
        if (t.group == TagGroup.topics || t.group == TagGroup.skills || t.group == TagGroup.difficulty) t,
    ];
    // Only lists that could narrow things down (or have a tick to undo).
    final topics = _choices.canNarrow(TagGroup.topics) ? _topicRows(data) : const <Widget>[];
    final skills = _choices.canNarrow(TagGroup.skills) ? _rows(data, TagGroup.skills) : const <Widget>[];
    final difficulty = _choices.canNarrow(TagGroup.difficulty) ? _rows(data, TagGroup.difficulty) : const <Widget>[];
    // Named by the first list it shows; the lists after it get subheadings.
    final title = topics.isNotEmpty
        ? 'Topic'
        : skills.isNotEmpty
        ? 'Skill'
        : 'How hard';
    return FoldBox(
      area: Area.coral,
      title: title,
      open: _open == _Box.topic,
      onOpen: () => _openBox(_Box.topic),
      folded: ticked.isEmpty ? null : _tickedLine(ticked),
      children: [
        if (topics.isNotEmpty) _card(topics),
        if (skills.isNotEmpty) ...[if (title != 'Skill') _subheading('Skill'), _card(skills)],
        if (difficulty.isNotEmpty) ...[if (title != 'How hard') _subheading('How hard'), _card(difficulty)],
        if (topics.isEmpty && skills.isEmpty && difficulty.isEmpty) _muted(_nothingHere),
      ],
    );
  }

  Widget _subheading(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600, color: context.colours.text),
      ),
    ),
  );

  Widget _muted(String text) =>
      Text(text, style: context.theme.typography.body.sm.copyWith(color: context.colours.mutedText));

  /// What's ticked in a folded box, with ✕ to untick it all.
  Widget _tickedLine(List<Tag> ticked) {
    final c = context.colours;
    final names = ticked.map((t) => t.title).join(', ');
    return Row(
      children: [
        Expanded(
          child: Text(names, style: context.theme.typography.body.md.copyWith(color: c.text)),
        ),
        FTappable(
          behavior: HitTestBehavior.opaque,
          semanticsLabel: 'Clear $names',
          excludeSemantics: true,
          onPress: () => setState(() {
            for (final t in ticked) {
              if (_choices.isOn(t)) _choices = _choices.toggle(t);
            }
          }),
          child: SizedBox.square(dimension: 48, child: Icon(FLucideIcons.x, size: 18, color: c.text)),
        ),
      ],
    );
  }

  /// Topics that would find nothing are left out, unless they are ticked (so
  /// they can be unticked).
  List<Widget> _topicRows(PracticeData data) {
    final rows = <Widget>[];
    for (final t in data.tags) {
      if (t.group != TagGroup.topics) continue;
      if (t.children.isEmpty) {
        if (_listed(t)) rows.add(_row(t, ring: true));
      } else if (_listed(t) || _choices.childrenOn(t).on > 0) {
        rows.add(_bigTopic(t));
        if (t.id == _openTopic) {
          rows.addAll([
            for (final child in t.children)
              if (_listed(child)) _row(child, inside: true, ring: true),
          ]);
        }
      }
    }
    return rows;
  }

  bool _listed(Tag tag) => _choices.count(tag) > 0 || _choices.isOn(tag);

  Widget _bigTopic(Tag topic) {
    final chosen = _choices.childrenOn(topic);
    final count = _choices.count(topic);
    final on = _choices.isOn(topic);
    return TagRow(
      title: topic.title,
      tally: _tallyOf(topic),
      count: count,
      on: on,
      partlyOn: chosen.on > 0,
      note: chosen.on == 0
          ? null
          : on
          ? 'All chosen'
          : '${chosen.on} of ${chosen.of} chosen',
      onTick: count == 0 && chosen.on == 0 ? null : () => _toggle(topic),
      open: _openTopic == topic.id,
      onOpen: () => setState(() => _openTopic = _openTopic == topic.id ? null : topic.id),
    );
  }

  Widget _row(Tag tag, {bool inside = false, required bool ring}) {
    final count = _choices.count(tag);
    final on = _choices.isOn(tag);
    return TagRow(
      title: tag.title,
      tally: ring ? _tallyOf(tag) : null,
      count: count,
      on: on,
      inside: inside,
      onTick: count == 0 && !on ? null : () => _toggle(tag),
    );
  }

  /// Rows for a group, leaving out any that would find nothing.
  List<Widget> _rows(PracticeData data, TagGroup group) => [
    for (final t in data.tags)
      if (t.group == group && _listed(t)) _row(t, ring: group != TagGroup.stats),
  ];

  // Your stats.

  Widget _stats(PracticeData data) {
    final rows = _rows(data, TagGroup.stats);
    final ticked = [
      for (final t in _choices.chosenTags)
        if (t.group == TagGroup.stats) t,
    ];
    return FoldBox(
      area: Area.pink,
      title: 'Your stats',
      open: _open == _Box.stats,
      onOpen: () => _openBox(_Box.stats),
      folded: ticked.isEmpty ? null : _tickedLine(ticked),
      children: [
        if (data.log.answers.isEmpty) ...[
          _muted('Answer some questions and the app will start to spot patterns here.'),
          const SizedBox(height: 10),
        ],
        if (rows.isNotEmpty) _card(rows) else if (data.log.answers.isNotEmpty) _muted(_nothingHere),
      ],
    );
  }

  static const _nothingHere = 'Nothing here for these choices.';

  // The footer: what's chosen, the options and the button. Always in view.

  Widget _footer(PracticeData data) {
    final c = context.colours;
    final type = context.theme.typography.body;
    final settings = ref.watch(settingsProvider);
    final chosen = _choices.chosenTags;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: ListenableBuilder(
              listenable: settings,
              builder: (context, _) {
                final found = _choices.matching.length;
                final limit = settings.practiceCount;
                final n = limit == null || found < limit ? found : limit;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (chosen.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final t in chosen) _chip(t),
                          FButton(
                            variant: .ghost,
                            size: .sm,
                            mainAxisSize: MainAxisSize.min,
                            onPress: () => setState(() {
                              _choices = _choices.clear();
                              _open = _firstBox;
                              _narrowing = false;
                            }),
                            child: const Text('Clear all'),
                          ),
                        ],
                      ),
                    FTappable(
                      key: const Key('practice-options'),
                      behavior: HitTestBehavior.opaque,
                      semanticsLabel: 'Options: ${practiceOptionsText(settings)}',
                      excludeSemantics: true,
                      onPress: () => showPracticeOptions(context, settings),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          children: [
                            Icon(FLucideIcons.slidersHorizontal, size: 16, color: c.primaryText),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(practiceOptionsText(settings), style: type.sm.copyWith(color: c.primaryText)),
                            ),
                            Icon(FLucideIcons.chevronUp, size: 16, color: c.primaryText),
                          ],
                        ),
                      ),
                    ),
                    if (n < found)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '$n of $found questions',
                          textAlign: TextAlign.center,
                          style: type.sm.copyWith(color: c.mutedText),
                        ),
                      ),
                    FButton(
                      key: const Key('start-practice'),
                      onPress: n == 0 ? null : _startPractice,
                      child: ButtonLabel(n == 1 ? 'Practise 1 question' : 'Practise $n questions'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// One choice in the footer, removed by a tap.
  Widget _chip(Tag tag) {
    final c = context.colours;
    final name = tag.group == TagGroup.book ? placeName(placeIdOf(tag)) : tag.title;
    return FTappable(
      behavior: HitTestBehavior.opaque,
      semanticsLabel: 'Remove $name',
      excludeSemantics: true,
      onPress: () => _remove(tag),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
            decoration: BoxDecoration(
              color: c.selected,
              borderRadius: corners,
              border: Border.all(color: c.primary),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.sm.copyWith(color: c.text),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(FLucideIcons.x, size: 14, color: c.text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A practice session's title: what was chosen ("Part 4 › RCD protection"),
/// or the bank's title when nothing was.
String practiceTitle(Bank bank, TagChoices choices) {
  final place = choices.place;
  final others = [
    for (final t in choices.chosenTags)
      if (t != place) t.title,
  ];
  final parts = [if (place != null) placeName(placeIdOf(place)), if (others.isNotEmpty) others.join(', ')];
  return parts.isEmpty ? bank.meta.title : parts.join(' › ');
}

/// Opens the Practise tab for [bankId], on a place (`41`) or a stats filter.
void openPractice(BuildContext context, String bankId, {String? filter, String? place}) {
  final query = <String, String>{'filter': ?filter, 'place': ?place};
  context.push(Uri(path: '/mcq/bank/$bankId/practice', queryParameters: query.isEmpty ? null : query).toString());
}
