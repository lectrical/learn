import 'package:flutter/foundation.dart' show listEquals;
import 'dart:math';

import 'package:bank_format/bank_format.dart';

/// Whether practice asks where to look before the answers: not at all, the
/// chapter, or the chapter and then the section.
enum PlaceDrill { off, chapter, chapterAndSection }

/// One "Which chapter?" or "Which section?" step: the right place and the
/// places offered, in the order shown.
class PlaceStep {
  const PlaceStep(this.correct, this.choices);

  final String correct;
  final List<String> choices;

  Map<String, Object?> toJson() => {'correct': correct, 'choices': choices};

  factory PlaceStep.fromJson(Map<String, Object?> json) =>
      PlaceStep(json['correct'] as String, [for (final c in json['choices'] as List<Object?>) c as String]);

  @override
  bool operator ==(Object other) =>
      other is PlaceStep && other.correct == correct && listEquals(other.choices, choices);

  @override
  int get hashCode => Object.hash(correct, Object.hashAll(choices));
}

const _choiceCount = 4;

/// Every chapter and section some question in [bank] sits in, and every id in
/// its outline: the only places offered as choices.
Set<String> knownPlaces(Bank bank) {
  final out = <String>{};
  for (final q in bank.allQuestions) {
    final p = placeOfQuestion(q);
    if (p == null) continue;
    out.add(p.part);
    if (p.chapter != null) out.add(p.chapter!);
    if (p.section != null) out.add(p.section!);
  }
  void walk(List<BookEntry> entries) {
    for (final e in entries) {
      out.add(e.id);
      walk(e.children);
    }
  }

  walk(bank.book);
  return out;
}

/// The places the outline says are confused with [id], listed either way round.
Set<String> confusionsOf(Bank bank, String id) {
  final out = <String>{...?bank.bookEntry(id)?.confusedWith};
  void walk(List<BookEntry> entries) {
    for (final e in entries) {
      if (e.confusedWith.contains(id)) out.add(e.id);
      walk(e.children);
    }
  }

  walk(bank.book);
  return out..remove(id);
}

/// Whether two ids name the same place at different levels (`43` and `433`).
bool samePlace(String a, String b) => a.startsWith(b) || b.startsWith(a);

/// The chapter-level choices for a question at [place], or null when there
/// are fewer than two to offer: the right chapter, then the chapters of its
/// confused places, then others in the same Part, nearest first, then in the
/// neighbouring Parts.
PlaceStep? chapterStep(Bank bank, Place place, Random rng) {
  final correct = place.chapter;
  if (correct == null) return null;
  final known = knownPlaces(bank);
  final chapters = [for (final id in known) if (_isChapter(id)) id];
  final confused = [
    for (final c in {...confusionsOf(bank, correct), if (place.section != null) ...confusionsOf(bank, place.section!)})
      ?placeFromId(c)?.chapter,
  ];
  final sameParts = chapters.where((c) => placeFromId(c)!.part == place.part).toList()
    ..sort((a, b) => _distance(a, correct).compareTo(_distance(b, correct)));
  final otherParts = chapters.where((c) => placeFromId(c)!.part != place.part).toList()
    ..sort((a, b) {
      final byPart = _distance(placeFromId(a)!.part, place.part).compareTo(_distance(placeFromId(b)!.part, place.part));
      return byPart != 0 ? byPart : _distance(a, correct).compareTo(_distance(b, correct));
    });
  return _step(correct, [...confused, ...sameParts, ...otherParts], rng);
}

/// The section-level choices for a question at [place], or null when it has
/// no section or there are fewer than two to offer: the right section, its
/// confused sections, then others in the same chapter, then the nearest
/// sections in other chapters.
PlaceStep? sectionStep(Bank bank, Place place, Random rng) {
  final correct = place.section;
  if (correct == null) return null;
  final known = knownPlaces(bank);
  final sections = [for (final id in known) if (placeFromId(id)?.section == id) id];
  final confused = [for (final c in confusionsOf(bank, correct)) if (placeFromId(c)?.section == c) c];
  final sameChapter = sections.where((s) => s.startsWith(place.chapter!)).toList()
    ..sort((a, b) => _distance(a, correct).compareTo(_distance(b, correct)));
  final elsewhere = sections.where((s) => !s.startsWith(place.chapter!)).toList()
    ..sort((a, b) => _distance(a, correct).compareTo(_distance(b, correct)));
  return _step(correct, [...confused, ...sameChapter, ...elsewhere], rng);
}

/// "Part 4 · Protection for safety", "Chapter 43 · …", "Section 533": the
/// title comes from the outline when it has one.
String placeLabel(Bank bank, String id) {
  final title = bank.bookEntry(id)?.title;
  final name = placeName(id);
  return title == null ? name : '$name · $title';
}

/// "Part 4", "Chapter 43", "Section 433" (and "Section 701" in Part 7).
String placeName(String id) {
  final p = placeFromId(id);
  final kind = p == null
      ? ''
      : p.section == id || p.part == '7' && p.chapter == id
          ? 'Section'
          : p.chapter == id
              ? 'Chapter'
              : 'Part';
  return kind.isEmpty ? id : '$kind $id';
}

/// The way through the book to [id]: "Part 4 › Chapter 41 › Section 411".
String placePath(String id) {
  final p = placeFromId(id);
  if (p == null) return id;
  return [p.part, ?p.chapter, ?p.section].map(placeName).join(' › ');
}

bool _isChapter(String id) => placeFromId(id)?.chapter == id;

int _distance(String a, String b) => (int.parse(a) - int.parse(b)).abs();

PlaceStep? _step(String correct, List<String> candidates, Random rng) {
  final choices = <String>[correct];
  for (final c in candidates) {
    if (choices.length == _choiceCount) break;
    if (!choices.contains(c)) choices.add(c);
  }
  if (choices.length < 2) return null;
  return PlaceStep(correct, choices..shuffle(rng));
}
