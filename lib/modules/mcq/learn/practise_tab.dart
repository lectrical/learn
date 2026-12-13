import 'package:bank_format/bank_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/layout.dart';
import '../../../core/settings.dart';
import '../../../core/widgets/app_page.dart';
import '../data/session_repository.dart';
import '../engine/selection.dart';
import '../tags/stats_tags.dart';
import '../tags/tag.dart';
import '../tags/tag_choices.dart';
import 'mcq_providers.dart';
import 'start_session.dart';
import 'widgets/practice_options.dart';
import 'widgets/section_checklist.dart';
import 'widgets/tag_row.dart';

enum _Tab { topics, skills, stats }

/// Choosing what to practise: topics, skills and the learner's own stats.
class PractiseTab extends ConsumerStatefulWidget {
  const PractiseTab({
    super.key,
    required this.bankId,
    this.sectionIds,
    this.filter,
  });

  final String bankId;

  /// Only questions in these sections (null = all).
  final List<String>? sectionIds;

  /// `wrong` or `bookmarked` to start with that choice ticked.
  final String? filter;

  @override
  ConsumerState<PractiseTab> createState() => _PractiseTabState();
}

class _PractiseTabState extends ConsumerState<PractiseTab> {
  PracticeData? _data;
  late TagChoices _choices;
  var _tab = _Tab.topics;

  /// The id of the topic that is open.
  String? _open;
  late bool _limited = widget.sectionIds != null;

  /// Why the link that opened this screen ticked nothing.
  String? _message;

  /// The sections the link asked for that the bank has.
  List<SectionDef> _sections(Bank bank) => [
    if (_limited)
      for (final s in bank.flatSections)
        if (widget.sectionIds!.contains(s.id)) s,
  ];

  /// Takes new [data]: the first time, a bank update, or new answers.
  void _load(PracticeData data) {
    final first = _data == null;
    _data = data;
    final bank = data.bank;
    final ids = {for (final q in bank.allQuestions) q.id};
    final sections = _sections(bank);
    final inSections = {
      for (final s in sections) ...bank.sectionAndDescendants(s.id),
    };
    final limit = sections.isEmpty
        ? null
        : {
            for (final q in bank.allQuestions)
              if (inSections.contains(q.sectionId)) q.id,
          };
    if (first) {
      _choices = TagChoices(data.tags, allIds: ids, limit: limit);
      _applyFilter();
    } else {
      _choices = _choices.withTags(data.tags, ids, limit: limit);
    }
  }

  void _applyFilter() {
    final (id, none) = switch (widget.filter) {
      'wrong' => (wrongLastTimeId, 'Nothing wrong last time.'),
      'bookmarked' => (bookmarkedId, 'No bookmarks yet.'),
      _ => (null, null),
    };
    if (id == null) return;
    final tag = _data!.tags.firstWhere(
      (t) => t.group == TagGroup.stats && t.id == id,
    );
    if (_choices.count(tag) == 0) {
      _message = none;
    } else {
      _choices = _choices.toggle(tag);
      _tab = _Tab.stats;
    }
  }

  void _toggle(Tag tag) => setState(() {
    _choices = _choices.toggle(tag);
    _message = null;
  });

