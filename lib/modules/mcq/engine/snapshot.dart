import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/foundation.dart';

import 'place_choices.dart';

/// A question exactly as it was shown in a session: the text, the answers in
/// the order displayed, and which one was correct. Saved with every answer so
/// past results never change when a bank is updated.
@immutable
class QuestionSnapshot {
  const QuestionSnapshot({
    required this.bankId,
    required this.questionId,
    required this.sectionId,
    required this.question,
    required this.answers,
    required this.correctIndex,
    this.image,
    this.hint,
    this.explanation,
    this.reference,
    this.further = const [],
    this.place,
    this.find,
    this.chapterStep,
    this.sectionStep,
  });

  final String bankId;
  final String questionId;
  final String sectionId;
  final String question;
  final String? image;
  final String? hint;
  final String? explanation;
  final String? reference;
  final List<FurtherLink> further;

  /// Where the question sits in the book (its deepest place id), when known.
  final String? place;
  final FindNote? find;

  /// The "Which chapter?" and "Which section?" steps, when practice asked for them.
  final PlaceStep? chapterStep;
  final PlaceStep? sectionStep;

  /// Answer texts in display order.
  final List<String> answers;
  final int correctIndex;

  Map<String, Object?> toJson() => {
        'bankId': bankId,
        'questionId': questionId,
        'sectionId': sectionId,
        'question': question,
        'image': image,
        'hint': hint,
        'explanation': explanation,
        'reference': reference,
        'further': [for (final l in further) l.toJson()],
        'place': ?place,
        if (find != null) 'find': find!.toJson(),
        if (chapterStep != null) 'chapterStep': chapterStep!.toJson(),
        if (sectionStep != null) 'sectionStep': sectionStep!.toJson(),
        'answers': answers,
        'correctIndex': correctIndex,
      };

  factory QuestionSnapshot.fromJson(Map<String, Object?> json) => QuestionSnapshot(
        bankId: json['bankId'] as String,
        questionId: json['questionId'] as String,
        sectionId: json['sectionId'] as String,
        question: json['question'] as String,
        image: json['image'] as String?,
        hint: json['hint'] as String?,
        explanation: json['explanation'] as String?,
        reference: json['reference'] as String?,
        further: [
          for (final l in (json['further'] as List?) ?? const [])
            FurtherLink.fromJson((l as Map).cast<String, Object?>()),
        ],
        answers: (json['answers'] as List).cast<String>(),
        correctIndex: json['correctIndex'] as int,
        place: json['place'] as String?,
        find: json['find'] == null ? null : FindNote.fromJson((json['find'] as Map).cast<String, Object?>()),
        chapterStep: json['chapterStep'] == null
            ? null
            : PlaceStep.fromJson((json['chapterStep'] as Map).cast<String, Object?>()),
        sectionStep: json['sectionStep'] == null
            ? null
            : PlaceStep.fromJson((json['sectionStep'] as Map).cast<String, Object?>()),
      );

  @override
  bool operator ==(Object other) =>
      other is QuestionSnapshot &&
      other.bankId == bankId &&
      other.questionId == questionId &&
      other.sectionId == sectionId &&
      other.question == question &&
      other.image == image &&
      other.hint == hint &&
      other.explanation == explanation &&
      other.reference == reference &&
      listEquals(other.further, further) &&
      listEquals(other.answers, answers) &&
      other.correctIndex == correctIndex &&
      other.place == place &&
      other.find == find &&
      other.chapterStep == chapterStep &&
      other.sectionStep == sectionStep;

  @override
  int get hashCode => Object.hash(bankId, questionId, sectionId, question, image, hint, explanation, reference,
      Object.hashAll(further), Object.hashAll(answers), correctIndex, place, find, chapterStep, sectionStep);
}

/// Takes a snapshot of [q]. The answers stay in the bank's order unless
/// [shuffle] is on, and are never shuffled if the question says to keep them.
/// With [bank] and a [drill], the place choices are picked now and kept.
QuestionSnapshot snapshotOf(
  String bankId,
  Question q,
  Random random, {
  bool shuffle = false,
  Bank? bank,
  PlaceDrill drill = PlaceDrill.off,
}) {
  final order = List<int>.generate(q.answers.length, (i) => i);
  if (shuffle && !q.keepOrder) order.shuffle(random);
  final place = placeOfQuestion(q);
  final drilled = bank != null && place != null && drill != PlaceDrill.off;
  return QuestionSnapshot(
    bankId: bankId,
    questionId: q.id,
    sectionId: q.sectionId,
    question: q.question,
    image: q.image,
    hint: q.hint,
    explanation: q.explanation,
    reference: q.reference,
    further: q.further,
    answers: [for (final i in order) q.answers[i].text],
    correctIndex: order.indexWhere((i) => q.answers[i].correct),
    place: place?.deepest,
    find: q.find,
    chapterStep: drilled ? chapterStep(bank, place, random) : null,
    sectionStep: drilled && drill == PlaceDrill.chapterAndSection ? sectionStep(bank, place, random) : null,
  );
}
