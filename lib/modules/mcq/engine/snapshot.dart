import 'dart:math';

import 'package:bank_format/bank_format.dart';
import 'package:flutter/foundation.dart';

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
      other.correctIndex == correctIndex;

  @override
  int get hashCode => Object.hash(bankId, questionId, sectionId, question, image, hint, explanation, reference,
      Object.hashAll(further), Object.hashAll(answers), correctIndex);
}

/// Takes a snapshot of [q]. The answers stay in the bank's order unless
/// [shuffle] is on, and are never shuffled if the question says to keep them.
QuestionSnapshot snapshotOf(String bankId, Question q, Random random, {bool shuffle = false}) {
  final order = List<int>.generate(q.answers.length, (i) => i);
  if (shuffle && !q.keepOrder) order.shuffle(random);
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
  );
}