  Future<void> _start() async {
    final settings = ref.read(settingsProvider);
    final bank = _data!.bank;
    final minutes = settings.practiceTimer;
    final result = pickQuestions(
      bank,
      [
        SectionRequest(
          sectionIds: {for (final s in bank.flatSections) s.id},
          count: settings.practiceCount,
        ),
      ],
      only: _choices.matching,
      random: settings.practiceRandom,
    );
    await startSession(
      context,
      ref,
      mode: SessionMode.practice,
      bankId: bank.meta.id,
      title: 'Practice — ${bank.meta.title}',
      picked: result.picked,
      limitSeconds: minutes == null ? null : minutes * 60,
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(practiceDataProvider(widget.bankId));
    final data = async.value;
    final c = context.colours;
    if (data == null) {
      return Center(
        child: async.isLoading
            ? const FCircularProgress()
            : Text(
                'This bank is not available.',
                style: TextStyle(color: c.text),
              ),
      );
    }
    if (!identical(data, _data)) _load(data);
    final hasSkills = data.tags.any(
      (t) => t.group == TagGroup.skills || t.group == TagGroup.difficulty,
    );
    if (!hasSkills && _tab == _Tab.skills) _tab = _Tab.topics;
    final sections = _sections(data.bank);

    String tabText(String name, int chosen) =>
        chosen == 0 ? name : '$name ($chosen)';

    return Column(
      children: [
        Padding(
          padding: pagePadding(context, top: 0, bottom: 10),
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    const Spacer(),
                    if (_choices.chosenTitles.isNotEmpty)
                      FButton(
                        variant: .ghost,
                        size: .sm,
                        mainAxisSize: MainAxisSize.min,
                        onPress: () =>
                            setState(() => _choices = _choices.clear()),
                        child: const Text('Clear all'),
                      ),
                  ],
                ),
              ),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    _tabButton(
                      _Tab.topics,
                      tabText('Topics', _choices.chosenIn(TagGroup.topics)),
                    ),
                    if (hasSkills)
                      _tabButton(
                        _Tab.skills,
                        tabText(
                          'Skills',
                          _choices.chosenIn(TagGroup.skills) +
                              _choices.chosenIn(TagGroup.difficulty),
                        ),
                      ),
                    _tabButton(
                      _Tab.stats,
                      tabText('Your stats', _choices.chosenIn(TagGroup.stats)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: PageStorageKey(_tab),
            padding: pagePadding(context, top: 0),
            children: [
              if (data.bank.guide.isNotEmpty) _guideCard(data.bank),
              if (sections.isNotEmpty) _sectionLimit(sections),
              if (_message != null) _info(_message!),
              if (data.bank.allQuestions.isEmpty)
                _info('No questions in this bank.')
              else if (sections.isNotEmpty && _choices.clear().matching.isEmpty)
                _info('No questions in this section.')
              else
                ...switch (_tab) {
                  _Tab.topics => [_topics(data)],
                  _Tab.skills => _skills(data),
                  _Tab.stats => _stats(data),
                },
            ],
          ),
        ),
        _footer(),
      ],
    );
  }

  Widget _tabButton(_Tab tab, String text) {
    final c = context.colours;
    final on = _tab == tab;
    return Expanded(
      child: FTappable(
        behavior: HitTestBehavior.opaque,
        selected: on,
        semanticsLabel: text,
        excludeSemantics: true,
        onPress: () => setState(() => _tab = tab),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? c.selected : c.card,
            borderRadius: corners,
            border: Border.all(color: on ? c.primary : c.border),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.theme.typography.body.sm.copyWith(
              color: c.text,
              fontWeight: on ? FontWeight.w600 : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLimit(List<SectionDef> sections) {
    final c = context.colours;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.only(left: 14),
      decoration: BoxDecoration(
        color: c.selected,
        borderRadius: corners,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Section: ${sections.map((s) => s.title).join(', ')}',
                style: context.theme.typography.body.md.copyWith(color: c.text),
              ),
            ),
          ),
          FTappable(
            behavior: HitTestBehavior.opaque,
            semanticsLabel: 'Remove section limit',
            onPress: () => setState(() {
              _limited = false;
              _choices = _choices.withoutLimit();
            }),
            child: SizedBox.square(
              dimension: 48,
              child: Icon(FLucideIcons.x, size: 18, color: c.text),
            ),
          ),
        ],
      ),
    );
  }

  Widget _guideCard(Bank bank) {
    final c = context.colours;
    final type = context.theme.typography.body;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onPress: () => context.push('/mcq/bank/${bank.meta.id}/guide'),
      semanticsLabel: 'How the book is laid out',
      child: Row(
        children: [
          Icon(FLucideIcons.map, color: c.primaryText),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'How the book is laid out',
              style: type.md.copyWith(
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
          ),
          Icon(FLucideIcons.chevronRight, color: c.mutedText),
        ],
      ),
    );
  }

  Widget _info(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: AvailabilityNote(text: text),
  );

  Widget _card(List<Widget> rows) {
    final c = context.colours;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: c.card, borderRadius: corners),
      foregroundDecoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Container(height: 1, color: c.border),
            row,
          ],
        ],
      ),
    );
  }

  /// Topics that would find nothing are left out, like skills and stats, unless
  /// they are ticked (so they can be unticked).
  Widget _topics(PracticeData data) {
    final rows = <Widget>[];
    for (final t in data.tags) {
      if (t.group != TagGroup.topics) continue;
      if (t.children.isEmpty) {
        if (_listed(t)) rows.add(_row(data, t));
      } else if (_listed(t) || _choices.childrenOn(t).on > 0) {
        rows.add(_bigTopic(data, t));
        if (t.id == _open) {
          rows.addAll([
            for (final child in t.children)
              if (_listed(child)) _row(data, child, inside: true),
          ]);
        }
      }
    }
    return rows.isEmpty ? _info(_nothingHere) : _card(rows);
  }

  bool _listed(Tag tag) => _choices.count(tag) > 0 || _choices.isOn(tag);

  Widget _bigTopic(PracticeData data, Tag topic) {
    final chosen = _choices.childrenOn(topic);
    final count = _choices.count(topic);
    final on = _choices.isOn(topic);
    return TagRow(
      title: topic.title,
      label: data.labels[topic],
      count: count,
      on: on,
      partlyOn: chosen.on > 0,
      note: chosen.on == 0
          ? null
          : on
          ? 'All chosen'
          : '${chosen.on} of ${chosen.of} chosen',
      onTick: count == 0 && chosen.on == 0 ? null : () => _toggle(topic),
      open: _open == topic.id,
      onOpen: () => setState(() => _open = _open == topic.id ? null : topic.id),
    );
  }

  Widget _row(PracticeData data, Tag tag, {bool inside = false}) {
    final count = _choices.count(tag);
    final on = _choices.isOn(tag);
    return TagRow(
      title: tag.title,
      label: data.labels[tag],
      count: count,
      on: on,
      inside: inside,
      onTick: count == 0 && !on ? null : () => _toggle(tag),
    );
  }

  /// Rows for a group, leaving out any that would find nothing.
  List<Widget> _rows(PracticeData data, TagGroup group) => [
    for (final t in data.tags)
      if (t.group == group && _choices.count(t) > 0) _row(data, t),
  ];

  List<Widget> _skills(PracticeData data) {
    final skills = _rows(data, TagGroup.skills);
    final difficulty = _rows(data, TagGroup.difficulty);
    if (skills.isEmpty && difficulty.isEmpty) return [_info(_nothingHere)];
    return [
      if (skills.isNotEmpty) _card(skills),
      if (difficulty.isNotEmpty) ...[
        SectionHeading('How hard', first: skills.isEmpty),
        _card(difficulty),
      ],
    ];
  }

  List<Widget> _stats(PracticeData data) {
    final rows = _rows(data, TagGroup.stats);
    return [
      if (data.log.answers.isEmpty)
        _info(
          'Answer some questions and the app will start to spot patterns here.',
        )
      else if (rows.isEmpty)
        _info(_nothingHere),
      if (rows.isNotEmpty) _card(rows),
    ];
  }

  static const _nothingHere = 'Nothing here for these choices.';

  /// What's chosen, the options and the button. Always in view.
  Widget _footer() {
    final c = context.colours;
    final type = context.theme.typography.body;
    final settings = ref.watch(settingsProvider);
    final titles = _choices.chosenTitles;
    final summary = titles.isEmpty
        ? 'All topics'
        : [
            ...titles.take(3),
            if (titles.length > 3) '+${titles.length - 3}',
          ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: MaxWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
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
                    Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type.sm.copyWith(color: c.text),
                    ),
                    FTappable(
                      key: const Key('practice-options'),
                      behavior: HitTestBehavior.opaque,
                      semanticsLabel:
                          'Options: ${practiceOptionsText(settings)}',
                      excludeSemantics: true,
                      onPress: () => showPracticeOptions(context, settings),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          children: [
                            Icon(
                              FLucideIcons.slidersHorizontal,
                              size: 16,
                              color: c.primaryText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                practiceOptionsText(settings),
                                style: type.sm.copyWith(color: c.primaryText),
                              ),
                            ),
                            Icon(
                              FLucideIcons.chevronUp,
                              size: 16,
                              color: c.primaryText,
                            ),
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
                      onPress: n == 0 ? null : _start,
                      child: ButtonLabel(
                        n == 1
                            ? 'Practise 1 question'
                            : 'Practise $n questions',
                      ),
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
}

/// Opens the Practise screen for [bankId] (used by quick actions).
void openPractice(
  BuildContext context,
  String bankId, {
  String? filter,
  String? section,
}) {
  final query = <String, String>{'filter': ?filter, 'sections': ?section};
  context.push(
    Uri(
      path: '/mcq/bank/$bankId/practice',
      queryParameters: query.isEmpty ? null : query,
    ).toString(),
  );
}
